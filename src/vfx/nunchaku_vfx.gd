class_name NunchakuVfx
extends Node2D

@export var hit_size := 13.0
@export var hit_growth := 8.0
@export var hit_limit := 40.0
@export var sweep_size := 46.0
@export var light_strength := 0.8
@export var wheel_center := Vector2(31.0, -60.0)
@export var sweep_center := Vector2(16.0, -52.0)

const _LIGHT := preload("res://src/vfx/light.tres")
const _LIGHT_TIME := 0.16
const _FLOOR_SPAN := 160.0

@onready var _player: Player = owner.owner

var _turn := 0


func _ready() -> void:
	_player.attack_swung.connect(_on_swung)
	_player.attack_landed.connect(_on_landed)


static func draws(element: SlashElement) -> bool:
	return element.kind == SlashElement.Kind.CHAIN


static func _spins(hit: AttackHit) -> bool:
	return hit.arc_to_degrees - hit.arc_from_degrees >= 360.0


func _on_swung(_weapon: Weapon, hit: AttackHit) -> void:
	if not draws(hit.element):
		return
	if _spins(hit):
		_with_player(NunchakuShapes.Vortex.new(hit.element, _player.facing, _turn), wheel_center)
		_turn += 1
		return
	_turn = 0
	var strong := hit.blaze_size > 0.0
	_with_player(NunchakuShapes.Sweep.new(hit.element, _player.facing, hit.tilt_degrees, hit.blaze_size if strong else sweep_size, strong, -sweep_center.y if _player.is_on_floor() else 1000.0), sweep_center)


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
