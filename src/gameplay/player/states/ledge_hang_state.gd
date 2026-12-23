extends PlayerState

var _dir := 1
var _corner := Vector2.ZERO


func enter(msg: Dictionary = {}) -> void:
	var p := player
	_dir = msg.dir
	_corner = msg.corner
	p.ledge_corner = _corner
	p.air_jumps_left = p.stats.air_jumps
	p.air_dashes_left = p.stats.air_dashes
	p.air_hangs_left = p.stats.air_attack_hang_hits
	p.face(_dir)
	p.velocity = Vector2.ZERO
	p.animator.play(&"ledge_climb", _first_frame())


func physics_update(_delta: float) -> void:
	var p := player
	p.velocity = Vector2.ZERO
	if p.jump_buffer_left > 0.0:
		p.jump_buffer_left = p.stats.jump_buffer_time
	if p.animator.frame() < p.stats.ledge_free_frame:
		return
	if p.jump_buffer_left > 0.0:
		_stand_on_top()
		machine.transition_to(&"Jump")
	elif p.dash_buffer_left > 0.0 and p.can_dash():
		_stand_on_top()
		machine.transition_to(&"Dash")
	elif p.has_move_input():
		_stand_on_top()
		machine.transition_to(&"Run")
	elif p.animator.is_done():
		_stand_on_top()
		machine.transition_to(&"Idle")


func _first_frame() -> int:
	var path := player.stats.ledge_climb_path
	var hips := player.global_position.y - player.stats.wall_check_height - _corner.y
	var frame := 0
	while frame < player.stats.ledge_free_frame and path[frame + 1].y >= hips:
		frame += 1
	return frame


func _stand_on_top() -> void:
	var p := player
	p.global_position = _corner + Vector2(_dir * p.stats.ledge_stand_offset, -0.5)
	p.velocity = Vector2(p.move_dir() * p.stats.run_speed * p.stats.ledge_exit_speed_ratio, 96.0)
	p.reset_physics_interpolation()
