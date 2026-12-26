class_name TrainingDummy
extends Node2D

@export var max_health := 0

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
@export var fall_time := 0.45
@export var fade_time := 0.4

var health := 0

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
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _health_bar: HealthBar = $HealthBar


func _ready() -> void:
	_total_label.text = ""
	health = max_health
	_health_bar.visible = max_health > 0
	_hurtbox.struck.connect(_on_struck)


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


func _on_struck(hit: AttackHit, damage: int, dir: int, point: Vector2) -> void:
	_tilt_speed += dir * hit.knockback * tilt_kick
	_slide_speed += dir * hit.knockback * slide_kick
	_push_speed = dir * hit.push * push_fade
	_air_speed = maxf(_air_speed, hit.launch)
	_hits += 1
	_total += damage
	_total_left = total_reset_time
	_total_label.text = "%d hits   %d" % [_hits, _total]
	_frozen_left = hit.element.react_time * 0.8 if hit.element.kind == SlashElement.Kind.ICE else 0.0
	_reaction.react(hit.element, [_body])
	_reaction.scratch(hit, dir, point, [_body])
	if hit.element.kind in [SlashElement.Kind.WIND, SlashElement.Kind.GALE] and not hit.element.claw:
		_throw_straw(hit, dir, point)
	DamageLabel.pop(self, hit, damage, dir, point)
	_squash(hit)
	if max_health > 0:
		_lose_health(damage, dir)


func _lose_health(damage: int, dir: int) -> void:
	health = maxi(health - damage, 0)
	_health_bar.show_part(float(health) / max_health)
	if health == 0 and not _hurtbox.defeated:
		_fall_apart(dir)


func _fall_apart(dir: int) -> void:
	_hurtbox.defeated = true
	_hurtbox.collision_layer = 0
	_health_bar.hide()
	_total_label.hide()
	set_physics_process(false)
	_straw.global_position = _hurtbox.global_position
	_straw.direction.x = absf(_straw.direction.x) * dir
	_straw.amount = 40
	_straw.restart()
	var tween := create_tween()
	tween.tween_property(_pivot, "rotation", dir * PI * 0.5, fall_time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_pivot, "position", Vector2(_slide + dir * 14.0, -8.0), fall_time)
	tween.tween_property(self, "modulate:a", 0.0, fade_time)
	tween.tween_callback(queue_free)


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
