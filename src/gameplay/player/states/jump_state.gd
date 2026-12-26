extends AirState


func enter(msg: Dictionary = {}) -> void:
	var p := player
	var s := p.stats
	p.jump_buffer_left = 0.0
	p.coyote_left = 0.0
	p.wall_run_again = p.wall_dir != 0
	if msg.get("wall", false):
		p.kick_off_wall()
	elif msg.get("air", false):
		p.velocity.y = -s.air_jump_velocity()
		p.air_jumps_left -= 1
		p.air_jumped.emit()
	elif msg.has("push"):
		p.velocity.y = minf(p.velocity.y, -msg.push)
	else:
		p.velocity.y = -s.jump_velocity()
	p.apply_gravity(p.get_physics_process_delta_time())


func physics_update(delta: float) -> void:
	var p := player
	var s := p.stats
	if _air_transitions():
		return
	_air_move(delta)
	var mult := 1.0
	if p.velocity.y < 0.0 and not Input.is_action_pressed(&"jump"):
		mult = s.release_gravity_mult
	elif absf(p.velocity.y) < s.apex_speed_threshold:
		mult = s.apex_gravity_mult
	p.apply_gravity(delta, mult)
	if p.velocity.y >= 0.0:
		machine.transition_to(&"Fall")
