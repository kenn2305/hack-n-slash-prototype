extends AirState


func physics_update(delta: float) -> void:
	var p := player
	if p.is_on_floor():
		machine.transition_to(&"Run" if p.has_move_input() else &"Idle")
		return
	if _air_transitions():
		return
	_air_move(delta)
	p.apply_gravity(delta, p.stats.fall_gravity_mult)
