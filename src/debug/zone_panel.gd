class_name ZonePanel
extends VBoxContainer

@export var player: Player
@export var start_open := true
@export var font_size := 9

const _HIT_ROWS := [["Forward", "center:x", -40.0, 120.0], ["Height", "center:y", -140.0, 20.0], ["Radius", "radius", 10.0, 200.0], ["Squash", "squash", 0.1, 1.5]]
const _GROUND_ROWS := [["Ground", "ground_reach", 0.0, 300.0], ["Tall", "ground_height", 10.0, 120.0]]
const _WAVE_ROWS := [["Wave", "wave_reach", 0.0, 600.0], ["Tall", "wave_height", 10.0, 160.0]]
const _RUSH_ROWS := [["Rush", "rush_distance", 1.0, 400.0]]
const _BLINK_ROWS := [["Radius", "blink_range", 0.0, 500.0], ["Stop gap", "blink_gap", 16.0, 100.0]]
const _LEDGE_ROWS := [["Forward", "ledge_reach", 0.0, 80.0], ["Bottom", "ledge_check_low", 0.0, 70.0], ["Top", "ledge_check_high", 20.0, 120.0]]
const _MAGNET_ROWS := [["Height", "ledge_magnet_height", 0.0, 120.0]]

var overlay := ZoneOverlay.new()

var _save: Button
var _frame := PanelContainer.new()
var _rows := VBoxContainer.new()
var _changed: Array[Resource] = []


func _ready() -> void:
	overlay.player = player
	overlay.hitter = player.get_node("AttackHitter")
	player.add_child.call_deferred(overlay)
	var top := HBoxContainer.new()
	_save = _button("Save", save)
	_save.disabled = true
	top.add_child(_button("Zones (F1)", _flip))
	top.add_child(_save)
	add_child(top)
	_frame.add_child(_rows)
	_rows.add_theme_constant_override(&"separation", 0)
	add_child(_frame)
	player.weapon_swapped.connect(_build)
	player.ascension.started.connect(_build)
	player.ascension.ended.connect(_build)
	_show(start_open)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F1:
		_flip()


func save() -> void:
	for resource in _changed:
		var uid := ResourceLoader.get_resource_uid(resource.resource_path)
		var error := ResourceSaver.save(resource)
		if error == OK and uid != ResourceUID.INVALID_ID:
			error = ResourceSaver.set_uid(resource.resource_path, uid)
		if error != OK:
			_save.text = "Not saved: %s" % error_string(error)
			return
	_changed.clear()
	_save.text = "Saved"
	_save.disabled = true


func _flip() -> void:
	_show(not _frame.visible)


func _show(open: bool) -> void:
	_frame.visible = open
	overlay.visible = open
	if open:
		_build()


func _build() -> void:
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	var weapon := player.weapon()
	if weapon.resource_path.is_empty():
		weapon = player.weapons[player.weapon_index]
	overlay.hit_index = mini(overlay.hit_index, weapon.hits.size() - 1)
	_header("Attack range", ZoneOverlay.HIT)
	if overlay.shown[ZoneOverlay.HIT]:
		_rows.add_child(_hit_picker(weapon))
		_sliders(weapon.hits[overlay.hit_index], weapon, _HIT_ROWS)
		if weapon.hits[overlay.hit_index].ground_hit != null:
			_sliders(weapon.hits[overlay.hit_index], weapon, _GROUND_ROWS)
		if weapon.hits[overlay.hit_index].wave_hit != null:
			_sliders(weapon.hits[overlay.hit_index], weapon, _WAVE_ROWS)
		if weapon.hits[overlay.hit_index].rush_distance > 0.0:
			_sliders(weapon.hits[overlay.hit_index], weapon, _RUSH_ROWS)
	if weapon.blink_range > 0.0 or weapon in _changed:
		_header("Leap range" if weapon.path_hit != null else "Blink range", ZoneOverlay.BLINK)
		if overlay.shown[ZoneOverlay.BLINK]:
			_sliders(weapon, weapon, _BLINK_ROWS)
	_header("Slam range", ZoneOverlay.SLAM)
	if overlay.shown[ZoneOverlay.SLAM]:
		_sliders(player.stats.slam_hit, player.stats, _HIT_ROWS.slice(2))
	_header("Ledge zone", ZoneOverlay.LEDGE)
	if overlay.shown[ZoneOverlay.LEDGE]:
		_sliders(player.stats, player.stats, _LEDGE_ROWS)
	_header("Ledge magnet zone", ZoneOverlay.MAGNET)
	if overlay.shown[ZoneOverlay.MAGNET]:
		_sliders(player.stats, player.stats, _MAGNET_ROWS)
	_header("Enemy hurtbox", ZoneOverlay.TARGET)


func _header(text: String, kind: StringName) -> void:
	var box := CheckBox.new()
	box.text = text
	box.button_pressed = overlay.shown[kind]
	box.focus_mode = Control.FOCUS_NONE
	box.add_theme_font_size_override(&"font_size", font_size)
	for state: StringName in [&"font_color", &"font_pressed_color", &"font_hover_color", &"font_hover_pressed_color"]:
		box.add_theme_color_override(state, ZoneOverlay.COLORS[kind])
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		box.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	box.add_theme_constant_override(&"icon_max_width", 10)
	box.add_theme_color_override(&"checkbox_unchecked_color", Color(2.5, 2.5, 2.5))
	box.toggled.connect(_switch.bind(kind))
	_rows.add_child(box)


func _switch(on: bool, kind: StringName) -> void:
	overlay.shown[kind] = on
	_build.call_deferred()


func _hit_picker(weapon: Weapon) -> HFlowContainer:
	var row := HFlowContainer.new()
	var group := ButtonGroup.new()
	for index in weapon.hits.size():
		var button := _button("Hit %d" % (index + 1), _pick_hit.bind(index))
		button.toggle_mode = true
		button.button_group = group
		button.set_pressed_no_signal(index == overlay.hit_index)
		row.add_child(button)
	return row


func _pick_hit(index: int) -> void:
	overlay.hit_index = index
	_build.call_deferred()


func _sliders(target: Resource, file: Resource, rows: Array) -> void:
	for row: Array in rows:
		var path := NodePath(row[1])
		var start: float = target.get_indexed(path)
		var line := HBoxContainer.new()
		var slider := HSlider.new()
		slider.min_value = minf(row[2], start)
		slider.max_value = maxf(row[3], start)
		slider.step = 0.01 if row[3] < 10.0 else 1.0
		slider.value = start
		slider.focus_mode = Control.FOCUS_NONE
		slider.custom_minimum_size = Vector2(84.0, 13.0)
		var number := _text("%s" % snappedf(start, 0.01), 26.0)
		slider.value_changed.connect(_change.bind(target, file, path, number))
		line.add_child(_text(row[0], 50.0))
		line.add_child(slider)
		line.add_child(number)
		_rows.add_child(line)


func _change(value: float, target: Resource, file: Resource, path: NodePath, number: Label) -> void:
	target.set_indexed(path, value)
	number.text = "%s" % snappedf(value, 0.01)
	if not file in _changed:
		_changed.append(file)
	_save.text = "Save"
	_save.disabled = false


func _text(text: String, width: float) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.x = width
	label.add_theme_font_size_override(&"font_size", font_size)
	return label


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.add_theme_font_size_override(&"font_size", font_size)
	button.pressed.connect(action)
	return button
