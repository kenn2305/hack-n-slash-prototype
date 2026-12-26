@tool
class_name RuinBackdrop
extends Node2D

enum Kind { SPIRES, ARCHES, TREES }

@export var kind := Kind.SPIRES: set = _set_kind
@export var color := Color(0.2, 0.24, 0.34): set = _set_color
@export var width := 1536.0
@export var pieces := 7
@export var low := 140.0
@export var high := 320.0
@export var depth := 900.0
@export var pattern_seed := 1: set = _set_seed


func _draw() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = pattern_seed
	draw_rect(Rect2(0.0, 0.0, width, depth), color)
	var step := width / pieces
	for index in pieces:
		var x := step * (index + 0.5) + random.randf_range(-0.12, 0.12) * step
		var tall := random.randf_range(low, high)
		match kind:
			Kind.SPIRES:
				_spire(x, tall, step * random.randf_range(0.28, 0.42))
			Kind.ARCHES:
				_arch(x, tall, step * 0.82, random.randf() < 0.35)
			Kind.TREES:
				_tree(Vector2(x, 0.0), -PI * 0.5 + random.randf_range(-0.12, 0.12), tall * 0.36, tall * 0.05, 5, random)


func _spire(x: float, tall: float, wide: float) -> void:
	var half := wide * 0.5
	draw_rect(Rect2(x - half, -tall, wide, tall), color)
	draw_rect(Rect2(x - half - 5.0, -tall - 6.0, wide + 10.0, 9.0), color)
	draw_colored_polygon(PackedVector2Array([Vector2(x - half, -tall), Vector2(x, -tall - wide * 1.7), Vector2(x + half, -tall)]), color)
	draw_rect(Rect2(x + half, -tall * 0.55, half * 1.2, tall * 0.55), color)
	draw_colored_polygon(PackedVector2Array([Vector2(x + half, -tall * 0.55), Vector2(x + half * 1.6, -tall * 0.55 - half * 1.8), Vector2(x + half * 2.2, -tall * 0.55)]), color)


func _arch(x: float, tall: float, wide: float, broken: bool) -> void:
	var pillar := wide * 0.16
	var left := x - wide * 0.5
	draw_rect(Rect2(left, -tall, pillar, tall), color)
	draw_rect(Rect2(left + wide - pillar, -tall * (0.6 if broken else 1.0), pillar, tall), color)
	draw_rect(Rect2(left - 4.0, -tall - 4.0, pillar + 8.0, 8.0), color)
	var reach := 0.55 if broken else 1.0
	var span := wide * 0.5 - pillar
	var ring := PackedVector2Array()
	for step in 13:
		var angle := PI + PI * reach * step / 12.0
		ring.append(Vector2(x, -tall) + Vector2(cos(angle), sin(angle)) * wide * 0.5)
	for step in 13:
		var angle := PI + PI * reach * (12 - step) / 12.0
		ring.append(Vector2(x, -tall) + Vector2(cos(angle), sin(angle)) * span)
	draw_colored_polygon(ring, color)


func _tree(from: Vector2, angle: float, length: float, thick: float, left: int, random: RandomNumberGenerator) -> void:
	var to := from + Vector2.from_angle(angle) * length
	draw_line(from, to, color, maxf(thick, 1.0))
	if left == 0:
		return
	for side: float in [-1.0, 1.0]:
		_tree(to, angle + side * random.randf_range(0.25, 0.6), length * random.randf_range(0.62, 0.82), thick * 0.62, left - 1, random)


func _set_kind(value: Kind) -> void:
	kind = value
	queue_redraw()


func _set_color(value: Color) -> void:
	color = value
	queue_redraw()


func _set_seed(value: int) -> void:
	pattern_seed = value
	queue_redraw()
