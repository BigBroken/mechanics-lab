class_name ScoreReadout
extends Label
## F2 debug overlay: renders the UtilityBrain's live action scores above the
## enemy's head, marking the winning action.

@onready var _brain: UtilityBrain = get_parent().get_node("UtilityBrain")


func _ready() -> void:
	visible = Dbg.show_utility
	# Bound method (not a lambda) so the connection auto-cleans when the enemy frees.
	Dbg.flags_changed.connect(_on_flags_changed)


func _on_flags_changed() -> void:
	visible = Dbg.show_utility


func _process(_delta: float) -> void:
	if not visible:
		return
	if Dbg.training_dummy:
		text = "training dummy"
		return
	var lines: PackedStringArray = []
	for action: String in UtilityBrain.ACTIONS:
		var score: float = _brain.scores.get(action, 0.0)
		var marker := "> " if action == _brain.current_action else "   "
		lines.append("%s%s %.2f" % [marker, action.rpad(8), score])
	text = "\n".join(lines)
