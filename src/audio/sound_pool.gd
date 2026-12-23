class_name SoundPool
extends Node

@export var voices := 8
@export var bus: StringName = &"SFX"
@export var pitch_spread := 0.06

const _SILENT_DB := -60.0

var _players: Array[AudioStreamPlayer] = []
var _fades := {}


func _ready() -> void:
	for i in voices:
		_add_player()


func play(stream: AudioStream, volume_db := 0.0, fade_after := 0.0) -> void:
	if stream == null:
		return
	var item := _free_player()
	_stop_fade(item)
	item.stream = stream
	item.volume_db = volume_db
	item.pitch_scale = randf_range(1.0 - pitch_spread, 1.0 + pitch_spread)
	item.play()
	if fade_after > 0.0:
		_fade(item, 0.25, fade_after)


func fade_out(seconds: float) -> void:
	for item in _players:
		if item.playing:
			_fade(item, seconds)


func is_playing() -> bool:
	return _players.any(func(item: AudioStreamPlayer) -> bool: return item.playing and not _fades.has(item))


func stop() -> void:
	for item in _players:
		_stop_fade(item)
		item.stop()


func _fade(item: AudioStreamPlayer, seconds: float, delay := 0.0) -> void:
	_stop_fade(item)
	var tween := item.create_tween().set_ignore_time_scale()
	tween.tween_interval(delay)
	tween.tween_property(item, "volume_db", _SILENT_DB, seconds)
	tween.tween_callback(item.stop)
	_fades[item] = tween


func _stop_fade(item: AudioStreamPlayer) -> void:
	if _fades.has(item):
		_fades[item].kill()
		_fades.erase(item)


func _add_player() -> AudioStreamPlayer:
	var item := AudioStreamPlayer.new()
	item.bus = bus
	add_child(item)
	_players.append(item)
	return item


func _free_player() -> AudioStreamPlayer:
	var oldest := _players[0]
	for item in _players:
		if not item.playing:
			return item
		if item.get_playback_position() > oldest.get_playback_position():
			oldest = item
	return _add_player() if _fades.has(oldest) else oldest
