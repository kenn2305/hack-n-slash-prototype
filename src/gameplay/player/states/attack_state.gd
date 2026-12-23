extends AirState

var _weapon: Weapon
var _queued := false
var _swung := false
var _stage := 0
var _time := 0.0
var _slide := 0.0
var _airborne := false
var _hanging := false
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
	if p.is_on_floor():
		p.slam_buffer_left = 0.0
	if _air_transitions(false):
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
	if not _queued and not p.is_on_floor():
		machine.transition_to(&"Fall")
	elif not _queued:
		machine.transition_to(&"Run" if p.has_move_input() else &"Idle")
	elif _stage == _weapon.hits.size() - 1 or p.weapon() != _weapon:
		machine.transition_to(&"Attack")
	else:
		_stage += 1
		_swung = false
		_queued = false
		_begin_hit()


func _begin_hit() -> void:
	var p := player
	_blink_left = 0.0
	_hanging = p.air_hangs_left > 0 and not p.is_on_floor()
	if not p.is_on_floor():
		p.air_hangs_left -= 1
	p.face(p.move_dir())
	if _weapon.blink_range <= 0.0:
		return
	var target := _nearest_target()
	if target == null:
		return
	var gap := target.global_position.x - p.global_position.x
	var drop := target.global_position.y - (p.global_position.y - p.stats.wall_check_height)
	var is_close := absf(gap) <= _weapon.blink_gap + p.stats.lunge_stop_distance * 2.0 and absf(drop) <= _weapon.blink_gap
	var spot := _spot_beside(target)
	if is_close or spot == Vector2.INF:
		if _in_sight(target.global_position):
			p.face(int(signf(gap)))
		return
	_blink_from = p.global_position
	_blink_to = spot
	_blink_left = _weapon.blink_time
	_slide = 0.0
	p.velocity = Vector2.ZERO
	p.face(int(signf(target.global_position.x - spot.x)))
	p.animator.play(&"blink")
	p.blinked.emit(_weapon, _weapon.hits[_stage], _blink_from, _blink_to)


func _blink(delta: float) -> void:
	var p := player
	_blink_left = maxf(_blink_left - delta, 0.0)
	p.velocity = Vector2.ZERO
	p.global_position = _blink_to.lerp(_blink_from, pow(_blink_left / _weapon.blink_time, 1.5))
	if _blink_left > 0.0:
		return
	p.apply_floor_snap()
	var start := _weapon.hits[_stage - 1].end_time if _stage > 0 else 0.0
	p.animator.play(_weapon.clip, roundi(start * Engine.physics_ticks_per_second))


func _nearest_target() -> Hurtbox:
	var p := player
	var box := RectangleShape2D.new()
	box.size = Vector2(_weapon.blink_range, _weapon.blink_height) * 2.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = box
	query.transform.origin = p.global_position + Vector2(0.0, -p.stats.wall_check_height)
	query.collision_mask = AttackHitter.HURTBOX_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var best: Hurtbox = null
	var best_gap := INF
	for result in p.get_world_2d().direct_space_state.intersect_shape(query):
		var hurtbox := result.collider as Hurtbox
		if hurtbox == null:
			continue
		var gap := hurtbox.global_position.x - p.global_position.x
		var distance := absf(gap)
		if distance > _weapon.blink_range or not _in_sight(hurtbox.global_position):
			continue
		if p.has_move_input() and signf(gap) != p.move_dir():
			distance += _weapon.blink_range
		if distance < best_gap:
			best = hurtbox
			best_gap = distance
	return best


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
	var p := player
	return p.ray(p.global_position + Vector2(0.0, -p.stats.wall_check_height), point).is_empty()
