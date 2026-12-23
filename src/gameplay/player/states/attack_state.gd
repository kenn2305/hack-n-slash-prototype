extends AirState

const _FLIGHT_FRAME := 11
const _HAND_REACH := 34.0

var _weapon: Weapon
var _queued := false
var _swung := false
var _stage := 0
var _time := 0.0
var _slide := 0.0
var _airborne := false
var _hanging := false
var _waiting := 0.0
var _leap_left := 0.0
var _leap_from := Vector2.ZERO
var _leap_to := Vector2.ZERO
var _in_flight := false
var _target: Hurtbox
var _blink_left := 0.0
var _blink_from := Vector2.ZERO
var _blink_to := Vector2.ZERO


func enter(_msg: Dictionary = {}) -> void:
	var p := player
	_weapon = p.weapon()
	_queued = false
	_swung = false
	_stage = 0
	_time = 0.0
	p.attack_buffer_left = 0.0
	_slide = p.velocity.x
	_airborne = not p.is_on_floor()
	_begin_hit()


func physics_update(delta: float) -> void:
	var p := player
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
	if _waiting > 0.0:
		_wait(delta)
		return
	var previous := _time
	_time += delta
	var hit := _weapon.hits[_stage]
	if p.is_on_floor():
		_move_on_ground(hit, delta)
	else:
		_move_in_air(hit, delta)
	if not _swung and _time >= hit.strike_time - hit.swing_lead:
		_swung = true
		p.attack_swung.emit(_weapon, hit)
	if previous < hit.strike_time and _time >= hit.strike_time:
		p.attack_struck.emit(_weapon, hit)
	if _time >= hit.end_time:
		_finish_hit()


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
	if _hanging:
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
	return p.facing * hit.lunge / window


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
	var chained := _weapon.hits[_stage].chains and p.weapon() == _weapon
	var goes_on := _queued or chained
	var can_go_on := _stage < _weapon.hits.size() - 1 and p.weapon() == _weapon
	if not goes_on and can_go_on and p.is_on_floor():
		_waiting = p.stats.combo_wait
		p.animator.hold(true)
	elif not goes_on and not p.is_on_floor():
		machine.transition_to(&"Fall")
	elif not goes_on:
		machine.transition_to(&"Run" if p.has_move_input() else &"Idle")
	elif _stage == _weapon.hits.size() - 1 or p.weapon() != _weapon:
		machine.transition_to(&"Attack")
	else:
		_stage += 1
		_swung = false
		_queued = _queued and chained
		_begin_hit()


func _wait(delta: float) -> void:
	var p := player
	_waiting -= delta
	p.velocity = Vector2(move_toward(p.velocity.x, 0.0, p.stats.attack_brake * delta), 0.0)
	if not _queued and _waiting > 0.0 and p.is_on_floor():
		return
	p.animator.hold(false)
	_waiting = 0.0
	if _queued:
		_finish_hit()
	else:
		machine.transition_to(&"Fall" if not p.is_on_floor() else &"Run" if p.has_move_input() else &"Idle")


func exit() -> void:
	player.animator.hold(false)


func _begin_hit() -> void:
	var p := player
	_waiting = 0.0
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
