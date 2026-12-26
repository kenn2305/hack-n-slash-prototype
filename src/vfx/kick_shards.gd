class_name KickShards
extends RefCounted

const PAINT := preload("res://src/vfx/kick_shard.gdshader")
const BLACK := 0
const RED := 1
const WHITE := 2
const GREY := 3


class Splinters:
	extends KickShapes.Shape

	var ground := 1000.0
	var _spots := PackedVector2Array()
	var _tints := PackedColorArray()
	var _uvs := PackedVector2Array()
	var _index := PackedInt32Array()

	func _init(element: SlashElement, ticks: float) -> void:
		super(element, ticks)
		var paint := ShaderMaterial.new()
		paint.shader = PAINT
		paint.set_shader_parameter("core", element.core_color)
		paint.set_shader_parameter("mid", element.mid_color)
		paint.set_shader_parameter("deep", element.edge_color)
		paint.set_shader_parameter("soot", element.smoke_color)
		material = paint

	func _draw() -> void:
		_spots.clear()
		_tints.clear()
		_uvs.clear()
		_index.clear()
		_build()
		if not _index.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _index, _spots, _tints, _uvs)

	func _build() -> void:
		pass

	func strip(points: PackedVector2Array, wide: float, thin: float, tint: Color, shift: float) -> void:
		var first := _spots.size()
		var last := points.size() - 1
		for i in points.size():
			var along := float(i) / last
			var side := (points[mini(i + 1, last)] - points[maxi(i - 1, 0)]).normalized().orthogonal() * lerpf(wide, thin, along) * 0.5
			_spots.append_array([points[i] + side, points[i] - side])
			_tints.append_array([tint, tint])
			_uvs.append_array([Vector2(shift + along * 0.999, 0.0), Vector2(shift + along * 0.999, 1.0)])
			if i > 0:
				var at := first + i * 2
				_index.append_array([at - 2, at, at - 1, at, at + 1, at - 1])

	func splinter(middle: Vector2, way: Vector2, long: float, wide: float, kind: int, own: float, gone := 0.0, alpha := 1.0) -> void:
		strip(PackedVector2Array([middle - way * long * 0.45, middle + way * long * 0.55]), wide, wide, Color(kind / 4.0, own, clampf(gone, 0.0, 1.0), alpha), 0.0)

	func hot(points: PackedVector2Array, wide: float, power: float) -> void:
		strip(points, wide, wide * 0.3, Color(1.0, 1.0, 1.0, clampf(power, 0.0, 1.0)), 20.0)

	func square(at: Vector2, half: Vector2, tint: Color, shift: float) -> void:
		var first := _spots.size()
		var low := clampf((ground + 1.0 - at.y + half.y) / (half.y * 2.0), 0.0, 1.0)
		var bottom := at.y - half.y + half.y * 2.0 * low
		_spots.append_array([at - half, at + Vector2(half.x, -half.y), Vector2(at.x + half.x, bottom), Vector2(at.x - half.x, bottom)])
		_tints.append_array([tint, tint, tint, tint])
		_uvs.append_array([Vector2(shift, 0.0), Vector2(shift + 0.999, 0.0), Vector2(shift + 0.999, low), Vector2(shift, low)])
		_index.append_array([first, first + 1, first + 2, first, first + 2, first + 3])

	func flare(at: Vector2, size: float, power: float) -> void:
		square(at, Vector2(size, size), Color(1.0, 1.0, 1.0, clampf(power, 0.0, 1.0)), 50.0)

	func puff(at: Vector2, half: Vector2, which: int, density: float, lit: float) -> void:
		square(at, half, Color(clampf(lit, 0.0, 1.0), 0.0, 0.0, clampf(density, 0.0, 1.0)), 100.0 + which * 2.0)


class Swing:
	extends Splinters

	const _LEAVE := 9.0

	var path: PackedVector2Array

	func _init(element: SlashElement, way: PackedVector2Array, dir: int) -> void:
		path = way
		super(element, way.size() + _LEAVE)
		scale.x = dir

	func _build() -> void:
		var last := path.size() - 1.0
		var leave := clampf((tick() - last) / _LEAVE, 0.0, 1.0)
		var head := minf(tick() + 1.0, last)
		var tail := last * leave * 0.6
		for layer: Vector4 in [Vector4(26.0, 0.0, BLACK, 0.1), Vector4(18.0, -3.0, RED, 0.4), Vector4(8.0, 3.0, WHITE, 0.7), Vector4(7.0, -8.0, RED, 0.9)]:
			var points := PackedVector2Array()
			for i in 11:
				var moment := lerpf(tail, head, i / 10.0)
				var k := mini(int(moment), path.size() - 2)
				points.append(path[k].lerp(path[k + 1], moment - k) + Vector2(layer.y, 0.0))
			strip(points, layer.x, layer.x, Color(layer.z / 4.0, layer.w, leave, 1.0), 0.0)


class Rush:
	extends Splinters

	const _LEAVE := 18.0
	const _GAP := 5.0

	var player: Node2D
	var way := 1
	var grow := 13.0
	var _length := 0.0
	var _stopped := -1.0
	var _pieces: Array[Dictionary] = []

	func _init(element: SlashElement, runner: Node2D, dir: int, ticks: float) -> void:
		player = runner
		way = dir
		grow = ticks
		super(element, ticks + _LEAVE)
		scale.x = dir
		for i in 60:
			var kind: int = [BLACK, RED, GREY, RED, BLACK, WHITE][i % 6]
			var lane := randf_range(-1.0, 1.0)
			_pieces.append({x = i * _GAP, y = lane * (12.0 if i % 3 == 0 else 25.0), tilt = randf_range(-0.05, 0.05) - lane * 0.05, long = randf_range(45.0, 130.0), wide = randf_range(3.0, 7.0) if kind >= WHITE else randf_range(6.0, 16.0), kind = kind, own = randf(), late = randf_range(0.0, 0.4), fast = randf_range(20.0, 90.0)})

	func _build() -> void:
		var now := maxf((player.global_position.x - global_position.x) * way + 34.0, 10.0)
		if _stopped < 0.0:
			if tick() > 3.0 and now - _length < 1.0 or tick() > grow:
				_stopped = tick()
			_length = maxf(_length, now)
		var leave := 0.0 if _stopped < 0.0 else clampf((tick() - _stopped) / _LEAVE, 0.0, 1.0)
		for i in int(_length / 24.0):
			puff(Vector2(i * 24.0 + 14.0 * leave, sin(i * 2.3) * 9.0 - 8.0 * leave), Vector2(32.0, 21.0) * (0.8 + 0.5 * leave), i, 0.75 * (1.0 - leave), 0.5 * (1.0 - leave))
		for piece in _pieces:
			var room: float = _length - piece.x
			if room < 12.0:
				break
			var gone := clampf((leave - piece.late * 0.6) / 0.6, 0.0, 1.0)
			if gone < 1.0:
				splinter(Vector2(piece.x + piece.fast * leave, piece.y * minf(0.35 + piece.x / 90.0, 1.0)), Vector2.from_angle(piece.tilt), minf(piece.long, room * 1.5), piece.wide, piece.kind, piece.own, gone)


class Nose:
	extends Splinters

	var player: Node2D
	var _before := INF

	func _init(element: SlashElement, runner: Node2D, dir: int, ticks: float) -> void:
		player = runner
		super(element, ticks)
		scale.x = dir

	func _build() -> void:
		if tick() > 3.0 and absf(player.global_position.x - _before) < 0.5:
			queue_free()
		_before = player.global_position.x
		var tip := Vector2(30.0, 0.0)
		flare(tip - Vector2(6.0, 0.0), 30.0, 0.6)
		for side: float in [-1.0, 1.0]:
			reroll(int(tick() / 2.0) + int(side) * 50)
			for i in 9:
				var spread := rng.randf_range(0.25, 1.0)
				var back := Vector2(rng.randf_range(-90.0, -30.0), side * 46.0 * spread)
				var front := tip.lerp(back, rng.randf_range(0.0, 0.25))
				var kind: int = [BLACK, RED, BLACK, WHITE, RED, GREY][i % 6]
				splinter(back.lerp(front, 0.45), (front - back).normalized(), back.distance_to(front), rng.randf_range(4.0, 7.0) if kind >= WHITE else rng.randf_range(8.0, 15.0), kind, rng.randf())


class Stomp:
	extends Splinters

	const _FLIGHT := 9.0
	const _WAVE := 6.0
	const _STAY := 15.0
	const _TILT := -0.05

	var reach := 165.0
	var _pieces: Array[Dictionary] = []
	var _puffs: Array[Vector4] = []

	func _init(element: SlashElement, length: float, dir: int, floor_at: float) -> void:
		reach = length
		super(element, 42.0)
		ground = floor_at - 1.0
		scale.x = dir
		for i in 12:
			var far := randf_range(0.1, 0.95)
			_puffs.append(Vector4(far * reach, randf_range(-32.0, 28.0) * far, randf_range(24.0, 40.0), randf_range(40.0, 110.0)))
		_add(18, BLACK, 0.27, Vector2(70.0, 140.0), Vector2(10.0, 22.0))
		_add(12, GREY, 0.3, Vector2(30.0, 80.0), Vector2(4.0, 9.0))
		_add(22, RED, 0.24, Vector2(60.0, 140.0), Vector2(7.0, 18.0))
		_add(18, WHITE, 0.22, Vector2(40.0, 120.0), Vector2(2.5, 7.0))
		_add(18, RED, 0.3, Vector2(25.0, 80.0), Vector2(3.0, 8.0))

	func _add(count: int, kind: int, spread: float, long: Vector2, wide: Vector2) -> void:
		for i in count:
			var lane := (i + randf_range(0.1, 0.9)) / count * 2.0 - 1.0
			var late := randf()
			_pieces.append({way = Vector2.from_angle(_TILT + lane * spread), far = reach * lerpf(1.1, 0.45, late) * (1.0 - 0.2 * absf(lane)), wait = late * _WAVE, long = randf_range(long.x, long.y), wide = randf_range(wide.x, wide.y), kind = kind, own = randf(), late = randf_range(0.0, 0.5), fast = randf_range(30.0, 95.0)})

	func _process(delta: float) -> void:
		super(KickShapes.unfrozen(delta))

	func _build() -> void:
		var over := clampf((tick() - _STAY) / (life * KickShapes.FPS - _STAY), 0.0, 1.0)
		var front := reach * _shot(tick() + 1.0)
		for i in _puffs.size():
			var piece := _puffs[i]
			var since := tick() - _FLIGHT * piece.x / reach
			if since > 0.0:
				var rise := 1.0 - exp(-since * 0.08)
				puff(Vector2(piece.x + piece.w * rise, piece.y - 12.0 * rise), Vector2(1.35, 1.0) * piece.z * (0.5 + 0.9 * rise), i + 20, 0.8 * (1.0 - over), 0.6 * exp(-since * 0.25))
		for piece in _pieces:
			var since: float = tick() + 1.0 - piece.wait
			var gone := clampf((over - piece.late * 0.6) / 0.5, 0.0, 1.0)
			if since <= 0.0 or gone >= 1.0:
				continue
			var glide: float = piece.fast * (1.0 - exp(-maxf(since - _FLIGHT * 0.6, 0.0) * 0.07))
			var nose: float = piece.far * _shot(since) + glide
			var long: float = minf(piece.long * (1.0 + 0.5 * exp(-since * 0.3)), nose)
			var at: Vector2 = piece.way * (nose - long * 0.55)
			at.y = minf(at.y, ground - absf(piece.way.y) * long * 0.5)
			splinter(at, piece.way, long, piece.wide * minf(0.4 + since / 6.0, 1.0), piece.kind, piece.own, gone)
		flare(Vector2(4.0, 0.0), 46.0, exp(-tick() * 0.3))
		flare(Vector2.from_angle(_TILT) * front * 0.72, 34.0, 0.6 * exp(-tick() * 0.2))

	func _shot(ticks: float) -> float:
		return 1.0 - pow(1.0 - clampf(ticks / _FLIGHT, 0.0, 1.0), 1.7)


class Impact:
	extends Splinters

	var size := 26.0

	func _init(element: SlashElement, reach: float, dir: int) -> void:
		size = reach
		super(element, 15.0)
		scale.x = dir

	func _build() -> void:
		var out := 1.0 - exp(-(tick() + 1.5) * 0.35)
		var gone := clampf((tick() - 4.0) / 11.0, 0.0, 1.0)
		reroll()
		for i in 18:
			var lane := (i * 7 % 18 + rng.randf_range(0.1, 0.9)) / 18.0 * 2.0 - 1.0
			var way := Vector2.from_angle(lane * 1.3 - 0.1)
			var long := size * rng.randf_range(0.7, 1.9) * (1.35 - 0.6 * absf(lane))
			splinter(way * long * (0.15 + 0.55 * out), way, long, rng.randf_range(2.5, 8.0), [BLACK, RED, WHITE, RED][i % 4], rng.randf(), gone)
		flare(Vector2.ZERO, size * 1.2, exp(-tick() * 0.35) * 0.7)


class Cracks:
	extends Splinters

	var _line := PackedVector2Array()
	var _dust: Array[Vector3] = []
	var _reach := 165.0

	func _init(element: SlashElement, length: float, dir: int) -> void:
		_reach = length
		super(element, 50.0)
		scale.x = dir
		var steps := maxi(int(length / 6.0), 2)
		for i in steps + 1:
			_line.append(Vector2(length * i / steps, randf_range(-1.0, 1.0)))
		for i in 8:
			var half := randf_range(12.0, 24.0)
			_dust.append(Vector3(randf_range(0.0, maxf(length - half * 2.0, 0.0)), half, randf_range(6.0, 26.0)))

	func _build() -> void:
		var front := _reach * minf((tick() + 1.0) / 6.0, 1.0)
		var heat := pow(1.0 - age / life, 1.7)
		var shown := PackedVector2Array()
		for spot in _line:
			if spot.x <= front:
				shown.append(spot)
		if shown.size() > 1:
			hot(shown, 2.6, heat)
		var rise := 1.0 - exp(-age * 4.0)
		ground = 0.0
		for i in _dust.size():
			var bit := _dust[i]
			if bit.x <= front:
				puff(Vector2(bit.x, -4.0 - bit.z * rise), Vector2(1.5, 1.0) * bit.y * (0.5 + 0.8 * rise), i + 50, 0.6 * (1.0 - age / life), 0.25 * heat)


class Debris:
	extends Splinters

	var _bits: Array[Vector4] = []

	func _init(element: SlashElement, count: int, dir: int, fast: float, floor_at: float) -> void:
		super(element, 42.0)
		ground = floor_at - 1.0
		for i in count:
			var angle := randf_range(-0.95, 0.4)
			var speed := randf_range(0.2, 1.0) * fast
			_bits.append(Vector4(cos(angle) * speed * dir, sin(angle) * speed, randf_range(4.0, 13.0), randf_range(-12.0, 12.0)))

	func _build() -> void:
		var slow := (1.0 - exp(-age * 4.5)) / 4.5
		var brake := exp(-age * 4.5)
		for i in _bits.size():
			var bit := _bits[i]
			var at := Vector2(bit.x, bit.y) * slow + Vector2(0.0, 190.0 * age * age)
			at.y = minf(at.y, ground)
			var speed := Vector2(bit.x, bit.y) * brake + Vector2(0.0, 380.0 * age)
			var way := speed.normalized() if i % 3 == 0 else Vector2.from_angle(bit.w * (age + 0.4))
			var gone := clampf((age / life - 0.4) / 0.6, 0.0, 1.0)
			splinter(at, way, bit.z * (1.0 + (speed.length() * 0.004 if i % 3 == 0 else 0.0)), 2.0 + bit.z * 0.22, [RED, BLACK, GREY, WHITE][i % 4], fposmod(i * 0.37, 1.0), gone)


class Marks:
	extends Splinters

	var area := Vector2(26.0, 60.0)

	func _init(element: SlashElement, size: Vector2, ticks: float) -> void:
		area = size
		super(element, ticks)

	func _build() -> void:
		var gone := age / life
		reroll()
		for i in 6:
			var at := Vector2(rng.randf_range(-0.3, 0.3) * area.x, rng.randf_range(-0.35, 0.3) * area.y)
			splinter(at, Vector2.from_angle(rng.randf_range(-0.8, -0.2)), area.x * rng.randf_range(0.6, 1.2), rng.randf_range(3.0, 6.0), [BLACK, RED, WHITE][i % 3], rng.randf(), gone)
