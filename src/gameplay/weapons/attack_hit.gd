class_name AttackHit
extends Resource

@export var strike_time := 0.1
@export var end_time := 0.3
@export var swing_lead := 0.08
@export var lunge := 11.0
@export var shake := 0.15
@export var element: SlashElement
@export var chains := false
@export var stops_on_miss := false

@export_group("Impact")
@export var damage := 10
@export var knockback := 1.0
@export var push := 14.0
@export var launch := 0.0
@export var hit_stop := 0.04

@export_group("Slash")
@export var center := Vector2(13.0, -51.0)
@export var radius := 64.0
@export var squash := 1.0
@export var both_sides := false
@export_range(-180.0, 180.0) var tilt_degrees := 0.0
@export var arc_from_degrees := 140.0
@export var arc_to_degrees := -70.0
@export var width := 0.4
@export var claw_angles := PackedFloat32Array()
@export var claw_paths: Array[PackedVector2Array] = []

@export_group("Ground")
@export var ground_hit: AttackHit
@export var ground_reach := 0.0
@export var ground_height := 60.0
@export var ground_grow_time := 0.18
@export var ground_time := 0.7

@export_group("Kick")
@export var foot_paths: Array[PackedVector2Array] = []
@export var beam_length := 0.0

@export_group("Nunchaku")
@export var blaze_size := 0.0

@export_group("Spear")
@export var thrust_length := 0.0
@export var thrust_width := 0.0

@export_group("Rush")
@export var rush_distance := 0.0
@export var rush_from := 0.0
@export var rush_time := 0.2

@export_group("Wave")
@export var wave_hit: AttackHit
@export var wave_reach := 0.0
@export var wave_speed := 620.0
@export var wave_height := 70.0
@export var wave_start := Vector2(34.0, -42.0)
