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

	func sheet(outer: PackedVector2Array, inner: PackedVector2Array, tint: Color, shift := 0.0) -> void:
		var first := _spots.size()
		var last := outer.size() - 1
		for i in outer.size():
			var along := float(i) / last * 0.999
			_spots.append_array([inner[i], outer[i]])
			_tints.append_array([tint, tint])
			_uvs.append_array([Vector2(shift + along, 0.0), Vector2(shift + along, 1.0)])
			if i > 0:
				var at := first + i * 2
				_index.append_array([at - 2, at, at - 1, at, at + 1, at - 1])

	func dragged(along: float) -> Vector2:
		return Vector2(-trail, trail * 0.1) * pow(1.0 - along, 1.7)

	func gust(points: PackedVector2Array, turn: float, wide: float, own: float, gone: float, power := 1.0) -> void:
		var tint := Color(own, clampf(gone, 0.0, 1.0), 0.0, clampf(power, 0.0, 1.0))
		_band(points, turn, -0.6 * wide, 1.5 * wide, tint, 80.0)
		_band(points, turn, -0.12 * wide, 0.88 * wide, tint, 0.0)

	func _band(points: PackedVector2Array, turn: float, from: float, to: float, tint: Color, shift: float) -> void:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		var last := points.size() - 1
		for i in points.size():
			var inward := (points[mini(i + 1, last)] - points[maxi(i - 1, 0)]).normalized().orthogonal() * -turn
			var full := sin(PI * pow(float(i) / last, 1.1))
			outer.append(_above_floor(points[i] + inward * from * full))
			inner.append(_above_floor(points[i] + inward * to * full))
		sheet(outer, inner, tint, shift)

	func _above_floor(at: Vector2) -> Vector2:
		return Vector2(at.x, minf(at.y, ground - 1.0))

	func arc(radii: Vector2, tail: float, head: float) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in 41:
			var along := i / 40.0
			points.append(Vector2.from_angle(lerpf(tail, head, along)) * radii + dragged(along))
		return points

	func ring(middle: Vector2, radii: Vector2, lean: float, from: float, span: float, wide: float, power: float, climb := Vector2.ZERO) -> void:
		var points := PackedVector2Array()
		for i in 49:
			var along := i / 48.0
			points.append(middle + climb * along + (Vector2.from_angle(from + span * along) * radii).rotated(lean) + dragged(along))
		line(points, wide, power)

	func line(points: PackedVector2Array, wide: float, power: float) -> void:
		var first := _spots.size()
		var last := points.size() - 1
		for i in points.size():
			var along := float(i) / last
			var side := (points[mini(i + 1, last)] - points[maxi(i - 1, 0)]).normalized().orthogonal() * maxf(wide * sin(PI * along), 0.5)
			var tint := Color(0.0, 0.0, 0.0, clampf(power, 0.0, 1.0) * minf(sin(PI * along) * 2.0, 1.0))
			var spot := _above_floor(points[i])
			_spots.append_array([spot + side, spot - side])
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

	func fume(at: Vector2, half: Vector2, own: float, gone: float, power: float) -> void:
		square(at, half, Color(own, clampf(gone, 0.0, 1.0), 0.0, power), 60.0)


class Sweep:
	extends Blaze

	const _RUN := 17.0
	const _ARC := 10
	const _CARRY := 11
	const _TRAIL := 1.15
	const _STRANDS: Array[Vector4] = [
		Vector4(-0.3, 1.0, 2.0, 0.9),
		Vector4(0.62, 2.0, 1.7, 0.7),
		Vector4(1.05, 3.5, 1.5, 0.55),
		Vector4(-0.62, 4.5, 1.3, 0.45),
	]

	var _way := PackedVector2Array()
	var _turn := 1.0
	var _size: float

	func _init(element: SlashElement, dir: int, tilt: float, size: float, strong: bool, floor_at: float) -> void:
		super(element, 34.0 if strong else 28.0)
		scale.x = dir
		_size = size
		ground = floor_at
		if absf(tilt) < 30.0:
			_lay(Vector2(size * 1.1, size * 0.42), -PI * 1.05, -0.35)
		elif tilt > 0.0:
			_lay(Vector2(size * 0.95, size), -PI * 0.95, 0.1)
		else:
			_lay(Vector2(size, size * 0.8), PI * 0.8, -0.2)

	func _lay(radii: Vector2, tail: float, head: float) -> void:
		_turn = signf(head - tail)
		for i in _ARC:
			_way.append(Vector2.from_angle(lerpf(tail, head, i / (_ARC - 1.0))) * radii)
		var push := (_way[-1] - _way[-2]) * 0.7
		for i in _CARRY:
			push = push.lerp(Vector2(_size * 0.17, 0.0), 0.26)
			_way.append(_way[-1] + push)

	func _build() -> void:
		var last := _way.size() - 1.0
		var head := last * (1.0 - pow(1.0 - minf((tick() + 1.0) / _RUN, 1.0), 2.4))
		var tail := last * 0.7 * smoothstep(4.0, life * FPS, tick())
		var gone := smoothstep(0.25, 1.0, share())
		trail = 0.0 if night else _size * _TRAIL * (1.0 - 0.6 * tail / last)
		if head - tail < 0.5:
			return
		var wide := _size * minf((head - tail) / (last * 0.45), 1.0) * (1.0 - 0.35 * gone)
		gust(_stretch(tail, head, 0.0), _turn, wide * 0.52, 0.13, gone)
		gust(_stretch(tail, maxf(head - 1.5, tail + 0.3), 0.55), _turn, wide * 0.26, 0.44, gone)
		for i in _STRANDS.size():
			var strand := _STRANDS[i]
			var end := maxf(head - strand.y, 0.0)
			var start := maxf(end - last * 0.55, tail * 0.8)
			if end - start > 0.5:
				line(_stretch(start, end, strand.x, 2.5 + i, i * 1.9), strand.z, strand.w * (1.0 - gone))

	func _stretch(from: float, to: float, lane: float, sway := 0.0, phase := 0.0) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in 41:
			var moment := lerpf(from, to, i / 40.0)
			var at := _at(moment)
			var inward := (_at(moment + 0.3) - _at(moment - 0.3)).normalized().orthogonal() * -_turn
			var wave := sin(moment * 0.75 + phase - age * 9.0) * sway
			points.append(at + inward * (lane * _size * 0.32 + wave) + dragged(minf(moment / _ARC, 1.0)))
		return points

	func _at(moment: float) -> Vector2:
		var last := _way.size() - 1
		var place := clampf(moment, 0.0, last)
		var i := mini(int(place), last - 1)
		return _way[i].cubic_interpolate(_way[i + 1], _way[maxi(i - 1, 0)], _way[mini(i + 2, last)], place - i)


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
		shine(Vector2.ZERO, _size * (1.0 + 0.5 * out), pow(1.0 - gone, 2.0) * 0.7)
		for i in 11 if _strong else 7:
			var lean := chance(-1.0, 1.0)
			var way := _way.rotated(lean * absf(lean) * 1.5)
			var long := _size * chance(1.5, 3.1) * (1.2 - 0.6 * absf(lean))
			if way.y * (long + _size) > ground:
				way.y = -way.y
			spike(way * _size * (0.5 + 1.1 * out * out), way, long * (0.55 + 0.45 * out), chance(3.4, 5.6) * _size / 22.0, i % 2 == 1, gone * 1.7 - 0.35, clampf((1.0 - gone) * 2.0, 0.0, 1.0))
		var wind := chance(0.0, TAU) + tick() * 0.3
		var turns := TAU * (2.1 if _strong else 1.3) * (1.0 - 0.45 * gone)
		var reach := _way * _size * (0.5 + 0.9 * out)
		ring(reach * -0.4, Vector2(_size * 0.3, _size * (0.7 + 0.55 * out)), _way.angle(), wind, turns, 3.2, (1.0 - gone) * 1.4, reach)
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
			for i in 4:
				var way := _way.rotated([0.62, -0.62, PI + 0.62, PI - 0.62][i])
				var long := _size * (3.0 if i < 2 else 2.0) * (0.55 + 0.45 * flash)
				if way.y > 0.0:
					long = minf(long, ground / way.y)
				strip(PackedVector2Array([Vector2.ZERO, way * long]), 13.0 * flash, 0.5, Color(0.0, 0.0, 0.0, minf(flash * 1.6, 1.0)), 10.0)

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

	const _TRAIL := 0.5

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
		shine(Vector2.ZERO, _radius * 1.1, 0.3 * (1.0 - gone))
		for i in 2:
			var head := spin + PI * i
			var wide := Vector2.ONE * _radius * (1.0 + 0.2 * gone)
			gust(arc(wide, head + 2.9 - gone, head), -1.0, _radius * 0.46, 0.2 + 0.4 * i, gone * gone)
			ring(Vector2.ZERO, wide * 0.62, 0.0, head + 2.4, -2.2, 2.2, (1.0 - gone) * 1.2)
		var push := Vector2(_radius * (0.4 + 1.1 * gone), 0.0)
		ring(push * 0.3, Vector2(_radius * 0.26, _radius * 1.02), 0.1, spin * 1.3, 9.0 - 4.0 * gone, 2.6, (1.0 - gone) * 1.3, push)
		for i in 7:
			var way := Vector2.from_angle(TAU * (i + chance(0.0, 0.8)) / 7.0 + spin * 0.25)
			var flow := (way * 0.6 - way.orthogonal()).normalized()
			spike(way * _radius * (1.02 + 0.45 * gone), flow, chance(9.0, 19.0), 3.0 * (1.0 - gone) + 0.6, i % 3 == 1, gone * 0.6, 1.0 - gone)


class Motes:
	extends Blaze

	const _DRAG := 4.0
	const _RISE := 26.0

	var _way: Vector2
	var _spread: float
	var _count: int
	var _radius: float
	var _speed: float

	func _init(element: SlashElement, dir: int, count: int, radius: float, speed: float, spread: float, floor_at: float) -> void:
		super(element, 42.0)
		_way = Vector2(dir, -0.25).normalized()
		_count = count
		_radius = radius
		_speed = speed
		_spread = spread
		ground = floor_at

	func _build() -> void:
		reroll()
		var slow := (1.0 - exp(-age * _DRAG)) / _DRAG
		for i in _count:
			var way := _way.rotated(chance(-_spread, _spread))
			var start := way * _radius * chance(0.5, 1.05)
			var speed := _speed * chance(0.25, 1.0)
			var last := chance(0.45, 1.0)
			var half := chance(0.8, 1.9)
			var warm := chance(0.0, 1.0)
			var sway := chance(0.0, TAU)
			var gone := share() / last
			if gone < 1.0:
				var spot := start + way * speed * slow + Vector2(sin(age * 7.0 + sway) * 3.0, -_RISE * age)
				spot.y = minf(spot.y, ground - half)
				square(spot.round(), Vector2.ONE * maxf(half * (1.0 - gone * gone), 0.5), Color(warm * (1.0 - gone), 0.0, 0.0, minf((1.0 - gone) * 3.0, 1.0)), 70.0)
