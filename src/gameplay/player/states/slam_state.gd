extends PlayerState

enum Phase { WINDUP, DROP, IMPACT }

var _phase := Phase.WINDUP
var _time := 0.0


func enter(_msg: Dictionary = {}) -> void:
	var p := player
	_phase = Phase.WINDUP
	_time = 0.0
	p.slam_buffer_left = 0.0
	p.attack_buffer_left = 0.0
	p.velocity.y = -p.stats.slam_hop_speed


func physics_update(delta: float) -> void:
	var p := player
	var s := p.stats
	_time += delta
	match _phase:
		Phase.WINDUP:
			var left := 1.0 - clampf(_time / s.slam_windup, 0.0, 1.0)
			p.velocity = Vector2(p.move_dir() * s.slam_drift_speed, -s.slam_hop_speed * left)
			if _dash():
				return
			if _time >= s.slam_windup:
				_phase = Phase.DROP
				p.velocity.y = s.slam_speed
		Phase.DROP:
			if p.is_on_floor():
				_impact()
				return
			if _dash():
				return
			p.velocity = Vector2(p.move_dir() * s.slam_drift_speed, s.slam_speed)
		Phase.IMPACT:
			_recover()


func _impact() -> void:
	var p := player
	_phase = Phase.IMPACT
	_time = 0.0
	p.velocity = Vector2.ZERO
	var hit: AttackHit = p.stats.slam_hit.duplicate()
	hit.element = p.weapon().hits[0].element
	p.slammed.emit(hit)


func _recover() -> void:
	var p := player
	var s := p.stats
	if not p.is_on_floor():
		machine.transition_to(&"Fall")
		return
	if _time < s.slam_cancel_time:
		return
	if _dash():
		return
	if p.jump_buffer_left > 0.0:
		machine.transition_to(&"Jump")
	elif p.attack_buffer_left > 0.0:
		machine.transition_to(&"Attack")
	elif p.has_move_input():
		machine.transition_to(&"Run")
	elif _time >= s.slam_recover_time:
		machine.transition_to(&"Idle")


func _dash() -> bool:
	if player.dash_buffer_left <= 0.0 or not player.can_dash():
		return false
	machine.transition_to(&"Dash")
	return true
