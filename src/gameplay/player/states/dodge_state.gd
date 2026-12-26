extends AirState

var _dir := 1
var _time := 0.0
var _in_air := false
var _entry_speed := 0.0


func enter(_msg: Dictionary = {}) -> void:
	var p := player
	_dir = p.move_dir() if p.has_move_input() else p.facing
	_time = 0.0
	_in_air = not p.is_on_floor()
	_entry_speed = p.velocity.x * _dir
	p.dodge_buffer_left = 0.0
	p.dodge_cooldown_left = (p.stats.air_dodge_time if _in_air else p.stats.dodge_time) + p.stats.dodge_cooldown
	p.face(_dir)


func physics_update(delta: float) -> void:
	var p := player
	_time += delta
	if _in_air:
		if not _catches_ledge():
			_turn_in_air(delta)
	elif _time < p.stats.dodge_free_time or not _air_transitions(false):
		_roll(delta)


func _catches_ledge() -> bool:
	var p := player
	if p.is_on_floor():
		return false
	var ledge := p.find_platform()
	if ledge.is_empty() and p.move_dir() != 0:
		ledge = p.reach_ledge(p.move_dir())
	if ledge.is_empty():
		return false
	if ledge.has("lift"):
		p.velocity.y = minf(p.velocity.y, -ledge.lift)
		return false
	machine.transition_to(&"LedgeHang", ledge)
	return true


func _turn_in_air(delta: float) -> void:
	var p := player
	var s := p.stats
	var done := clampf(_time / s.air_dodge_time, 0.0, 1.0)
	p.velocity.x = _dir * maxf(p.boosted(s.air_dodge_distance / s.air_dodge_time) * lerpf(1.0 + s.dodge_push, 1.0 - s.dodge_push, done), _entry_speed)
	if p.is_on_floor():
		p.velocity.y = 0.0
	else:
		p.apply_gravity(delta, s.fall_gravity_mult if p.velocity.y > 0.0 else 1.0)
	if _time >= s.air_dodge_time:
		if p.move_dir() != _dir:
			p.velocity.x *= s.air_dodge_keep
		_finish()


func _roll(delta: float) -> void:
	var p := player
	var s := p.stats
	var done := clampf(_time / s.dodge_time, 0.0, 1.0)
	p.velocity.x = _dir * p.boosted(s.dodge_distance / s.dodge_time) * lerpf(1.0 + s.dodge_push, 1.0 - s.dodge_push, done)
	if p.is_on_floor():
		p.velocity.y = 0.0
	else:
		p.apply_gravity(delta, s.fall_gravity_mult)
	if _time < s.dodge_time:
		return
	if _time < s.dodge_time + s.dodge_extra_time and p.touches_enemy(_dir):
		return
	_finish()


func _finish() -> void:
	var p := player
	if not p.is_on_floor():
		machine.transition_to(&"Fall")
	else:
		machine.transition_to(&"Run" if p.has_move_input() else &"Idle")
