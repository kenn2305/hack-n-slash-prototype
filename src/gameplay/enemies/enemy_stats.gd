@tool
class_name EnemyStats
extends Resource

enum Rank { COMMON, ELITE, BOSS }

@export var display_name := ""
@export var rank := Rank.COMMON
@export var sheet: EnemySheet
@export var health := 24
@export var body_size := Vector2(32.0, 68.0)
@export var blood := Color(0.55, 0.8, 0.35)

@export_group("Movement")
@export var patrol_speed := 40.0
@export var patrol_range := 90.0
@export var chase_speed := 130.0
@export var clip_speed := 70.0
@export var keep_distance := 0.0
@export var sight := 300.0
@export var sight_height := 110.0
@export var forget_time := 4.0

@export_group("Hits")
@export var poise := 0
@export var poise_recovery := 30.0
@export var stagger_time := 0.38
@export var push_share := 1.0

@export_group("Attacks")
@export var attacks: Array[EnemyAttack] = []
@export var pause_min := 0.5
@export var pause_max := 1.1
@export_range(0.0, 1.0) var rage_below := 0.0
@export var rage_pace := 1.0
@export var swing_sound: AudioStream
