class_name NunchakuVfx
extends Node2D

@export var hit_size := 13.0
@export var hit_growth := 8.0
@export var hit_limit := 40.0
@export var sweep_size := 46.0
@export var light_strength := 0.45
@export var swing_motes := 9
@export var hit_motes := 12
@export var weapon_glow := 2.6
@export var white_outline := Color(0.01, 0.06, 0.3)
@export var red_outline := Color(0.0, 0.0, 0.0)
@export var wheel_center := Vector2(31.0, -60.0)
@export var sweep_center := Vector2(16.0, -52.0)

const _LIGHT := preload("res://src/vfx/light.tres")
const _ENERGY_TONE := 24
const _LIGHT_TIME := 0.16
const _FLOOR_SPAN := 160.0

@onready var _player: Player = owner.owner

var _turn := 0
var _weapon_on_top := Sprite2D.new()


func _ready() -> void:
	_player.attack_swung.connect(_on_swung)
	_player.attack_landed.connect(_on_landed)
	_weapon_on_top.z_index = 1
	_weapon_on_top.top_level = true
	add_child(_weapon_on_top)


func _process(_delta: float) -> void:
	var body := _player.animator.sprite
	_weapon_on_top.visible = _player.machine.current.name == &"Attack" and draws(_player.weapon().hits[0].element)
	if not _weapon_on_top.visible:
		return
	if _weapon_on_top.material == null:
		_weapon_on_top.material = body.material.duplicate()
		_weapon_on_top.material.set_shader_parameter(&"first_tone", _ENERGY_TONE)
		_weapon_on_top.material.set_shader_parameter(&"energy_glow", weapon_glow)
	_weapon_on_top.material.set_shader_parameter(&"look", float(_player.weapon().look))
	_weapon_on_top.material.set_shader_parameter(&"outline", white_outline if _player.weapon().look == 0 else red_outline)
	_weapon_on_top.texture = body.sprite_frames.get_frame_texture(body.animation, body.frame)
	_weapon_on_top.centered = body.centered
	_weapon_on_top.offset = body.offset
	_weapon_on_top.global_transform = body.global_transform


static func draws(element: SlashElement) -> bool:
	return element.kind == SlashElement.Kind.CHAIN


static func _spins(hit: AttackHit) -> bool:
	return hit.arc_to_degrees - hit.arc_from_degrees >= 360.0


func _on_swung(_weapon: Weapon, hit: AttackHit) -> void:
	if not draws(hit.element):
		return
	var floor_at := -sweep_center.y if _player.is_on_floor() else 1000.0
	var center := wheel_center if _spins(hit) else sweep_center
	_in_world(NunchakuShapes.Motes.new(hit.element, _player.facing, swing_motes, sweep_size, 90.0, 2.2, -center.y if _player.is_on_floor() else 1000.0), _player.global_position + center * Vector2(_player.facing, 1.0))
	if _spins(hit):
		_with_player(NunchakuShapes.Vortex.new(hit.element, _player.facing, _turn), wheel_center)
		_turn += 1
		return
	_turn = 0
	var strong := hit.blaze_size > 0.0
	_with_player(NunchakuShapes.Sweep.new(hit.element, _player.facing, hit.tilt_degrees, hit.blaze_size if strong else sweep_size, strong, floor_at), sweep_center)


func _on_landed(_weapon: Weapon, hit: AttackHit, point: Vector2) -> void:
	if not draws(hit.element):
		return
	var size := minf(hit_size + hit_growth * hit.knockback, hit_limit)
	var floor_at := 1000.0
	var floor_long := 0.0
	if _player.is_on_floor():
		var ahead := absf(point.x - _player.global_position.x)
		floor_at = _player.global_position.y - point.y
		floor_long = _player.floor_reach(_player.global_position, _player.facing, ahead + _FLOOR_SPAN) - ahead
	_in_world(NunchakuShapes.Hit.new(hit.element, _player.facing, hit.tilt_degrees, size, hit.blaze_size > 0.0, floor_at, floor_long), point)
	_in_world(NunchakuShapes.Motes.new(hit.element, _player.facing, hit_motes, size * 0.5, 260.0, 1.3, floor_at), point)
	_flash(point, hit)


func _with_player(shape: Node2D, at: Vector2) -> void:
	shape.position = at * Vector2(_player.facing, 1.0)
	add_child(shape)


func _in_world(shape: Node2D, at: Vector2) -> void:
	shape.top_level = true
	shape.position = at.round()
	add_child(shape)


func _flash(at: Vector2, hit: AttackHit) -> void:
	var glow := PointLight2D.new()
	glow.texture = _LIGHT
	glow.color = hit.element.mid_color
	glow.energy = light_strength * hit.knockback
	glow.height = 24.0
	glow.texture_scale = 180.0 / _LIGHT.get_width()
	_in_world(glow, at)
	var tween := glow.create_tween()
	tween.tween_property(glow, "energy", 0.0, _LIGHT_TIME)
	tween.tween_callback(glow.queue_free)
