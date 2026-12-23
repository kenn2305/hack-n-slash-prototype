class_name StateMachine
extends Node

signal state_changed(from_state: StringName, to_state: StringName)

@export var initial_state: State

var current: State


func _ready() -> void:
	for child in get_children():
		if child is State:
			(child as State).machine = self


func start() -> void:
	if initial_state == null:
		push_error("StateMachine '%s' has no initial_state." % name)
		return
	transition_to(initial_state.name)


func transition_to(state_name: StringName, msg: Dictionary = {}) -> void:
	var next := get_node_or_null(NodePath(state_name)) as State
	if next == null:
		push_error("StateMachine '%s' has no state '%s'." % [name, state_name])
		return
	var previous := current
	if previous != null:
		previous.exit()
	current = next
	state_changed.emit(previous.name if previous != null else &"", next.name)
	next.enter(msg)


func physics_update(delta: float) -> void:
	if current != null:
		current.physics_update(delta)
