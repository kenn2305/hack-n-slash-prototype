class_name EnemyShot
extends Node2D

const _GRAVITY := 620.0
const _RADIUS := 6.0
const _BLAST := 30.0
const _CHEST := Vector2(0.0, -36.0)
const _LIFE := 4.0
const _CORE := Color(1.6, 1.35, 0.7)
const _RIM := Color(0.95, 0.45, 0.15)

var _player: Player
var _attack: EnemyAttack
var _velocity := Vector2.ZERO
var _age := 0.0
var _trail: Array[Vector2] = []
var _burst := -1.0


func _init(player: Player, from: Vector2, attack: EnemyAttack) -> void:
	_player = player
	_attack = attack
	position = from
	z_index = 20
	var way := player.global_position + _CHEST - from
	var time := clampf(way.length() / attack.shot_speed, 0.4, 1.2)
	_velocity = Vector2(way.x / time, way.y / time - 0.5 * _GRAVITY * time)


func _physics_process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _burst >= 0.0:
		_burst += delta * 5.0
		if _burst >= 1.0:
			queue_free()
		return
	_trail.push_front(global_position)
	if _trail.size() > 7:
		_trail.pop_back()
	var before := global_position
	_velocity.y += _GRAVITY * delta
	global_position += _velocity * delta
	var near := _player.global_position + _CHEST
	var touch := Geometry2D.get_closest_point_to_segment(near, before, global_position).distance_to(near) < 24.0
	if touch and _player.health.take(_attack.damage, int(signf(_velocity.x)), _attack.heavy):
		_explode()
		return
	var query := PhysicsRayQueryParameters2D.create(before, global_position, 1)
	var wall := get_world_2d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		global_position = wall.position
		if near.distance_to(global_position) < _BLAST + 14.0:
			_player.health.take(_attack.damage, 1 if near.x > global_position.x else -1, _attack.heavy)
		_explode()
	elif _age > _LIFE:
		queue_free()


func _explode() -> void:
	_burst = 0.0
	_trail.clear()
	reset_physics_interpolation()


func _draw() -> void:
	if _burst >= 0.0:
		var size := _BLAST * sqrt(_burst)
		draw_arc(Vector2.ZERO, size, 0.0, TAU, 20, _RIM, 5.0 * (1.0 - _burst))
		draw_circle(Vector2.ZERO, size * 0.6 * (1.0 - _burst), _CORE)
		return
	for i in _trail.size():
		var part := 1.0 - float(i) / _trail.size()
		draw_circle(_trail[i] - global_position, _RADIUS * part * 0.8, Color(_RIM, part * 0.6))
	draw_circle(Vector2.ZERO, _RADIUS, _RIM)
	draw_circle(Vector2.ZERO, _RADIUS * 0.6, _CORE)
