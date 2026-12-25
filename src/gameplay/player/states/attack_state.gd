extends AirState

const _FLIGHT_FRAME := 11
const _HAND_REACH := 34.0
const _FOOT_REACH := 48.0
const _RUSH_SKID := 0.3

var _weapon: Weapon
var _queued := false
var _swung := false
var _stage := 0
var _time := 0.0
var _slide := 0.0
var _airborne := false
var _hanging := false
var _next_stage := 0
var _resume_until := -1
var _leap_left := 0.0
var _leap_from := Vector2.ZERO
var _leap_to := Vector2.ZERO
var _in_flight := false
var _target: Hurtbox
var _blink_left := 0.0
var _blink_from := Vector2.ZERO
var _blink_to := Vector2.ZERO
var _rush_start := Vector2.ZERO
var _landed := false
var _press_left := 0.0


func enter(_msg: Dictionary = {}) -> void:
	var p := player
	var resumes := _weapon == p.weapon() and p.is_on_floor() and Engine.get_physics_frames() <= _resume_until
	_resume_until = -1
	_weapon = p.weapon()
	_queued = false
	_swung = false
	_stage = _next_stage if resumes else 0
	_time = _weapon.hits[_stage - 1].end_time if resumes else 0.0
	p.attack_buffer_left = 0.0
	_press_left = 0.0
	_slide = p.velocity.x
	_airborne = not p.is_on_floor()
	if resumes:
		p.animator.skip_to(_start_frame())
	_begin_hit()


func physics_update(delta: float) -> void:
	var p := player
	_press_left = maxf(_press_left - delta, 0.0)
	if p.attack_buffer_left > 0.0 or p.holds_attack():
		_press_left = _weapon.barrage_wait
	if p.attack_buffer_left > 0.0:
		_queued = true
		p.attack_buffer_left = 0.0
	if _blink_left > 0.0:
		_blink(delta)
		return
	if _leap_left > 0.0:
		if not _air_transitions(false):
			_leap(delta)
		return
	if p.is_on_floor():
		p.slam_buffer_left = 0.0
	if _air_transitions(false):
		return
	var previous := _time
	_time += delta * _weapon.pace
	var hit := _weapon.hits[_stage]
	if _is_rushing(hit):
		_rush(hit, previous)
		if _target_ahead():
			_time = hit.strike_time
			p.velocity = Vector2.ZERO
			_slide = 0.0
			p.animator.play(_weapon.clip, roundi(_time * Engine.physics_ticks_per_second))
	elif p.is_on_floor():
		_move_on_ground(hit, delta)
	else:
		_move_in_air(hit, delta)
	if not _swung and _time >= hit.strike_time - hit.swing_lead:
		_swung = true
		p.attack_swung.emit(_weapon, hit)
	if previous < hit.strike_time and _time >= hit.strike_time:
		_strike(hit)
	if _time >= hit.end_time:
		_finish_hit()


func _is_rushing(hit: AttackHit) -> bool:
	return hit.rush_distance > 0.0 and _time > hit.rush_from and _time < hit.strike_time


func _rush(hit: AttackHit, previous: float) -> void:
	var p := player
	if previous <= hit.rush_from:
		_rush_start = p.global_position
		p.leapt.emit(_weapon, hit)
	var speed := hit.rush_distance / hit.rush_time * _weapon.pace
	p.velocity = Vector2(p.facing * speed, 0.0)
	_slide = p.velocity.x * _RUSH_SKID


func _strike(hit: AttackHit) -> void:
	var p := player
	_landed = false
	p.attack_landed.connect(_on_landed)
	if hit.rush_distance > 0.0:
		var chest := Vector2(0.0, -p.stats.wall_check_height)
		p.path_cut.emit(_weapon, _rush_start + chest, p.global_position + chest + Vector2(p.facing * _FOOT_REACH, 0.0))
	else:
		p.attack_struck.emit(_weapon, hit)
	p.attack_landed.disconnect(_on_landed)


func _on_landed(_from: Weapon, _hit: AttackHit, _point: Vector2) -> void:
	_landed = true


func _move_on_ground(hit: AttackHit, delta: float) -> void:
	var p := player
	if _airborne:
		_airborne = false
		_slide = p.velocity.x
	_slide = 0.0 if _target_ahead() else move_toward(_slide, 0.0, p.stats.attack_brake * delta)
	p.velocity = Vector2(_lunge_speed(hit) + _slide, 0.0)


func _move_in_air(hit: AttackHit, delta: float) -> void:
	var p := player
	var s := p.stats
	_airborne = true
	if _hanging and _time < hit.strike_time + s.air_attack_hang_after:
		_slide = move_toward(_slide, 0.0, s.attack_brake * delta)
		p.velocity = Vector2(_lunge_speed(hit) + _slide, move_toward(p.velocity.y, 0.0, s.air_attack_hang_brake * delta))
		return
	p.drive_x(p.move_dir(), s.air_accel, s.air_friction, delta)
	var mult := s.fall_gravity_mult
	if p.velocity.y < 0.0:
		mult = 1.0 if Input.is_action_pressed(&"jump") else s.release_gravity_mult
	p.apply_gravity(delta, mult)


func _lunge_speed(hit: AttackHit) -> float:
	var p := player
	var window := p.stats.lunge_time
	var since_start := _time - (hit.strike_time - window * 0.6)
	if since_start <= 0.0 or since_start > window or _target_ahead():
		return 0.0
	return p.facing * hit.lunge / window * _weapon.pace


func _target_ahead() -> bool:
	var p := player
	var from := p.global_position + Vector2(0.0, -p.stats.wall_check_height)
	var to := from + Vector2(p.facing * (p.radius + p.stats.lunge_stop_distance), 0.0)
	var query := PhysicsRayQueryParameters2D.create(from, to, AttackHitter.HURTBOX_MASK)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.hit_from_inside = true
	return not p.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _finish_hit() -> void:
	var p := player
	var hit := _weapon.hits[_stage]
	if (hit.stops_on_miss or hit.rush_distance > 0.0) and not _landed:
		_end_missed()
		return
	var chained := hit.chains and p.weapon() == _weapon
	var barrage := _weapon.barrage_from >= 0 and _stage >= _weapon.barrage_from
	var held := _weapon.barrage_from >= 0 and p.holds_attack()
	var goes_on := _press_left > 0.0 if barrage else _queued or chained or held
	var can_go_on := _stage < _weapon.hits.size() - 1 and p.weapon() == _weapon and not barrage
	if not goes_on and not p.is_on_floor():
		machine.transition_to(&"Fall")
	elif not goes_on:
		if can_go_on:
			_next_stage = _stage + 1
			_resume_until = Engine.get_physics_frames() + roundi(p.stats.combo_wait * Engine.physics_ticks_per_second)
		machine.transition_to(&"Run" if p.has_move_input() else &"Idle")
	elif barrage and _stage == _weapon.hits.size() - 1 and p.weapon() == _weapon:
		_repeat_barrage()
	elif _stage == _weapon.hits.size() - 1 or p.weapon() != _weapon:
		machine.transition_to(&"Attack")
	else:
		_stage += 1
		_swung = false
		_queued = _queued and chained
		_begin_hit()


func _repeat_barrage() -> void:
	var start := _weapon.hits[_weapon.barrage_loop - 1].end_time
	_time += start - _weapon.hits[_stage].end_time
	_stage = _weapon.barrage_loop
	_swung = false
	_queued = false
	player.animator.skip_to(roundi(_time * Engine.physics_ticks_per_second))
	_begin_hit()


func _end_missed() -> void:
	var p := player
	if not p.is_on_floor():
		machine.transition_to(&"Fall")
	elif _queued:
		machine.transition_to(&"Attack")
	else:
		machine.transition_to(&"Run" if p.has_move_input() else &"Idle")


func _begin_hit() -> void:
	var p := player
	_leap_left = 0.0
	_blink_left = 0.0
	_hanging = p.air_hangs_left > 0 and not p.is_on_floor()
	if not p.is_on_floor():
		p.air_hangs_left -= 1
	p.face(p.move_dir())
	if _weapon.blink_range <= 0.0:
		return
	_target = _pick_target()
	if _target == null:
		return
	var way := _target.global_position - _chest()
	var spot := _spot_beside(_target)
	if _weapon.path_hit != null:
		p.face(int(signf(way.x)))
		if _stage > 0 and _weapon.hits[_stage - 1].chains:
			return
		if p.is_on_floor():
			if way.length() > _weapon.leap_min_gap and spot != Vector2.INF:
				_begin_leap(spot)
			return
	var is_close := absf(way.x) <= _weapon.blink_gap + p.stats.lunge_stop_distance * 2.0 and absf(way.y) <= _weapon.blink_gap
	if is_close or spot == Vector2.INF:
		if _in_sight(_target.global_position):
			p.face(int(signf(way.x)))
		return
	_blink_from = p.global_position
	_blink_to = spot
	_blink_left = _weapon.blink_time
	_slide = 0.0
	p.velocity = Vector2.ZERO
	p.face(int(signf(_target.global_position.x - spot.x)))
	if _weapon.leap_clip != &"":
		p.animator.play(_weapon.leap_clip, _FLIGHT_FRAME)
	else:
		p.animator.play(&"blink")
	p.blinked.emit(_weapon, _weapon.hits[_stage], _blink_from, _blink_to)


func _begin_leap(spot: Vector2) -> void:
	var p := player
	_leap_from = p.global_position
	_leap_to = spot
	_leap_left = _weapon.crouch_time + _weapon.leap_time
	_in_flight = false
	_slide = 0.0
	p.velocity = Vector2.ZERO
	p.animator.play(_weapon.leap_clip)


func _leap(delta: float) -> void:
	var p := player
	p.velocity = Vector2.ZERO
	if _leap_left <= 0.5 * delta:
		_leap_left = 0.0
		p.apply_floor_snap()
		_cut_path(_leap_from)
		p.animator.play(_weapon.clip, _start_frame())
		return
	if _leap_left <= _weapon.leap_time + 0.5 * delta:
		if not _in_flight:
			_in_flight = true
			p.leapt.emit(_weapon, _weapon.hits[_stage])
		p.velocity = (_leap_to - p.global_position) / maxf(_leap_left, delta)
	_leap_left -= delta


func _cut_path(from: Vector2) -> void:
	var chest := Vector2(0.0, -player.stats.wall_check_height)
	var to := player.global_position
	player.path_cut.emit(_weapon, from + chest, to + chest + Vector2(player.facing * (_weapon.blink_gap + _HAND_REACH), 0.0))


func _start_frame() -> int:
	return roundi((_weapon.hits[_stage - 1].end_time if _stage > 0 else 0.0) * Engine.physics_ticks_per_second)


func _blink(delta: float) -> void:
	var p := player
	_blink_left = maxf(_blink_left - delta, 0.0)
	p.velocity = Vector2.ZERO
	p.global_position = _blink_to.lerp(_blink_from, pow(_blink_left / _weapon.blink_time, 1.5))
	if _blink_left > 0.0:
		return
	p.apply_floor_snap()
	if _weapon.path_hit != null:
		_cut_path(_blink_from)
	p.animator.play(_weapon.clip, _start_frame())


func _pick_target() -> Hurtbox:
	var p := player
	var farthest := _weapon.path_hit != null
	if farthest and _stage > 0 and is_instance_valid(_target) and _in_range(_target):
		return _target
	var circle := CircleShape2D.new()
	circle.radius = _weapon.blink_range
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform.origin = _chest()
	query.collision_mask = AttackHitter.HURTBOX_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var best: Hurtbox = null
	var best_score := INF
	var wanted := p.facing if farthest and not p.has_move_input() else p.move_dir()
	for result in p.get_world_2d().direct_space_state.intersect_shape(query):
		var hurtbox := result.collider as Hurtbox
		if hurtbox == null or not _in_range(hurtbox):
			continue
		var way := hurtbox.global_position - _chest()
		var score := -way.length() if farthest else way.length()
		if wanted != 0 and signf(way.x) != wanted:
			score += _weapon.blink_range
		if score < best_score:
			best = hurtbox
			best_score = score
	return best


func _chest() -> Vector2:
	return player.global_position + Vector2(0.0, -player.stats.wall_check_height)


func _in_range(target: Hurtbox) -> bool:
	return _chest().distance_to(target.global_position) <= _weapon.blink_range and _in_sight(target.global_position)


func _spot_beside(target: Hurtbox) -> Vector2:
	var p := player
	var near := 1.0 if p.global_position.x > target.global_position.x else -1.0
	for side: float in [near, -near]:
		var above := target.global_position + Vector2(side * _weapon.blink_gap, 0.0)
		if not p.ray(target.global_position, above).is_empty():
			continue
		var ground := p.ray(above, above + Vector2(0.0, _weapon.blink_height))
		var feet := above + Vector2(0.0, p.stats.wall_check_height)
		if not ground.is_empty():
			feet = ground.position
		elif p.is_on_floor():
			continue
		if p.fits_at(feet):
			return feet
	return Vector2.INF


func _in_sight(point: Vector2) -> bool:
	return player.ray(_chest(), point).is_empty()
