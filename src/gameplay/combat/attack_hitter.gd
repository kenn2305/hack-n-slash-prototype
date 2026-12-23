class_name AttackHitter
extends Node2D

const HURTBOX_MASK := 1 << 4

@export var reach_behind := 13.0
@export var freeze_scale := 0.03

var _freeze_id := 0

@onready var _player: Player = owner


func _ready() -> void:
	_player.attack_struck.connect(_strike.bind(false))
	_player.slammed.connect(func(hit: AttackHit) -> void: _strike(_player.weapon(), hit, true))


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func hit_box(hit: AttackHit, dir: int, both_sides: bool) -> Rect2:
	var front := hit.center.x + hit.radius * 0.85
	var behind := front if both_sides else reach_behind
	var size := Vector2(front + behind, hit.radius * 2.0 * hit.squash)
	return Rect2(Vector2((front - behind) * 0.5 * dir, hit.center.y) - size * 0.5, size)


func _strike(weapon: Weapon, hit: AttackHit, both_sides: bool) -> void:
	var dir := _player.facing
	var area := hit_box(hit, dir, both_sides)
	var box := RectangleShape2D.new()
	box.size = area.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = box
	query.transform.origin = _player.global_position + area.get_center()
	query.collision_mask = HURTBOX_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var landed := false
	for result in get_world_2d().direct_space_state.intersect_shape(query):
		var hurtbox := result.collider as Hurtbox
		if hurtbox == null:
			continue
		landed = true
		if both_sides:
			dir = -1 if hurtbox.global_position.x < _player.global_position.x else 1
		var point := Vector2(hurtbox.global_position.x - 6.0 * dir, _player.global_position.y + hit.center.y)
		hurtbox.struck.emit(hit, dir, point)
		_player.attack_landed.emit(weapon, hit, point)
	if landed:
		_freeze(hit.hit_stop)


func _freeze(seconds: float) -> void:
	_freeze_id += 1
	var id := _freeze_id
	Engine.time_scale = freeze_scale
	await get_tree().create_timer(seconds, true, false, true).timeout
	if id == _freeze_id:
		Engine.time_scale = 1.0
