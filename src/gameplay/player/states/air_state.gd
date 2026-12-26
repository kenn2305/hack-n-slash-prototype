class_name AirState
extends PlayerState


func _air_transitions(can_catch_ledge := true) -> bool:
	var p := player
	if p.dodge_buffer_left > 0.0 and p.can_dodge():
		machine.transition_to(&"Dodge")
		return true
	if p.wants_slam():
		if not p.is_on_floor():
			machine.transition_to(&"Slam")
			return true
		if p.drop_through():
			machine.transition_to(&"Fall")
			return true
	if p.attack_buffer_left > 0.0:
		machine.transition_to(&"Attack")
		return true
	var push := 0.0
	if can_catch_ledge:
		var ledge := p.find_platform()
		if ledge.is_empty():
			push = p.platform_push()
		if ledge.is_empty() and push <= 0.0 and p.move_dir() != 0:
			ledge = p.reach_ledge(p.move_dir())
		if not ledge.is_empty():
			if not ledge.has("lift"):
				machine.transition_to(&"LedgeHang", ledge)
				return true
			push = ledge.lift
	if push > 0.0:
		if machine.current.name != &"Jump" and p.velocity.y > -push:
			machine.transition_to(&"Jump", {"push": push})
			return true
		p.velocity.y = minf(p.velocity.y, -push)
	var dir := p.move_dir()
	if dir != 0 and can_catch_ledge and push <= 0.0:
		if p.can_run_up(dir):
			machine.transition_to(&"WallRun", {"dir": dir})
			return true
		if _can_cling() and p.velocity.y >= 0.0 and not p.is_on_floor() and p.touches_wall(dir):
			machine.transition_to(&"WallSlide", {"dir": dir})
			return true
	if p.jump_buffer_left > 0.0:
		if p.wall_coyote_left > 0.0:
			machine.transition_to(&"Jump", {"wall": true})
			return true
		if p.coyote_left > 0.0:
			machine.transition_to(&"Jump")
			return true
		if p.air_jumps_left > 0:
			machine.transition_to(&"Jump", {"air": true})
			return true
	return false


func _can_cling() -> bool:
	return true


func _air_move(delta: float) -> void:
	var p := player
	if p.wall_lock_left > 0.0:
		return
	var dir := p.move_dir()
	p.face(dir)
	p.drive_x(dir, p.stats.air_accel, p.stats.air_friction, delta)
