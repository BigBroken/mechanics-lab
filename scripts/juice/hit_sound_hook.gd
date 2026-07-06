class_name HitSoundHook
extends TweakableComponent
## Juice dispatch (pipeline stage 7): the hit-sound hook. Phase 1 ships no
## audio assets (no art/audio dependencies), so this only exposes the hook.
##
## PHASE 2 HOOK (DESIGN.md — expanded juice, sound layer hooks): assign an
## AudioStreamPlayer here and layer streams by attack weight / hit direction.

@export var enabled: bool = true
@export_range(0.0, 2.0, 0.05) var volume_scale: float = 1.0


func _init() -> void:
	tweaker_category = "Impact Juice"
	tweaker_scope = "feel"


func _ready() -> void:
	HitPipeline.hit_confirmed.connect(_on_hit_confirmed)
	super._ready()


func _on_hit_confirmed(_hit: HitData) -> void:
	if not enabled:
		return
	# Intentionally silent in Phase 1 — this is where the sound plays.
	pass
