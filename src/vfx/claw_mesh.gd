class_name ClawMesh
extends RefCounted

const _BLADES: Array[Vector3] = [Vector3(1.0, 0.06, 1.0), Vector3(0.76, 0.0, 0.95), Vector3(0.54, 0.1, 0.88)]
const _DEPTH := 0.3
const _STEPS := 28


static func build(path: PackedVector2Array, center: Vector2, unit: float, depth := _DEPTH) -> ArrayMesh:
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var slots := PackedColorArray()
	var indices := PackedInt32Array()
	for blade in _BLADES.size():
		var shape := _BLADES[blade]
		var first := points.size()
		for step in _STEPS + 1:
			var along := float(step) / _STEPS
			var out := _sample(path, lerpf(shape.y, shape.z, along)) - center
			for side in 2:
				var point := center + out * (shape.x - depth * side)
				points.append(Vector2(point.x, -point.y) / unit)
				uvs.append(Vector2(along, side))
				slots.append(Color(blade / 2.0, 0.0, 0.0))
			if step > 0:
				var at := first + step * 2
				indices.append_array([at - 2, at - 1, at, at, at - 1, at + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = slots
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func center_of(path: PackedVector2Array, radius: float) -> Vector2:
	var top := path[path.size() / 2]
	return top - (top - (path[0] + path[-1]) * 0.5).normalized() * radius


static func _sample(path: PackedVector2Array, along: float) -> Vector2:
	var at := along * (path.size() - 1)
	var index := mini(int(at), path.size() - 2)
	return path[index].lerp(path[index + 1], at - index)
