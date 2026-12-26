class_name KillMeter
extends Control

@export var player: Player
@export var bar_size := Vector2(217.0, 6.0)
@export var empty_color := Color(0.02, 0.025, 0.05, 0.85)
@export var full_color := Color(0.86, 0.89, 1.0)
@export var active_color := Color(1.0, 0.2, 0.18)
@export var font_size := 11
@export var pop_time := 0.3
@export var pulse_speed := 6.0

var _pop := 0.0


func _ready() -> void:
	player.ascension.charge_changed.connect(func(_charge: int) -> void: _pop = 1.0)


func _process(delta: float) -> void:
	_pop = maxf(_pop - delta / pop_time, 0.0)
	queue_redraw()


func _draw() -> void:
	var ascension := player.ascension
	if ascension.is_active():
		_bar(ascension.time_left / ascension.duration, active_color)
		_write("ASCENSION  %.0f" % ceilf(ascension.time_left), active_color)
	elif ascension.is_ready():
		var glow := active_color.lerp(Color.WHITE, 0.35 + 0.35 * sin(Time.get_ticks_msec() * 0.001 * pulse_speed))
		_bar(1.0, glow)
		_write("PRESS X", glow)
	else:
		_bar(float(ascension.charge) / ascension.charge_needed, full_color.lerp(active_color, _pop))
		_write("%d / %d" % [ascension.charge, ascension.charge_needed], full_color)


func _bar(share: float, color: Color) -> void:
	var bar := Rect2(Vector2((size.x - bar_size.x) * 0.5, 0.0), bar_size)
	draw_rect(bar.grow(1.0), empty_color)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), color)


func _write(text: String, color: Color) -> void:
	var at := Vector2(0.0, bar_size.y + font_size + 3.0)
	var font := get_theme_default_font()
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 3, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, color)
