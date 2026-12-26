class_name Ascension
extends Node

signal charge_changed(charge: int)
signal started
signal ended

@export var charge_needed := 200
@export var duration := 30.0
@export var speed_boost := 1.4
@export var attack_boost := 1.3
@export var damage_boost := 1.5

var charge := 0
var time_left := 0.0


func _physics_process(delta: float) -> void:
	if not is_active():
		return
	time_left -= delta
	if time_left <= 0.0:
		stop()


func is_active() -> bool:
	return time_left > 0.0


func is_ready() -> bool:
	return charge >= charge_needed and not is_active()


func absorb(damage: int) -> void:
	if is_active() or is_ready():
		return
	charge = mini(charge + damage, charge_needed)
	charge_changed.emit(charge)


func start() -> void:
	if not is_ready():
		return
	charge = 0
	time_left = duration
	started.emit()


func stop() -> void:
	time_left = 0.0
	ended.emit()


func speed() -> float:
	return speed_boost if is_active() else 1.0


func attack_pace() -> float:
	return attack_boost if is_active() else 1.0


func damage() -> float:
	return damage_boost if is_active() else 1.0
