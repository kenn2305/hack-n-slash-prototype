class_name AttackHitter
extends Node2D

const HURTBOX_MASK := 1 << 4

@export var reach_behind := 13.0
@export var freeze_scale := 0.03
@export var path_height := 44.0


class Ground:
	var weapon: Weapon
	var source: AttackHit
	var origin := Vector2.ZERO
	var dir := 1
	var reach := 0.0
	var age := 0.0
	var struck: Array[Hurtbox] = []


var _freeze_id := 0
var _grounds: Array[Ground] = []

@onready var _player: Player = owner


func _ready() -> void:
	_player.attack_struck.connect(_strike.bind(false))
	_player.path_cut.connect(_cut)
	_player.slammed.connect(func(hit: AttackHit) -> void: _strike(_player.weapon(), hit, true))


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _physics_process(delta: float) -> void:
	for ground: Ground in _grounds.duplicate():
		ground.age += delta
		_strike_ground(ground)
		if ground.age >= ground.source.ground_time:
			_grounds.erase(ground)


func ground_box(hit: AttackHit, dir: int, reach: float) -> Rect2:
	return Rect2(0.0, -hit.ground_height, reach * dir, hit.ground_height).abs()


func hit_box(hit: AttackHit, dir: int, both_sides: bool) -> Rect2:
	var front := hit.center.x + hit.radius * 0.85
	var behind := front if both_sides else reach_behind
	var size := Vector2(front + behind, hit.radius * 2.0 * hit.squash)
	return Rect2(Vector2((front - behind) * 0.5 * dir, hit.center.y) - size * 0.5, size)


func _strike(weapon: Weapon, hit: AttackHit, both_sides: bool) -> void:
	var dir := _player.facing
	if hit.ground_hit != null and _player.is_on_floor():
		_open_ground(weapon, hit, dir)
	var area := hit_box(hit, dir, both_sides)
	var struck := _hurtboxes_in(area.size, Transform2D(0.0, _player.global_position + area.get_center()))
	for hurtbox in struck:
		if both_sides:
			dir = -1 if hurtbox.global_position.x < _player.global_position.x else 1
		var point := Vector2(hurtbox.global_position.x - 6.0 * dir, _player.global_position.y + hit.center.y)
		hurtbox.struck.emit(hit, dir, point)
		_player.attack_landed.emit(weapon, hit, point)
	if not struck.is_empty():
		_freeze(hit.hit_stop)


func _open_ground(weapon: Weapon, hit: AttackHit, dir: int) -> void:
	var ground := Ground.new()
	ground.weapon = weapon
	ground.source = hit
	ground.origin = _player.global_position
	ground.dir = dir
	ground.reach = _player.floor_reach(ground.origin, dir, hit.ground_reach)
	_grounds.append(ground)


func _strike_ground(ground: Ground) -> void:
	var hit := ground.source.ground_hit
	var grown := ground.reach * minf(ground.age / ground.source.ground_grow_time, 1.0)
	var area := ground_box(ground.source, ground.dir, grown)
	var landed := false
	for hurtbox in _hurtboxes_in(area.size, Transform2D(0.0, ground.origin + area.get_center())):
		if hurtbox in ground.struck:
			continue
		ground.struck.append(hurtbox)
		landed = true
		var point := Vector2(hurtbox.global_position.x, ground.origin.y - ground.source.ground_height * 0.5)
		hurtbox.struck.emit(hit, ground.dir, point)
		_player.attack_landed.emit(ground.weapon, hit, point)
	if landed:
		_freeze(hit.hit_stop)


func _cut(weapon: Weapon, from: Vector2, to: Vector2) -> void:
	var hit := weapon.path_hit
	var way := to - from
	var struck := _hurtboxes_in(Vector2(way.length(), path_height), Transform2D(way.angle(), (from + to) * 0.5))
	for hurtbox in struck:
		var point := Geometry2D.get_closest_point_to_segment(hurtbox.global_position, from, to)
		hurtbox.struck.emit(hit, _player.facing, point)
		_player.attack_landed.emit(weapon, hit, point)
	if not struck.is_empty():
		_freeze(hit.hit_stop)


func _hurtboxes_in(size: Vector2, place: Transform2D) -> Array[Hurtbox]:
	var box := RectangleShape2D.new()
	box.size = size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = box
	query.transform = place
	query.collision_mask = HURTBOX_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var found: Array[Hurtbox] = []
	for result in get_world_2d().direct_space_state.intersect_shape(query):
		if result.collider is Hurtbox:
			found.append(result.collider)
	return found


func _freeze(seconds: float) -> void:
	_freeze_id += 1
	var id := _freeze_id
	Engine.time_scale = freeze_scale
	await get_tree().create_timer(seconds, true, false, true).timeout
	if id == _freeze_id:
		Engine.time_scale = 1.0
