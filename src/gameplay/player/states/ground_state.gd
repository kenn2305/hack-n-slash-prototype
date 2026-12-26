class_name GroundState
extends PlayerState


func _ground_transitions() -> bool:
	var p := player
	if not p.is_on_floor():
		machine.transition_to(&"Fall")
		return true
	p.velocity.y = 0.0
	if p.dodge_buffer_left > 0.0 and p.can_dodge():
		machine.transition_to(&"Dodge")
		return true
	if p.jump_buffer_left > 0.0 and p.drop_through():
		machine.transition_to(&"Fall")
		return true
	if p.jump_buffer_left > 0.0:
		machine.transition_to(&"Jump")
		return true
	if p.attack_buffer_left > 0.0:
		machine.transition_to(&"Attack")
		return true
	return false
