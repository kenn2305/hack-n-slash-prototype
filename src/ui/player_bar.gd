class_name PlayerBar
extends Control

@export var player: Player
@export var back_color := Color(0.02, 0.025, 0.05, 0.85)
@export var fill_color := Color(0.3, 0.82, 0.42)
@export var low_color := Color(0.88, 0.24, 0.24)
@export var rally_color := Color(1.0, 0.62, 0.2)
@export_range(0.0, 1.0) var low_below := 0.3


func _ready() -> void:
	player.health.changed.connect(queue_redraw)


func _draw() -> void:
	var life := player.health
	var part := life.health / life.max_health
	draw_rect(Rect2(-Vector2.ONE * 2.0, size + Vector2.ONE * 4.0), back_color)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * life.rally / life.max_health, size.y)), rally_color)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * part, size.y)), low_color if part < low_below else fill_color)
	draw_string_outline(get_theme_default_font(), Vector2(0.0, size.y - 1.5), "%d / %d" % [ceili(life.health), life.max_health], HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, 3, Color.BLACK)
	draw_string(get_theme_default_font(), Vector2(0.0, size.y - 1.5), "%d / %d" % [ceili(life.health), life.max_health], HORIZONTAL_ALIGNMENT_CENTER, size.x, 9)
