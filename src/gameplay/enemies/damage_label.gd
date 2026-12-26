class_name DamageLabel
extends Label


static func pop(parent: Node, hit: AttackHit, damage: int, dir: int, point: Vector2) -> void:
	var label := DamageLabel.new()
	label.text = str(damage)
	label.z_index = 70
	label.top_level = true
	label.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	label.add_theme_font_size_override(&"font_size", 16 + damage / 4)
	var tint := hit.element.core_color.lerp(hit.element.mid_color, 1.0 if hit.element.claw else 0.45)
	tint.v = maxf(tint.v, 0.9)
	label.add_theme_color_override(&"font_color", tint)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 4)
	parent.add_child(label)
	label.position = (point + Vector2(19.0 * dir, -29.0) - label.get_minimum_size() * 0.5).round()
	var drift := Vector2(29.0 * dir + randf_range(-10.0, 10.0), -48.0)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position", label.position + drift, 0.65).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, 0.25).set_delay(0.4)
	tween.chain().tween_callback(label.queue_free)
