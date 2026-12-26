extends PlayerState

enum Phase { WINDUP, DROP, IMPACT }

var _phase := Phase.WINDUP
var _time := 0.0
var _top := 0.0


func enter(_msg: Dictionary = {}) -> void:
	var p := player
	_phase = Phase.WINDUP
	_time = 0.0
	_top = p.global_position.y
	p.jump_buffer_left = 0.0
	p.attack_buffer_left = 0.0
	p.velocity.y = -p.stats.slam_hop_speed
	if p.dropping:
		_phase = Phase.DROP
		p.velocity.y = p.stats.slam_speed


func physics_update(delta: float) -> void:
	var p := player
	var s := p.stats
	_time += delta
	match _phase:
		Phase.WINDUP:
			var left := 1.0 - clampf(_time / s.slam_windup, 0.0, 1.0)
			p.velocity = Vector2(p.move_dir() * s.slam_drift_speed, -s.slam_hop_speed * left)
			if _dodge():
				return
			if _time >= s.slam_windup:
				_phase = Phase.DROP
				p.velocity.y = s.slam_speed
		Phase.DROP:
			if p.is_on_floor():
				_impact()
				return
			if _dodge():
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
	var power := clampf((p.global_position.y - _top) / p.stats.slam_full_height, 0.0, 1.0)
	hit.damage = roundi(hit.damage * lerpf(1.0, p.stats.slam_full_damage, power))
	hit.radius *= lerpf(1.0, p.stats.slam_full_size, power)
	hit.shake = lerpf(hit.shake, 1.0, power)
	hit.launch *= 1.0 + power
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
	if _dodge():
		return
	if p.jump_buffer_left > 0.0:
		machine.transition_to(&"Fall" if p.drop_through() else &"Jump")
	elif p.attack_buffer_left > 0.0:
		machine.transition_to(&"Attack")
	elif p.has_move_input():
		machine.transition_to(&"Run")
	elif _time >= s.slam_recover_time:
		machine.transition_to(&"Idle")


func _dodge() -> bool:
	if player.dodge_buffer_left <= 0.0 or not player.can_dodge():
		return false
	machine.transition_to(&"Dodge")
	return true
