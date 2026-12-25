class_name NunchakuShapes
extends RefCounted

const FPS := KickShapes.FPS
const BLAZE := preload("res://src/vfx/nunchaku_blaze.gdshader")


class Blaze:
	extends KickShards.Splinters

	var night := false
	var trail := 0.0

	func _init(element: SlashElement, ticks: float) -> void:
		super(element, ticks)
		night = element.dark_color.v < 0.5
		var paint := ShaderMaterial.new()
		paint.shader = BLAZE
		paint.set_shader_parameter("core", element.core_color)
		paint.set_shader_parameter("mid", element.mid_color)
		paint.set_shader_parameter("deep", element.edge_color)
		paint.set_shader_parameter("soot", element.smoke_color)
		paint.set_shader_parameter("night", 1.0 if night else 0.0)
		material = paint

	func share() -> float:
		return clampf(age / life, 0.0, 1.0)

	func chance(from: float, to: float) -> float:
		return rng.randf_range(from, to)

	func sheet(outer: PackedVector2Array, inner: PackedVector2Array, tint: Color) -> void:
		var first := _spots.size()
		var last := outer.size() - 1
		for i in outer.size():
			var along := float(i) / last * 0.999
			_spots.append_array([inner[i], outer[i]])
			_tints.append_array([tint, tint])
			_uvs.append_array([Vector2(along, 0.0), Vector2(along, 1.0)])
			if i > 0:
				var at := first + i * 2
				_index.append_array([at - 2, at, at - 1, at, at + 1, at - 1])

	func dragged(along: float) -> Vector2:
		return Vector2(-trail, trail * 0.1) * pow(1.0 - along, 1.7)

	func swoosh(middle: Vector2, radii: Vector2, tail: float, head: float, wide: float, own: float, gone: float, power := 1.0) -> void:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 25:
			var along := i / 24.0
			var way := Vector2.from_angle(lerpf(tail, head, along))
			var thick := wide * pow(along, 0.55) * minf((1.0 - along) * 7.0, 1.0)
			var spot := middle + dragged(along)
			outer.append(spot + way * radii)
			inner.append(spot + way * (radii - Vector2.ONE * thick))
		sheet(outer, inner, Color(own, clampf(gone, 0.0, 1.0), 0.0, power))

	func ring(middle: Vector2, radii: Vector2, lean: float, from: float, span: float, wide: float, power: float) -> void:
		var points := PackedVector2Array()
		for i in 25:
			var spot := middle + (Vector2.from_angle(from + span * i / 24.0) * radii).rotated(lean)
			points.append(Vector2(spot.x, minf(spot.y, ground - 1.0)))
		var first := _spots.size()
		for i in 25:
			var along := i / 24.0
			var side := (points[mini(i + 1, 24)] - points[maxi(i - 1, 0)]).normalized().orthogonal() * maxf(wide * sin(PI * along), 0.5)
			var tint := Color(0.0, 0.0, 0.0, clampf(power, 0.0, 1.0) * minf(sin(PI * along) * 2.0, 1.0))
			_spots.append_array([points[i] + side, points[i] - side])
			_tints.append_array([tint, tint])
			_uvs.append_array([Vector2(10.0 + along * 0.99, 0.0), Vector2(10.0 + along * 0.99, 1.0)])
			if i > 0:
				var at := first + i * 2
				_index.append_array([at - 2, at, at - 1, at, at + 1, at - 1])

	func spike(from: Vector2, way: Vector2, long: float, wide: float, dark: bool, gone: float, power := 1.0) -> void:
		strip(PackedVector2Array([from, from + way * long]), wide, wide, Color(0.0, clampf(gone, 0.0, 1.0), 1.0 if dark else 0.0, power), 20.0)

	func spark(at: Vector2, way: Vector2, long: float, power: float) -> void:
		strip(PackedVector2Array([at - way * long, at]), 2.4, 2.4, Color(0.0, 0.0, 0.0, power), 10.0)

	func shine(at: Vector2, size: float, power: float) -> void:
		square(at, Vector2.ONE * size, Color(0.0, 0.0, 0.0, clampf(power, 0.0, 1.0)), 30.0)

	func bubble(at: Vector2, size: float, own: float, gone: float, power := 1.0) -> void:
		square(at, Vector2.ONE * size, Color(own, clampf(gone, 0.0, 1.0), 0.0, power), 40.0)

	func wisp(at: Vector2, way: Vector2, size: float, own: float, gone: float, power := 1.0) -> void:
		strip(PackedVector2Array([at - way * size * 2.2, at + way * size]), size * 1.9, size * 1.9, Color(own, clampf(gone, 0.0, 1.0), 0.0, power), 50.0)

	func fume(at: Vector2, half: Vector2, own: float, gone: float, power: float) -> void:
		square(at, half, Color(own, clampf(gone, 0.0, 1.0), 0.0, power), 60.0)


class Sweep:
	extends Blaze

	const _RUN := 5.0
	const _TRAIL := 1.15

	var _round: Vector2
	var _tail: float
	var _head: float
	var _size: float

	func _init(element: SlashElement, dir: int, tilt: float, size: float, strong: bool, floor_at: float) -> void:
		super(element, 24.0 if strong else 18.0)
		if not night:
			life *= 1.25
		scale.x = dir
		_size = size
		ground = floor_at
		if absf(tilt) < 30.0:
			_round = Vector2(size * 1.1, size * 0.42)
			_tail = -PI * 1.05
			_head = 0.3
		elif tilt > 0.0:
			_round = Vector2(size * 0.95, size)
			_tail = -PI * 0.95
			_head = 0.55
		else:
			_round = Vector2(size, size * 0.8)
			_tail = PI * 0.8
			_head = -0.75

	func _build() -> void:
		reroll()
		var run := 1.0 - pow(1.0 - clampf((tick() + 1.0) / _RUN, 0.0, 1.0), 2.0)
		var fade := clampf((tick() - _RUN * 0.7) / (life * FPS - _RUN * 0.7), 0.0, 1.0)
		trail = 0.0 if night else _size * _TRAIL * run * (1.0 + 0.35 * fade)
		for i in 3:
			var small := 1.0 - 0.17 * i
			var head := lerpf(_tail, _head - signf(_head - _tail) * 0.16 * i, run)
			var tail := lerpf(_tail, head, 0.35 * fade + 0.08 * i)
			if absf(head - tail) > 0.05:
				swoosh(Vector2(2.0 * i, 0.0), _round * small, tail, head, _size * [0.34, 0.2, 0.12][i], 0.13 + 0.31 * i, fade * (0.85 + 0.15 * i))
		for i in 9:
			var along := (i + chance(0.0, 0.9)) / 9.0
			var born := along * 0.2
			var gone := (share() - born) / chance(0.45, 0.8)
			var place := Vector2.from_angle(lerpf(_tail, _head, along * 0.92))
			var grow := chance(0.1, 0.2) * _size * (0.6 + 0.7 * sin(PI * along))
			var drift := place * chance(4.0, 16.0) + Vector2(0.0, -chance(4.0, 14.0))
			var own := chance(0.0, 1.0)
			if gone > 0.0 and gone < 1.0:
				var flow := (place.orthogonal() * signf(_head - _tail) + place * 0.35).normalized()
				var spot := place * _round * chance(0.88, 1.06) + drift * gone + dragged(along)
				spot.y = minf(spot.y, ground - grow * 1.6)
				wisp(spot, flow, grow * (1.0 + 0.5 * gone), own, gone)


class Hit:
	extends Blaze

	var _way: Vector2
	var _size: float
	var _strong: bool
	var _edge: float

	func _init(element: SlashElement, dir: int, tilt: float, size: float, strong: bool, floor_at: float, floor_long: float) -> void:
		super(element, 30.0 if strong else 18.0)
		scale.x = dir
		_way = Vector2.from_angle(deg_to_rad(tilt * 0.45))
		_size = size
		_strong = strong
		ground = floor_at
		_edge = floor_long

	func _build() -> void:
		reroll()
		var gone := share()
		var out := 1.0 - pow(1.0 - gone, 3.0)
		var flash := maxf(1.0 - tick() / 7.0, 0.0)
		if _strong:
			_smoke(out, gone)
		shine(Vector2.ZERO, _size * (1.5 + 0.5 * out), pow(1.0 - gone, 2.0) * (0.75 if night else 0.9))
		bubble(_way * _size * 0.35 * out, _size * (0.4 + 0.55 * out), chance(0.0, 1.0), clampf(gone * 1.5, 0.0, 1.0))
		for i in 13 if _strong else 8:
			var lean := chance(-1.0, 1.0)
			var way := _way.rotated(lean * absf(lean) * 2.6)
			var long := _size * chance(0.8, 1.7) * (1.25 - 0.55 * absf(lean))
			if way.y * (long + _size) > ground:
				way.y = -way.y
			spike(way * _size * 0.75 * out * out, way, long * (0.55 + 0.45 * out), chance(3.0, 5.5) * _size / 22.0, i % 3 == 1, gone * 1.7 - 0.35, clampf((1.0 - gone) * 2.0, 0.0, 1.0))
		for i in 2 if _strong else 1:
			var turn := chance(0.0, TAU) + tick() * 0.22
			ring(_way * _size * 0.2 * (i + 1), Vector2(_size * (0.75 + 0.6 * out), _size * (0.28 + 0.12 * i)), _way.angle() + 1.15 - 0.7 * i, turn, 4.6 - 2.8 * gone, 1.5, (1.0 - gone) * 1.2)
		for i in 5 if _strong else 3:
			var way := _way.rotated(chance(-1.3, 1.3))
			var grow := _size * chance(0.2, 0.38)
			var own := chance(0.0, 1.0)
			wisp(way * _size * (0.4 + 0.9 * out) + Vector2(0.0, -8.0 * gone), way, grow, own, gone * 1.2)
		for i in 16 if _strong else 8:
			var speed := _way.rotated(chance(-1.2, 1.2)) * chance(60.0, 330.0) * (1.3 if _strong else 1.0)
			var last := chance(0.5, 1.0)
			var slow := (1.0 - exp(-age * 5.0)) / 5.0
			var at := speed * slow + Vector2(0.0, 150.0 * age * age)
			if at.x < _edge:
				at.y = minf(at.y, ground - 1.0)
			if gone < last:
				spark(at, (speed * exp(-age * 5.0) + Vector2(0.0, 300.0 * age)).normalized(), 3.0 + 5.0 * (1.0 - gone), 1.0 - gone / last)
		if flash > 0.0:
			var lie := _way.orthogonal()
			for side: float in [-1.0, 1.0]:
				spike(Vector2.ZERO, lie * side, minf(_size * 1.9 * flash + 4.0, ground), 5.0 * flash + 1.0, false, 0.0, minf(flash * 2.0, 1.0))

	func _smoke(out: float, gone: float) -> void:
		if ground > 500.0:
			return
		for i in 8:
			var x := chance(-0.5, 2.0) * _size * (0.6 + 0.8 * out)
			var half := Vector2(chance(9.0, 17.0), chance(6.0, 11.0)) * (0.6 + 0.6 * out)
			var own := chance(0.0, 1.0)
			if x + half.x < _edge:
				fume(Vector2(x, ground - half.y * 0.7), half, own, gone, 0.55 * (1.0 - gone))


class Vortex:
	extends Blaze

	const _TRAIL := 1.3

	var _radius: float
	var _turn: int

	func _init(element: SlashElement, dir: int, turn: int) -> void:
		super(element, 19.0)
		scale.x = dir
		_turn = turn
		_radius = 31.0 + 3.0 * turn

	func _build() -> void:
		reroll()
		var gone := share()
		var spin := -tick() * TAU / 10.0
		trail = 0.0 if night else _radius * _TRAIL * (0.7 + 0.5 * gone)
		shine(Vector2.ZERO, _radius * 1.6, 0.4 * (1.0 - gone))
		for i in 2:
			var head := spin + PI * i
			swoosh(Vector2.ZERO, Vector2.ONE * _radius * (0.95 + 0.25 * gone), head + 2.9 - gone, head, _radius * 0.46, 0.2 + 0.4 * i, gone * gone)
			swoosh(Vector2.ZERO, Vector2.ONE * _radius * (0.55 + 0.2 * gone), head + 3.6 - gone, head + 0.9, _radius * 0.24, 0.35 + 0.4 * i, gone)
		for i in 2:
			var push := (10.0 + 34.0 * gone) * (0.6 + 0.6 * i)
			ring(Vector2(push, 0.0), Vector2(_radius * (0.3 + 0.08 * i), _radius * (0.95 - 0.12 * i)), 0.12, spin * 1.3 + 2.0 * i, 4.8 - 2.0 * gone, 2.2, (1.0 - gone) * 1.4)
		for i in 5:
			var angle := spin * 0.5 + TAU * (i + chance(0.0, 0.7)) / 5.0
			var way := Vector2.from_angle(angle)
			var grow := chance(6.0, 9.0) + _turn
			var own := chance(0.0, 1.0)
			wisp(way * _radius * (1.05 + 0.5 * gone) + Vector2(12.0 * gone, 0.0), -way.orthogonal(), grow, own, 0.15 + gone)
		for i in 6:
			var angle := TAU * chance(0.0, 1.0)
			var way := Vector2.from_angle(angle)
			var along := way.orthogonal() * -1.0 + way * 0.4
			spark(way * _radius + along * chance(18.0, 44.0) * (1.0 - pow(1.0 - gone, 2.0)), along.normalized(), 6.0 * (1.0 - gone) + 1.0, 1.0 - gone)
