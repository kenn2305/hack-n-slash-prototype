class_name KickVfx
extends Node2D

@export var gust_height := 46.0
@export var burst_size := 34.0
@export var burst_limit := 50.0
@export var impact_size := 26.0
@export var light_strength := 0.7
@export var crack_start := 26.0

const _LIGHT := preload("res://src/vfx/light.tres")

@onready var _player: Player = owner.owner


func _ready() -> void:
	_player.attack_swung.connect(_on_swung)
	_player.attack_struck.connect(_on_struck)
	_player.attack_landed.connect(_on_landed)
	_player.leapt.connect(_on_rushed)
	_player.path_cut.connect(_on_rush_ended)
	_player.wave_launched.connect(_on_wave_launched)


static func draws(element: SlashElement) -> bool:
	return element.kind == SlashElement.Kind.BOLT


func _on_swung(_weapon: Weapon, hit: AttackHit) -> void:
	if not draws(hit.element):
		return
	for path in hit.foot_paths:
		if _is_dark(hit.element):
			_with_player(KickShards.Swing.new(hit.element, path, _player.facing), Vector2.ZERO)
		else:
			_with_player(KickShapes.WindSwing.new(hit.element, path, _player.facing, _flow(path)), Vector2.ZERO)


func _on_struck(_weapon: Weapon, hit: AttackHit) -> void:
	if not draws(hit.element):
		return
	var dir := _player.facing
	var foot := _toe(hit)
	if _is_dark(hit.element):
		if _player.is_on_floor():
			var floor_long := _player.floor_reach(_player.global_position, dir, crack_start + hit.beam_length) - crack_start
			if floor_long > 12.0:
				_in_world(KickShards.Cracks.new(hit.element, floor_long, dir), _player.global_position + Vector2(crack_start * dir, 0.0))
		_in_world(KickShards.Stomp.new(hit.element, hit.beam_length, dir, _ground(foot)), foot)
		_in_world(KickShards.Debris.new(hit.element, 34, dir, 640.0, _ground(foot)), foot + Vector2(18.0 * dir, 0.0))
	else:
		var flow := _flow(hit.foot_paths[0])
		if not hit.wave_hit:
			_in_world(KickShapes.Gust.new(hit.element, hit.beam_length, flow, dir, 6, gust_height), foot)
		_in_world(KickShapes.WindBurst.new(hit.element, minf(burst_size * hit.knockback, burst_limit), flow, dir), foot)
		_in_world(KickShapes.Leaves.new(hit.element, 9, Vector2(flow.x * dir, flow.y).lerp(Vector2(dir, 0.0), 0.5), 0.8, 420.0, _ground(foot)), foot)
	_flash(foot, hit.element)


func _on_landed(_weapon: Weapon, hit: AttackHit, point: Vector2) -> void:
	if not draws(hit.element):
		return
	var dir := _player.facing
	if _is_dark(hit.element):
		_in_world(KickShards.Impact.new(hit.element, impact_size, dir), point)
		_in_world(KickShards.Debris.new(hit.element, 9, dir, 420.0, _ground(point)), point)
		return
	_in_world(KickShapes.WindBurst.new(hit.element, 18.0 + 5.0 * hit.knockback, Vector2.RIGHT, dir), point)
	_in_world(KickShapes.Leaves.new(hit.element, 5, Vector2(dir, -0.3), 0.9, 300.0, _ground(point)), point)


func _on_rushed(_weapon: Weapon, hit: AttackHit) -> void:
	if not draws(hit.element):
		return
	var dir := _player.facing
	var ticks := hit.rush_time * KickShapes.FPS
	_in_world(KickShards.Rush.new(hit.element, _player, dir, ticks), _player.global_position + Vector2(0.0, -46.0))
	_with_player(KickShards.Nose.new(hit.element, _player, dir, ticks), Vector2(40.0 * dir, -48.0))


func _on_rush_ended(weapon: Weapon, _from: Vector2, to: Vector2) -> void:
	if draws(weapon.path_hit.element):
		_in_world(KickShards.Debris.new(weapon.path_hit.element, 14, _player.facing, 520.0, _ground(to)), to)


func _on_wave_launched(hit: AttackHit, from: Vector2, dir: int, reach: float) -> void:
	var element := hit.wave_hit.element
	_in_world(KickShapes.Stream.new(element, hit.wave_height, dir, hit.wave_speed, reach, _flow(hit.foot_paths[0])), from)
	_in_world(KickShapes.Leaves.new(element, 14, Vector2(dir, 0.0), 0.35, 1100.0, _ground(from)), from)


func _toe(hit: AttackHit) -> Vector2:
	var toe := hit.foot_paths[0][-1]
	return _player.global_position + Vector2(toe.x * _player.facing, toe.y)


func _flow(path: PackedVector2Array) -> Vector2:
	var fastest := Vector2.RIGHT * 0.01
	for i in range(path.size() / 2, path.size()):
		var step := path[i] - path[i - 1]
		if step.length_squared() > fastest.length_squared():
			fastest = step
	return fastest.normalized()


func _ground(at: Vector2) -> float:
	return _player.global_position.y - at.y if _player.is_on_floor() else 1000.0


func _is_dark(element: SlashElement) -> bool:
	return element.dark_color.v < 0.5


func _with_player(shape: Node2D, at: Vector2) -> void:
	shape.position = at
	add_child(shape)


func _in_world(shape: Node2D, at: Vector2) -> void:
	shape.top_level = true
	shape.position = at
	add_child(shape)


func _flash(at: Vector2, element: SlashElement) -> void:
	var glow := PointLight2D.new()
	glow.texture = _LIGHT
	glow.color = element.mid_color
	glow.energy = light_strength * (2.0 if _is_dark(element) else 1.0)
	glow.height = 24.0
	glow.texture_scale = 220.0 / _LIGHT.get_width()
	_in_world(glow, at)
	var tween := glow.create_tween()
	tween.tween_property(glow, "energy", 0.0, 0.12)
	tween.tween_callback(glow.queue_free)
