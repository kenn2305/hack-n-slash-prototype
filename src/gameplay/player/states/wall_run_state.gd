extends AirState

const _PRESS := 60.0

var _dir := 1
var _time := 0.0


func enter(msg: Dictionary = {}) -> void:
	var p := player
	_dir = msg.dir
	_time = 0.0
	p.air_jumps_left = p.stats.air_jumps
	p.air_hangs_left = p.stats.air_attack_hang_hits
	p.hold_wall(_dir)
	p.wall_run_again = false
	_climb()


func physics_update(delta: float) -> void:
	var p := player
	_time += delta
	p.wall_coyote_left = p.stats.wall_coyote_time
	if _air_transitions():
		return
	if not p.touches_wall(_dir):
		machine.transition_to(&"Fall")
	elif _time >= p.stats.wall_run_time or p.move_dir() != _dir or p.is_on_ceiling():
		machine.transition_to(&"WallSlide", {"dir": _dir})
	else:
		_climb()


func _climb() -> void:
	var s := player.stats
	player.velocity = Vector2(_dir * _PRESS, -lerpf(s.wall_run_speed, s.wall_run_end_speed, _time / s.wall_run_time))
