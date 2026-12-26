class_name BossBar
extends Control

@export var enemy_parent: Node
@export var back_color := Color(0.02, 0.025, 0.05, 0.85)
@export var fill_color := Color(0.8, 0.2, 0.55)
@export var lost_color := Color(1.0, 0.86, 0.6)
@export var lost_speed := 0.35

var _boss: Enemy
var _lost := 1.0


func _ready() -> void:
	for child in enemy_parent.get_children():
		var enemy := child as Enemy
		if enemy != null and enemy.stats.rank == EnemyStats.Rank.BOSS:
			_boss = enemy


func _process(delta: float) -> void:
	visible = is_instance_valid(_boss) and _boss.is_awake and not _boss.is_dead()
	if visible:
		_lost = maxf(_lost - lost_speed * delta, _part())
		queue_redraw()


func _part() -> float:
	return float(_boss.health) / _boss.stats.health


func _draw() -> void:
	if not is_instance_valid(_boss):
		return
	draw_rect(Rect2(-Vector2.ONE * 2.0, size + Vector2.ONE * 4.0), back_color)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * _lost, size.y)), lost_color)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * _part(), size.y)), fill_color)
	draw_string_outline(get_theme_default_font(), Vector2(0.0, -5.0), _boss.stats.display_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, 4, Color.BLACK)
	draw_string(get_theme_default_font(), Vector2(0.0, -5.0), _boss.stats.display_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11)
