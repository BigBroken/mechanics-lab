class_name TweakableComponent
extends Node
## Base class for every runtime-tweakable mechanic component (DESIGN.md — Component System).
##
## Subclasses declare @export vars WITH range hints and set `tweaker_category`
## / `tweaker_scope` before _ready() runs (typically in _init()). Subclasses
## that override _ready() must call super._ready().
##
## All live instances sharing the same (category, script) are kept in sync by
## the TweakerRegistry: one panel section drives every instance, and instances
## spawned later adopt the current values automatically.

## Panel section this component's parameters appear under.
@export var tweaker_category: String = "Misc"
## Preset scoping tag: "player" | "enemy" | "feel" | "misc".
@export var tweaker_scope: String = "misc"


func _ready() -> void:
	TweakerRegistry.register_object(self, tweaker_key(), tweaker_category, tweaker_scope)


func _exit_tree() -> void:
	TweakerRegistry.unregister_object(self)


func tweaker_key() -> String:
	var script_name: String = (get_script() as Script).resource_path.get_file().get_basename()
	return "%s/%s" % [tweaker_category, script_name]
