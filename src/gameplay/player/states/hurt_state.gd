extends PlayerState

const _FREE_AFTER := 0.1

var _time := 0.0
var _length := 0.0


func enter(msg: Dictionary = {}) -> void:
	var p := player
	var s := p.stats
	var dir: int = msg.get("dir", -p.facing)
	var heavy: bool = msg.get("heavy", false)
	_time = 0.0
	_length = s.hurt_time_heavy if heavy else s.hurt_time
	p.face(-dir)
	p.velocity = Vector2(dir * (s.hurt_push_heavy if heavy else s.hurt_push), -s.hurt_lift if heavy else minf(p.velocity.y, 0.0))


func physics_update(delta: float) -> void:
	var p := player
	_time += delta
	p.accelerate_x(0.0, p.stats.ground_friction * 0.5, delta)
	p.apply_gravity(delta)
	if _time >= _FREE_AFTER and p.dodge_buffer_left > 0.0 and p.can_dodge():
		machine.transition_to(&"Dodge")
	elif _time >= _length:
		if not p.is_on_floor():
			machine.transition_to(&"Fall")
		else:
			machine.transition_to(&"Run" if p.has_move_input() else &"Idle")
