class_name CrystalMesh
extends RefCounted

const _HEIGHTS: Array[float] = [0.0, 0.1, 0.55, 1.0]
const _RADII: Array[float] = [0.7, 1.0, 0.56, 0.0]
const _BENDS: Array[float] = [0.0, 0.0, 0.015, 0.085]
const _WHITENESS: Array[float] = [1.0, 0.1, 0.8, 0.0, 0.3]
const _FACETS := 3


static func spike(height: float, radius: float, bend_dir: float) -> ArrayMesh:
	var columns: Array[float] = [-randf_range(0.8, 1.1), randf_range(-0.5, -0.2), randf_range(0.2, 0.55), randf_range(0.8, 1.1)]
	var first := randi() % _WHITENESS.size()
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for ring in _HEIGHTS.size() - 1:
		for facet in _FACETS:
			var white := clampf(_WHITENESS[(first + facet) % _WHITENESS.size()] + (0.25 if ring == 2 else 0.0), 0.0, 1.0)
			var low_a := _point(ring, columns[facet], height, radius, bend_dir)
			var low_b := _point(ring, columns[facet + 1], height, radius, bend_dir)
			var high_a := _point(ring + 1, columns[facet], height, radius, bend_dir)
			var high_b := _point(ring + 1, columns[facet + 1], height, radius, bend_dir)
			for corner: Vector2 in [low_a, high_a, high_b, low_a, high_b, low_b]:
				points.append(corner)
				uvs.append(Vector2(white, 0.5 - corner.y / height))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _point(ring: int, across: float, height: float, radius: float, bend_dir: float) -> Vector2:
	return Vector2(across * _RADII[ring] * radius + _BENDS[ring] * height * bend_dir, (_HEIGHTS[ring] - 0.5) * height)
