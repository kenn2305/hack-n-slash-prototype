class_name AttackHitter
extends Node2D

const HURTBOX_MASK := 1 << 4

@export var reach_behind := 13.0
@export var freeze_scale := 0.03
@export var kill_stop := 0.05
@export var path_height := 44.0
@export var tear_time := 0.45
@export var tear_start := Vector2(8.0, -60.0)
@export var tear_way := Vector2(170.0, 26.0)


class Ground:
	var weapon: Weapon
	var source: AttackHit
	var origin := Vector2.ZERO
	var dir := 1
	var reach := 0.0
	var age := 0.0
	var struck: Array[Hurtbox] = []


class Wave:
	var weapon: Weapon
	var source: AttackHit
	var from := Vector2.ZERO
	var dir := 1
	var reach := 0.0
	var gone := 0.0
	var struck: Array[Hurtbox] = []


class Tear:
	var weapon: Weapon
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var left := 0.0
	var struck: Array[Hurtbox] = []


var _freeze_id := 0
var _killed := false
var _grounds: Array[Ground] = []
var _waves: Array[Wave] = []
var _tears: Array[Tear] = []

@onready var _player: Player = owner


func _ready() -> void:
	_player.attack_struck.connect(_strike.bind(false))
	_player.path_cut.connect(_cut)
	_player.slammed.connect(_slam)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _physics_process(delta: float) -> void:
	for ground: Ground in _grounds.duplicate():
		ground.age += delta
		_strike_ground(ground)
		if ground.age >= ground.source.ground_time:
			_grounds.erase(ground)
	for wave: Wave in _waves.duplicate():
		_move_wave(wave, delta)
		if wave.gone >= wave.reach:
			_waves.erase(wave)
	for tear: Tear in _tears.duplicate():
		_strike_tear(tear)
		tear.left -= delta
		if tear.left <= 0.0:
			_tears.erase(tear)


func ground_box(hit: AttackHit, dir: int, reach: float) -> Rect2:
	return Rect2(0.0, -hit.ground_height, reach * dir, hit.ground_height).abs()


func wave_box(hit: AttackHit, dir: int, reach: float) -> Rect2:
	return Rect2(hit.wave_start.x * dir, hit.wave_start.y - hit.wave_height * 0.5, reach * dir, hit.wave_height).abs()


func hit_box(hit: AttackHit, dir: int, both_sides: bool) -> Rect2:
	var front := hit.center.x + hit.radius * 0.85
	var behind := front if both_sides or hit.both_sides else reach_behind
	var size := Vector2(front + behind, hit.radius * 2.0 * hit.squash)
	return Rect2(Vector2((front - behind) * 0.5 * dir, hit.center.y) - size * 0.5, size)


func _slam(hit: AttackHit) -> void:
	_strike(_player.weapon(), hit, true)


func _strike(weapon: Weapon, hit: AttackHit, both_sides: bool) -> void:
	var dir := _player.facing
	if hit.ground_hit != null and _player.is_on_floor():
		_open_ground(weapon, hit, dir)
	if hit.wave_hit != null:
		_launch_wave(weapon, hit, dir)
	var area := hit_box(hit, dir, both_sides)
	var struck := _hurtboxes_in(area.size, Transform2D(0.0, _player.global_position + area.get_center()))
	if hit.element.claw and hit.claw_angles.size() > 1 and weapon.path_hit != null and not struck.is_empty():
		_tear_ahead(weapon)
	for hurtbox in struck:
		if both_sides or hit.both_sides:
			dir = -1 if hurtbox.global_position.x < _player.global_position.x else 1
		var point := Vector2(hurtbox.global_position.x - 6.0 * dir, _player.global_position.y + hit.center.y)
		_land(hurtbox, weapon, hit, dir, point)
	if not struck.is_empty():
		_freeze(hit.hit_stop)


func _tear_ahead(weapon: Weapon) -> void:
	var side := Vector2(_player.facing, 1.0)
	var from := _player.global_position + tear_start * side
	var to := from + tear_way * side
	var wall := _player.ray(from, to)
	_player.path_cut.emit(weapon, from, to if wall.is_empty() else wall.position)


func _land(hurtbox: Hurtbox, weapon: Weapon, hit: AttackHit, dir: int, point: Vector2) -> void:
	var damage := _player.damage_of(hit)
	hurtbox.struck.emit(hit, damage, dir, point)
	_player.damage_dealt.emit(damage)
	_player.attack_landed.emit(weapon, hit, point)
	if hurtbox.defeated:
		_killed = true
		_player.enemy_killed.emit(hurtbox)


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
		_land(hurtbox, ground.weapon, hit, ground.dir, point)
	if landed:
		_freeze(hit.hit_stop)


func _launch_wave(weapon: Weapon, hit: AttackHit, dir: int) -> void:
	var wave := Wave.new()
	wave.weapon = weapon
	wave.source = hit
	wave.dir = dir
	wave.from = _player.global_position + Vector2(hit.wave_start.x * dir, hit.wave_start.y)
	var chest := Vector2(_player.global_position.x, wave.from.y)
	var wall := _player.ray(chest, wave.from + Vector2(hit.wave_reach * dir, 0.0))
	wave.reach = hit.wave_reach if wall.is_empty() else maxf((wall.position.x - wave.from.x) * dir, 0.0)
	_waves.append(wave)
	_player.wave_launched.emit(hit, wave.from, dir, wave.reach)


func _move_wave(wave: Wave, delta: float) -> void:
	var hit := wave.source.wave_hit
	var before := wave.gone
	wave.gone = minf(wave.gone + wave.source.wave_speed * delta, wave.reach)
	var middle := wave.from + Vector2((before + wave.gone) * 0.5 * wave.dir, 0.0)
	var landed := false
	for hurtbox in _hurtboxes_in(Vector2(wave.gone - before + hit.radius, wave.source.wave_height), Transform2D(0.0, middle)):
		if hurtbox in wave.struck:
			continue
		wave.struck.append(hurtbox)
		landed = true
		var point := Vector2(hurtbox.global_position.x, wave.from.y)
		_land(hurtbox, wave.weapon, hit, wave.dir, point)
	if landed:
		_freeze(hit.hit_stop)


func _cut(weapon: Weapon, from: Vector2, to: Vector2) -> void:
	var tear := Tear.new()
	tear.weapon = weapon
	tear.from = from
	tear.to = to
	_strike_tear(tear)
	if weapon.path_hit.element.claw:
		tear.left = tear_time
		_tears.append(tear)


func _strike_tear(tear: Tear) -> void:
	var hit := tear.weapon.path_hit
	var way := tear.to - tear.from
	var landed := false
	for hurtbox in _hurtboxes_in(Vector2(way.length(), path_height), Transform2D(way.angle(), (tear.from + tear.to) * 0.5)):
		if hurtbox in tear.struck:
			continue
		tear.struck.append(hurtbox)
		landed = true
		var point := Geometry2D.get_closest_point_to_segment(hurtbox.global_position, tear.from, tear.to)
		_land(hurtbox, tear.weapon, hit, 1 if way.x > 0.0 else -1, point)
	if landed:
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
	if _killed:
		seconds = maxf(seconds, kill_stop)
		_killed = false
	_freeze_id += 1
	var id := _freeze_id
	Engine.time_scale = freeze_scale
	await get_tree().create_timer(seconds, true, false, true).timeout
	if id == _freeze_id:
		Engine.time_scale = 1.0
