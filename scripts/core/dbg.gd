extends Node
## Autoload: global debug flags + lab-wide toggles (F1/F2, training dummy mode).

signal flags_changed

var show_hitboxes := false
var show_utility := false
var training_dummy := false:
	set(value):
		training_dummy = value
		flags_changed.emit()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_hitboxes"):
		show_hitboxes = not show_hitboxes
		flags_changed.emit()
	elif event.is_action_pressed("toggle_utility"):
		show_utility = not show_utility
		flags_changed.emit()


## True while a text field (tweaker search / preset name) has keyboard focus,
## so J/K/A/D don't trigger gameplay while typing.
func gameplay_input_blocked() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return focus is LineEdit or focus is SpinBox
