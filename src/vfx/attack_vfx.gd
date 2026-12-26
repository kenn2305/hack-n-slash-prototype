class_name AttackVfx
extends VfxSpawner

const _SLASHES: Array[Shader] = [
	preload("res://src/vfx/elements/shaders/slash_wind.gdshader"),
	preload("res://src/vfx/elements/shaders/slash_water.gdshader"),
	preload("res://src/vfx/elements/shaders/slash_ice.gdshader"),
	preload("res://src/vfx/elements/shaders/slash_flame.gdshader"),
	preload("res://src/vfx/elements/shaders/slash_flame.gdshader"),
	preload("res://src/vfx/elements/shaders/slash_gale.gdshader"),
]
const _GLOW := preload("res://src/vfx/elements/shaders/slash_glow.gdshader")
const _GROUND_STRIP := preload("res://src/vfx/elements/shaders/ground_strip.gdshader")
const _STREAK := preload("res://src/vfx/elements/shaders/blink_streak.gdshader")
const _CLAW := preload("res://src/vfx/elements/shaders/slash_claw.gdshader")
const _RIFT := preload("res://src/vfx/elements/shaders/rift.gdshader")
const _VOID_CUT := preload("res://src/vfx/elements/shaders/void_cut.gdshader")
const _GUST := preload("res://src/vfx/elements/shaders/gale_gust.gdshader")
const _AFTERIMAGE := preload("res://src/vfx/elements/shaders/afterimage.gdshader")
const _CRYSTAL := preload("res://src/vfx/elements/shaders/crystal.gdshader")
const _CLOUD := preload("res://src/vfx/elements/shaders/cloud.gdshader")
const _SOFT_SMOKE := preload("res://src/vfx/elements/shaders/smoke_soft.gdshader")
const _SPARKLE := preload("res://src/vfx/elements/shaders/sparkle.gdshader")
const _FLAME := preload("res://src/vfx/elements/flame.gdshader")
const _GEYSER := preload("res://src/vfx/elements/geyser.gdshader")
const _LICK := preload("res://src/vfx/elements/shaders/lick.gdshader")
const _ICE := preload("res://src/vfx/elements/shaders/ice_crystal.gdshader")
const _SPECK := preload("res://src/vfx/elements/shaders/speck.gdshader")
const _SHARD := preload("res://src/vfx/elements/shaders/shard.gdshader")
const _WARP := preload("res://src/vfx/warp.gdshader")
const _ARC_MARGIN := 1.4
const _WHITE_PARTS := {
	&"white_color": Color.WHITE, &"cyan_color": Color(0.36, 0.96, 1.0), &"deep_color": Color(0.16, 0.72, 0.92), &"body_color": Color(0.36, 0.96, 1.0),
}
const _GHOST_DELAY := 0.034
const _STRIP_HEIGHT := 0.5
const _FLOOR_STEP := 0.25
const _GROUND_BELOW := 16.0

@export var front_offset := 0.7
@export var energy := 2.6
@export var light_energy := 5.0

@export_group("Blink")
@export var afterimage_count := 6
@export var afterimage_time := 0.32
@export var leap_images := 4
@export var streak_time := 0.34

@export_group("Gale")
@export var gust_length := 2.6
@export var gust_time := 0.24
@export var twister_rings := 4
@export var twister_height := 2.1

@export_group("Claw")
@export var claw_radius := 75.0
@export var claw_depth := 0.3
@export var cross_radius := 130.0
@export var cross_depth := 0.17
@export var rift_layer := 0.6
@export var path_rift_width := 5.5
@export var void_cut_time := 0.6
@export var path_sparks := 7

@export_group("Ice")
@export var spike_count := 9
@export var spike_height := 2.3
@export var spike_hold := 0.5
@export var splinter_count := 14

@export_group("Fire")
@export var second_flame_scale := 1.2
@export var second_flame_delay := 0.05

@export_group("Lava")
@export var eruption_delay := 0.06
@export var eruption_size := Vector2(1.3, 2.5)
@export var pool_radius := 1.7
@export var lava_reach := 3.6
@export var rocks_per_side := 4
@export var burn_time := 2.6
@export var flame_count := 7

var _erupt_at := Vector3.ZERO
var _spark: Speck
var _drop: Speck
var _shard: Speck
var _shard_long: Speck
var _rock_bit: Speck
var _cloud: Speck
var _smoke: Speck
var _lick: Speck
var _star: Speck
var _plus: Speck
var _ice := make_material(_ICE, {})
var _gem := make_material(_SHARD, {})
var _flame := make_material(_LICK, {})
var _splinter := make_material(_ICE, {&"cyan_color": Color.WHITE, &"deep_color": Color(0.7, 1.0, 1.0)})
var _rock := make_material(_CRYSTAL, {
	&"light_color": Color(0.14, 0.14, 0.18), &"shade_color": Color(0.025, 0.025, 0.035), &"base_color": Color(1.0, 0.5, 0.08), &"base_reach": 0.3,
})
var _shrink := curve([Vector2(0.0, 1.0), Vector2(1.0, 0.0)])
var _swell := curve([Vector2(0.0, 0.4), Vector2(0.35, 1.0), Vector2(1.0, 1.0)])

@onready var _player: Player = owner
@onready var _sprite: AnimatedSprite2D = $"../Visual/Sprite"


func _ready() -> void:
	_spark = Speck.new(Vector2(0.04, 0.26), make_material(_SPECK, {}))
	_drop = Speck.new(Vector2(0.19, 0.19), make_material(_SPECK, {&"round_shape": true}))
	_shard = Speck.new(Vector2(0.4, 0.45), _gem)
	_shard_long = Speck.new(Vector2(0.18, 0.5), _gem)
	_rock_bit = Speck.new(Vector2(0.18, 0.18), make_material(_SHARD, {&"body_color": Color(0.08, 0.08, 0.1), &"white_color": Color(1.0, 0.5, 0.08)}))
	_cloud = Speck.new(Vector2.ONE, make_material(_CLOUD, {}))
	_smoke = Speck.new(Vector2.ONE, make_material(_SOFT_SMOKE, {}))
	_lick = Speck.new(Vector2(0.8, 1.5), _flame)
	_star = Speck.new(Vector2(0.34, 0.34), make_material(_SPARKLE, {}))
	_plus = Speck.new(Vector2(0.17, 0.17), make_material(_SPARKLE, {&"plus": true}))
	_player.attack_swung.connect(_on_attack_swung)
	_player.attack_struck.connect(_on_attack_struck)
	_player.attack_landed.connect(_on_attack_landed)
	_player.slammed.connect(_on_slammed)
	_player.blinked.connect(_on_blinked)
	_player.leapt.connect(_on_leapt)
	_player.path_cut.connect(_on_path_cut)
	($"../StateMachine" as StateMachine).state_changed.connect(_on_state_changed)


func _on_attack_swung(weapon: Weapon, hit: AttackHit) -> void:
	if not hit.element.claw:
		return
	following = not _player.is_on_floor()
	_claw_swing(hit, _player.facing, hit == weapon.hits.back())
	following = false


func _on_attack_struck(weapon: Weapon, hit: AttackHit) -> void:
	if hit.element.has_own_effects():
		return
	var dir := _player.facing
	var element := hit.element
	if element.claw:
		return
	var at := to_units(_player.global_position)
	var middle := to_units(_player.global_position + Vector2(hit.center.x * dir, hit.center.y), front_offset)
	following = not _player.is_on_floor()
	_tint_parts(element)
	_slash(hit, dir)
	light(at + Vector3(1.2 * dir, 1.8, 1.6), element.mid_color, light_energy * 0.5 * element.power, element.slash_time)
	match element.kind:
		SlashElement.Kind.WIND:
			_wind_swing(hit, middle, dir)
		SlashElement.Kind.WATER:
			_water_spray(element, middle + Vector3(hit.radius / UNIT * 0.6 * dir, 0.0, 0.0), dir)
		SlashElement.Kind.ICE:
			if not following:
				_ice_path(element, at, dir, hit.ground_reach / UNIT)
		SlashElement.Kind.FIRE:
			_fire_swing(hit, middle, dir)
		SlashElement.Kind.LAVA:
			_erupt_at = at + Vector3(hit.radius / UNIT * 0.8 * dir, 0.0, 0.0)
			burst(_spark, middle, 26, _sparks(element, Vector2(dir, 0.35), 50.0, 7.0, 16.0))
			if not following:
				_erupt.call_deferred(element)
		SlashElement.Kind.GALE:
			_gale_swing(hit, middle, dir, hit == weapon.hits.back())
	following = false


func _on_attack_landed(weapon: Weapon, hit: AttackHit, point: Vector2) -> void:
	if hit.element.has_own_effects():
		return
	var dir := _player.facing
	var element := hit.element
	var at := to_units(point, 1.1)
	_tint_parts(element)
	light(at, element.mid_color, light_energy * element.power, 0.18)
	if element.claw:
		_claw_impact(hit, at, dir)
		return
	match element.kind:
		SlashElement.Kind.WIND:
			_wind_impact(element, at, dir)
		SlashElement.Kind.WATER:
			_ring(element, at, Vector2(1.5, 1.5), 0.4, 0.9, 0.42)
			_water_spray(element, at, dir)
		SlashElement.Kind.ICE:
			burst(_shard, at, 12, _shards(dir, 6.0, 15.0))
			burst(_shard_long, at, 6, _shards(dir, 6.0, 14.0))
		SlashElement.Kind.FIRE:
			burst(_spark, at, int(26.0 * element.power), _sparks(element, Vector2(dir, 0.3), 55.0, 5.0, 15.0))
			burst(_plus, at, int(9.0 * element.power), _floating(element, dir))
			burst(_lick, at, int(11.0 * element.power), _flames(element, Vector2(0.5 * dir, 0.4), 3.0, 8.0, 0.6 * element.power).merged({&"spread": 180.0}, true))
		SlashElement.Kind.LAVA:
			_erupt_at = to_units(Vector2(point.x + (hit.push + 13.0) * dir, _player.global_position.y))
			_warp(at, 2.6, 0.3)
		SlashElement.Kind.GALE:
			_gale_impact(element, at, dir, hit == weapon.hits.back())


func _tint_parts(element: SlashElement) -> void:
	var colors: Dictionary = _WHITE_PARTS
	if element.red:
		colors = _red_parts(element)
	for material: ShaderMaterial in [_ice, _gem, _flame]:
		for part: StringName in colors:
			material.set_shader_parameter(part, colors[part])
	for part: StringName in [&"core_color", &"mid_color", &"edge_color"]:
		_flame.set_shader_parameter(part, element.get(part))
	_splinter.set_shader_parameter(&"white_color", colors[&"white_color"])
	_splinter.set_shader_parameter(&"cyan_color", element.core_color if element.red else Color.WHITE)
	_splinter.set_shader_parameter(&"deep_color", element.mid_color if element.red else Color(0.7, 1.0, 1.0))
	_rock.set_shader_parameter(&"base_color", element.mid_color)
	(_rock_bit.material as ShaderMaterial).set_shader_parameter(&"white_color", element.mid_color)


func _on_state_changed(_from: StringName, to: StringName) -> void:
	if to in [&"Dodge", &"LedgeHang"]:
		leave_behind()


func _on_blinked(weapon: Weapon, hit: AttackHit, from: Vector2, to: Vector2) -> void:
	leave_behind()
	var element := hit.element
	var chest := Vector2(0.0, _player.stats.wall_check_height)
	var start := to_units(from - chest, front_offset)
	var end := to_units(to - chest, front_offset)
	var path := Vector2(end.x - start.x, end.y - start.y)
	var dir := 1 if path.x > 0.0 else -1
	var streak := _GUST if element.kind == SlashElement.Kind.GALE else _STREAK
	quad(make_material(streak, _look(element)), Transform2D(path.angle(), Vector2(1.0, dir), 0.0, Vector2.ZERO), Vector2(path.length() * 0.5, 0.85), (start + end) * 0.5 - Vector3(0.0, 0.0, 0.8), streak_time)
	_blink_puff(element, start, -dir)
	light(start, element.mid_color, light_energy * 0.6, 0.2)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i in afterimage_count:
		tween.tween_callback(afterimage.bind(element))
		tween.tween_interval(weapon.blink_time / afterimage_count)
	tween.tween_callback(_blink_arrive.bind(element, end, dir))


func _on_leapt(weapon: Weapon, hit: AttackHit) -> void:
	if hit.element.has_own_effects():
		return
	var element := hit.element
	_blink_puff(element, to_units(_player.global_position - Vector2(0.0, _player.stats.wall_check_height), front_offset), -_player.facing)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i in leap_images:
		tween.tween_interval(weapon.leap_time / (leap_images + 1.0))
		tween.tween_callback(afterimage.bind(element))


func _on_path_cut(weapon: Weapon, from: Vector2, to: Vector2) -> void:
	if weapon.path_hit.element.has_own_effects():
		return
	var element := weapon.path_hit.element
	var start := to_units(from)
	var end := to_units(to)
	var middle := (start + end) * 0.5
	var way := Vector2(end.x - start.x, end.y - start.y)
	var length := way.length() * UNIT
	if element.rift_time > 0.0:
		var size := Vector2.ONE * (length + 48.0)
		var angle := (to - from).angle()
		var look := _look(element).merged({
			&"dark_color": element.dark_color, &"size": size, &"reach": length * 0.5, &"wide": path_rift_width, &"angles": Vector2(angle, angle),
		})
		quad(make_material(_RIFT, look), Transform2D.IDENTITY, size * 0.5 / UNIT, Vector3(middle.x, middle.y, rift_layer), element.rift_time)
	else:
		var size := Vector2(length, 64.0)
		quad(make_material(_VOID_CUT, _look(element).merged({&"size": size})), Transform2D(way.angle(), Vector2.ZERO), size * 0.5 / UNIT, Vector3(middle.x, middle.y, front_offset), void_cut_time)
	for i in path_sparks:
		var at := start.lerp(end, (i + 0.5) / path_sparks) + Vector3(0.0, 0.0, front_offset)
		burst(_spark, at, 4, _sparks(element, way.normalized(), 24.0, 4.0, 16.0))
	light(middle + Vector3(0.0, 0.0, front_offset), element.mid_color, light_energy * 0.7, 0.3)


func _blink_puff(element: SlashElement, at: Vector3, dir: int) -> void:
	var feet := at - Vector3(0.0, _player.stats.wall_check_height / UNIT - 0.15, 0.0)
	burst(_cloud, feet, 8, _clouds(Vector2(dir, 0.25), 1.5, 6.0, 0.45, 0.7, 20.0).merged(_smoke_look(element), true))
	burst(_spark, at, 14, _sparks(element, Vector2(dir, 0.15), 35.0, 4.0, 13.0))
	if element.kind == SlashElement.Kind.FIRE:
		burst(_lick, at, 6, _flames(element, Vector2(dir, 0.4), 2.0, 5.0, 0.5))


func _blink_arrive(element: SlashElement, at: Vector3, dir: int) -> void:
	_blink_puff(element, at, dir)
	burst(_star, at + Vector3(0.3 * dir, 0.0, 0.2), 7, {
		&"lifetime": 0.35, &"spread": 180.0, &"gravity": Vector2.ZERO, &"emission_sphere_radius": 0.5, &"initial_velocity_min": 1.0, &"initial_velocity_max": 4.0,
		&"scale_amount_min": 0.5, &"scale_amount_max": 1.5, &"scale_amount_curve": _shrink, &"color": element.core_color,
	})
	light(at, element.mid_color, light_energy, 0.22)
	_sprite.modulate = Color(3.0, 3.0, 3.0)
	_sprite.create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.14)


func afterimage(element: SlashElement) -> void:
	var material := make_material(_AFTERIMAGE, {&"mid_color": element.mid_color, &"edge_color": element.edge_color})
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.sprite_frames.get_frame_texture(_sprite.animation, _sprite.frame)
	ghost.centered = _sprite.centered
	ghost.offset = _sprite.offset
	ghost.material = material
	_add(ghost, _sprite.global_transform, -0.1)
	ghost.hide()
	var tween := ghost.create_tween()
	tween.tween_interval(_GHOST_DELAY)
	tween.tween_callback(ghost.show)
	tween.tween_property(material, "shader_parameter/progress", 1.0, afterimage_time)
	tween.tween_callback(ghost.queue_free)


func _on_slammed(hit: AttackHit) -> void:
	var at := to_units(_player.global_position, front_offset) + Vector3(0.0, 0.2, 0.0)
	var size := hit.radius / _player.stats.slam_hit.radius
	var element := _player.weapon().hits[0].element
	for side: int in [-1, 1]:
		burst(_cloud, at + Vector3(0.4 * side, 0.0, 0.0), roundi(9 * size), _dyed(_clouds(Vector2(side, 0.22), 2.0, 9.0 * size, 0.5, 0.95, 16.0), element))


func _wind_swing(hit: AttackHit, at: Vector3, dir: int) -> void:
	var element := hit.element
	for i in 9:
		var angle := deg_to_rad(lerpf(hit.arc_from_degrees, hit.arc_to_degrees, (i + 0.5) / 9.0))
		var out := Vector2(cos(angle) * dir, sin(angle) * hit.squash)
		burst(_cloud, at + Vector3(out.x, out.y, 0.0) * hit.radius / UNIT * 1.02 - Vector3(0.0, 0.0, 0.25), 2, _dyed(_clouds(out + Vector2(-out.y, out.x) * dir * -0.5, 0.6, 2.2, 0.55, 0.75), element))
	burst(_spark, at, 10, _sparks(element, Vector2(dir, 0.08), 14.0, 12.0, 24.0))


func _wind_impact(element: SlashElement, at: Vector3, dir: int) -> void:
	_ring(element, at, Vector2(1.7, 0.95), 0.35 * dir, 0.8, 0.4)
	_ring(element, at + Vector3(0.0, 0.0, 0.05), Vector2(1.25, 1.35), -0.5 * dir, 0.75, 0.34)
	burst(_cloud, at - Vector3(0.0, 0.0, 0.3), 12, _dyed(_clouds(Vector2(0.6 * dir, 0.35), 1.5, 6.0, 0.6, 1.15, 100.0), element))
	burst(_spark, at, 14, _sparks(element, Vector2(dir, 0.2), 45.0, 9.0, 20.0))


func _claw_swing(hit: AttackHit, dir: int, last: bool) -> void:
	var element := hit.element
	var at := to_units(_player.global_position + Vector2(hit.center.x * dir, hit.center.y), front_offset)
	var feet := to_units(_player.global_position, front_offset)
	for path in hit.claw_paths:
		var look := _look(element).merged({&"dark_color": element.dark_color})
		var crossed := hit.claw_paths.size() > 1
		var center := ClawMesh.center_of(path, cross_radius if crossed else claw_radius)
		shape(ClawMesh.build(path, center, UNIT, cross_depth if crossed else claw_depth), make_material(_CLAW, look), Transform2D(0.0, Vector2(dir, 1.0), 0.0, Vector2.ZERO), feet, element.slash_time)
	for degrees in hit.claw_angles:
		var angle := deg_to_rad(degrees)
		var way := Vector2(cos(angle) * dir, sin(angle))
		burst(_spark, at, 16 if last else 8, _sparks(element, way, 16.0, 10.0, 24.0).merged({&"emission_sphere_radius": 0.9}, true))
		burst(_drop, at, 10 if last else 5, _floating(element, dir).merged({&"direction": way, &"initial_velocity_max": 4.0, &"scale_amount_max": 0.9}, true))
	light(at, element.mid_color, light_energy * (0.9 if last else 0.5), element.slash_time)


func _claw_impact(hit: AttackHit, at: Vector3, dir: int) -> void:
	var element := hit.element
	for degrees in hit.claw_angles:
		var angle := deg_to_rad(degrees)
		burst(_spark, at, int(10.0 + 8.0 * hit.knockback), _sparks(element, Vector2(cos(angle) * dir, sin(angle)), 26.0, 8.0, 22.0).merged({&"lifetime": 0.35}, true))
	burst(_drop, at, int(5.0 * hit.knockback), _floating(element, dir))


func _gale_swing(hit: AttackHit, at: Vector3, dir: int, last: bool) -> void:
	var element := hit.element
	var reach := gust_length * (1.5 if last else 1.0)
	var front := at + Vector3(reach * 0.55 * dir, 0.0, -0.05)
	quad(make_material(_GUST, _look(element)), Transform2D(0.0, Vector2(dir, 1.0), 0.0, Vector2.ZERO), Vector2(reach, 1.0 if last else 0.6), front, gust_time)
	burst(_spark, at, 18 if last else 9, _sparks(element, Vector2(dir, 0.05), 12.0, 16.0, 30.0).merged({&"lifetime": 0.3}, true))
	if not last:
		return
	var cross := hit.duplicate() as AttackHit
	cross.arc_from_degrees = hit.arc_to_degrees
	cross.arc_to_degrees = hit.arc_from_degrees
	cross.squash = hit.squash * 0.55
	cross.tilt_degrees = 24.0
	_slash(cross, dir, 1.15, 0.04)


func _gale_impact(element: SlashElement, at: Vector3, dir: int, last: bool) -> void:
	_ring(element, at, Vector2(1.5, 0.6), 0.45 * dir, 0.7, 0.26)
	burst(_spark, at, 26 if last else 12, _sparks(element, Vector2(dir, 0.15), 40.0, 10.0, 24.0).merged({&"lifetime": 0.35}, true))
	if not last:
		return
	for i in twister_rings:
		var level := float(i) / maxi(twister_rings - 1, 1)
		var size := lerpf(0.65, 1.7, level)
		var spot := at + Vector3(0.25 * dir * level, twister_height * (level - 0.45), 0.02 * i)
		_ring(element, spot, Vector2(size, size * 0.34), 0.14 * dir, 0.8, 0.42, 0.025 * i)


func _dyed(options: Dictionary, element: SlashElement) -> Dictionary:
	return options.merged(_smoke_look(element), true) if element.red else options


func _smoke_look(element: SlashElement) -> Dictionary:
	var color := element.smoke_color
	return {&"color_ramp": ramp([color, Color(color.darkened(0.15), 0.8), Color(color.darkened(0.3), 0.0)])}


func _water_spray(element: SlashElement, at: Vector3, dir: int) -> void:
	burst(_drop, at, 34, {
		&"lifetime": 0.6, &"particle_flag_align_y": true, &"direction": Vector2(dir, 0.5), &"spread": 60.0, &"emission_sphere_radius": 0.7,
		&"gravity": Vector2(0.0, -16.0), &"initial_velocity_min": 3.0, &"initial_velocity_max": 11.0,
		&"scale_amount_min": 0.15, &"scale_amount_max": 0.75, &"scale_amount_curve": _shrink, &"color_ramp": _ramp(element),
	})


func _ice_path(element: SlashElement, at: Vector3, dir: int, length: float) -> void:
	var spike_reach := length - 1.2
	var edge := _floor_reach(Vector2(at.x, at.y), dir, length)
	for i in spike_count:
		var t := float(i) / (spike_count - 1)
		var spot := at + Vector3((0.8 + spike_reach * t) * dir, 0.0, randf_range(-0.8, 0.8))
		if absf(spot.x - at.x) > edge:
			break
		var height := spike_height * lerpf(0.35, 1.0, t) * randf_range(0.8, 1.15)
		var lean := lerpf(0.2, 0.55, t) * dir
		_spike(_ice, spot, lean, height, height * 0.15, 0.02 * i, spike_hold)
		for extra in 1 + i % 2:
			var beside := spot + Vector3(randf_range(-0.32, 0.12) * dir, 0.0, randf_range(-0.3, 0.3))
			_spike(_ice, beside, lean + randf_range(-0.16, 0.12), height * randf_range(0.45, 0.85), height * 0.11, 0.02 * i + 0.02, spike_hold)
	for i in splinter_count:
		var t := (i + randf()) / splinter_count
		var spot := at + Vector3((0.5 + (spike_reach + 0.6) * t) * dir, 0.05, randf_range(0.2, 1.2))
		if absf(spot.x - at.x) > edge:
			break
		var side := 1.0 if randf() < 0.65 else -1.0
		_spike(_splinter, spot, randf_range(1.2, 1.5) * side * dir, randf_range(0.7, 1.4), 0.05, 0.02 * t * spike_count, spike_hold * 0.7)
	var middle := at + Vector3((0.8 + spike_reach * 0.6) * dir, 0.6, -0.5)
	_ground_strip(element, at + Vector3(0.3 * dir, 0.0, 0.0), 0.0 if dir > 0 else length, length if dir > 0 else 0.0, 0.95, {&"origin": -dir, &"open_time": 0.25})
	burst(_smoke, middle, 14, _smokes(element.smoke_color if element.red else Color(0.72, 0.76, 0.82), Vector2(-0.3 * dir, 1.0), spike_reach * 0.4))
	burst(_star, middle + Vector3(0.0, 0.5, 1.2), 14, {
		&"lifetime": 0.9, &"explosiveness": 0.6, &"emission_shape": CPUParticles2D.EMISSION_SHAPE_RECTANGLE, &"emission_rect_extents": Vector2(spike_reach * 0.5, 0.7),
		&"direction": Vector2(0.0, 1.0), &"spread": 40.0, &"gravity": Vector2.ZERO, &"initial_velocity_min": 0.2, &"initial_velocity_max": 1.1,
		&"scale_amount_min": 0.35, &"scale_amount_max": 1.2, &"scale_amount_curve": _shrink, &"color": element.core_color if element.red else Color.WHITE,
	})
	burst(_shard, at + Vector3((0.6 + spike_reach * 0.8) * dir, 1.2, 0.4), 16, _shards(dir, 5.0, 14.0))


func _spike(material: Material, at: Vector3, lean: float, height: float, radius: float, delay: float, hold: float) -> void:
	grow(material, lean, at, Vector2(radius, height), signf(lean), delay, hold)


func _fire_swing(hit: AttackHit, at: Vector3, dir: int) -> void:
	var element := hit.element
	var front := at + Vector3(hit.radius / UNIT * 0.75 * dir, 0.0, 0.0)
	burst(_spark, front, int(24.0 * element.power), _sparks(element, Vector2(dir, 0.3), 45.0, 4.0, 14.0).merged({&"lifetime": 0.8, &"emission_sphere_radius": hit.radius / UNIT * 0.5}, true))
	burst(_plus, front, int(6.0 * element.power), _floating(element, dir))
	if element.power < 1.3:
		return
	_slash(hit, dir, second_flame_scale, second_flame_delay)
	burst(_lick, front, 9, _flames(element, Vector2(dir, 0.5), 3.0, 8.0, 0.8))
	_warp(front, 2.4, 0.3)


func _erupt(element: SlashElement) -> void:
	var below := _ground_under(to_pixels(Vector2(_erupt_at.x, 0.0)).x)
	if below == Vector2.INF:
		return
	var ground := to_units(below)
	var look := _look(element)
	_ground_strip(element, ground, lava_reach, lava_reach, burn_time, {&"molten": true, &"depth": 0.24, &"open_time": 0.08})
	light(ground + Vector3(0.0, 0.8, 1.5), element.mid_color, light_energy * 2.0, burn_time, 8.0)
	await get_tree().create_timer(eruption_delay, true, false, false).timeout
	for i in 2:
		var size := eruption_size * (1.0 - 0.25 * i)
		quad(make_material(_GEYSER, _look(element)), Transform2D.IDENTITY, size, ground + Vector3(i * 0.5 - 0.15, size.y, 0.6 - i * 0.9), 0.75, 0.04 * i)
	burst(_drop, ground + Vector3(0.0, 0.4, 0.3), 34, {
		&"lifetime": 0.9, &"direction": Vector2(0.0, 1.0), &"spread": 26.0, &"emission_sphere_radius": 0.5, &"gravity": Vector2(0.0, -28.0),
		&"initial_velocity_min": 8.0, &"initial_velocity_max": 18.0, &"scale_amount_min": 0.7, &"scale_amount_max": 2.0, &"scale_amount_curve": _shrink, &"color_ramp": _ramp(element),
	})
	burst(_smoke, ground + Vector3(0.0, 1.0, -0.6), 12, _smokes(element.smoke_color if element.red else Color(0.3, 0.24, 0.24), Vector2(0.0, 1.0), 1.2))
	for side: int in [-1, 1]:
		_rock_line(element, ground, side)
	_burning_ground(look, ground)


func _ground_strip(element: SlashElement, at: Vector3, left: float, right: float, time: float, values: Dictionary) -> void:
	var floor_y := at.y
	var from := at.x - _floor_reach(Vector2(at.x, floor_y), -1, left)
	var to := at.x + _floor_reach(Vector2(at.x, floor_y), 1, right)
	if to - from < _FLOOR_STEP:
		return
	var extents := Vector2((to - from) * 0.5, _STRIP_HEIGHT)
	var material := make_material(_GROUND_STRIP, _look(element).merged({&"extents": extents}).merged(values, true))
	quad(material, Transform2D.IDENTITY, extents, Vector3((from + to) * 0.5, floor_y, 0.1), time)


func _ground_under(x: float) -> Vector2:
	var y := _player.global_position.y
	var ground := _player.ray(Vector2(x, y - 10.0), Vector2(x, y + _GROUND_BELOW))
	return Vector2.INF if ground.is_empty() else ground.position


func _floor_reach(at: Vector2, dir: int, length: float) -> float:
	return _player.floor_reach(to_pixels(at), dir, length * UNIT) / UNIT


func _rock_line(element: SlashElement, ground: Vector3, side: int) -> void:
	var edge := _floor_reach(Vector2(ground.x, ground.y), side, lava_reach + 0.2)
	for i in rocks_per_side:
		var spot := ground + Vector3(side * (1.3 + 0.75 * i), 0.0, randf_range(-0.9, 0.7))
		if absf(spot.x - ground.x) > edge:
			break
		var delay := 0.05 + 0.045 * i
		_spike(_rock, spot, side * randf_range(0.05, 0.45), randf_range(0.9, 1.7), randf_range(0.13, 0.2), delay, 1.1)
		burst(_rock_bit, spot + Vector3(0.0, 0.2, 0.2), 5, _shards(side, 3.0, 8.0))
		burst(_drop, spot + Vector3(0.0, 0.2, 0.3), 10, {
			&"lifetime": 0.8, &"explosiveness": 0.7, &"direction": Vector2(0.2 * side, 1.0), &"spread": 35.0, &"gravity": Vector2(0.0, -9.0), &"emission_sphere_radius": 0.35,
			&"initial_velocity_min": 1.5, &"initial_velocity_max": 5.5, &"scale_amount_min": 0.4, &"scale_amount_max": 1.1, &"scale_amount_curve": _shrink, &"color_ramp": _ramp(element),
		})


func _burning_ground(look: Dictionary, ground: Vector3) -> void:
	for i in flame_count:
		var side := (i + 0.5) / flame_count * 2.0 - 1.0
		var height := randf_range(0.55, 0.95) * (1.25 - absf(side) * 0.6)
		var spot := ground + Vector3(side * pool_radius * 0.8, height, randf_range(-0.7, 0.9))
		quad(make_material(_FLAME, look.merged({&"seed": randf() * 50.0}, true)), Transform2D.IDENTITY, Vector2(height * 0.62, height), spot, burn_time * randf_range(0.75, 1.05), 0.12 + randf() * 0.12)


func _slash(hit: AttackHit, dir: int, size := 1.0, delay := 0.0) -> void:
	var element := hit.element
	var turn := Transform2D(0.0, Vector2(dir, 1.0), 0.0, Vector2.ZERO) * Transform2D(deg_to_rad(hit.tilt_degrees), Vector2.ZERO)
	var extents := Vector2(hit.radius, hit.radius * hit.squash) / UNIT * _ARC_MARGIN * size
	var lift := hit.radius * hit.squash * (size - 1.0)
	var at := to_units(_player.global_position + Vector2(hit.center.x * dir, hit.center.y - lift), front_offset - (0.1 if delay > 0.0 else 0.0))
	var arc := {&"arc_from": deg_to_rad(hit.arc_from_degrees), &"arc_to": deg_to_rad(hit.arc_to_degrees), &"width": hit.width}
	quad(make_material(_SLASHES[element.kind], _look(element).merged(arc)), turn, extents, at, element.slash_time, delay)
	var halo := arc.merged({&"color": element.mid_color, &"strength": element.glow_strength})
	quad(make_material(_GLOW, halo), turn, extents, at - Vector3(0.0, 0.0, 0.1), element.slash_time, delay)


func _ring(element: SlashElement, at: Vector3, extents: Vector2, angle: float, width: float, time: float, delay := 0.0) -> void:
	var start := randf() * TAU
	var arc := {&"arc_from": start, &"arc_to": start - TAU * 0.93, &"width": width * 0.5}
	quad(make_material(_SLASHES[element.kind], _look(element).merged(arc)), Transform2D(angle, Vector2.ZERO), extents * _ARC_MARGIN, at, time, delay)


func _look(element: SlashElement) -> Dictionary:
	var look := {&"core_color": element.core_color, &"mid_color": element.mid_color, &"edge_color": element.edge_color, &"energy": energy, &"seed": randf() * 50.0}
	return look.merged({&"blade_color": element.core_color}) if element.red else look


func _ramp(element: SlashElement) -> Gradient:
	var colors := ramp([element.core_color, element.mid_color, element.edge_color])
	if element.claw:
		colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	return colors


func _warp(at: Vector3, size: float, time: float) -> void:
	var material := make_material(_WARP, {})
	quad(material, Transform2D.IDENTITY, Vector2.ONE * size, at, time)


func _sparks(element: SlashElement, direction: Vector2, spread: float, slow: float, fast: float) -> Dictionary:
	return {
		&"lifetime": 0.5, &"particle_flag_align_y": true, &"direction": direction, &"spread": spread, &"emission_sphere_radius": 0.5,
		&"gravity": Vector2(0.0, -5.0), &"initial_velocity_min": slow, &"initial_velocity_max": fast, &"damping_min": 6.0, &"damping_max": 14.0,
		&"scale_amount_min": 0.3, &"scale_amount_max": 1.1, &"scale_amount_curve": _shrink, &"color_ramp": _ramp(element),
	}


func _floating(element: SlashElement, dir: int) -> Dictionary:
	return _sparks(element, Vector2(dir, 0.4), 70.0, 1.5, 6.0).merged({
		&"lifetime": 0.9, &"particle_flag_align_y": false, &"gravity": Vector2(0.0, 1.5), &"emission_sphere_radius": 1.1, &"scale_amount_min": 0.5, &"scale_amount_max": 1.4,
	}, true)


func _shards(dir: int, slow: float, fast: float) -> Dictionary:
	return {
		&"lifetime": 0.85, &"direction": Vector2(0.9 * dir, 0.8), &"spread": 32.0, &"gravity": Vector2(0.0, -15.0), &"emission_sphere_radius": 0.5,
		&"initial_velocity_min": slow, &"initial_velocity_max": fast, &"particle_flag_align_y": true,
		&"scale_amount_min": 0.35, &"scale_amount_max": 1.35, &"scale_amount_curve": _shrink,
	}


func _clouds(direction: Vector2, slow: float, fast: float, time: float, size: float, spread := 30.0) -> Dictionary:
	return {
		&"lifetime": time, &"direction": direction, &"spread": spread, &"gravity": Vector2(0.0, 0.8), &"emission_sphere_radius": 0.25,
		&"initial_velocity_min": slow, &"initial_velocity_max": fast, &"damping_min": fast, &"damping_max": fast * 2.0,
		&"scale_amount_min": 0.4 * size, &"scale_amount_max": 1.05 * size, &"scale_amount_curve": _swell,
		&"color_ramp": ramp([Color(0.42, 0.42, 0.47), Color(0.36, 0.36, 0.41, 0.8), Color(0.28, 0.28, 0.33, 0.0)]),
	}


func _smokes(color: Color, direction: Vector2, width: float) -> Dictionary:
	return {
		&"lifetime": 1.2, &"explosiveness": 0.7, &"direction": direction, &"spread": 30.0, &"gravity": Vector2(0.0, 0.8),
		&"emission_shape": CPUParticles2D.EMISSION_SHAPE_RECTANGLE, &"emission_rect_extents": Vector2(width, 0.3),
		&"initial_velocity_min": 0.4, &"initial_velocity_max": 1.8, &"scale_amount_min": 0.9, &"scale_amount_max": 2.0, &"scale_amount_curve": _swell,
		&"color_ramp": ramp([Color(color, 0.0), color, Color(color, 0.5), Color(color, 0.0)]),
	}


func _flames(element: SlashElement, direction: Vector2, slow: float, fast: float, size: float) -> Dictionary:
	return {
		&"lifetime": 0.5, &"direction": direction, &"spread": 60.0, &"gravity": Vector2(0.0, 4.0), &"emission_sphere_radius": 0.3, &"particle_flag_align_y": true,
		&"initial_velocity_min": slow, &"initial_velocity_max": fast, &"damping_min": fast, &"damping_max": fast * 2.0,
		&"scale_amount_min": 0.8 * size, &"scale_amount_max": 2.0 * size, &"scale_amount_curve": _swell,
		&"color_ramp": ramp([Color.WHITE, Color(Color.WHITE, 0.8), Color(Color.WHITE, 0.0)]),
	}
