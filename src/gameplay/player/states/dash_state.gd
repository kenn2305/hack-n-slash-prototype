extends PlayerState

var _dir := 1
var _time_left := 0.0
var _vertical_before := 0.0


func enter(msg: Dictionary = {}) -> void:
	var p := player
	var s := p.stats
	_dir = msg.get("dir", 0)
	if _dir == 0:
		_dir = p.move_dir()
	if _dir == 0:
		_dir = p.facing
	p.dash_buffer_left = 0.0
	p.dash_cooldown_left = s.dash_duration + s.dash_cooldown
	_vertical_before = 0.0
	if not p.is_on_floor():
		p.air_dashes_left -= 1
		_vertical_before = p.velocity.y
	p.face(_dir)
	_time_left = s.dash_duration


func physics_update(delta: float) -> void:
	var p := player
	var s := p.stats
	_time_left -= delta
	p.velocity.x = _dir * s.dash_speed
	p.velocity.y = 0.0
	if _time_left > 0.0:
		return
	p.velocity.x = _dir * s.dash_speed * s.dash_end_speed_ratio
	p.velocity.y = _vertical_before * s.dash_end_vertical_keep
	if p.is_on_floor():
		machine.transition_to(&"Run" if p.has_move_input() else &"Idle")
	else:
		machine.transition_to(&"Fall")
