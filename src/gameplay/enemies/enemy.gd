@tool
class_name Enemy
extends CharacterBody2D

signal health_changed

enum Mode { REST, HUNT, ATTACK, STAGGER, DEAD }

@export var stats: EnemyStats:
	set(value):
		stats = value
		if Engine.is_editor_hint() and is_node_ready():
			_preview()
@export var facing := -1

const _PLAYER_SIZE := Vector2(28.0, 62.0)
const _GRAVITY := 1500.0
const _PUSH_FADE := 13.0
const _SLEEP_DISTANCE := 1000.0
const _FLOOR_STEP := 8.0

var health := 0
var mode := Mode.REST
var is_awake := false

var _home := Vector2.ZERO
var _player: Player
var _push := 0.0
var _poise_lost := 0.0
var _pause := 0.0
var _left := 0.0
var _unseen := 0.0
var _frozen_left := 0.0
var _patrol_dir := -1
var _attack: EnemyAttack
var _last_attack: EnemyAttack
var _time := 0.0
var _hold_left := 0.0
var _struck := 0
var _hit_player := false
var _leap_from := Vector2.ZERO
var _leap_way := 0.0
var _sounds := SoundPool.new()
var _glow: Tween

@onready var _visual: Node2D = $Visual
@onready var _body: EnemySprite = $Visual/Body
@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _reaction: ElementReaction = $ElementReaction
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var _bar: HealthBar = $HealthBar
@onready var _mark: Label = $Mark
@onready var _blood: CPUParticles2D = $Blood


func _ready() -> void:
	if Engine.is_editor_hint():
		_preview()
		return
	_preview()
	_fit_shapes()
	_home = global_position
	health = stats.health
	_sounds.voices = 3
	add_child(_sounds)
	_blood.color = stats.blood
	_mark.hide()
	_bar.hide()
	_hurtbox.struck.connect(_on_struck)
	_rest()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group(Player.GROUP) as Player
	if _player == null or _is_far():
		return
	if _frozen_left > 0.0:
		_frozen_left -= delta
		return
	_pause -= delta
	_poise_lost = maxf(_poise_lost - stats.poise_recovery * delta, 0.0)
	velocity.x = 0.0
	match mode:
		Mode.REST:
			_patrol(delta)
		Mode.HUNT:
			_hunt(delta)
		Mode.ATTACK:
			_run_attack(delta)
		Mode.STAGGER:
			_body.advance(delta)
			_left -= delta
			if _left <= 0.0:
				_start_hunt()
		Mode.DEAD:
			_body.advance(delta)
	if _is_leaping():
		return
	_move(delta)


func reset() -> void:
	if mode == Mode.DEAD:
		return
	global_position = _home
	reset_physics_interpolation()
	health = stats.health
	_poise_lost = 0.0
	_push = 0.0
	_frozen_left = 0.0
	_bar.show_part(1.0)
	_bar.hide()
	_mark.hide()
	_rest()
	health_changed.emit()


func is_dead() -> bool:
	return mode == Mode.DEAD


func _preview() -> void:
	if stats == null or stats.sheet == null:
		return
	_body.sheet = stats.sheet
	_body.play(&"idle")
	_visual.scale.x = facing


func _fit_shapes() -> void:
	var size := stats.body_size
	var body := CapsuleShape2D.new()
	body.radius = size.x * 0.5
	body.height = size.y
	_shape.shape = body
	_shape.position.y = -size.y * 0.5
	var target := CapsuleShape2D.new()
	target.radius = size.x * 0.5 + 2.0
	target.height = size.y + 10.0
	_hurt_shape.shape = target
	_hurt_shape.position.y = -size.y * 0.5 - _hurtbox.position.y
	_bar.position.y = -size.y - 24.0
	_mark.position.y = -size.y - 54.0
	_reaction.body_height = size.y / VfxSpawner.UNIT
	_reaction.body_radius = size.x * 0.5 / VfxSpawner.UNIT


func _is_far() -> bool:
	return mode != Mode.DEAD and global_position.distance_to(_player.global_position) > _SLEEP_DISTANCE


func _move(delta: float) -> void:
	if absf(_push) > 1.5:
		var step := int(signf(_push))
		if is_on_floor() and mode != Mode.DEAD and not _can_step(step):
			_push = 0.0
		velocity.x += _push
		_push *= exp(-_PUSH_FADE * delta)
	velocity.y += _GRAVITY * delta
	move_and_slide()


func _face(dir: int) -> void:
	if dir == 0 or dir == facing:
		return
	facing = dir
	_visual.scale.x = dir


func _side() -> int:
	return 1 if _player.global_position.x > global_position.x else -1


func _gap() -> float:
	return absf(_player.global_position.x - global_position.x)


func _climb() -> float:
	return absf(_player.global_position.y - global_position.y)


func _world(from: Vector2, to: Vector2) -> bool:
	return not get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, 1)).is_empty()


func _can_step(dir: int) -> bool:
	var ahead := global_position + Vector2(dir * (stats.body_size.x * 0.5 + 6.0), -10.0)
	var chest := global_position + Vector2(0.0, -30.0)
	return _world(ahead, ahead + Vector2(0.0, 30.0)) and not _world(chest, chest + Vector2(dir * (stats.body_size.x * 0.5 + 8.0), 0.0))


func _sees_player() -> bool:
	if _player.health.is_dead() or _gap() > stats.sight or _climb() > stats.sight_height:
		return false
	return not _world(global_position + Vector2(0.0, -40.0), _player.global_position + Vector2(0.0, -40.0))


func _rest() -> void:
	mode = Mode.REST
	is_awake = false
	_left = randf_range(0.5, 2.0)
	_body.play(&"idle", randf())


func _patrol(delta: float) -> void:
	if _sees_player():
		_wake()
		return
	_left -= delta
	if _left <= 0.0:
		if _body.clip == &"walk":
			_left = randf_range(0.8, 2.2)
			_body.play(&"idle")
		else:
			_left = randf_range(1.0, 2.0)
			_patrol_dir = -_patrol_dir
			if absf(global_position.x - _home.x) > stats.patrol_range:
				_patrol_dir = int(signf(_home.x - global_position.x))
			_body.play(&"walk")
	if _body.clip == &"walk" and stats.rank != EnemyStats.Rank.BOSS and _can_step(_patrol_dir):
		_walk(_patrol_dir, stats.patrol_speed, delta)
		return
	if _body.clip == &"walk":
		_body.play(&"idle")
	_body.advance(delta)


func _wake() -> void:
	is_awake = true
	_unseen = 0.0
	_pause = randf_range(0.1, 0.4)
	_start_hunt()


func _start_hunt() -> void:
	mode = Mode.HUNT
	_body.play(&"idle")


func _hunt(delta: float) -> void:
	_unseen = 0.0 if _sees_player() else _unseen + delta
	if _unseen > stats.forget_time or _player.health.is_dead():
		_rest()
		return
	_face(_side())
	if _pause <= 0.0 and is_on_floor():
		var attack := _choose()
		if attack != null:
			_begin(attack)
			return
	var dir := 0
	if _gap() < stats.keep_distance:
		dir = -_side()
	elif _gap() > _near_reach():
		dir = _side()
	if dir != 0 and _can_step(dir):
		_walk(dir, stats.chase_speed, delta)
		return
	if _body.clip != &"idle":
		_body.play(&"idle")
	_body.advance(delta)


func _near_reach() -> float:
	var reach := INF
	for attack in stats.attacks:
		reach = minf(reach, attack.max_range * 0.75)
	return reach


func _walk(dir: int, speed: float, delta: float) -> void:
	_face(dir)
	velocity.x = dir * speed
	if _body.clip != &"walk":
		_body.play(&"walk")
	_body.advance(delta * speed / stats.clip_speed)


func _choose() -> EnemyAttack:
	if _unseen > 0.0:
		return null
	var fitting: Array[EnemyAttack] = []
	for attack in stats.attacks:
		if _gap() >= attack.min_range and _gap() <= attack.max_range and _climb() <= attack.height_range:
			fitting.append(attack)
	if fitting.size() > 1:
		fitting.erase(_last_attack)
	return null if fitting.is_empty() else fitting.pick_random()


func _in_rage() -> bool:
	return health <= stats.health * stats.rage_below


func _pace() -> float:
	return stats.rage_pace if _in_rage() else 1.0


func _begin(attack: EnemyAttack) -> void:
	mode = Mode.ATTACK
	_attack = attack
	_last_attack = attack
	_time = 0.0
	_hold_left = attack.warn_time
	_struck = 0
	_hit_player = false
	_leap_way = 0.0
	_mark.show()
	_flash(Color(1.7, 1.5, 1.2), attack.hold_time + attack.warn_time)
	_body.play(attack.clip)


func _run_attack(delta: float) -> void:
	var step := delta * _pace()
	if _time >= _attack.hold_time and _hold_left > 0.0:
		_hold_left -= step
		_face(_side())
		if _hold_left <= 0.0:
			_mark.hide()
		return
	var before := _time
	_time += step
	if before < _attack.hold_time:
		_time = minf(_time, _attack.hold_time)
	_body.show_at(_time)
	_rush(before, step, delta)
	while _struck < _attack.strikes.size() and _time >= _attack.strikes[_struck]:
		_struck += 1
		_hit_player = false
		_swing()
	if _struck > 0 and not _hit_player and _attack.shot_speed <= 0.0 and _time <= _attack.strikes[_struck - 1] + _attack.active_time:
		_try_hit()
	if _time >= _attack.end_time:
		_pause = randf_range(stats.pause_min, stats.pause_max) / _pace()
		_start_hunt()


func _swing() -> void:
	_sounds.play(stats.swing_sound, -9.0)
	if _attack.shake > 0.0:
		get_tree().call_group(CameraRig.GROUP, &"shake", _attack.shake)
	if _attack.shot_speed > 0.0:
		var from := global_position + _attack.shot_start * Vector2(facing, 1.0)
		get_parent().add_sibling(EnemyShot.new(_player, from, _attack))


func _try_hit() -> void:
	var box := _attack.box
	if facing < 0:
		box.position.x = -box.end.x
	box.position += global_position
	var target := Rect2(_player.global_position - Vector2(_PLAYER_SIZE.x * 0.5, _PLAYER_SIZE.y + 2.0), _PLAYER_SIZE)
	if box.intersects(target):
		_hit_player = _player.health.take(_attack.damage, _side(), _attack.heavy)


func _is_leaping() -> bool:
	return mode == Mode.ATTACK and _attack.leap_height > 0.0 and _time > _attack.rush_from and _time < _attack.rush_to


func _rush(before: float, step: float, delta: float) -> void:
	var attack := _attack
	if attack.rush_distance <= 0.0 or _time <= attack.rush_from or before >= attack.rush_to:
		return
	var length := attack.rush_to - attack.rush_from
	if attack.leap_height <= 0.0:
		if _can_step(facing) and not (_gap() < 24.0 and _side() == facing and attack.active_time < length):
			velocity.x = facing * attack.rush_distance / length * step / delta
		return
	if before <= attack.rush_from:
		_leap_from = global_position
		_leap_way = _landing(clampf(_gap() - 50.0, 0.0, attack.rush_distance)) * facing
	var done := minf((_time - attack.rush_from) / length, 1.0)
	global_position = _leap_from + Vector2(_leap_way * done, -4.0 * attack.leap_height * done * (1.0 - done))
	velocity = Vector2.ZERO


func _landing(wanted: float) -> float:
	var reach := 0.0
	var half := stats.body_size.x * 0.5
	while reach < wanted:
		var spot := _leap_from + Vector2(facing * (reach + _FLOOR_STEP + half), -6.0)
		if not _world(spot, spot + Vector2(0.0, 14.0)) or _world(spot + Vector2(0.0, -30.0), spot):
			break
		reach += _FLOOR_STEP
	return minf(reach, wanted)


func _flash(color: Color, seconds: float) -> void:
	if _glow != null:
		_glow.kill()
	_visual.modulate = color
	_glow = create_tween()
	_glow.tween_property(_visual, "modulate", Color.WHITE, seconds)


func _on_struck(hit: AttackHit, damage: int, dir: int, point: Vector2) -> void:
	if mode == Mode.DEAD:
		return
	health = maxi(health - damage, 0)
	health_changed.emit()
	DamageLabel.pop(self, hit, damage, dir, point)
	_reaction.react(hit.element, [_body])
	_reaction.scratch(hit, dir * facing, point, [_body])
	_bleed(dir, point, 7 + int(5.0 * hit.knockback))
	_bar.visible = stats.rank != EnemyStats.Rank.BOSS
	_bar.show_part(float(health) / stats.health)
	is_awake = true
	_unseen = 0.0
	if health == 0:
		_die(hit, dir)
		return
	_flash(Color(2.2, 2.2, 2.2), 0.14)
	_poise_lost += damage
	if _is_leaping():
		return
	_push = dir * hit.push * _PUSH_FADE * stats.push_share
	if _poise_lost >= stats.poise:
		_stagger(hit)
	elif mode == Mode.REST:
		_start_hunt()


func _stagger(hit: AttackHit) -> void:
	mode = Mode.STAGGER
	_poise_lost = 0.0
	_left = stats.stagger_time
	_mark.hide()
	_face(_side())
	_body.play(&"hurt")
	velocity.y = minf(velocity.y, -hit.launch * stats.push_share)
	if hit.element.kind == SlashElement.Kind.ICE:
		_frozen_left = hit.element.react_time * 0.8 * stats.push_share


func _die(hit: AttackHit, dir: int) -> void:
	mode = Mode.DEAD
	_hurtbox.defeated = true
	_hurtbox.collision_layer = 0
	_frozen_left = 0.0
	_bar.hide()
	_mark.hide()
	_face(-dir)
	_body.play(&"die")
	_push = dir * (160.0 + 14.0 * hit.push) * stats.push_share
	velocity.y = -190.0 * stats.push_share - hit.launch * 0.4
	_bleed(dir, global_position + Vector2(0.0, -stats.body_size.y * 0.55), 34)
	_flash(Color(3.0, 3.0, 3.0), 0.2)
	var tween := create_tween()
	tween.tween_interval(_body.sheet.length(&"die") + 0.5)
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)


func _bleed(dir: int, point: Vector2, amount: int) -> void:
	var drops := _blood.duplicate() as CPUParticles2D
	drops.top_level = true
	drops.direction.x = absf(drops.direction.x) * dir
	drops.amount = amount
	drops.finished.connect(drops.queue_free)
	add_child(drops)
	drops.global_position = point
	drops.restart()
