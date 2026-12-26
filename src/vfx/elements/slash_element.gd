class_name SlashElement
extends Resource

enum Kind { WIND, WATER, ICE, FIRE, LAVA, GALE, BOLT, CHAIN, SPEAR, SPIRIT }

@export var kind := Kind.WIND
@export var core_color := Color.WHITE
@export var mid_color := Color(0.6, 1.0, 0.85)
@export var edge_color := Color(0.2, 0.7, 0.6)
@export var slash_time := 0.22
@export var dark_color := Color(0.1, 0.1, 0.15)
@export var glow_strength := 0.6
@export var power := 1.0
@export var claw := false
@export var red := false
@export var red_form: SlashElement
@export var smoke_color := Color(0.42, 0.42, 0.47)
@export var react_time := 0.6
@export var burst_delay := 0.0
@export var rift_time := 0.0
@export var pictures: SpriteFrames

@export_group("Sound")
@export var swing_sound: AudioStream
@export var hit_sound: AudioStream
@export var react_sound: AudioStream


func has_own_effects() -> bool:
	return kind in [Kind.BOLT, Kind.CHAIN, Kind.SPEAR, Kind.SPIRIT]
