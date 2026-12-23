@tool
class_name LevelBlock
extends StaticBody2D

@export var size := Vector2(128.0, 32.0):
	set(value):
		size = value
		if is_node_ready():
			_apply()
@export var color := Color(0.33, 0.37, 0.46):
	set(value):
		color = value
		if is_node_ready():
			_apply()
@export var fill := Color(0.055, 0.06, 0.1)
@export var edge_height := 2.0

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	_apply()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), fill)
	draw_rect(Rect2(0.0, 0.0, size.x, minf(edge_height, size.y)), color)


func _apply() -> void:
	var box := RectangleShape2D.new()
	box.size = size
	_shape.shape = box
	_shape.position = size * 0.5
	queue_redraw()
