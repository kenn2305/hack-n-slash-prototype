@tool
class_name EnemyAttack
extends Resource

@export var clip := &""
@export var strikes := PackedFloat32Array([0.4])
@export var active_time := 0.07
@export var end_time := 1.0

@export_group("Warning")
@export var hold_time := 0.3
@export var warn_time := 0.25

@export_group("Impact")
@export var damage := 10
@export var heavy := false
@export var box := Rect2(0.0, -70.0, 60.0, 66.0)
@export var shake := 0.0

@export_group("Choice")
@export var min_range := 0.0
@export var max_range := 60.0
@export var height_range := 60.0

@export_group("Rush")
@export var rush_distance := 0.0
@export var rush_from := 0.3
@export var rush_to := 0.4
@export var leap_height := 0.0

@export_group("Shot")
@export var shot_speed := 0.0
@export var shot_start := Vector2(36.0, -66.0)
