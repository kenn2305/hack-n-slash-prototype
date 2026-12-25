class_name Player
extends CharacterBody2D

signal landed
signal air_jumped
signal slammed(hit: AttackHit)
signal attack_swung(weapon: Weapon, hit: AttackHit)
signal attack_struck(weapon: Weapon, hit: AttackHit)
signal blinked(weapon: Weapon, hit: AttackHit, from: Vector2, to: Vector2)
signal leapt(weapon: Weapon, hit: AttackHit)
signal path_cut(weapon: Weapon, from: Vector2, to: Vector2)
signal wave_launched(hit: AttackHit, from: Vector2, dir: int, reach: float)
signal weapon_swapped
signal attack_landed(weapon: Weapon, hit: AttackHit, point: Vector2)

@export var stats: PlayerStats
@export var weapons: Array[Weapon]
@export var kill_y := 480.0

var facing := 1
var move_x := 0.0
var move_y := 0.0
var air_jumps_left := 0
var air_dashes_left := 0
var air_hangs_left := 0
var coyote_left := 0.0
var jump_buffer_left := 0.0
var dash_buffer_left := 0.0
var dash_cooldown_left := 0.0
var attack_buffer_left := 0.0
var slam_buffer_left := 0.0
var weapon_index := 0
var ledge_corner := Vector2.ZERO
var radius := 17.0

const _WORLD_MASK := 1
const _FLOOR_STEP := 8.0
const _BUFFERED: Array[StringName] = [&"attack", &"jump", &"dash", &"move_down", &"swap_weapon"]

var _spawn := Vector2.ZERO
var _was_on_floor := false
var _gravity_end_vy := 0.0
var _gravity_pending := false
var _held := {}
var _tapped := {}

@onready var machine: StateMachine = $StateMachine
@onready var animator: PlayerAnimator = $Animator
@onready var _visual: Node2D = $Visual
@onready var _label: Label = $StateLabel
@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_spawn = global_position
	radius = (_shape.shape as CapsuleShape2D).radius
	air_jumps_left = stats.air_jumps
	air_dashes_left = stats.air_dashes
	air_hangs_left = stats.air_attack_hang_hits
	machine.state_changed.connect(_on_state_changed)
	machine.start()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		return
	for action in _BUFFERED:
		if event.is_action_pressed(action):
			_tapped[action] = true


func _physics_process(delta: float) -> void:
	_read_input(delta)
	_tick_timers(delta)
	machine.physics_update(delta)
	move_and_slide()
	_finish_gravity()
	_after_move(delta)
	if global_position.y > kill_y:
		respawn()


func respawn() -> void:
	global_position = _spawn
	velocity = Vector2.ZERO
	reset_physics_interpolation()
	machine.transition_to(&"Fall")


func weapon() -> Weapon:
	return weapons[weapon_index]


func select_weapon(index: int) -> void:
	if index == weapon_index or index < 0 or index >= weapons.size():
		return
	weapon_index = index
	weapon_swapped.emit()
	_update_label()


func holds_attack() -> bool:
	return Input.is_action_pressed(&"attack") and not _clicks_interface()


func has_move_input() -> bool:
	return absf(move_x) > stats.input_deadzone


func move_dir() -> int:
	return int(signf(move_x)) if has_move_input() else 0


func face(dir: int) -> void:
	if dir == 0 or dir == facing:
		return
	facing = dir
	_visual.scale.x = dir
	_visual.reset_physics_interpolation()


func accelerate_x(target: float, rate: float, delta: float) -> void:
	velocity.x = move_toward(velocity.x, target, rate * delta)


func drive_x(dir: int, accel: float, friction: float, delta: float) -> void:
	var overspeed := absf(velocity.x) > stats.run_speed
	var overspeed_decel := stats.overspeed_decel_ground if is_on_floor() else stats.overspeed_decel_air
	if dir == 0:
		accelerate_x(0.0, overspeed_decel if overspeed else friction, delta)
		return
	var target := dir * stats.run_speed
	if overspeed and signf(velocity.x) == dir:
		accelerate_x(target, overspeed_decel, delta)
		return
	var gap := clampf(absf(target - velocity.x) / stats.run_speed, 0.0, 1.0)
	accelerate_x(target, accel * lerpf(stats.accel_taper, 1.0, gap), delta)


func apply_gravity(delta: float, mult := 1.0) -> void:
	var start := velocity.y
	var end := minf(start + stats.gravity() * mult * delta, stats.max_fall_speed)
	velocity.y = (start + end) * 0.5
	_gravity_end_vy = end
	_gravity_pending = true


func can_dash() -> bool:
	return dash_cooldown_left <= 0.0 and (is_on_floor() or air_dashes_left > 0)


func ray(from: Vector2, to: Vector2) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(from, to, _WORLD_MASK, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(query)


func floor_reach(from: Vector2, dir: int, length: float) -> float:
	var reach := 0.0
	while reach < length:
		var spot := from + Vector2(dir * (reach + _FLOOR_STEP), 0.0)
		if ray(spot + Vector2(0.0, -4.0), spot + Vector2(0.0, 6.0)).is_empty() or not ray(spot + Vector2(0.0, -20.0), spot + Vector2(0.0, -4.0)).is_empty():
			break
		reach += _FLOOR_STEP
	return minf(reach, length)


func fits_at(feet: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _shape.shape
	query.transform.origin = feet + _shape.position + Vector2(0.0, -2.0)
	query.collision_mask = _WORLD_MASK
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func find_ledge(dir: int) -> Dictionary:
	var in_body := _probe_ledge(dir, stats.ledge_check_low, stats.ledge_check_high)
	if not in_body.is_empty():
		return in_body
	return _probe_ledge(dir, stats.ledge_check_high, stats.ledge_check_high + stats.ledge_magnet_height)


func _probe_ledge(dir: int, low_height: float, high_height: float) -> Dictionary:
	var reach := Vector2(dir * (radius + stats.ledge_reach), 0.0)
	var low := global_position + Vector2(0.0, -low_height)
	var high := global_position + Vector2(0.0, -high_height)
	var wall := ray(low, low + reach)
	if wall.is_empty() or absf((wall.normal as Vector2).x) < 0.9:
		return {}
	if not ray(high, high + reach).is_empty():
		return {}
	var face_x: float = wall.position.x
	var mid := global_position + Vector2(0.0, -stats.wall_check_height)
	var between := ray(mid, mid + reach)
	if not between.is_empty() and ((between.position.x - face_x) * dir) < -1.5:
		return {}
	var probe_x := face_x + dir * 3.0
	var top := ray(Vector2(probe_x, high.y), Vector2(probe_x, low.y))
	if top.is_empty() or (top.normal as Vector2).y > -0.7:
		return {}
	return {"corner": Vector2(face_x, top.position.y), "dir": dir}


func _read_input(delta: float) -> void:
	move_x = Input.get_axis(&"move_left", &"move_right")
	move_y = Input.get_axis(&"move_down", &"move_up")
	jump_buffer_left = _buffered(&"jump", jump_buffer_left, stats.jump_buffer_time, delta)
	dash_buffer_left = _buffered(&"dash", dash_buffer_left, stats.dash_buffer_time, delta)
	attack_buffer_left = _buffered(&"attack", attack_buffer_left, stats.attack_buffer_time, delta)
	if _clicks_interface():
		attack_buffer_left = 0.0
	slam_buffer_left = _buffered(&"move_down", slam_buffer_left, stats.slam_buffer_time, delta)
	if _buffered(&"swap_weapon", 0.0, 1.0, delta) > 0.0:
		select_weapon((weapon_index + 1) % weapons.size())


func _buffered(action: StringName, left: float, window: float, delta: float) -> float:
	var down := Input.is_action_pressed(action)
	var pressed_now: bool = _tapped.erase(action) or down and not _held.get(action, false)
	_held[action] = down
	return window if pressed_now else maxf(left - delta, 0.0)


func _clicks_interface() -> bool:
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and get_viewport().gui_get_hovered_control() != null


func _finish_gravity() -> void:
	if not _gravity_pending:
		return
	_gravity_pending = false
	if not is_on_floor() and not is_on_ceiling():
		velocity.y = _gravity_end_vy


func _tick_timers(delta: float) -> void:
	dash_cooldown_left = maxf(dash_cooldown_left - delta, 0.0)


func _after_move(delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor:
		coyote_left = stats.coyote_time
		slam_buffer_left = 0.0
		air_jumps_left = stats.air_jumps
		air_dashes_left = stats.air_dashes
		air_hangs_left = stats.air_attack_hang_hits
		if not _was_on_floor:
			landed.emit()
	else:
		coyote_left = maxf(coyote_left - delta, 0.0)
	_was_on_floor = on_floor


func _on_state_changed(_from_state: StringName, _to_state: StringName) -> void:
	_update_label()


func _update_label() -> void:
	_label.text = "%s\n%s" % [weapon().display_name, machine.current.name]
