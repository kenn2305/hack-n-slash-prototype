class_name Weapon
extends Resource

@export var display_name := ""
@export var clip: StringName
@export var look := 0
@export var voice: VoiceSet
@export var hits: Array[AttackHit]

@export_group("Blink")
@export var blink_range := 0.0
@export var blink_height := 90.0
@export var blink_gap := 38.0
@export var blink_time := 0.1
