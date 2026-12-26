class_name SpearShapes
extends RefCounted

const FPS := KickShapes.FPS
const FORCE_PAINT := preload("res://src/vfx/spear_force.gdshader")


class Force:
	extends KickShards.Splinters

	var loose_at := INF

	func _init(element: SlashElement, ticks: float) -> void:
		super(element, ticks)
		var paint := ShaderMaterial.new()
		paint.shader = FORCE_PAINT
		paint.set_shader_parameter("core", element.core_color)
		paint.set_shader_parameter("mid", element.mid_color)
		paint.set_shader_parameter("deep", element.edge_color)
		paint.set_shader_parameter("soot", element.smoke_color)
		material = paint

	func _process(delta: float) -> void:
		super(KickShapes.unfrozen(delta))
		material.set_shader_parameter("flow", age)
		if age >= loose_at and not top_level:
			var spot := global_position
			top_level = true
			global_position = spot

	func share() -> float:
		return clampf(age / life, 0.0, 1.0)

	func chance(from: float, to: float) -> float:
		return rng.randf_range(from, to)

	func sway(speed: float, phase: float) -> float:
		return sin(age * speed + phase)

	func thread(points: PackedVector2Array, wide: float, own: float, gone: float, power := 1.0, pointed := true) -> void:
		var last := points.size() - 1
		var first := _spots.size()
		var tint := Color(own, clampf(gone, 0.0, 1.0), 0.0, clampf(power, 0.0, 1.0))
		for i in points.size():
			var along := float(i) / last
			var before := (points[i] - points[maxi(i - 1, 0)]).normalized()
			var after := (points[mini(i + 1, last)] - points[i]).normalized()
			var side := (before + after).normalized().orthogonal() * wide * 0.5 * (maxf(sin(PI * along), 0.02) if pointed else 1.0)
			_spots.append_array([points[i] + side, points[i] - side])
			_tints.append_array([tint, tint])
			_uvs.append_array([Vector2(along * 0.999, 0.0), Vector2(along * 0.999, 1.0)])
			if i > 0:
				var at := first + i * 2
				_index.append_array([at - 2, at, at - 1, at, at + 1, at - 1])

	func sheet(outer: PackedVector2Array, inner: PackedVector2Array, tint: Color, shift: float) -> void:
		var first := _spots.size()
		var last := outer.size() - 1
		for i in outer.size():
			var along := shift + float(i) / last * 0.999
			_spots.append_array([inner[i], outer[i]])
			_tints.append_array([tint, tint])
			_uvs.append_array([Vector2(along, 0.0), Vector2(along, 1.0)])
			if i > 0:
				var at := first + i * 2
				_index.append_array([at - 2, at, at - 1, at, at + 1, at - 1])

	func bow(from: Vector2, bend: Vector2, to: Vector2, start := 0.0, stop := 1.0) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in 21:
			var along := lerpf(start, stop, i / 20.0)
			var spot := from.lerp(bend, along).lerp(bend.lerp(to, along), along)
			points.append(Vector2(spot.x, minf(spot.y, ground - 2.0)))
		return points

	func veil(from: Vector2, bend: Vector2, inner_bend: Vector2, to: Vector2, own: float, gone: float, power: float) -> void:
		sheet(bow(from, bend, to), bow(from, inner_bend, to), Color(own, clampf(gone, 0.0, 1.0), 0.0, clampf(power, 0.0, 1.0)), 10.0)

	func shine(at: Vector2, size: float, power: float) -> void:
		square(at, Vector2.ONE * size, Color(0.0, 0.0, 0.0, clampf(power, 0.0, 1.0)), 20.0)

	func cloth(at: Vector2, way: Vector2, long: float, wide: float, own: float, gone: float, power := 1.0) -> void:
		strip(PackedVector2Array([at - way * long * 0.5, at + way * long * 0.5]), wide, wide, Color(own, clampf(gone, 0.0, 1.0), 0.0, power), 30.0)

	func sliver(at: Vector2, way: Vector2, long: float, wide: float, power: float) -> void:
		if at.y < ground - 1.0:
			thread(PackedVector2Array([at - way * long * 0.5, at, at + way * long * 0.5]), wide, 0.3, 0.0, power)

	func motes(count: int, middle: Vector2, spread: Vector2, drift: Vector2, gone: float) -> void:
		for i in count:
			var born := chance(0.0, 0.35)
			var last := chance(0.55, 1.0)
			var at := middle + Vector2(chance(-1.0, 1.0), chance(-1.0, 1.0)) * spread + drift * gone * chance(0.4, 1.3)
			var phase := chance(0.0, TAU)
			at += Vector2(sway(7.0, phase), sway(9.0, phase * 2.0)) * 2.5
			if gone > born and gone < last and at.y < ground - 2.0:
				shine(at, chance(2.0, 4.0), sin(PI * (gone - born) / (last - born)))


class Thrust:
	extends Force

	const _SHOT := 4.0

	var _way: Vector2
	var _long: float
	var _wide: float
	var _strong: bool
	var _strike: float
	var _edge: float
	var _since := 0.0
	var _gone := 0.0
	var _out := 0.0
	var _late := 0.0

	func _init(element: SlashElement, dir: int, tilt: float, size: Vector2, strong: bool, lead: float, floor_at: float, floor_long: float, ticks: float) -> void:
		super(element, lead * FPS + ticks)
		scale.x = dir
		_way = Vector2.from_angle(deg_to_rad(tilt))
		_long = size.x
		_wide = size.y
		_strong = strong
		_strike = lead * FPS - 2.0
		ground = floor_at
		_edge = floor_long

	func _build() -> void:
		reroll()
		_since = tick() - _strike
		_gone = clampf(_since / (life * FPS - _strike), 0.0, 1.0)
		_out = 1.0 - pow(1.0 - clampf((_since + 1.0) / _SHOT, 0.0, 1.0), 3.0)
		_late = 1.0 - pow(1.0 - _gone, 2.0)
		_paint()

	func _paint() -> void:
		pass

	func put(along: float, side: float) -> Vector2:
		var spot := _way * _long * along + _way.orthogonal() * _wide * side
		return Vector2(spot.x, minf(spot.y, ground - 2.0))

	func fade(from: float) -> float:
		return clampf((_gone - from) / (1.0 - from), 0.0, 1.0)

	func crescent(from: Vector2, bend: Vector2, to: Vector2, wide: float, own: float, wait: float) -> void:
		var shown := clampf((tick() - wait) / 6.0, 0.0, 1.0)
		if shown > 0.05:
			var head := 1.0 - pow(1.0 - shown, 2.0)
			thread(bow(from, bend, to, 0.6 * pow(_gone, 2.0), head), wide * (1.0 - 0.45 * _gone), own, fade(0.45))


class Gale:
	extends Thrust

	func _paint() -> void:
		var last := fade(0.4)
		var tail := lerpf(-0.12, 0.72, pow(_gone, 1.7))
		var tip := 1.04 * _out + 0.08 * _late
		var thin := 1.0 - 0.55 * _gone
		for side: float in [-1.0, 1.0]:
			var pull := 0.25 * _late
			crescent(put(-0.42 + pull, side * 0.5), put(-0.12 + pull, side * 0.46), put(0.34 + pull, side * 0.03), 13.0 if _strong else 8.0, 0.3 + 0.2 * side, 0.0 if side < 0.0 else 1.5)
			for i in 4 if _strong else 2:
				var from := -chance(0.35, 0.75) + 0.5 * _late
				var level := side * chance(0.03, 0.3) + sway(9.0, side + i * 2.0) * 0.012
				thread(PackedVector2Array([put(from, level * 1.25), put(from * 0.5 + 0.08, level), put(0.24 + pull, level * 0.35)]), chance(5.0, 10.0) * thin, chance(0.0, 1.0), fade(0.2))
		if _since <= 0.0:
			return
		for side: float in [-1.0, 1.0]:
			var breath := sway(12.0, side) * 0.025
			veil(put(tail, 0.0), put(lerpf(tail, tip, 0.13), side * 0.78 * thin + breath), put(lerpf(tail, tip, 0.45), side * 0.03), put(tip, 0.0), 0.35 + 0.2 * side, last, 1.0)
			for i in 3 if _strong else 2:
				var nose := tip + 0.05 - 0.2 * i + 0.05 * _late
				var spread := (0.4 + 0.12 * i) * (0.65 + 0.7 * _late)
				thread(bow(put(nose, 0.0), put(nose - 0.2, side * spread * 0.16), put(nose - 0.42 - 0.12 * _late, side * spread)), (9.0 if _strong else 6.0) * thin, chance(0.0, 1.0), fade(0.2 + 0.08 * i))
		var wave := sway(14.0, 0.0) * 0.01
		thread(PackedVector2Array([put(tail - 0.04, 0.0), put(lerpf(tail, tip, 0.2), wave), put(lerpf(tail, tip, 0.45), -wave), put(tip + 0.08, 0.0)]), (34.0 if _strong else 20.0) * thin, 0.4, fade(0.6))
		for i in 13 if _strong else 6:
			var side := -1.0 if i % 2 == 0 else 1.0
			var speed := chance(0.35, 0.85)
			var at := put(chance(-0.35, 0.55) + speed * _late, side * chance(0.12, 0.62))
			sliver(at, _way, _long * chance(0.12, 0.3) * (1.0 - 0.6 * _gone), chance(3.0, 6.0), 1.0 - pow(_gone, 1.5))
		shine(put(tip - 0.04, 0.0), _wide * 0.8, pow(1.0 - _gone, 3.0) * 0.7)
		_sigil(put(0.27 + 0.04 * _late, 0.0), 0.3 * _wide * (0.7 + 0.3 * _out + 0.12 * _late))
		if _strong:
			_mark()
		motes(14 if _strong else 5, put(0.45, 0.0), Vector2(_long * 0.5, _wide * 0.4), _way * 40.0, _gone)

	func _sigil(at: Vector2, size: float) -> void:
		var turn := age * 3.2
		var points := PackedVector2Array()
		for i in 33:
			var far := size * (0.62 if i % 4 < 2 else 1.0)
			points.append(at + Vector2.from_angle(turn + TAU * i / 32.0) * Vector2(0.62, 1.0) * far)
		thread(points, 4.5, 0.5, fade(0.4), 1.0, false)
		var inner := PackedVector2Array()
		for i in 17:
			inner.append(at + Vector2.from_angle(-turn * 0.6 + TAU * i / 16.0) * Vector2(0.62, 1.0) * size * 0.4)
		thread(inner, 3.4, 0.2, fade(0.4), 1.0, false)

	func _mark() -> void:
		if ground > 500.0:
			return
		var stop := minf(_long * 0.95 * _out, _edge)
		var start := 14.0
		if stop - start < 12.0:
			return
		var level := ground - 1.5
		thread(PackedVector2Array([Vector2(start, level), Vector2((start + stop) * 0.5, level), Vector2(stop, level)]), 6.0, 0.3, fade(0.3))
		var x := start + fposmod(age * 26.0, 9.0)
		while x < stop - 5.0:
			sliver(Vector2(x, level - 4.0), Vector2.RIGHT, 5.0, 2.4, 0.55 * (1.0 - _gone))
			x += 9.0


class Blade:
	extends Thrust

	const _OUTER: Array[Vector2] = [Vector2(0.14, 0.12), Vector2(0.24, 0.3), Vector2(0.2, 0.46), Vector2(0.31, 0.66), Vector2(0.35, 0.44), Vector2(0.42, 0.4), Vector2(1.0, 0.0)]
	const _INNER: Array[Vector2] = [Vector2(0.27, 0.1), Vector2(0.33, 0.26), Vector2(0.4, 0.15), Vector2(0.46, 0.25), Vector2(0.8, 0.02)]

	func _paint() -> void:
		var born := clampf((tick() + 1.0) / 6.0, 0.0, 1.0)
		cloths(born)
		crescent(put(-0.06, -1.0), put(-0.42, -0.1), put(-0.2, 0.82), 17.0, 0.2, 0.0)
		crescent(put(-0.42, -0.55), put(-0.32, 0.5), put(0.08, 0.28), 10.0, 0.7, 1.0)
		crescent(put(-0.2, -0.5), put(-0.12, 0.25), put(0.2, 0.5), 15.0, 0.5, 2.0)
		var back := lerpf(-0.2, -0.72, 1.0 - pow(1.0 - born, 2.0)) - 0.05 * _late
		thread(PackedVector2Array([put(back, -0.05 + sway(9.0, 1.0) * 0.01), put(-0.25, -0.03), put(0.12, 0.0)]), 7.0 * (1.0 - 0.5 * _gone), 0.3, fade(0.4))
		thread(PackedVector2Array([put(back * 0.8, 0.05), put(-0.2, 0.04 + sway(8.0, 2.0) * 0.012), put(0.12, 0.0)]), 4.0, 0.9, fade(0.35))
		for i in 4:
			var at := put(back * chance(0.75, 1.15) - 0.08 * _late, chance(-0.22, 0.25) + sway(6.0, i * 1.7) * 0.03)
			sliver(at, _way.rotated(chance(-0.3, 0.3) + sway(5.0, i) * 0.1), chance(8.0, 18.0), 5.0, 1.0 - _gone)
		if _since <= 0.0:
			return
		var slide := 0.06 * _late
		var grow := _out * (1.0 + 0.04 * _late)
		var melt := fade(0.42)
		var left := _edge_line(_OUTER, -1.0, grow, slide)
		var right := _edge_line(_OUTER, 1.0, grow, slide)
		var first := _spots.size()
		sheet(_even(left), _even(right), Color(0.4, melt, 0.0, 1.0), 50.0)
		for i in range(first, _spots.size()):
			_uvs[i].x = 50.0 + clampf(_spots[i].dot(_way) / (_long * 1.2), 0.0, 0.999)
		var wide := 12.0 * (1.0 - 0.35 * _gone) + 4.0 * maxf(1.0 - _since / 7.0, 0.0)
		for path: PackedVector2Array in [left, right]:
			thread(path, wide, 0.4, melt, 1.0, false)
		for side: float in [-1.0, 1.0]:
			thread(_edge_line(_INNER, side, grow, slide), 4.5, 0.8, fade(0.32), 0.95, false)
		var heart := put(0.13 + slide, 0.0)
		shine(heart, _wide * (0.62 + 0.05 * sway(16.0, 0.0)), pow(1.0 - _gone, 1.6) * 0.9)
		for i in 16:
			var side := 1.0 if i % 2 == 0 else -1.0
			var lean := side * chance(0.35, 2.3)
			var way := _way.rotated(lean + sway(5.0, i * 1.3) * 0.12)
			var long := _wide * chance(0.32, 0.62) * _out * (1.0 + 0.25 * _late)
			thread(bow(heart + way * _wide * 0.08, heart + way * long * 0.75, heart + way.rotated(-side * (0.75 + 0.35 * _late)) * long, 0.0, 1.0), 4.5, chance(0.0, 1.0), fade(0.25))
		for i in 3:
			sliver(put(chance(0.6, 0.95) + 0.22 * _late, (chance(0.3, 0.5)) * (1.0 if i == 1 else -1.0) + sway(7.0, i * 2.0) * 0.02), _way.rotated(0.08 if i != 1 else -0.08), _long * chance(0.12, 0.2), 6.0, 1.0 - pow(_gone, 2.0))
		motes(16, put(0.25, -0.15), Vector2(_long * 0.6, _wide * 0.55), Vector2(26.0, -20.0), _gone)

	func cloths(born: float) -> void:
		for i in 6:
			var phase := chance(0.0, TAU)
			var low := i % 3 != 0
			var at := put(chance(-0.3, 0.34), chance(0.35, 0.62) if low else -chance(0.55, 0.85)) + Vector2(-6.0 * _late, -10.0 * _late + sway(5.0, phase) * 2.5)
			var long := _wide * chance(0.65, 1.0) * (0.4 + 0.6 * born) * (1.0 + 0.25 * _late)
			at.y = minf(at.y, ground - long * 0.28)
			cloth(at, _way.rotated(chance(-0.35, 0.35) + sway(4.0, phase) * 0.09), long, long * 0.55, chance(0.0, 1.0), _gone * 1.05, born)

	func _edge_line(shape: Array[Vector2], side: float, grow: float, slide: float) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in shape.size():
			var spot := shape[i]
			var shake := sway(13.0, i * 1.9 + side) * 0.012 if i < shape.size() - 1 else 0.0
			points.append(put(spot.x * grow + slide, side * (spot.y * minf(grow + 0.1, 1.0) + shake)))
		return points

	func _even(path: PackedVector2Array) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in path.size() - 1:
			for k in 4:
				points.append(path[i].lerp(path[i + 1], k / 4.0))
		points.append(path[-1])
		return points


class Rift:
	extends Force

	const _CUT := 11.0
	const _STAY := 34.0
	const _START := PI * 2.1
	const _WHOLE := PI * 2.22
	const _SPIN := PI * 2.6
	const _STEPS := 40

	var _round: Vector2
	var _behind: bool
	var _spun := 0.0
	var _head := 0.0

	func _init(element: SlashElement, dir: int, size: float, floor_at: float, behind: bool, pattern: int) -> void:
		super(element, _CUT + _STAY)
		_seed = pattern
		_behind = behind
		if behind:
			z_index = -1
		scale.x = dir
		_round = Vector2(size, size * 0.3)
		ground = floor_at

	func _build() -> void:
		reroll()
		var now := tick()
		var run := 1.0 - pow(1.0 - clampf((now + 1.0) / _CUT, 0.0, 1.0), 1.5)
		var gone := clampf((now - _CUT) / _STAY, 0.0, 1.0)
		_head = _START - _WHOLE * run
		_spun = _SPIN * (1.0 - pow(1.0 - share(), 1.8))
		var gape := minf(now / 5.0, 1.0) * (1.0 + 0.1 * sway(10.0, 0.0)) * (1.0 - pow(gone, 3.6))
		_tear(gape, gone)
		for i in 3:
			_streak(1.1 + 0.09 * i + 0.08 * gone, _START - _WHOLE * run - _spun * 0.9 - i * 2.1, PI * lerpf(0.9, 0.55, gone) * minf(run * 1.4, 1.0), (8.0 - 1.5 * i) * (1.0 - gone), gone)
		for i in 10:
			var angle := _turned(i / 10.0 * TAU + chance(0.0, 0.3))
			var middle := Vector2.from_angle(angle) * _round + Vector2(0.0, chance(-14.0, 6.0))
			var way := Vector2.from_angle(chance(-0.4, 0.3))
			var long := _round.x * chance(0.26, 0.46) * minf(now / 6.0, 1.0)
			var own := chance(0.0, 1.0)
			if _shown(angle) and long > 2.0:
				var lift := way.orthogonal() * long * 0.17 * (1.0 - pow(gone, 1.8)) * (1.0 + 0.12 * sway(11.0, i * 2.0))
				sheet(bow(middle - way * long, middle + lift, middle + way * long), bow(middle - way * long, middle - lift * 0.6, middle + way * long), Color(own, gone, 0.0, 1.0), 40.0)
		for i in 22:
			var angle := _turned((i + chance(0.1, 0.9)) / 22.0 * TAU)
			var way := Vector2(chance(-0.6, 0.6), -1.0 if i % 2 == 0 else 1.0).normalized()
			var reach := _round.x * chance(0.14, 0.34) * minf(now / 8.0, 1.0)
			_crack(Vector2.from_angle(angle) * _round, way, reach, chance(0.0, 1.0), gone, _shown(angle) and reach > 1.0)
		for i in 26:
			var angle := _turned((i + chance(0.0, 1.0)) / 26.0 * TAU)
			var up := -1.0 if chance(0.0, 1.0) < 0.7 else 1.0
			var drift := Vector2(chance(-12.0, 12.0), up * chance(12.0, 34.0)) * (1.0 - pow(1.0 - gone, 2.0))
			var size := chance(3.0, 7.5) * (1.0 - 0.6 * gone)
			var turn := chance(0.0, TAU) + age * chance(-4.0, 4.0)
			var own := chance(0.0, 1.0)
			if _shown(angle):
				_shard(Vector2.from_angle(angle) * _round * 1.06 + Vector2(0.0, up * 7.0) + drift, size, turn, own, gone)
		if not _behind:
			motes(20, Vector2(0.0, 0.0), Vector2(_round.x, 24.0), Vector2(0.0, -22.0), gone)

	func _turned(angle: float) -> float:
		return fposmod(angle - _spun, TAU)

	func _shown(angle: float) -> bool:
		return (sin(angle) < 0.0) == _behind and angle > _head - TAU * float(angle > _START)

	func _tear(gape: float, gone: float) -> void:
		var from := PI * 2.06 if _behind else PI * 1.06
		var to := maxf(PI * 0.94 if _behind else PI * -0.06, _head)
		if to >= from - 0.05:
			return
		var tint := Color(0.3, gone, 0.0, 1.0)
		for i in _STEPS + 1:
			var angle := lerpf(from, to, float(i) / _STEPS)
			var pointed := clampf((angle - _head) / 0.7, 0.0, 1.0) if _head > to - 0.01 else 1.0
			var bulge := 1.0 + 0.4 * sin(2.0 * (angle + _spun))
			var across := clampf(sin(PI * (from - angle) / (PI * 1.12)), 0.0, 1.0)
			var thick := _round.x * (0.27 if _behind else 0.32) * pow(across, 0.7) * pointed * gape * bulge
			var spot := Vector2.from_angle(angle) * _round
			_spots.append_array([Vector2(spot.x, spot.y - thick * 0.55), Vector2(spot.x, minf(spot.y + thick * 0.55, ground - 2.0))])
			_tints.append_array([tint, tint])
			var along := 41.0 + (angle + _spun) / (PI * 1.2)
			_uvs.append_array([Vector2(along, 0.0), Vector2(along, 1.0)])
			if i > 0:
				var at := _spots.size() - 2
				_index.append_array([at - 2, at, at - 1, at, at + 1, at - 1])

	func _streak(size: float, nose: float, long: float, wide: float, gone: float) -> void:
		var part := PackedVector2Array()
		for i in 49:
			var angle := nose + long * i / 48.0
			if (sin(angle) < 0.0) == _behind:
				var spot := Vector2.from_angle(angle) * _round * size
				part.append(Vector2(spot.x, minf(spot.y, ground - 2.0)))
			elif part.size() > 0:
				break
		if part.size() > 3 and wide > 0.5:
			thread(part, wide, 0.3, gone)

	func _crack(from: Vector2, way: Vector2, long: float, own: float, gone: float, shown: bool) -> void:
		var points := PackedVector2Array([from])
		var at := from
		for i in 4:
			at += way.rotated(chance(-0.75, 0.75)) * long * 0.25
			points.append(Vector2(at.x, minf(at.y, ground - 2.0)))
		if shown:
			thread(points, 3.6 * (1.0 - 0.5 * gone), own, gone * 1.1)

	func _shard(at: Vector2, size: float, turn: float, own: float, gone: float) -> void:
		if at.y + size > ground:
			return
		var tips: Array[Vector2] = []
		for i in 3:
			tips.append(at + Vector2.from_angle(turn + TAU * i / 3.0 + own) * size * (0.7 + 0.6 * float(i == 1)))
		sheet(PackedVector2Array([tips[0], tips[1]]), PackedVector2Array([tips[0], tips[2]]), Color(own, gone * 0.6, 0.0, 1.0), 50.0)
		thread(PackedVector2Array([tips[0], tips[1], tips[2], tips[0]]), 2.6, own, gone * 0.9, 1.0, false)


class Pierce:
	extends Force

	var _way: Vector2
	var _size: float
	var _strong: bool
	var _dark: bool

	func _init(element: SlashElement, dir: int, tilt: float, size: float, strong: bool, floor_at: float) -> void:
		super(element, 28.0 if strong else 17.0)
		scale.x = dir
		_way = Vector2.from_angle(deg_to_rad(tilt))
		_size = size
		_strong = strong
		_dark = element.dark_color.v < 0.5
		ground = floor_at

	func _build() -> void:
		reroll()
		var gone := share()
		var out := 1.0 - pow(1.0 - gone, 3.0)
		var melt := clampf((gone - 0.3) / 0.7, 0.0, 1.0)
		shine(Vector2.ZERO, _size * (1.1 + 0.3 * out), pow(1.0 - gone, 2.0) * 0.6)
		thread(PackedVector2Array([-_way * _size * (1.2 - out), _way * _size * 0.5, _way * _size * (1.4 + 1.6 * out)]), _size * 0.34 * (1.0 - gone) + 1.5, 0.2, melt)
		for i in 9 if _strong else 5:
			var side := 1.0 if i % 2 == 0 else -1.0
			var way := _way.rotated(side * (chance(0.3, 2.4) if _dark else chance(0.08, 0.85)) + sway(6.0, i * 1.4) * 0.1)
			var long := _size * chance(0.9, 1.7) * (0.35 + 0.65 * out)
			var from := way * _size * 0.55 * out
			var to := from + way.rotated(-side * (0.8 if _dark else 0.35)) * long
			if maxf(from.y, to.y) < ground - 2.0:
				thread(bow(from, from + way * long * 0.6, to), 4.0 if _strong else 3.0, chance(0.0, 1.0), melt)
		for i in 3 if _strong else 1:
			var phase := chance(0.0, TAU)
			var at := Vector2.from_angle(phase) * _size * 0.6 + Vector2(6.0 * out, -9.0 * out)
			if _dark:
				cloth(at, _way.rotated(sway(5.0, phase) * 0.3), _size * 1.5, _size * 0.9, chance(0.0, 1.0), gone * 1.05)
			else:
				var end := _way.rotated(chance(-0.7, 0.7)) * _size * (1.2 + 1.2 * out)
				var bend := end.orthogonal() * chance(-0.5, 0.5) + end * 0.5
				veil(Vector2.ZERO, bend, end * 0.5, end, chance(0.0, 1.0), melt, 0.7)
		motes(9 if _strong else 4, _way * _size * 0.6, Vector2.ONE * _size, _way * 30.0 + Vector2(0.0, -14.0), gone)
