extends PlayerState


func physics_update(delta: float) -> void:
	player.accelerate_x(0.0, player.stats.ground_friction * 0.5, delta)
	player.apply_gravity(delta)
