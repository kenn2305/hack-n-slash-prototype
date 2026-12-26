class_name CameraRig
extends Node2D

const GROUP := &"camera_rig"

@export var target: Player
@export var focus_offset := Vector2(0.0, -43.0)
@export var follow_speed_x := 7.0
@export var follow_speed_y := 5.0
@export var lookahead_distance := 80.0
@export var lookahead_speed := 3.0
@export var vertical_deadzone := 58.0
@export var fall_look_speed := 448.0
@export var fall_look_offset := 80.0
@export var fall_look_smooth := 3.0
@export var ledge_look := Vector2(56.0, -40.0)
@export var ledge_look_speed := 6.0
@export var shake_distance := 18.0
@export var shake_fade := 4.5
@export var punch_zoom := 0.1
@export var punch_fade := 9.0

var _look_x := 0.0
var _anchor_y := 0.0
var _fall_look := 0.0
var _ledge_look := Vector2.ZERO
var _shake := 0.0
var _shake_time := 0.0
var _punch := 0.0

@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group(GROUP)
	if target != null:
		target.attack_struck.connect(func(_weapon: Weapon, hit: AttackHit) -> void: shake(hit.shake))
		target.slammed.connect(func(hit: AttackHit) -> void: shake(hit.shake))
		target.attack_landed.connect(_on_attack_landed)
		target.health.hurt.connect(func(_damage: int, _dir: int, heavy: bool) -> void: shake(0.8 if heavy else 0.45))
		target.health.died.connect(shake.bind(1.0))
	snap()


func snap() -> void:
	if target == null:
		return
	var focus := target.global_position + focus_offset
	_anchor_y = focus.y
	_look_x = 0.0
	_fall_look = 0.0
	_ledge_look = Vector2.ZERO
	global_position = focus
	reset_physics_interpolation()


func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)
	_shake_time = 0.0


func _on_attack_landed(_weapon: Weapon, hit: AttackHit, _point: Vector2) -> void:
	shake(minf(hit.shake * 1.5 + 0.08, 1.0))
	_punch = clampf(hit.knockback * 0.3, 0.0, 1.0)


func _process(delta: float) -> void:
	_punch = lerpf(_punch, 0.0, _damp(punch_fade, delta))
	_camera.zoom = Vector2.ONE * (1.0 + snappedf(_punch * punch_zoom, 0.01))
	_shake_time += delta
	_shake = maxf(_shake - shake_fade * maxf(_shake, 0.1) * delta, 0.0)
	_camera.offset = (Vector2(sin(_shake_time * 71.0) * 0.6, cos(_shake_time * 57.0)) * _shake * shake_distance).round()


func _physics_process(delta: float) -> void:
	if target == null:
		return
	var climbing := target.machine.current.name == &"LedgeHang"
	var focus := (target.ledge_corner if climbing else target.global_position) + focus_offset
	var ledge_goal := ledge_look * Vector2(target.facing, 1.0) if climbing else Vector2.ZERO
	_ledge_look = _ledge_look.lerp(ledge_goal, _damp(ledge_look_speed, delta))
	_look_x = lerpf(_look_x, target.facing * lookahead_distance, _damp(lookahead_speed, delta))
	var dy := focus.y - _anchor_y
	if climbing or target.is_on_floor():
		_anchor_y = focus.y
	elif absf(dy) > vertical_deadzone:
		_anchor_y = focus.y - signf(dy) * vertical_deadzone
	var fall_goal := fall_look_offset if target.velocity.y > fall_look_speed else 0.0
	_fall_look = lerpf(_fall_look, fall_goal, _damp(fall_look_smooth, delta))
	global_position.x = lerpf(global_position.x, focus.x + _look_x + _ledge_look.x, _damp(follow_speed_x, delta))
	global_position.y = lerpf(global_position.y, _anchor_y + _fall_look + _ledge_look.y, _damp(follow_speed_y, delta))


func _damp(speed: float, delta: float) -> float:
	return 1.0 - exp(-speed * delta)
