class_name VfxSpawner
extends Node2D

const UNIT := 32.0
const _LAYERS_PER_UNIT := 10.0
const _LIGHT_TEXTURE := preload("res://src/vfx/light.tres")
const _LENGTHS: Array[StringName] = [&"emission_sphere_radius", &"initial_velocity_min", &"initial_velocity_max", &"damping_min", &"damping_max"]

var attached := false
var following := false

var _followers: Array[Node2D] = []


class Speck:
	var texture: Texture2D
	var material: Material

	func _init(size: Vector2, look: Material) -> void:
		var pixels := Vector2i((size * UNIT).round().max(Vector2.ONE))
		var image := Image.create(pixels.x, pixels.y, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		texture = ImageTexture.create_from_image(image)
		material = look


static func to_units(pixels: Vector2, layer := 0.0) -> Vector3:
	return Vector3(pixels.x / UNIT, -pixels.y / UNIT, layer)


static func to_pixels(units: Vector2) -> Vector2:
	return Vector2(units.x, -units.y) * UNIT


func make_material(shader: Shader, values: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	for key: StringName in values:
		material.set_shader_parameter(key, values[key])
	material.set_shader_parameter(&"progress", 0.0)
	return material


func _red_parts(element: SlashElement) -> Dictionary:
	return {
		&"white_color": element.core_color, &"cyan_color": element.mid_color, &"deep_color": element.edge_color, &"body_color": element.mid_color,
		&"core_color": element.core_color, &"mid_color": element.mid_color, &"edge_color": element.edge_color,
	}


func quad(material: ShaderMaterial, turn: Transform2D, extents: Vector2, at: Vector3, time: float, delay := 0.0) -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2.0, 2.0)
	shape(mesh, material, turn * Transform2D(0.0, extents, 0.0, Vector2.ZERO), at, time, delay)


func shape(mesh: Mesh, material: ShaderMaterial, turn: Transform2D, at: Vector3, time: float, delay := 0.0) -> void:
	var node := MeshInstance2D.new()
	node.mesh = mesh
	node.material = material
	place(node, turn, at)
	var tween := node.create_tween()
	if delay > 0.0:
		node.hide()
		tween.tween_interval(delay)
		tween.tween_callback(node.show)
	tween.tween_property(material, "shader_parameter/progress", 1.0, time)
	tween.tween_callback(node.queue_free)


func light(at: Vector3, color: Color, strength: float, time: float, reach := 7.0) -> void:
	var node := PointLight2D.new()
	node.texture = _LIGHT_TEXTURE
	node.color = color
	node.energy = strength * 0.3
	node.height = 24.0
	node.texture_scale = reach * UNIT * 2.0 / _LIGHT_TEXTURE.get_width()
	_add(node, Transform2D(0.0, to_pixels(Vector2(at.x, at.y))), at.z)
	var tween := node.create_tween()
	tween.tween_property(node, "energy", 0.0, time)
	tween.tween_callback(node.queue_free)


func burst(speck: Speck, at: Vector3, count: int, options: Dictionary) -> void:
	var node := CPUParticles2D.new()
	node.texture = speck.texture
	node.material = speck.material
	node.emitting = false
	node.one_shot = true
	node.explosiveness = 0.95
	node.amount = maxi(count, 1)
	node.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	for key: StringName in options:
		var value: Variant = options[key]
		if key in _LENGTHS:
			value *= UNIT
		elif key == &"gravity" or key == &"direction":
			value = to_pixels(value)
		elif key == &"emission_rect_extents":
			value *= UNIT
		node.set(key, value)
	_add(node, Transform2D(0.0, to_pixels(Vector2(at.x, at.y))), at.z)
	node.finished.connect(node.queue_free)
	node.emitting = true


func place(node: Node2D, turn: Transform2D, at: Vector3) -> void:
	_add(node, _on_screen(turn, Vector2(at.x, at.y)), at.z)


func _add(node: Node2D, screen: Transform2D, layer: float) -> void:
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.z_index = clampi(roundi(layer * _LAYERS_PER_UNIT), -60, 60)
	if following:
		_add_follower(node, global_transform.affine_inverse() * screen)
		return
	node.top_level = not attached
	node.transform = screen
	add_child(node)


func _add_follower(node: Node2D, place_here: Transform2D) -> void:
	var holder := Node2D.new()
	holder.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	holder.transform = place_here
	if node is CPUParticles2D:
		node.local_coords = true
	node.tree_exited.connect(holder.queue_free)
	holder.tree_exiting.connect(_followers.erase.bind(holder))
	_followers.append(holder)
	add_child(holder)
	holder.add_child(node)


func leave_behind() -> void:
	for node in _followers:
		var screen := node.global_transform
		node.top_level = true
		node.transform = screen


func grow(material: Material, lean: float, at: Vector3, size: Vector2, bend_dir: float, delay: float, hold: float) -> void:
	var node := MeshInstance2D.new()
	node.mesh = CrystalMesh.spike(size.y, size.x, bend_dir)
	node.material = material
	node.hide()
	var turn := Transform2D(-lean, Vector2.ZERO)
	place(node, turn, at)
	var stretch := func(amount: float) -> void:
		var middle := Vector2(at.x, at.y) + turn.y * size.y * 0.47 * amount
		node.transform = _on_screen(turn * Transform2D(0.0, Vector2(sqrt(amount), amount), 0.0, Vector2.ZERO), middle)
	var tween := node.create_tween()
	tween.tween_interval(delay + 0.001)
	tween.tween_callback(node.show)
	tween.tween_method(stretch, 0.05, 1.0, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(hold)
	tween.tween_method(stretch, 1.0, 0.02, 0.14).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)


static func ramp(colors: Array[Color]) -> Gradient:
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	for i in colors.size():
		offsets.append(float(i) / (colors.size() - 1))
	gradient.offsets = offsets
	gradient.colors = PackedColorArray(colors)
	return gradient


static func curve(points: Array[Vector2]) -> Curve:
	var result := Curve.new()
	for point in points:
		result.add_point(point)
	return result


static func _on_screen(turn: Transform2D, at: Vector2) -> Transform2D:
	return Transform2D(to_pixels(turn.x), to_pixels(turn.y), to_pixels(at))
