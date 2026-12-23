extends GroundState


func physics_update(delta: float) -> void:
	if _ground_transitions():
		return
	player.drive_x(0, player.stats.ground_accel, player.stats.ground_friction, delta)
	if player.has_move_input():
		machine.transition_to(&"Run")
