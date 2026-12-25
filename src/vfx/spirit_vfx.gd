class_name SpiritVfx
extends Node2D

@export var feet := Vector2(190.0, 250.0)
@export var appear_time := 0.16
@export var leave_time := 0.42
@export var light_strength := 0.9
@export var light_time := 0.2
@export var dim_color := Color(0.0, 0.0, 0.02)
@export var dim_strong := 0.62
@export var dim_barrage := 0.4
@export var dim_time := 0.3

const _SHADER := preload("res://src/vfx/spirit.gdshader")
const _LIGHT := preload("res://src/vfx/light.tres")
const _NO_FLOOR := 1000.0
const _FPS := 60.0
const _DIM_LAYER := -5
const _DIM_SIZE := Vector2(3000.0, 2000.0)

var _weapon: Weapon
var _here := false
var _shown := 0.0
var _frame := 0.0
var _facing := 1
var _dim := ColorRect.new()
var _body := _sprite(0)
var _back := _sprite(0)
var _front := _sprite(1)
var _parts := {_back: &"air_back", _body: &"body", _front: &"air_front"}

@onready var _player: Player = owner
@onready var _visual: Node2D = $"../Visual"


func _ready() -> void:
	for part: AnimatedSprite2D in _parts:
		add_child(part)
	_dim.size = _DIM_SIZE
	_dim.position = -_DIM_SIZE * 0.5
	_dim.z_index = _DIM_LAYER
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.color = Color(dim_color, 0.0)
	_player.add_child.call_deferred(_dim)
	hide()
	_player.attack_struck.connect(_on_struck)
	_player.attack_landed.connect(_on_landed)


static func draws(element: SlashElement) -> bool:
	return element.kind == SlashElement.Kind.SPIRIT


func _process(delta: float) -> void:
	_dim.color.a = move_toward(_dim.color.a, 0.0, dim_strong / dim_time * delta)
	var weapon := _player.weapon()
	if _player.machine.current.name == &"Attack" and draws(weapon.hits[0].element) and _player.animator.clip == weapon.clip:
		_punch(weapon, delta)
	elif _here:
		_let_go()
	elif visible:
		_dissolve(delta)


func _punch(weapon: Weapon, delta: float) -> void:
	var frame := float(_player.animator.frame())
	if not _here or weapon != _weapon:
		_call_up(weapon)
	elif frame < 3.0 and _frame >= 3.0:
		_shown = 0.0
	if _facing != _player.facing:
		_stand_beside()
	_shown = minf(_shown + delta / appear_time, 1.0)
	_frame = frame
	_draw_parts(0.0 if _player.is_on_floor() else _NO_FLOOR)


func _call_up(weapon: Weapon) -> void:
	_weapon = weapon
	_here = true
	_shown = 0.0
	_raise(true)
	top_level = false
	_stand_beside()
	for part: AnimatedSprite2D in _parts:
		part.sprite_frames = weapon.hits[0].element.pictures
		part.animation = _parts[part]
	(_body.material as ShaderMaterial).set_shader_parameter(&"rim", weapon.hits[0].element.core_color)
	show()


func _raise(up: bool) -> void:
	z_index = 1 if up else 0
	_visual.z_index = z_index


func _stand_beside() -> void:
	_facing = _player.facing
	position = Vector2.ZERO
	rotation = 0.0
	scale = Vector2(_facing, 1.0)
	reset_physics_interpolation()


func _let_go() -> void:
	_here = false
	_raise(false)
	var place := global_transform
	top_level = true
	global_transform = place
	reset_physics_interpolation()
	if _weapon.barrage_from > 0 and _frame >= _weapon.hits[_weapon.barrage_from - 1].end_time * _FPS:
		_frame = _weapon.barrage_exit * _FPS


func _dissolve(delta: float) -> void:
	_shown -= delta / leave_time
	if _shown <= 0.0:
		hide()
		return
	if _frame >= _weapon.barrage_exit * _FPS:
		_frame += delta * _FPS
	_draw_parts(-1.0)


func _draw_parts(floor_y: float) -> void:
	for part: AnimatedSprite2D in _parts:
		part.frame = mini(int(_frame), part.sprite_frames.get_frame_count(part.animation) - 1)
		if floor_y >= 0.0:
			(part.material as ShaderMaterial).set_shader_parameter(&"floor_y", floor_y)
	(_body.material as ShaderMaterial).set_shader_parameter(&"shown", _shown)


func _on_struck(weapon: Weapon, hit: AttackHit) -> void:
	var number := weapon.hits.find(hit) + 1
	if not draws(hit.element):
		return
	if number > weapon.barrage_from:
		_dim.color.a = maxf(_dim.color.a, dim_barrage)
		return
	_dim.color.a = dim_strong if hit.knockback >= 2.0 else dim_barrage * 0.6
	var burst := Node2D.new()
	burst.top_level = true
	burst.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	burst.position = _player.global_position.round()
	burst.scale.x = _player.facing
	for side: Array in [["back", 0], ["front", 2]]:
		var part := _sprite(side[1])
		part.sprite_frames = hit.element.pictures
		part.animation = StringName("blast_%d_%s" % [number, side[0]])
		(part.material as ShaderMaterial).set_shader_parameter(&"floor_y", 0.0 if _player.is_on_floor() else _NO_FLOOR)
		burst.add_child(part)
		part.animation_finished.connect(part.hide)
		part.play()
	_player.add_child(burst)
	burst.create_tween().tween_callback(burst.queue_free).set_delay(0.6)


func _on_landed(_from: Weapon, hit: AttackHit, point: Vector2) -> void:
	if not draws(hit.element):
		return
	var glow := PointLight2D.new()
	glow.texture = _LIGHT
	glow.color = hit.element.mid_color
	glow.energy = light_strength * minf(hit.knockback, 2.0)
	glow.height = 24.0
	glow.texture_scale = 220.0 / _LIGHT.get_width()
	glow.top_level = true
	glow.position = point.round()
	_player.add_child(glow)
	var tween := glow.create_tween()
	tween.tween_property(glow, "energy", 0.0, light_time)
	tween.tween_callback(glow.queue_free)


func _sprite(layer: int) -> AnimatedSprite2D:
	var part := AnimatedSprite2D.new()
	part.centered = false
	part.offset = -feet
	part.z_index = layer
	part.material = ShaderMaterial.new()
	(part.material as ShaderMaterial).shader = _SHADER
	return part
