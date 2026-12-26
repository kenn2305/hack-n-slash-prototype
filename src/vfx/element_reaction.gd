class_name ElementReaction
extends VfxSpawner

const _BODY := preload("res://src/vfx/elements/shaders/body_element.gdshader")
const _FLAME := preload("res://src/vfx/elements/flame.gdshader")
const _WOUND := preload("res://src/vfx/elements/shaders/claw_wound.gdshader")
const _BURST := preload("res://src/vfx/elements/shaders/claw_burst.gdshader")
const _SPECK := preload("res://src/vfx/elements/shaders/speck.gdshader")
const _SHARD := preload("res://src/vfx/elements/shaders/shard.gdshader")
const _ICE := preload("res://src/vfx/elements/shaders/ice_crystal.gdshader")
const _SMOKE := preload("res://src/vfx/elements/shaders/smoke_soft.gdshader")

const _ICE_PARTS := {&"white_color": Color.WHITE, &"cyan_color": Color(0.36, 0.96, 1.0), &"deep_color": Color(0.16, 0.72, 0.92), &"body_color": Color(0.36, 0.96, 1.0)}

@export var body_height := 2.6
@export var body_radius := 0.5
@export var wound_time := 0.9
@export var burst_gap := 0.09
@export var burst_size := 1.15
@export var burst_db := -13.0
@export var burn_db := -10.0
@export var shatter_db := -4.0

var _drop: Speck
var _smoke: Speck
var _shard: Speck
var _covers: Array[Sprite2D] = []
var _ice := make_material(_ICE, {})
var _gem := make_material(_SHARD, {})
var _shrink := curve([Vector2(0.0, 1.0), Vector2(1.0, 0.0)])
var _body_tween: Tween
var _sounds := SoundPool.new()
var _bursts := VfxSpawner.new()
var _next_burst := 0.0


func _ready() -> void:
	attached = true
	_sounds.voices = 3
	add_child(_sounds)
	_bursts.attached = true
	add_child(_bursts)
	_drop = Speck.new(Vector2(0.12, 0.16), make_material(_SPECK, {&"energy": 1.8, &"round_shape": true}))
	_smoke = Speck.new(Vector2.ONE, make_material(_SMOKE, {}))
	_shard = Speck.new(Vector2(0.38, 0.42), _gem)


func _process(delta: float) -> void:
	_next_burst = maxf(_next_burst - delta, 0.0)


func react(element: SlashElement, sprites: Array[Sprite2D]) -> void:
	for child in get_children():
		if child != _sounds and child != _bursts:
			child.queue_free()
	if not element.has_own_effects():
		_cover_body(element, sprites)
	match element.kind:
		SlashElement.Kind.WATER:
			_drip(element, 26, 0.05)
		SlashElement.Kind.ICE:
			_freeze(element)
		SlashElement.Kind.FIRE:
			_burn(element, int(5.0 * element.power))
		SlashElement.Kind.LAVA:
			_burn(element, 8)
			_drip(element, 18, 0.4)
		SlashElement.Kind.BOLT:
			var area := Vector2(body_radius * 1.7, body_height * 0.8) * UNIT
			var ticks := element.react_time * KickShapes.FPS
			var marks: Node2D = KickShards.Marks.new(element, area, ticks) if element.dark_color.v < 0.5 else KickShapes.Wisps.new(element, area, ticks)
			marks.position = Vector2(0.0, -body_height * 0.5 * UNIT)
			add_child(marks)


func scratch(hit: AttackHit, dir: int, point: Vector2, sprites: Array[Sprite2D]) -> void:
	for sprite in sprites:
		var area := sprite.get_rect()
		for degrees in hit.claw_angles:
			var angle := deg_to_rad(degrees)
			var spot := sprite.to_local(point + Vector2(randf_range(-4.0, 6.0) * dir, randf_range(-8.0, 8.0)))
			var wound := make_material(_WOUND, _look(hit.element).merged({
				&"center": (spot - area.position) / area.size, &"size": area.size, &"angle": angle if dir > 0 else PI - angle,
				&"reach": hit.radius * 0.5, &"seed": randf() * 50.0,
			}))
			var layer := Sprite2D.new()
			layer.texture = sprite.texture
			layer.material = wound
			layer.z_index = 1
			sprite.add_child(layer)
			var time := wound_time
			var tween := layer.create_tween()
			if hit.element.burst_delay > 0.0:
				wound.set_shader_parameter(&"fuse", true)
				time = maxf(hit.element.burst_delay, _next_burst + burst_gap)
				_next_burst = time
			tween.tween_property(wound, "shader_parameter/progress", 1.0, time)
			if hit.element.burst_delay > 0.0:
				tween.tween_callback(_explode.bind(hit.element, sprite, spot, angle if dir > 0 else PI - angle))
			tween.tween_callback(layer.queue_free)


func _explode(element: SlashElement, sprite: Sprite2D, spot: Vector2, angle: float) -> void:
	var at := to_units(to_local(sprite.to_global(spot)), 0.9)
	var look := _look(element).merged({&"angle": -angle, &"seed": randf() * 50.0})
	_bursts.quad(make_material(_BURST, look), Transform2D.IDENTITY, Vector2.ONE * burst_size, at, 0.28)
	_bursts.light(at, element.mid_color, 2.0, 0.16, 3.0)
	_bursts.burst(_drop, at, 9, {
		&"lifetime": 0.45, &"direction": Vector2(cos(angle), sin(angle)), &"spread": 180.0, &"gravity": Vector2(0.0, -6.0), &"emission_sphere_radius": 0.2,
		&"initial_velocity_min": 3.0, &"initial_velocity_max": 9.0, &"damping_min": 6.0, &"damping_max": 12.0, &"scale_amount_curve": _shrink,
		&"scale_amount_min": 0.5, &"scale_amount_max": 1.2, &"color": element.core_color,
	})
	_sounds.play(element.react_sound, burst_db)


func _cover_body(element: SlashElement, sprites: Array[Sprite2D]) -> void:
	if _body_tween != null:
		_body_tween.kill()
	_uncover()
	var style := SlashElement.Kind.WIND if element.kind == SlashElement.Kind.GALE else element.kind
	var cover := make_material(_BODY, _look(element).merged({&"style": int(style)}))
	for sprite in sprites:
		var layer := Sprite2D.new()
		layer.texture = sprite.texture
		layer.material = cover
		sprite.add_child(layer)
		_covers.append(layer)
	_body_tween = create_tween()
	_body_tween.tween_property(cover, "shader_parameter/progress", 1.0, element.react_time)
	_body_tween.tween_callback(_uncover)


func _uncover() -> void:
	for layer in _covers:
		layer.queue_free()
	_covers.clear()


func _drip(element: SlashElement, count: int, delay_share: float) -> void:
	burst(_drop, Vector3(0.0, body_height * 0.55, 0.15), count, {
		&"lifetime": 0.65, &"explosiveness": delay_share, &"emission_shape": CPUParticles2D.EMISSION_SHAPE_RECTANGLE,
		&"emission_rect_extents": Vector2(body_radius * 1.3, body_height * 0.32), &"direction": Vector2(0.0, -1.0), &"spread": 8.0,
		&"gravity": Vector2(0.0, -13.0), &"initial_velocity_min": 0.0, &"initial_velocity_max": 0.8, &"local_coords": false,
		&"scale_amount_min": 0.5, &"scale_amount_max": 1.3, &"color_ramp": ramp([element.core_color, element.mid_color, element.edge_color]),
	})


func _freeze(element: SlashElement) -> void:
	for material: ShaderMaterial in [_ice, _gem]:
		for part: StringName in _ICE_PARTS:
			material.set_shader_parameter(part, _red_parts(element)[part] if element.red else _ICE_PARTS[part])
	var hold := element.react_time * 0.72
	for i in 13:
		var angle := i * 2.4
		var side := cos(angle)
		var level := (i + 0.5) / 13.0
		var at := Vector3(side * body_radius * 0.75, body_height * (0.05 + 0.85 * level), sin(angle) * body_radius * 0.5 + 0.15)
		var height := randf_range(0.55, 1.05) * (1.2 - level * 0.6)
		grow(_ice, signf(side) * randf_range(0.5, 1.25), at, Vector2(height * 0.16, height), signf(side), 0.012 * i, hold - 0.012 * i)
	var chips := func() -> void:
		_sounds.play(element.react_sound, shatter_db)
		burst(_shard, Vector3(0.0, body_height * 0.5, 0.3), 20, {
			&"lifetime": 0.8, &"emission_shape": CPUParticles2D.EMISSION_SHAPE_RECTANGLE, &"emission_rect_extents": Vector2(body_radius, body_height * 0.35),
			&"direction": Vector2(0.0, 0.7), &"spread": 85.0, &"gravity": Vector2(0.0, -18.0), &"local_coords": false,
			&"initial_velocity_min": 2.5, &"initial_velocity_max": 8.0, &"particle_flag_align_y": true,
			&"scale_amount_min": 0.4, &"scale_amount_max": 1.3, &"scale_amount_curve": _shrink,
		})
	_body_tween.parallel().tween_callback(chips).set_delay(hold + 0.12)


func _burn(element: SlashElement, count: int) -> void:
	_sounds.play(element.react_sound, burn_db, element.react_time * 0.8)
	for i in count:
		var level := (i + 0.5) / count
		var height := randf_range(0.4, 0.62) * (0.8 + 0.25 * element.power)
		var at := Vector3(randf_range(-1.0, 1.0) * body_radius, body_height * (0.12 + 0.75 * level) + height * 0.6, randf_range(0.3, 0.55))
		var look := _look(element).merged({&"seed": randf() * 50.0, &"energy": 2.2})
		quad(make_material(_FLAME, look), Transform2D.IDENTITY, Vector2(height * 0.7, height), at, element.react_time * randf_range(0.7, 1.0), 0.03 * i)
	burst(_smoke, Vector3(0.0, body_height * 0.8, -0.2), int(6.0 * element.power), {
		&"lifetime": 1.1, &"explosiveness": 0.1, &"direction": Vector2(0.0, 1.0), &"spread": 18.0, &"gravity": Vector2(0.0, 1.5), &"emission_sphere_radius": body_radius,
		&"initial_velocity_min": 0.6, &"initial_velocity_max": 1.8, &"scale_amount_min": 0.7, &"scale_amount_max": 1.5, &"local_coords": false,
		&"color_ramp": ramp([Color(0.22, 0.17, 0.16, 0.0), Color(0.2, 0.16, 0.16, 1.0), Color(0.15, 0.13, 0.14, 0.0)]),
	})


func _look(element: SlashElement) -> Dictionary:
	var look := {&"core_color": element.core_color, &"mid_color": element.mid_color, &"edge_color": element.edge_color}
	return look.merged({&"frost_color": element.core_color}) if element.red else look
