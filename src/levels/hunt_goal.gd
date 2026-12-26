class_name HuntGoal
extends Node

@export var player: Player
@export var count_label: Label
@export var result_label: Label
@export var enemy_parent: Node
@export var checkpoints: Node
@export var death_time := 1.8
@export var message_time := 1.4

var time := 0.0
var _total := 0
var _killed := 0
var _best := 0
var _in_state := 0
var _checkpoint := 0
var _deaths := 0
var _message_left := 0.0


func _ready() -> void:
	_total = enemy_parent.get_child_count()
	result_label.hide()
	player.enemy_killed.connect(_on_enemy_killed)
	player.ascension.started.connect(func() -> void: _in_state = 0)
	player.health.died.connect(_on_died)
	_show_count()


func _process(delta: float) -> void:
	if not is_done():
		time += delta
		_show_count()
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0 and not is_done():
			result_label.hide()
	_watch_checkpoints()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_R:
		get_tree().reload_current_scene()


func is_done() -> bool:
	return _killed >= _total


func _on_enemy_killed(_enemy: Hurtbox) -> void:
	_killed += 1
	if player.ascension.is_active():
		_in_state += 1
		_best = maxi(_best, _in_state)
	_show_count()
	if is_done():
		result_label.text = "ALL DEFEATED\n%s   -   deaths %d   -   best ascension %d kills\nR: play again" % [_clock(), _deaths, _best]
		result_label.show()


func _watch_checkpoints() -> void:
	if player.health.is_dead() or not player.is_on_floor() or _checkpoint + 1 >= checkpoints.get_child_count():
		return
	var next := checkpoints.get_child(_checkpoint + 1) as Node2D
	if player.global_position.x < next.global_position.x:
		return
	_checkpoint += 1
	player.health.fill()
	_say("Checkpoint - health restored", message_time)


func _on_died() -> void:
	_deaths += 1
	_say("YOU DIED", death_time)
	await get_tree().create_timer(death_time).timeout
	for enemy in enemy_parent.get_children():
		if enemy is Enemy:
			(enemy as Enemy).reset()
	player.revive((checkpoints.get_child(_checkpoint) as Node2D).global_position)


func _say(text: String, seconds: float) -> void:
	result_label.text = text
	result_label.show()
	_message_left = seconds


func _show_count() -> void:
	count_label.text = "%d / %d     %s" % [_killed, _total, _clock()]


func _clock() -> String:
	return "%d:%04.1f" % [int(time) / 60, fmod(time, 60.0)]
