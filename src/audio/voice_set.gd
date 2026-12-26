class_name VoiceSet
extends Resource

@export_file("*.wav") var attack_files: Array[String]
@export_file("*.wav") var finisher_files: Array[String]
@export_file("*.wav") var jump_files: Array[String]

var attacks: Array[AudioStream]:
	get:
		return _streams(attack_files)
var finishers: Array[AudioStream]:
	get:
		return _streams(finisher_files)
var jumps: Array[AudioStream]:
	get:
		return _streams(jump_files)

var _loaded := {}


func _streams(files: Array[String]) -> Array[AudioStream]:
	if not _loaded.has(files):
		var streams: Array[AudioStream] = []
		for file in files:
			if ResourceLoader.exists(file):
				streams.append(load(file))
		_loaded[files] = streams
	return _loaded[files]
