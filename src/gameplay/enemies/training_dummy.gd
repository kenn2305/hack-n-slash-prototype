class_name TrainingDummy
extends Node2D

@export_group("Sway")
@export var tilt_stiffness := 190.0
@export var tilt_damping := 9.0
@export var tilt_kick := 3.4
@export var max_tilt := 0.75
@export var slide_stiffness := 45.0
@export var slide_damping := 9.0
@export var slide_kick := 144.0

@export_group("Push")
@export var push_fade := 13.0
@export var fall_gravity := 1024.0
@export var edge_margin := 22.0

@export_group("Feedback")
@export var total_reset_time := 1.6

var _tilt := 0.0
var _tilt_speed := 0.0
var _slide := 0.0
var _slide_speed := 0.0
var _push_speed := 0.0
var _air_speed := 0.0
var _height := 0.0
var _hits := 0
var _total := 0
var _total_left := 0.0
var _frozen_left := 0.0
var _squash_tween: Tween

@onready var _pivot: Node2D = $Pivot
@onready var _reaction: ElementReaction = $Pivot/ElementReaction
@onready var _straw: CPUParticles2D = $Straw
@onready var _total_label: Label = $TotalLabel
@onready var _body: Sprite2D = $Pivot/Body


func _ready() -> void:
	_total_label.text = ""
	($Hurtbox as Hurtbox).struck.connect(_on_struck)


func _physics_process(delta: float) -> void:
	_frozen_left = maxf(_frozen_left - delta, 0.0)
	if _frozen_left == 0.0:
		_tilt_speed += (-tilt_stiffness * _tilt - tilt_damping * _tilt_speed) * delta
		_tilt = clampf(_tilt + _tilt_speed * delta, -max_tilt, max_tilt)
	_slide_speed += (-slide_stiffness * _slide - slide_damping * _slide_speed) * delta
	_slide += _slide_speed * delta
	_pivot.rotation = _tilt
	_pivot.position = Vector2(_slide, -_height)
	_move_pushed(delta)
	_air_speed -= fall_gravity * delta
	_height = maxf(_height + _air_speed * delta, 0.0)
	if _height == 0.0:
		_air_speed = 0.0
	if _total_left > 0.0:
		_total_left -= delta
		if _total_left <= 0.0:
			_hits = 0
			_total = 0
			_total_label.text = ""


func _move_pushed(delta: float) -> void:
	if absf(_push_speed) < 1.5:
		return
	var step := _push_speed * delta
	_push_speed *= exp(-push_fade * delta)
	var ahead := Vector2(signf(step) * edge_margin + step, 0.0)
	var from := global_position + Vector2(0.0, -32.0)
	if _world_hit(from, from + ahead) or not _world_hit(from + ahead, from + ahead + Vector2(0.0, 48.0)):
		_push_speed = 0.0
		return
	global_position.x += step


func _world_hit(from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _on_struck(hit: AttackHit, dir: int, point: Vector2) -> void:
	_tilt_speed += dir * hit.knockback * tilt_kick
	_slide_speed += dir * hit.knockback * slide_kick
	_push_speed = dir * hit.push * push_fade
	_air_speed = maxf(_air_speed, hit.launch)
	_hits += 1
	_total += hit.damage
	_total_left = total_reset_time
	_total_label.text = "%d hits   %d" % [_hits, _total]
	_frozen_left = hit.element.react_time * 0.8 if hit.element.kind == SlashElement.Kind.ICE else 0.0
	_reaction.react(hit.element, [_body])
	_reaction.scratch(hit, dir, point, [_body])
	if hit.element.kind in [SlashElement.Kind.WIND, SlashElement.Kind.GALE] and not hit.element.claw:
		_throw_straw(hit, dir, point)
	_show_damage(hit, dir, point)
	_squash(hit)


func _throw_straw(hit: AttackHit, dir: int, point: Vector2) -> void:
	_straw.global_position = point
	_straw.direction.x = absf(_straw.direction.x) * dir
	_straw.amount = int(14.0 * hit.knockback)
	_straw.restart()


func _squash(hit: AttackHit) -> void:
	if _squash_tween != null:
		_squash_tween.kill()
	var amount := 0.06 * hit.knockback
	_pivot.scale = Vector2(1.0 - amount, 1.0 + amount)
	_squash_tween = create_tween()
	_squash_tween.tween_property(_pivot, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_damage(hit: AttackHit, dir: int, point: Vector2) -> void:
	var label := Label.new()
	label.text = str(hit.damage)
	label.z_index = 70
	label.top_level = true
	label.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	label.add_theme_font_size_override(&"font_size", 16 + hit.damage / 4)
	label.add_theme_color_override(&"font_color", hit.element.core_color.lerp(hit.element.mid_color, 1.0 if hit.element.claw else 0.45))
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.add_theme_constant_override(&"outline_size", 4)
	add_child(label)
	label.position = (point + Vector2(19.0 * dir, -29.0) - label.get_minimum_size() * 0.5).round()
	var drift := Vector2(29.0 * dir + randf_range(-10.0, 10.0), -48.0)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position", label.position + drift, 0.65).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, 0.25).set_delay(0.4)
	tween.chain().tween_callback(label.queue_free)
