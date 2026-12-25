class_name Weapon
extends Resource

@export var display_name := ""
@export var clip: StringName
@export var look := 0
@export_range(0.5, 2.0, 0.05) var pace := 1.0
@export var voice: VoiceSet
@export var hits: Array[AttackHit]

@export_group("Barrage")
@export var barrage_from := -1
@export var barrage_loop := -1
@export var barrage_wait := 0.3
@export var barrage_exit := 0.0

@export_group("Blink")
@export var blink_range := 0.0
@export var blink_height := 90.0
@export var blink_gap := 38.0
@export var blink_time := 0.1

@export_group("Leap")
@export var leap_clip: StringName
@export var crouch_time := 0.11
@export var leap_time := 0.19
@export var leap_min_gap := 90.0
@export var path_hit: AttackHit
