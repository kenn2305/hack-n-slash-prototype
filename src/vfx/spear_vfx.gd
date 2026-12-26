class_name SpearVfx
extends Node2D

@export var strong_width := 50.0
@export var sweep_size := 112.0
@export var quick_ticks := 16.0
@export var strong_ticks := 44.0
@export var pierce_size := 12.0
@export var strong_pierce_size := 27.0
@export var loose_delay := 0.06
@export var light_strength := 0.9

const _LIGHT := preload("res://src/vfx/light.tres")
const _LIGHT_TIME := 0.2
const _NO_FLOOR := 1000.0

@onready var _player: Player = owner.owner


func _ready() -> void:
	_player.attack_swung.connect(_on_swung)
	_player.attack_landed.connect(_on_landed)


static func draws(element: SlashElement) -> bool:
	return element.kind == SlashElement.Kind.SPEAR


static func axis_start(hit: AttackHit) -> Vector2:
	return Vector2(0.0, hit.center.y - hit.center.x * tan(deg_to_rad(hit.tilt_degrees)))


func _on_swung(weapon: Weapon, hit: AttackHit) -> void:
	if not draws(hit.element):
		return
	var grounded := _player.is_on_floor()
	var lead := hit.swing_lead / _player.attack_pace(weapon)
	if hit.thrust_length <= 0.0:
		var pattern := randi()
		for behind: bool in [true, false]:
			_beside_player(SpearShapes.Rift.new(hit.element, _player.facing, sweep_size, -hit.center.y if grounded else _NO_FLOOR, behind, pattern), Vector2(0.0, hit.center.y), lead)
		return
	var from := axis_start(hit)
	var free := _player.floor_reach(_player.global_position, _player.facing, hit.thrust_length + hit.lunge) if grounded else 0.0
	var kind: Script = SpearShapes.Blade if hit.element.dark_color.v < 0.5 else SpearShapes.Gale
	var ticks := strong_ticks if _strong(hit) else quick_ticks
	_beside_player(kind.new(hit.element, _player.facing, hit.tilt_degrees, Vector2(hit.thrust_length, hit.thrust_width), _strong(hit), lead, -from.y if grounded else _NO_FLOOR, free - hit.lunge, ticks), from, lead)
	if _strong(hit):
		_flash(_player.global_position + Vector2(hit.center.x * _player.facing, hit.center.y), hit)


func _on_landed(_weapon: Weapon, hit: AttackHit, point: Vector2) -> void:
	if not draws(hit.element):
		return
	var strong := _strong(hit) or hit.thrust_length <= 0.0
	var tilt := hit.tilt_degrees if hit.thrust_length > 0.0 else 0.0
	var floor_at := _player.global_position.y - point.y if _player.is_on_floor() else _NO_FLOOR
	_in_world(SpearShapes.Pierce.new(hit.element, _player.facing, tilt, strong_pierce_size if strong else pierce_size, strong, floor_at), point)
	_flash(point, hit)


func _strong(hit: AttackHit) -> bool:
	return hit.thrust_width >= strong_width


func _beside_player(shape: SpearShapes.Force, at: Vector2, lead: float) -> void:
	shape.loose_at = lead + loose_delay
	shape.position = at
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
	glow.texture_scale = 220.0 / _LIGHT.get_width()
	_in_world(glow, at)
	var tween := glow.create_tween()
	tween.tween_property(glow, "energy", 0.0, _LIGHT_TIME)
	tween.tween_callback(glow.queue_free)
