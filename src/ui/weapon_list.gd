class_name WeaponList
extends VBoxContainer

@export var player: Player
@export var button_size := Vector2(92.0, 18.0)
@export var font_size := 10
@export var idle_color := Color(0.08, 0.09, 0.14, 0.75)
@export var hover_color := Color(0.2, 0.23, 0.34, 0.9)
@export var chosen_color := Color(0.86, 0.89, 1.0, 0.95)

var _group := ButtonGroup.new()


func _ready() -> void:
	for index in player.weapons.size():
		add_child(_make_button(index))
	player.weapon_swapped.connect(_show_chosen)
	_show_chosen()


func _make_button(index: int) -> Button:
	var button := Button.new()
	button.text = player.weapons[index].display_name
	button.toggle_mode = true
	button.button_group = _group
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = button_size
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override(&"font_size", font_size)
	button.add_theme_color_override(&"font_pressed_color", Color.BLACK)
	button.add_theme_color_override(&"font_hover_pressed_color", Color.BLACK)
	button.add_theme_stylebox_override(&"normal", _box(idle_color))
	button.add_theme_stylebox_override(&"hover", _box(hover_color))
	button.add_theme_stylebox_override(&"pressed", _box(chosen_color))
	button.add_theme_stylebox_override(&"hover_pressed", _box(chosen_color))
	button.pressed.connect(player.select_weapon.bind(index))
	return button


func _box(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_content_margin_all(2.0)
	box.content_margin_left = 6.0
	return box


func _show_chosen() -> void:
	for button: Button in get_children():
		button.set_pressed_no_signal(button.get_index() == player.weapon_index)
