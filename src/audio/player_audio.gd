class_name PlayerAudio
extends Node

@export var sprite: AnimatedSprite2D
@export var animator: PlayerAnimator

@export_group("Movement")
@export var steps: Array[AudioStream]
@export var step_phases: Array[float] = [0.056, 0.6]
@export var jump: AudioStream
@export var double_jump: AudioStream
@export var dash: AudioStream
@export var land: AudioStream
@export var land_hard: AudioStream
@export var climb: AudioStream
@export var swap_weapon: AudioStream
@export var quiet_landing_height := 16.0

@export_group("Voice")
@export_range(0.0, 1.0) var light_shout_chance := 0.65
@export_range(0.0, 1.0) var jump_shout_chance := 0.5
@export var heavy_knockback := 2.0

@export_group("Cut")
@export var cut_time := 0.08
@export var release_time := 0.25

@export_group("Volume")
@export var step_db := -10.0
@export var move_db := -7.0
@export var swing_db := -5.0
@export var hit_db := -1.0

const _INTERRUPTS: Array[StringName] = [&"Jump", &"Dash", &"Slam", &"LedgeHang", &"Attack"]

var _step_phase := -1.0
var _last := {}
var _in_barrage := false
var _action := SoundPool.new()

@onready var _player: Player = owner
@onready var _machine: StateMachine = $"../StateMachine"
@onready var _effects: SoundPool = $Effects
@onready var _voice: SoundPool = $Voice


func _ready() -> void:
	_action.voices = 4
	add_child(_action)
	_machine.state_changed.connect(_on_state_changed)
	_player.air_jumped.connect(_on_air_jumped)
	_player.landed.connect(_on_landed)
	_player.attack_swung.connect(_on_attack_swung)
	_player.slammed.connect(_on_slammed)
	_player.blinked.connect(func(_weapon: Weapon, _hit: AttackHit, _from: Vector2, _to: Vector2) -> void: _action.play(dash, move_db))
	_player.leapt.connect(func(_weapon: Weapon, _hit: AttackHit) -> void: _action.play(dash, move_db))
	_player.path_cut.connect(func(weapon: Weapon, _from: Vector2, _to: Vector2) -> void: _effects.play(weapon.path_hit.element.swing_sound, swing_db))
	_player.attack_landed.connect(_on_attack_landed)
	_player.weapon_swapped.connect(func() -> void: _effects.play(swap_weapon, move_db))


func _process(_delta: float) -> void:
	if animator.clip != &"run":
		_step_phase = -1.0
		return
	var phase := float(animator.frame()) / sprite.sprite_frames.get_frame_count(&"run")
	if _step_phase < 0.0:
		_step_phase = phase
	for contact in step_phases:
		var crossed := _step_phase < contact and phase >= contact
		var wrapped := phase < _step_phase and (_step_phase < contact or phase >= contact)
		if crossed or wrapped:
			_effects.play(_pick(steps), step_db)
	_step_phase = phase


func _on_state_changed(from_state: StringName, to_state: StringName) -> void:
	if to_state in _INTERRUPTS:
		_action.fade_out(cut_time)
		_voice.fade_out(cut_time)
	elif from_state in [&"Attack", &"Dash", &"LedgeHang"]:
		_action.fade_out(release_time)
		if _in_barrage:
			_shout(_player.weapon().voice.barrage_ends, 1.0)
	_in_barrage = false
	match to_state:
		&"Jump":
			_action.play(jump, move_db)
			_shout(_player.weapon().voice.jumps, jump_shout_chance)
		&"Dash":
			_action.play(dash, move_db)
		&"Slam":
			_action.play(_player.weapon().hits[0].element.swing_sound, swing_db)
			_shout(_player.weapon().voice.attacks, 1.0)
		&"LedgeHang":
			_action.play(climb, move_db)


func _on_air_jumped() -> void:
	_action.stop()
	_action.play(double_jump, move_db)


func _on_landed() -> void:
	if _machine.current.name == &"Slam":
		return
	if animator.landing_drop >= animator.hard_landing_height:
		_effects.play(land_hard, move_db + 4.0)
	elif animator.landing_drop > quiet_landing_height:
		_effects.play(land, move_db)


func _on_slammed(hit: AttackHit) -> void:
	_effects.play(land_hard, move_db + 4.0)
	_effects.play(hit.element.hit_sound, hit_db)


func _on_attack_swung(weapon: Weapon, hit: AttackHit) -> void:
	_action.fade_out(cut_time)
	_action.play(hit.element.swing_sound, swing_db)
	if weapon.barrage_from >= 0:
		_shout_barrage(weapon, hit)
	elif hit == weapon.hits.back():
		_shout(weapon.voice.finishers, 1.0)
	elif not _voice.is_playing():
		_shout(weapon.voice.attacks, 1.0 if hit.knockback >= heavy_knockback else light_shout_chance)


func _shout_barrage(weapon: Weapon, hit: AttackHit) -> void:
	if weapon.hits.find(hit) < weapon.barrage_from:
		_in_barrage = false
		_shout(weapon.voice.finishers if hit.knockback >= heavy_knockback else weapon.voice.attacks, 1.0)
	elif not _in_barrage:
		_in_barrage = true
		_shout(weapon.voice.barrages, 1.0)


func _on_attack_landed(_weapon: Weapon, hit: AttackHit, _point: Vector2) -> void:
	if _machine.current.name == &"Slam":
		return
	_effects.play(hit.element.hit_sound, hit_db)


func _shout(options: Array[AudioStream], chance: float) -> void:
	if randf() < chance:
		_voice.fade_out(cut_time)
		_voice.play(_pick(options))


func _pick(options: Array[AudioStream]) -> AudioStream:
	if options.size() < 2:
		return null if options.is_empty() else options[0]
	var index := randi() % options.size()
	if index == _last.get(options, -1):
		index = (index + 1) % options.size()
	_last[options] = index
	return options[index]
