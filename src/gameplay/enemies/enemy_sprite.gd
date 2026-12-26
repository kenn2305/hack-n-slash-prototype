@tool
class_name EnemySprite
extends Sprite2D

var sheet: EnemySheet
var clip := &""
var time := 0.0

var _shown := -1


func play(to: StringName, from := 0.0) -> void:
	clip = to
	show_at(from)


func advance(seconds: float) -> void:
	show_at(time + seconds)


func show_at(to: float) -> void:
	time = to
	var index := sheet.picture_at(clip, time)
	if index == _shown:
		return
	_shown = index
	texture = sheet.picture(index)
	position = sheet.middle(index)
	for child in get_children():
		if child is Sprite2D:
			(child as Sprite2D).texture = texture


func is_done() -> bool:
	return time >= sheet.length(clip)
