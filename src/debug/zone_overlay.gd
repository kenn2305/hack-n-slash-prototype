class_name ZoneOverlay
extends Node2D

const HIT := &"hit"
const BLINK := &"blink"
const SLAM := &"slam"
const LEDGE := &"ledge"
const MAGNET := &"magnet"
const TARGET := &"target"
const COLORS := {
	HIT: Color(1.0, 0.3, 0.25),
	BLINK: Color(0.3, 0.65, 1.0),
	SLAM: Color(1.0, 0.8, 0.2),
	LEDGE: Color(0.35, 1.0, 0.45),
	MAGNET: Color(0.85, 0.45, 1.0),
	TARGET: Color(0.9, 0.9, 0.9),
}
const _FLASH_TIME := 0.2

var player: Player
var hitter: AttackHitter
var hit_index := 0
var shown := {HIT: true, BLINK: true, SLAM: false, LEDGE: true, MAGNET: true, TARGET: true}

var _flash := Rect2()
var _flash_left := 0.0


func _ready() -> void:
	z_index = 100
	var unlit := CanvasItemMaterial.new()
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unlit
	player.attack_struck.connect(func(_weapon: Weapon, hit: AttackHit) -> void: _strike(hit, false))
	player.slammed.connect(_strike.bind(true))


func _process(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	queue_redraw()


func ledge_zone() -> Rect2:
	var stats := player.stats
	return _ahead(stats.ledge_check_low, stats.ledge_check_high)


func magnet_zone() -> Rect2:
	var stats := player.stats
	return _ahead(stats.ledge_check_high, stats.ledge_check_high + stats.ledge_magnet_height)


func _draw() -> void:
	var weapon := player.weapon()
	var stats := player.stats
	if shown[TARGET]:
		_draw_hurtboxes()
	if shown[BLINK] and weapon.blink_range > 0.0:
		var chest := Vector2(0.0, -stats.wall_check_height)
		draw_circle(chest, weapon.blink_range, Color(COLORS[BLINK], 0.05))
		draw_arc(chest, weapon.blink_range, 0.0, TAU, 96, COLORS[BLINK], 1.0)
	if shown[LEDGE]:
		_zone(LEDGE, ledge_zone())
	if shown[MAGNET]:
		_zone(MAGNET, magnet_zone())
	if shown[SLAM]:
		_zone(SLAM, hitter.hit_box(stats.slam_hit, player.facing, true))
	if shown[HIT]:
		var hit := weapon.hits[mini(hit_index, weapon.hits.size() - 1)]
		_zone(HIT, hitter.hit_box(hit, player.facing, false))
		if hit.ground_hit != null:
			_zone(HIT, hitter.ground_box(hit, player.facing, hit.ground_reach))
		if hit.wave_hit != null:
			_zone(HIT, hitter.wave_box(hit, player.facing, hit.wave_reach), 0.04)
	if _flash_left > 0.0 and (shown[HIT] or shown[SLAM]):
		draw_rect(_flash, Color(Color.WHITE, 0.35 * _flash_left / _FLASH_TIME))
	if shown[LEDGE] or shown[MAGNET]:
		_draw_found_ledge()


func _draw_hurtboxes() -> void:
	for hurtbox: Node2D in get_tree().get_nodes_in_group(Hurtbox.GROUP):
		for child in hurtbox.get_children():
			if child is CollisionShape2D:
				var area: Rect2 = child.shape.get_rect()
				area.position += to_local(child.global_position)
				_zone(TARGET, area)


func _draw_found_ledge() -> void:
	var ledge := player.find_ledge(player.facing)
	if ledge.is_empty():
		return
	var corner := to_local(ledge.corner)
	draw_circle(corner, 3.0, Color.WHITE)
	draw_arc(corner, 7.0, 0.0, TAU, 20, Color.WHITE, 1.0)


func _strike(hit: AttackHit, both_sides: bool) -> void:
	_flash = hitter.hit_box(hit, player.facing, both_sides)
	_flash_left = _FLASH_TIME


func _ahead(low: float, high: float) -> Rect2:
	var reach := (player.radius + player.stats.ledge_reach) * player.facing
	return Rect2(0.0, -high, reach, high - low).abs()


func _zone(kind: StringName, area: Rect2, fill := 0.1) -> void:
	draw_rect(area, Color(COLORS[kind], fill))
	draw_rect(area, COLORS[kind], false, 1.0)
