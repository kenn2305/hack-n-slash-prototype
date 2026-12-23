class_name SlashElement
extends Resource

enum Kind { WIND, WATER, ICE, FIRE, LAVA, GALE }

@export var kind := Kind.WIND
@export var core_color := Color.WHITE
@export var mid_color := Color(0.6, 1.0, 0.85)
@export var edge_color := Color(0.2, 0.7, 0.6)
@export var slash_time := 0.22
@export var dark_color := Color(0.1, 0.1, 0.15)
@export var glow_strength := 0.6
@export var power := 1.0
@export var claw := false
@export var smoke_color := Color(0.42, 0.42, 0.47)
@export var react_time := 0.6
@export var burst_delay := 0.0
@export var rift_time := 0.0

@export_group("Sound")
@export var swing_sound: AudioStream
@export var hit_sound: AudioStream
@export var react_sound: AudioStream
