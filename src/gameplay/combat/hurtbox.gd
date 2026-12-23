class_name Hurtbox
extends Area2D

const GROUP := &"hurtboxes"

@warning_ignore("unused_signal")
signal struck(hit: AttackHit, dir: int, point: Vector2)


func _ready() -> void:
	add_to_group(GROUP)
