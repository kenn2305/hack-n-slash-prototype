extends AirState

const _PRESS := 60.0

var _dir := 1
var _time := 0.0


func enter(msg: Dictionary = {}) -> void:
	var p := player
	_dir = msg.dir
	_time = 0.0
	p.hold_wall(_dir)


func physics_update(delta: float) -> void:
	var p := player
	var s := p.stats
	_time += delta
	if p.is_on_floor():
		machine.transition_to(&"Idle")
		return
	p.wall_coyote_left = s.wall_coyote_time
	if _air_transitions():
		return
	if not p.touches_wall(_dir):
		machine.transition_to(&"Fall")
		return
	var goal := 0.0 if _time < s.wall_cling_time else s.wall_slide_speed
	var rate := s.wall_slide_accel if p.velocity.y <= goal and p.velocity.y >= 0.0 else s.wall_brake
	p.velocity = Vector2(_dir * _PRESS, move_toward(p.velocity.y, goal, rate * delta))


func _can_cling() -> bool:
	return false
