class_name KickShapes
extends RefCounted

const FPS := 60.0
const _LONGEST_STEP := 1.0 / 30.0
const WIND := preload("res://src/vfx/kick_wind.gdshader")


static func unfrozen(delta: float) -> float:
	return maxf(delta, minf(delta / maxf(Engine.time_scale, 0.01), _LONGEST_STEP))


class Shape:
	extends Node2D

	var look: SlashElement
	var life := 0.2
	var age := 0.0
	var rng := RandomNumberGenerator.new()
	var _seed := randi()

	func _init(element: SlashElement, ticks: float) -> void:
		look = element
		life = ticks / FPS
		z_index = 9
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var unlit := CanvasItemMaterial.new()
		unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = unlit

	func _process(delta: float) -> void:
		age += delta
		if age >= life:
			queue_free()
		queue_redraw()

	func tick() -> float:
		return age * FPS

	func reroll(key := 0) -> void:
		rng.seed = _seed + key * 977

	func wind() -> void:
		var paint := ShaderMaterial.new()
		paint.shader = WIND
		paint.set_shader_parameter("core", look.core_color)
		paint.set_shader_parameter("mid", look.mid_color)
		paint.set_shader_parameter("deep", look.edge_color)
		material = paint

	func blow(gone: float) -> void:
		material.set_shader_parameter("flow", age * 3.0)
		material.set_shader_parameter("gone", gone)

	func band(outer: PackedVector2Array, inner: PackedVector2Array, which: int, alpha := 1.0) -> void:
		var tint := Color(1.0, 1.0, 1.0, alpha)
		var colors := PackedColorArray([tint, tint, tint, tint])
		var last := outer.size() - 1.0
		for i in range(1, outer.size()):
			var from := which + 0.001 + 0.99 * (i - 1) / last
			var to := which + 0.001 + 0.99 * i / last
			draw_primitive(PackedVector2Array([outer[i - 1], outer[i], inner[i], inner[i - 1]]), colors, PackedVector2Array([Vector2(from, 1.0), Vector2(to, 1.0), Vector2(to, 0.001), Vector2(from, 0.001)]))

	func ribbon(points: PackedVector2Array, widths: PackedFloat32Array, which: int, alpha := 1.0) -> void:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in points.size():
			var side := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized().orthogonal() * widths[i] * 0.5
			outer.append(points[i] + side)
			inner.append(points[i] - side)
		band(outer, inner, which, alpha)

	func soft(points: PackedVector2Array, wide: float, color: Color, alpha: float) -> void:
		var last := points.size() - 1.0
		for i in range(1, points.size()):
			var along := i / last
			draw_line(points[i - 1], points[i], Color(color, alpha * sin(PI * pow(along, 1.6))), maxf(wide * along, 1.0))

	func glow(at: Vector2, size: float, color: Color, alpha: float) -> void:
		var tint := Color(color, alpha)
		draw_primitive(PackedVector2Array([at + Vector2(-size, -size), at + Vector2(size, -size), at + Vector2(size, size), at + Vector2(-size, size)]), PackedColorArray([tint, tint, tint, tint]), PackedVector2Array([Vector2(50.0, 0.0), Vector2(51.0, 0.0), Vector2(51.0, 1.0), Vector2(50.0, 1.0)]))

	func feather(from: Vector2, to: Vector2, wide: float, color: Color, alpha: float) -> void:
		var side := (to - from).normalized().orthogonal() * wide * 0.5
		var full := Color(color, alpha)
		draw_primitive(PackedVector2Array([from + side, to, from - side]), PackedColorArray([full, Color(color, 0.0), full]), PackedVector2Array())


class WindSwing:
	extends Shape

	const _TAIL := 12.0
	const _CARRY := 11
	const _HIP := Vector2(2.0, -46.0)

	var _way: PackedVector2Array

	func _init(element: SlashElement, path: PackedVector2Array, dir: int, flow: Vector2) -> void:
		_way = path.duplicate()
		scale.x = dir
		var at := path[-1]
		var push := flow * 8.0
		for i in _CARRY:
			push = push.lerp(Vector2(7.5, 0.0), 0.24)
			at += push
			_way.append(at)
		super(element, _way.size() + _TAIL)
		wind()

	func _draw() -> void:
		var last := _way.size() - 1.0
		blow(clampf((tick() - last) / _TAIL, 0.0, 1.0))
		var head := last * (1.0 - pow(1.0 - minf(tick() / last, 1.0), 1.25))
		var tail := maxf(head - _TAIL, last * clampf((tick() - _TAIL) / last, 0.0, 1.0) * 0.8)
		if head - tail < 0.8:
			return
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 25:
			var along := i / 24.0
			var at := _at(lerpf(tail, head, along)) - _HIP
			var full := sin(PI * pow(along, 1.5))
			outer.append(_floor(_HIP + at * 1.08))
			inner.append(_floor(_HIP + at * (1.08 - 0.58 * full)))
		band(outer, inner, 1)
		var alpha := clampf((life - age) * FPS / 9.0, 0.0, 1.0)
		for lane: Vector3 in [Vector3(1.2, 2.0, 0.7), Vector3(1.32, 4.0, 0.4), Vector3(0.42, 3.0, 0.5)]:
			var points := PackedVector2Array()
			var end := maxf(head - lane.y, 0.0)
			for i in 17:
				points.append(_floor(_HIP + (_at(lerpf(maxf(end - _TAIL * 1.2, 0.0), end, i / 16.0)) - _HIP) * lane.x))
			soft(points, 2.0, look.core_color if lane.z > 0.6 else look.mid_color, lane.z * alpha)

	func _floor(at: Vector2) -> Vector2:
		return Vector2(at.x, minf(at.y, -1.0))

	func _at(moment: float) -> Vector2:
		var i := mini(int(moment), _way.size() - 2)
		return _way[i].cubic_interpolate(_way[i + 1], _way[maxi(i - 1, 0)], _way[mini(i + 2, _way.size() - 1)], moment - i)


class Gust:
	extends Shape

	var _lines: Array[PackedVector2Array] = []
	var _late := PackedFloat32Array()

	func _init(element: SlashElement, reach: float, flow: Vector2, dir: int, count: int, tall: float) -> void:
		super(element, 24.0)
		scale.x = dir
		wind()
		var side := flow.orthogonal()
		for i in count:
			var lane := 0.0 if i == 0 else (i - 0.5) / (count - 1.0) * 2.0 - 1.0
			var from := side * lane * tall * 0.3 - flow * randf_range(8.0, 20.0)
			var bend := from + flow * reach * randf_range(0.3, 0.42)
			var to := Vector2(reach * (1.0 - 0.3 * absf(lane)), flow.y * reach * 0.16 + lane * tall * 0.5)
			var line := PackedVector2Array()
			for k in 25:
				var along := k / 24.0
				line.append(from.lerp(bend, along).lerp(bend.lerp(to, along), along) + Vector2(0.0, sin(along * 6.0 + i) * 3.0 * along))
			_lines.append(line)
			_late.append(0.0 if i == 0 else randf_range(0.5, 5.0))

	func _draw() -> void:
		blow(clampf((tick() - 9.0) / 15.0, 0.0, 1.0))
		for i in _lines.size():
			var moment := maxf(tick() - _late[i] + 1.0, 0.0) / 13.0
			var head := 1.0 - pow(1.0 - minf(moment, 1.0), 2.2)
			var tail := clampf(moment * 0.62 - 0.25, 0.0, 1.0)
			if head - tail < 0.04:
				continue
			var points := PackedVector2Array()
			var widths := PackedFloat32Array()
			for k in 19:
				var place := lerpf(tail, head, k / 18.0) * 24.0
				var from := mini(int(place), 23)
				points.append(_lines[i][from].lerp(_lines[i][from + 1], place - from))
				widths.append(26.0 * sin(PI * pow(k / 18.0, 1.4)))
			if i == 0:
				ribbon(points, widths, 2)
			else:
				soft(points, 2.0, look.core_color if i % 2 == 0 else look.mid_color, 0.8 * clampf((life - age) * FPS / 10.0, 0.0, 1.0))


class WindBurst:
	extends Shape

	var size := 40.0
	var _way := Vector2.RIGHT

	func _init(element: SlashElement, reach: float, flow: Vector2, dir: int) -> void:
		size = reach
		_way = flow.lerp(Vector2.RIGHT, 0.5).normalized()
		super(element, 20.0)
		scale.x = dir
		wind()

	func _draw() -> void:
		var out := 1.0 - pow(1.0 - minf((tick() + 1.5) / 9.0, 1.0), 3.0)
		var left := 1.0 - age / life
		glow(Vector2.ZERO, size * (0.9 + 0.5 * out), look.mid_color, 0.3 * left)
		reroll()
		for i in 22:
			var angle := _way.angle() + rng.randf_range(-1.0, 1.0) * rng.randf_range(0.3, 2.1)
			var way := Vector2.from_angle(angle)
			var far := size * rng.randf_range(0.45, 1.0) * (1.15 - 0.3 * absf(angle - _way.angle()))
			feather(way * far * 0.45 * (1.0 - left), way * far * out, rng.randf_range(4.0, 8.0) * left, look.core_color if i % 3 > 0 else look.mid_color, left)
		glow(Vector2.ZERO, size * 0.42 * left + 3.0, look.core_color, 0.9 * left)
		for i in 4:
			var points := PackedVector2Array()
			for k in 15:
				var turn := tick() * 0.22 + i * 1.7 + k * 0.24
				points.append((Vector2(cos(turn), sin(turn) * 0.42) * size * 0.5 * (0.6 + 0.6 * out)).rotated(i * 0.8 - 0.6))
			soft(points, 1.0, look.core_color, 0.55 * left)
		for way: Vector2 in [_way, -_way * 0.45, _way.orthogonal() * 0.5, -_way.orthogonal() * 0.5]:
			feather(Vector2.ZERO, way * size * 1.7 * out, 4.0 * left, look.core_color, left)


class Leaves:
	extends Shape

	var _bits: Array[Vector4] = []
	var _curl := 1.0
	var _floor := 1000.0

	func _init(element: SlashElement, count: int, way: Vector2, spread: float, fast: float, ground: float) -> void:
		super(element, 44.0)
		_floor = ground - 3.0
		wind()
		_curl = signf(way.x)
		for i in count:
			var speed := way.rotated(randf_range(-spread, spread)) * fast * randf_range(0.25, 1.0)
			_bits.append(Vector4(speed.x, speed.y, randf_range(2.5, 5.0), randf_range(-1.0, 1.0)))

	func _draw() -> void:
		var left := 1.0 - age / life
		var gone := (1.0 - exp(-age * 4.5)) / 4.5
		for i in _bits.size():
			var bit := _bits[i]
			var at := Vector2(bit.x, bit.y).rotated(bit.w * age * 1.6 * _curl) * gone + Vector2(0.0, sin(age * 9.0 + i) * 4.0)
			at.y = minf(at.y, _floor)
			var size := bit.z * minf(left * 1.8, 1.0)
			if i % 3 == 0:
				glow(at, size * 2.2, look.mid_color, 0.9 * minf(left * 2.0, 1.0))
				draw_rect(Rect2(at - Vector2.ONE, Vector2(2.0, 2.0)), Color(look.core_color, minf(left * 2.0, 1.0)))
				continue
			var turn := Vector2.from_angle(bit.w * 7.0 + age * 9.0 * bit.w)
			var flat := turn.orthogonal() * (0.25 + 0.4 * absf(sin(age * 8.0 + i)))
			var tint := look.mid_color.lerp(look.core_color, 0.6 if i % 2 == 0 else 0.15)
			draw_primitive(PackedVector2Array([at - turn * size, at + flat * size, at + turn * size, at - flat * size]), PackedColorArray([tint, tint, tint, tint]), PackedVector2Array())


class Stream:
	extends Shape

	const _POINTS := 26
	const _FADE := 0.3

	var tall := 66.0
	var speed := 640.0
	var travel := 300.0
	var start_way := Vector2.RIGHT
	var _ribbons: Array[Dictionary] = []

	func _init(element: SlashElement, height: float, dir: int, fast: float, reach: float, flow: Vector2) -> void:
		tall = height
		speed = fast
		travel = reach
		start_way = flow
		scale.x = dir
		super(element, 1.0)
		life = reach / fast + _FADE
		wind()
		for i in 10:
			var big := i >= 8
			_ribbons.append({
				wide = 30.0 if big else [1.5, 4.0, 2.0, 1.5][i % 4],
				lane = (i - 8.5) * 0.3 if big else (i / 7.0 * 2.0 - 1.0) * 0.8,
				sway = randf_range(0.34, 0.46) if big else randf_range(0.12, 0.4),
				turn = randf_range(17.0, 21.0) if big else randf_range(12.0, 28.0),
				phase = PI * i + randf_range(-0.4, 0.4) if big else randf() * TAU,
				lead = randf_range(6.0, 16.0) if big else randf_range(-34.0, 12.0),
				surge = randf_range(8.0, 22.0),
				long = randf_range(0.2, 0.23) if big else randf_range(0.08, 0.2),
				late = 0.0 if big else randf_range(0.0, 0.07),
			})

	func _draw() -> void:
		var over := clampf((age - travel / speed) / _FADE, 0.0, 1.0)
		blow(over)
		_coils(over)
		for i in _ribbons.size():
			var strand := _ribbons[i]
			var now: float = age - strand.late
			if now < 0.02:
				continue
			var from := maxf(now - strand.long, 0.0)
			var points := PackedVector2Array()
			var widths := PackedFloat32Array()
			for k in _POINTS:
				var along := k / (_POINTS - 1.0)
				var moment := lerpf(from, now, along)
				points.append(_place(strand, moment, now))
				widths.append(strand.wide * sin(PI * pow(along, 1.5)) * (0.7 + 0.3 * sin(moment * 19.0 + strand.phase)) * minf(now * 9.0, 1.0))
			if strand.wide > 10.0:
				ribbon(points, widths, 3 + i)
			else:
				soft(points, strand.wide * 0.7, look.core_color if i % 2 == 0 else look.mid_color, 0.85 * (1.0 - over))

	func _coils(over: float) -> void:
		var nose := minf(age * speed, travel + 40.0)
		for i in 4:
			var middle := nose - 6.0 - i * 24.0
			if middle < 0.0:
				continue
			var half := tall * (0.3 + 0.07 * i) * (1.0 + 0.5 * over)
			var points := PackedVector2Array()
			for k in 17:
				var turn := age * 17.0 - i * 0.9 + k * 0.25
				points.append(Vector2(middle + cos(turn) * half * 0.36 - k * 1.2, sin(turn) * half))
			soft(points, 2.0, look.core_color if i % 2 == 0 else look.mid_color, (0.6 - 0.12 * i) * (1.0 - over))
		glow(Vector2(nose, 0.0), tall * 0.55, look.mid_color, 0.4 * (1.0 - over))

	func _place(ribbon: Dictionary, moment: float, now: float) -> Vector2:
		var flight := travel / speed
		var past := maxf(moment - flight, 0.0)
		var x := minf(moment, flight) * speed + 70.0 * (1.0 - exp(-past * 9.0))
		x += (ribbon.lead + ribbon.surge * sin(moment * 9.0 + ribbon.phase)) * minf(moment * 12.0, 1.0)
		var open := 1.0 - exp(-moment * 13.0)
		var old: float = (now - moment) / ribbon.long
		var wave: float = sin(moment * ribbon.turn + ribbon.phase - now * 5.0)
		var y: float = (ribbon.lane * (0.55 + 0.45 * old) + ribbon.sway * wave * (0.6 + 0.6 * old)) * tall * 0.5 * open
		y += start_way.y * 26.0 * sin(minf(moment * 11.0, PI))
		y += signf(ribbon.lane) * past * past * 420.0
		return Vector2(x, y)


class Wisps:
	extends Shape

	var area := Vector2(26.0, 60.0)

	func _init(element: SlashElement, size: Vector2, ticks: float) -> void:
		area = size
		super(element, ticks)
		wind()

	func _draw() -> void:
		var left := 1.0 - age / life
		for i in 3:
			var points := PackedVector2Array()
			for k in 13:
				var turn := tick() * 0.26 + i * 2.1 + k * 0.2
				points.append(Vector2(cos(turn) * area.x * 0.8, (i - 1) * area.y * 0.28 + sin(turn) * 6.0))
			soft(points, 2.0, look.core_color if i % 2 == 0 else look.mid_color, left)
