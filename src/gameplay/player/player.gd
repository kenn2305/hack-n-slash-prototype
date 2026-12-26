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
signal damage_dealt(damage: int)
signal enemy_killed(enemy: Hurtbox)

const GROUP := &"player"

@export var stats: PlayerStats
@export var weapons: Array[Weapon]
@export var kill_y := 480.0

var facing := 1
var move_x := 0.0
var move_y := 0.0
var air_jumps_left := 0
var air_hangs_left := 0
var coyote_left := 0.0
var jump_buffer_left := 0.0
var dodge_buffer_left := 0.0
var dodge_cooldown_left := 0.0
var attack_buffer_left := 0.0
var wall_coyote_left := 0.0
var wall_lock_left := 0.0
var wall_dir := 0
var wall_run_again := false
var weapon_index := 0
var ledge_corner := Vector2.ZERO
var dropped_from: LevelBlock
var dropping := false
var radius := 17.0

const _WORLD_MASK := 1
const _FLOOR_STEP := 8.0
const _SAFE_MARGIN := 48.0
const _DROP_STEP := 3.0
const _DROP_SPEED := 120.0
const _LEAVING_SPEED := 60.0
const _PUSH_MARGIN := 12.0
const _HANG_ABOVE := 18.0
const _HANG_BELOW := 10.0
const _RIM_INSIDE := 8.0
const _FAST_FALL := 120.0
const _STOPPED_BY_ENEMIES: Array[StringName] = [&"Idle", &"Run", &"Jump", &"Fall"]
const _BUFFERED: Array[StringName] = [&"attack", &"jump", &"dodge", &"swap_weapon", &"ascend"]

var _spawn := Vector2.ZERO
var _was_on_floor := false
var _gravity_end_vy := 0.0
var _gravity_pending := false
var _held := {}
var _tapped := {}
var _red_forms := {}

@onready var machine: StateMachine = $StateMachine
@onready var animator: PlayerAnimator = $Animator
@onready var ascension: Ascension = $Ascension
@onready var health: PlayerHealth = $Health
@onready var _visual: Node2D = $Visual
@onready var _label: Label = $StateLabel
@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group(GROUP)
	_spawn = global_position
	radius = (_shape.shape as CapsuleShape2D).radius
	air_jumps_left = stats.air_jumps
	air_hangs_left = stats.air_attack_hang_hits
	machine.state_changed.connect(_on_state_changed)
	damage_dealt.connect(ascension.absorb)
	ascension.started.connect(_update_label)
	ascension.ended.connect(_on_ascension_ended)
	health.hurt.connect(_on_hurt)
	health.died.connect(func() -> void: machine.transition_to(&"Dead"))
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
	if machine.current.name in _STOPPED_BY_ENEMIES and touches_enemy(int(signf(velocity.x))):
		velocity.x = 0.0
	move_and_slide()
	_finish_gravity()
	_after_move(delta)
	if global_position.y > kill_y and not health.is_dead():
		respawn()


func respawn() -> void:
	global_position = _spawn
	velocity = Vector2.ZERO
	reset_physics_interpolation()
	machine.transition_to(&"Fall")


func revive(at: Vector2) -> void:
	_spawn = at
	health.fill()
	ascension.stop()
	respawn()


func weapon() -> Weapon:
	var chosen := weapons[weapon_index]
	if ascension == null or not ascension.is_active():
		return chosen
	if not _red_forms.has(chosen):
		_red_forms[chosen] = chosen.red_form()
	return _red_forms[chosen]


func select_weapon(index: int) -> void:
	if index == weapon_index or index < 0 or index >= weapons.size():
		return
	weapon_index = index
	weapon_swapped.emit()
	_update_label()


func run_speed() -> float:
	return boosted(stats.run_speed)


func boosted(speed: float) -> float:
	return speed * ascension.speed()


func attack_pace(of: Weapon) -> float:
	return of.pace * ascension.attack_pace()


func damage_of(hit: AttackHit) -> int:
	return roundi(hit.damage * ascension.damage())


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
	var overspeed := absf(velocity.x) > run_speed()
	var overspeed_decel := stats.overspeed_decel_ground if is_on_floor() else stats.overspeed_decel_air
	if dir == 0:
		accelerate_x(0.0, overspeed_decel if overspeed else friction, delta)
		return
	var target := dir * run_speed()
	if overspeed and signf(velocity.x) == dir:
		accelerate_x(target, overspeed_decel, delta)
		return
	var gap := clampf(absf(target - velocity.x) / run_speed(), 0.0, 1.0)
	accelerate_x(target, accel * lerpf(stats.accel_taper, 1.0, gap), delta)


func apply_gravity(delta: float, mult := 1.0) -> void:
	var start := velocity.y
	var end := minf(start + stats.gravity() * mult * delta, stats.max_fall_speed)
	velocity.y = (start + end) * 0.5
	_gravity_end_vy = end
	_gravity_pending = true


func can_dodge() -> bool:
	return dodge_cooldown_left <= 0.0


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


func touches_enemy(dir: int) -> bool:
	if dir == 0:
		return false
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _shape.shape
	query.transform.origin = global_position + _shape.position
	query.collision_mask = AttackHitter.HURTBOX_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for found in get_world_2d().direct_space_state.intersect_shape(query):
		if signf((found.collider as Node2D).global_position.x - global_position.x) == dir:
			return true
	return false


func touches_wall(dir: int) -> bool:
	var reach := Vector2(dir * (radius + stats.wall_reach), 0.0)
	for height: float in [4.0, stats.wall_check_height, stats.ledge_check_high]:
		var from := global_position + Vector2(0.0, -height)
		var wall := ray(from, from + reach)
		if wall.is_empty() or absf((wall.normal as Vector2).x) < 0.9:
			return false
	return true


func hold_wall(dir: int) -> void:
	wall_dir = dir
	wall_lock_left = 0.0
	coyote_left = 0.0
	face(dir)


func kick_off_wall() -> void:
	wall_coyote_left = 0.0
	wall_lock_left = stats.wall_lock_time
	velocity = Vector2(-wall_dir * boosted(stats.wall_kick.x), -stats.wall_kick.y)
	face(-wall_dir)


func can_run_up(dir: int) -> bool:
	if dir == 0 or is_on_floor() or not touches_wall(dir):
		return false
	if wall_run_again:
		return dir != wall_dir or wall_lock_left <= 0.0
	return dir != wall_dir and velocity.y <= stats.wall_run_max_fall


func find_ledge(dir: int) -> Dictionary:
	var in_body := _probe_ledge(dir, stats.ledge_check_low, stats.ledge_check_high)
	if not in_body.is_empty():
		return in_body
	return _probe_ledge(dir, stats.ledge_check_high, stats.ledge_check_high + stats.ledge_magnet_height)


func reach_ledge(dir: int) -> Dictionary:
	return _climb_or_lift(find_ledge(dir))


func _climb_or_lift(ledge: Dictionary) -> Dictionary:
	if ledge.is_empty():
		return {}
	var below: float = global_position.y - ledge.corner.y
	var hang := stats.wall_check_height + stats.ledge_climb_path[0].y
	if below > hang + _HANG_BELOW:
		return _lifted(ledge, below - hang) if velocity.y <= 0.0 else {}
	if below >= hang - _HANG_ABOVE:
		return ledge
	if not fits_at(ledge.corner + Vector2(ledge.dir * stats.ledge_stand_offset, 0.0)):
		return ledge
	return _lifted(ledge, below + _PUSH_MARGIN) if velocity.y <= _FAST_FALL else {}


func _lifted(ledge: Dictionary, height: float) -> Dictionary:
	ledge.lift = sqrt(2.0 * stats.gravity() * height)
	return ledge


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
	if dropped_from != null and dropped_from in [wall.collider, top.collider]:
		return {}
	return {"corner": Vector2(face_x, top.position.y), "dir": dir, "block": wall.collider}


func find_platform() -> Dictionary:
	if move_y < -stats.input_deadzone:
		return {}
	var rim := _rim_above()
	if not rim.is_empty():
		return rim
	for dir: int in [facing, -facing]:
		if _is_leaving(dir) or velocity.y > 0.0 and move_dir() != dir and velocity.x * dir <= _LEAVING_SPEED:
			continue
		var ledge := reach_ledge(dir)
		if not ledge.is_empty() and _is_platform(ledge.block):
			return ledge
	return {}


func platform_push() -> float:
	if move_y < -stats.input_deadzone:
		return 0.0
	var top := _platform_above()
	if top.is_empty() or not fits_at(top.position):
		return 0.0
	var below: float = global_position.y - top.position.y
	if velocity.y > _FAST_FALL and below > stats.wall_check_height:
		return 0.0
	return sqrt(2.0 * stats.gravity() * (below + _PUSH_MARGIN))


func _rim_above() -> Dictionary:
	var top := _platform_above()
	if top.is_empty():
		return {}
	var block: LevelBlock = top.collider
	var left := block.global_position.x
	var right := left + block.size.x
	var dir := 1 if global_position.x - left < right - global_position.x else -1
	var corner := Vector2(left if dir > 0 else right, top.position.y)
	if absf(global_position.x - corner.x) > _RIM_INSIDE or _is_leaving(dir) or not fits_at(corner + Vector2(dir * stats.ledge_stand_offset, 0.0)):
		return {}
	return _climb_or_lift({"corner": corner, "dir": dir, "block": block})


func _platform_above() -> Dictionary:
	var top := ray(global_position - Vector2(0.0, _ledge_zone_height()), global_position - Vector2(0.0, stats.ledge_check_low))
	if top.is_empty() or (top.normal as Vector2).y > -0.7 or not _is_platform(top.collider) or top.collider == dropped_from:
		return {}
	return top


func _is_leaving(dir: int) -> bool:
	return move_dir() == -dir or velocity.x * dir < -_LEAVING_SPEED


func wants_slam() -> bool:
	return jump_buffer_left > 0.0 and move_y < -stats.input_deadzone


func drop_through() -> bool:
	if move_y >= -stats.input_deadzone:
		return false
	var block: LevelBlock
	for side: float in [-0.8, 0.0, 0.8]:
		var foot := global_position + Vector2(side * radius, -4.0)
		var under := ray(foot, foot + Vector2(0.0, 12.0))
		if under.is_empty():
			continue
		if not _is_platform(under.collider):
			return false
		block = under.collider
		if not ray(foot + Vector2(0.0, block.size.y + 3.0), foot + Vector2(0.0, block.size.y + 12.0)).is_empty():
			return false
	if block == null:
		return false
	dropped_from = block
	dropping = true
	jump_buffer_left = 0.0
	coyote_left = 0.0
	global_position.y += _DROP_STEP
	velocity.y = _DROP_SPEED
	return true


func _is_platform(body: Object) -> bool:
	return body is LevelBlock and (body as LevelBlock).is_one_way()


func _ledge_zone_height() -> float:
	return stats.ledge_check_high + stats.ledge_magnet_height


func _read_input(delta: float) -> void:
	move_x = Input.get_axis(&"move_left", &"move_right")
	move_y = Input.get_axis(&"move_down", &"move_up")
	jump_buffer_left = _buffered(&"jump", jump_buffer_left, stats.jump_buffer_time, delta)
	dodge_buffer_left = _buffered(&"dodge", dodge_buffer_left, stats.dodge_buffer_time, delta)
	attack_buffer_left = _buffered(&"attack", attack_buffer_left, stats.attack_buffer_time, delta)
	if _clicks_interface():
		attack_buffer_left = 0.0
	if _buffered(&"swap_weapon", 0.0, 1.0, delta) > 0.0:
		select_weapon((weapon_index + 1) % weapons.size())
	if _buffered(&"ascend", 0.0, 1.0, delta) > 0.0 and not health.is_dead():
		ascension.start()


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
	dodge_cooldown_left = maxf(dodge_cooldown_left - delta, 0.0)
	wall_coyote_left = maxf(wall_coyote_left - delta, 0.0)
	wall_lock_left = maxf(wall_lock_left - delta, 0.0)


func _after_move(delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor or velocity.y < 0.0:
		dropping = false
	if dropped_from != null and (on_floor or global_position.y - _ledge_zone_height() > dropped_from.global_position.y):
		dropped_from = null
	if on_floor:
		coyote_left = stats.coyote_time
		air_jumps_left = stats.air_jumps
		air_hangs_left = stats.air_attack_hang_hits
		wall_dir = 0
		wall_run_again = false
		wall_coyote_left = 0.0
		wall_lock_left = 0.0
		if _stands_safely():
			_spawn = global_position
		if not _was_on_floor:
			landed.emit()
	else:
		coyote_left = maxf(coyote_left - delta, 0.0)
	_was_on_floor = on_floor


func _stands_safely() -> bool:
	for side: float in [-_SAFE_MARGIN, _SAFE_MARGIN]:
		var foot := global_position + Vector2(side, -4.0)
		if ray(foot, foot + Vector2(0.0, 12.0)).is_empty():
			return false
	return true


func _on_hurt(_damage: int, dir: int, heavy: bool) -> void:
	if heavy or machine.current.name != &"Attack":
		machine.transition_to(&"Hurt", {"dir": dir, "heavy": heavy})


func _on_ascension_ended() -> void:
	_red_forms.clear()
	_update_label()


func _on_state_changed(_from_state: StringName, _to_state: StringName) -> void:
	_update_label()


func _update_label() -> void:
	_label.text = "%s\n%s" % [weapon().display_name, machine.current.name]
