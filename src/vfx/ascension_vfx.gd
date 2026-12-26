class_name AscensionVfx
extends VfxSpawner

@export var image_gap := 0.07
@export var min_speed := 120.0
@export var ember_gap := 0.12
@export var glow_energy := 0.2
@export var fade_time := 0.4
@export var shed_motes := 26

const _AURA := preload("res://src/vfx/elements/gale_red.tres")
const _BLACK := preload("res://src/vfx/elements/chain_red.tres")
const _WHITE := preload("res://src/vfx/elements/chain_white.tres")

var _image_left := 0.0
var _ember_left := 0.0
var _ember: Speck
var _glow := PointLight2D.new()

@onready var _player: Player = owner
@onready var _attack_vfx: AttackVfx = $"../AttackVfx"
@onready var _ascension: Ascension = $"../Ascension"


func _ready() -> void:
	_ember = Speck.new(Vector2(0.04, 0.2), make_material(preload("res://src/vfx/elements/shaders/speck.gdshader"), {}))
	_glow.texture = _LIGHT_TEXTURE
	_glow.position.y = -_player.stats.wall_check_height
	_glow.height = 24.0
	_glow.energy = 0.0
	_glow.texture_scale = 220.0 / _LIGHT_TEXTURE.get_width()
	add_child(_glow)
	_ascension.started.connect(_on_started)
	_ascension.ended.connect(_on_ended)


func _physics_process(delta: float) -> void:
	if not _ascension.is_active():
		return
	_glow.color = _AURA.mid_color
	_image_left -= delta
	_ember_left -= delta
	if _image_left <= 0.0 and _player.velocity.length() > min_speed:
		_image_left = image_gap
		_attack_vfx.afterimage(_AURA)
	if _ember_left <= 0.0:
		_ember_left = ember_gap
		_rise(3, 1.5, 4.5)


func _on_started() -> void:
	_shed(_WHITE)
	_rise(34, 4.0, 13.0)
	light(to_units(_chest()), _AURA.mid_color, 2.5, 0.6)
	_fade_glow(glow_energy)


func _on_ended() -> void:
	_shed(_BLACK)
	_fade_glow(0.0)


func _shed(from: SlashElement) -> void:
	var shed := NunchakuShapes.Motes.new(from, _player.facing, shed_motes, 22.0, 210.0, PI, _player.stats.wall_check_height)
	shed.top_level = true
	shed.position = _chest().round()
	add_child(shed)


func _rise(count: int, slow: float, fast: float) -> void:
	var element := _AURA
	burst(_ember, to_units(_player.global_position - Vector2(0.0, 24.0), 0.2), count, {
		&"lifetime": 0.7, &"particle_flag_align_y": true, &"direction": Vector2(0.0, 1.0), &"spread": 16.0, &"emission_sphere_radius": 0.6,
		&"gravity": Vector2.ZERO, &"initial_velocity_min": slow, &"initial_velocity_max": fast, &"damping_min": 2.0, &"damping_max": 6.0,
		&"scale_amount_min": 0.4, &"scale_amount_max": 1.1, &"color_ramp": ramp([element.core_color, element.mid_color, element.edge_color]),
	})


func _fade_glow(to: float) -> void:
	create_tween().tween_property(_glow, "energy", to, fade_time)


func _chest() -> Vector2:
	return _player.global_position - Vector2(0.0, _player.stats.wall_check_height)
