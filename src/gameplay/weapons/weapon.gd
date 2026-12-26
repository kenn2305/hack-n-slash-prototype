class_name Weapon
extends Resource

const _RED := preload("res://src/vfx/elements/gale_red.tres")
const _RED_LOOK := 1

@export var display_name := ""
@export var clip: StringName
@export var look := 0
@export_range(0.5, 2.0, 0.05) var pace := 1.0
@export var voice: VoiceSet
@export var hits: Array[AttackHit]

@export_group("Barrage")
@export var barrage_from := -1
@export var barrage_loop := -1
@export var barrage_exit := 0.0

@export_group("Blink")
@export var blink_range := 0.0
@export var blink_height := 90.0
@export var blink_gap := 38.0
@export var blink_time := 0.1

@export_group("Leap")
@export var leap_clip: StringName
@export var crouch_time := 0.11
@export var leap_time := 0.19
@export var leap_min_gap := 90.0
@export var path_hit: AttackHit

@export_group("Ascension")
@export var ascended: Weapon
@export var ascended_voice: VoiceSet


func red_form() -> Weapon:
	if ascended != null:
		return ascended
	var form := duplicate() as Weapon
	form.look = _RED_LOOK
	if ascended_voice != null:
		form.voice = ascended_voice
	var red_hits: Array[AttackHit] = []
	for hit in hits:
		red_hits.append(_red_hit(hit))
	form.hits = red_hits
	form.path_hit = _red_hit(path_hit)
	return form


func _red_hit(hit: AttackHit) -> AttackHit:
	if hit == null:
		return null
	var red := hit.duplicate() as AttackHit
	red.element = _red_element(hit.element)
	red.ground_hit = _red_hit(hit.ground_hit)
	red.wave_hit = _red_hit(hit.wave_hit)
	return red


func _red_element(element: SlashElement) -> SlashElement:
	if element == null:
		return null
	if element.red_form != null:
		return element.red_form
	var red := element.duplicate() as SlashElement
	red.red = true
	red.core_color = _RED.core_color
	red.mid_color = _RED.mid_color
	red.edge_color = _RED.edge_color
	red.smoke_color = _RED.smoke_color
	return red
