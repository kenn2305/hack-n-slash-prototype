extends GroundState


func physics_update(delta: float) -> void:
	if _ground_transitions():
		return
	var dir := player.move_dir()
	if dir == 0:
		machine.transition_to(&"Idle")
		return
	player.face(dir)
	player.drive_x(dir, player.stats.ground_accel, player.stats.ground_friction, delta)
