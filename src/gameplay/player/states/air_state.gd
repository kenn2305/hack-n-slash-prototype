class_name AirState
extends PlayerState


func _air_transitions(can_catch_ledge := true) -> bool:
	var p := player
	if p.dash_buffer_left > 0.0 and p.can_dash():
		machine.transition_to(&"Dash")
		return true
	if p.slam_buffer_left > 0.0:
		machine.transition_to(&"Slam")
		return true
	if p.attack_buffer_left > 0.0:
		machine.transition_to(&"Attack")
		return true
	var dir := p.move_dir()
	if dir != 0 and can_catch_ledge:
		var ledge := p.find_ledge(dir)
		if not ledge.is_empty():
			machine.transition_to(&"LedgeHang", ledge)
			return true
	if p.jump_buffer_left > 0.0:
		if p.coyote_left > 0.0:
			machine.transition_to(&"Jump")
			return true
		if p.air_jumps_left > 0:
			machine.transition_to(&"Jump", {"air": true})
			return true
	return false


func _air_move(delta: float) -> void:
	var p := player
	var dir := p.move_dir()
	p.face(dir)
	p.drive_x(dir, p.stats.air_accel, p.stats.air_friction, delta)
