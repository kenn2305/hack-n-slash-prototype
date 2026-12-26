class_name PlayerHealth
extends Node

signal changed
signal hurt(damage: int, dir: int, heavy: bool)
signal died

@export var max_health := 100
@export var grace_time := 0.6
@export_range(0.0, 1.0) var rally_share := 0.35
@export var rally_wait := 1.2
@export var rally_fade := 18.0

const _SAFE_STATES: Array[StringName] = [&"Dodge", &"LedgeHang"]

var health := 0.0
var rally := 0.0

var _grace := 0.0
var _wait := 0.0

@onready var _player: Player = owner


func _ready() -> void:
	health = max_health
	rally = health
	_player.attack_landed.connect(_on_attack_landed)


func _physics_process(delta: float) -> void:
	_grace = maxf(_grace - delta, 0.0)
	_wait = maxf(_wait - delta, 0.0)
	if _wait == 0.0 and rally > health:
		rally = maxf(rally - rally_fade * delta, health)
		changed.emit()


func is_dead() -> bool:
	return health <= 0.0


func can_be_hurt() -> bool:
	return not is_dead() and _grace == 0.0 and not _player.machine.current.name in _SAFE_STATES


func take(damage: int, dir: int, heavy: bool) -> bool:
	if not can_be_hurt():
		return false
	rally = health
	health = maxf(health - damage, 0.0)
	_grace = grace_time
	_wait = rally_wait
	changed.emit()
	if is_dead():
		rally = 0.0
		died.emit()
	else:
		hurt.emit(damage, dir, heavy)
	return true


func fill() -> void:
	health = max_health
	rally = health
	changed.emit()


func _on_attack_landed(_weapon: Weapon, hit: AttackHit, _point: Vector2) -> void:
	if is_dead() or rally <= health:
		return
	health = minf(health + _player.damage_of(hit) * rally_share, rally)
	changed.emit()
