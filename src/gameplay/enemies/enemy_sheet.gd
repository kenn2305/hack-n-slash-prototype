@tool
class_name EnemySheet
extends Resource

@export var texture: Texture2D
@export var pictures := PackedInt32Array()
@export var clips: Dictionary[StringName, PackedInt32Array] = {}
@export var speeds: Dictionary[StringName, int] = {}
@export var loops: Array[StringName] = []

const _FIELDS := 6

var _image: Image
var _cut := {}


func length(clip: StringName) -> float:
	return float(clips[clip].size()) / speeds[clip]


func picture_at(clip: StringName, time: float) -> int:
	var row := clips[clip]
	var index := int(time * speeds[clip])
	return row[index % row.size() if clip in loops else clampi(index, 0, row.size() - 1)]


func picture(index: int) -> Texture2D:
	if not _cut.has(index):
		if _image == null:
			_image = texture.get_image()
			_image.decompress()
		_cut[index] = ImageTexture.create_from_image(_image.get_region(_area(index)))
	return _cut[index]


func middle(index: int) -> Vector2:
	var at := index * _FIELDS
	return Vector2(pictures[at + 4], pictures[at + 5]) + Vector2(_area(index).size) * 0.5


func _area(index: int) -> Rect2i:
	var at := index * _FIELDS
	return Rect2i(pictures[at], pictures[at + 1], pictures[at + 2], pictures[at + 3])
