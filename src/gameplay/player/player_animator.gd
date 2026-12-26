class_name PlayerAnimator
extends Node

@export var sprite: AnimatedSprite2D

@export_group("Run")
@export var run_min_speed_scale := 0.6
@export var run_max_speed_scale := 1.4

@export_group("Landing")
@export var hard_landing_height := 288.0

@export_group("Look")
@export var look_time := 0.9
@export var black_edge := Color(1.0, 0.06, 0.05)
@export var white_edge := Color(0.4, 0.8, 1.0)
@export var flash_time := 0.25

@export_group("Ledge")
@export var slip_time := 0.05

const _LOOK := preload("res://assets/characters/heroine/heroine_look.tres")
const RUNS: Array[StringName] = [&"run", &"run_up"]
const _BLEND_FPS := 60.0
const _OLD_CLIP_FRAMES := 9
const _FALL_OF := {
	&"jump": &"fall",
	&"jump_1": &"fall_1",
	&"jump_2": &"fall",
	&"jump_3": &"fall_2",
	&"jump_4": &"fall_1",
	&"jump_5": &"fall_2",
}


class Blend:
	var animation: StringName
	var source_frame := 0
	var next_frame := 0
	var length := 0


var landing_drop := 0.0
var clip := &"idle"

var _blends := {}
var _blend: Blend
var _from_clip := &""
var _from_frame := 0
var _next := &""
var _facing := 1
var _jump := &""
var _air_peak_y := INF
var _slip := Vector2.ZERO
var _body_before := Vector2.ZERO
var _look_tween: Tween
var _flash_tween: Tween
var _attack: Weapon

@onready var _player: Player = owner
@onready var _machine: StateMachine = $"../StateMachine"
@onready var _ascension: Ascension = $"../Ascension"
@onready var _health: PlayerHealth = $"../Health"


func _ready() -> void:
	_read_blends()
	sprite.material = _LOOK.duplicate()
	sprite.material.set_shader_parameter(&"look", float(_player.weapon().look))
	_player.weapon_swapped.connect(_on_weapon_swapped)
	_machine.state_changed.connect(_on_state_changed)
	_player.slammed.connect(func(_hit: AttackHit) -> void: play(&"slam_land"))
	_player.landed.connect(_on_landed)
	_ascension.started.connect(_on_ascension)
	_ascension.ended.connect(_on_ascension)
	_health.hurt.connect(func(_damage: int, _dir: int, _heavy: bool) -> void: _flash())
	_health.died.connect(_flash)
	sprite.animation_finished.connect(_on_animation_finished)


func _process(delta: float) -> void:
	if _player.facing != _facing:
		_facing = _player.facing
		if clip in RUNS or _FALL_OF.has(clip) or clip in _FALL_OF.values():
			play(clip, frame(), _next)
	if sprite.animation in RUNS:
		sprite.speed_scale = clampf(absf(_player.velocity.x) / _player.run_speed(), run_min_speed_scale, run_max_speed_scale)
	elif clip == &"wall_run" and _blend == null:
		sprite.speed_scale = clampf(-_player.velocity.y / _player.stats.run_speed, run_min_speed_scale, run_max_speed_scale)
	_slip *= exp(-delta / slip_time)
	var shift := _slip
	if _machine.current.name == &"LedgeHang":
		shift += _player.ledge_corner - _player.global_position
	sprite.offset = (shift * Vector2(_player.facing, 1.0)).round()


func _physics_process(_delta: float) -> void:
	if not _player.is_on_floor():
		_air_peak_y = _player.global_position.y if clip == &"wall_slide" else minf(_air_peak_y, _player.global_position.y)


func play(to: StringName, start := 0, next := &"") -> void:
	var from := clip
	var from_frame := frame()
	if _blend != null and sprite.frame < mini(_blend.length / 2, _OLD_CLIP_FRAMES):
		from = _from_clip
		from_frame = _from_frame
	if from == to and clip != to and sprite.sprite_frames.get_animation_loop(to):
		_blend = null
		start = from_frame
	else:
		_blend = null if to in [&"claw_pounce", &"kick_heavy"] and start > 0 else _find_blend(from, from_frame, to, start)
	_from_clip = from
	_from_frame = from_frame
	_next = next
	clip = to
	sprite.stop()
	sprite.speed_scale = _attack_pace(to)
	if _blend != null:
		sprite.play(_blend.animation)
	else:
		sprite.play(to)
		sprite.frame = start


func frame() -> int:
	if _blend == null:
		return sprite.frame
	return maxi(_blend.next_frame - ceili((_blend.length - sprite.frame) * _pace(clip)), 0)


func skip_to(to_frame: int) -> void:
	_blend = null
	sprite.speed_scale = _attack_pace(clip)
	sprite.play(clip)
	sprite.frame = to_frame


func _attack_pace(of_clip: StringName) -> float:
	var weapon := _player.weapon()
	if of_clip == weapon.clip:
		_attack = weapon
	return _player.attack_pace(_attack) if _attack != null and of_clip == _attack.clip else 1.0


func is_done() -> bool:
	return _blend == null and not sprite.is_playing()


func _read_blends() -> void:
	for animation in sprite.sprite_frames.get_animation_names():
		var parts := animation.split(">")
		if parts.size() != 4:
			continue
		var blend := Blend.new()
		blend.animation = animation
		blend.source_frame = parts[2].to_int()
		blend.next_frame = parts[3].to_int()
		blend.length = sprite.sprite_frames.get_frame_count(animation)
		_blends.get_or_add("%s>%s" % [parts[0], parts[1]], []).append(blend)


func _find_blend(from: StringName, from_frame: int, to: StringName, start: int) -> Blend:
	var best: Blend = null
	var best_gap := INF
	var frames := sprite.sprite_frames
	for blend: Blend in _blends.get("%s>%s" % [from, to], []):
		var gap := float(absi(blend.source_frame - from_frame))
		if frames.get_animation_loop(from):
			gap = minf(gap, frames.get_frame_count(from) - gap)
		if to == &"ledge_climb" or from == &"blink" or (from in [&"run", &"claw_pounce"] and start > 0):
			gap += 100.0 * absf(blend.next_frame - blend.length * _pace(to) - start)
		if gap < best_gap:
			best = blend
			best_gap = gap
	return best


func _pace(of_clip: StringName) -> float:
	return sprite.sprite_frames.get_animation_speed(of_clip) / _BLEND_FPS


func _on_weapon_swapped() -> void:
	if _look_tween != null:
		_look_tween.kill()
	sprite.material.set_shader_parameter(&"turn_color", black_edge if _player.weapon().look > 0 else white_edge)
	sprite.material.set_shader_parameter(&"turning_back", _player.weapon().look == 0)
	_look_tween = create_tween()
	_look_tween.tween_property(sprite.material, "shader_parameter/look", float(_player.weapon().look), look_time)


func _flash() -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	sprite.material.set_shader_parameter(&"flash", 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite.material, "shader_parameter/flash", 0.0, flash_time)


func _on_animation_finished() -> void:
	if _blend != null:
		var entry := _blend.next_frame
		_blend = null
		sprite.play(clip)
		sprite.frame = entry
	elif _next != &"":
		play(_next)


func _on_ascension() -> void:
	_on_weapon_swapped()
	if clip in RUNS:
		play(_run())
	elif _attack != null and sprite.animation == _attack.clip:
		sprite.speed_scale = _attack_pace(clip)


func _run() -> StringName:
	return &"run_up" if _ascension.is_active() else &"run"


func _on_landed() -> void:
	landing_drop = _player.global_position.y - _air_peak_y
	_air_peak_y = INF


func _on_state_changed(from_state: StringName, to_state: StringName) -> void:
	if from_state == &"LedgeHang":
		_slip = Vector2.ZERO
		_air_peak_y = INF
	match to_state:
		&"Idle":
			if from_state != &"Fall":
				play(&"idle")
			elif landing_drop >= hard_landing_height:
				play(&"land_hard", 0, &"idle")
			else:
				play(&"land", 0, &"idle")
		&"Fall":
			play(_FALL_OF.get(clip, &"fall"))
		&"Jump":
			_jump = _other_jump()
			play(_jump)
		&"Run":
			play(_run())
		&"Dodge":
			play(&"dodge" if _player.is_on_floor() else &"dodge_air")
		&"Attack":
			play(_player.weapon().clip)
		&"Hurt":
			play(&"hurt")
		&"Dead":
			play(&"death")
		&"WallRun":
			play(&"wall_run")
		&"WallSlide":
			play(&"wall_slide")
		&"Slam":
			play(&"slam_start", 0, &"slam_fall")
		&"LedgeHang":
			_body_before = _player.global_position - Vector2(0.0, _player.stats.wall_check_height)
			_catch.call_deferred()


func _other_jump() -> StringName:
	var jumps := _FALL_OF.keys()
	jumps.erase(_jump)
	return jumps.pick_random()


func _catch() -> void:
	_slip = _body_before - _hips()


func _hips() -> Vector2:
	return _player.ledge_corner + _player.stats.ledge_climb_path[frame()] * Vector2(_player.facing, 1.0)
