class_name HealthBar
extends Node2D

@export var size := Vector2(44.0, 5.0)
@export var back_color := Color(0.03, 0.03, 0.05, 0.85)
@export var fill_color := Color(0.86, 0.2, 0.22)
@export var lost_color := Color(1.0, 0.86, 0.6)
@export var lost_wait := 0.25
@export var lost_speed := 1.6

var _left := 1.0
var _lost := 1.0
var _wait := 0.0


func _process(delta: float) -> void:
	if _lost <= _left:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_lost = maxf(_lost - lost_speed * delta, _left)
	queue_redraw()


func show_part(part: float) -> void:
	_left = clampf(part, 0.0, 1.0)
	_wait = lost_wait
	queue_redraw()


func _draw() -> void:
	var corner := Vector2(-size.x * 0.5, 0.0)
	draw_rect(Rect2(corner - Vector2.ONE, size + Vector2.ONE * 2.0), back_color)
	draw_rect(Rect2(corner, Vector2(size.x * _lost, size.y)), lost_color)
	draw_rect(Rect2(corner, Vector2(size.x * _left, size.y)), fill_color)
