class_name FeelSettings
extends TweakableComponent
## Global combat-feel knobs consumed by the HitPipeline's Hitstop and Knockback
## stages. Lives in the arena, group "feel_settings".

@export var hitstop_enabled: bool = true
## Global multiplier on every attack's hitstop_ms.
@export_range(0.0, 4.0, 0.05) var hitstop_scale: float = 1.0

@export var knockback_enabled: bool = true
## 0 = pure attack direction, 1 = pure radial (away from attacker's center).
@export_range(0.0, 1.0, 0.05) var knockback_direction_mix: float = 0.35
## Per-physics-tick velocity multiplier — the knockback decay curve.
@export_range(0.5, 1.0, 0.01) var knockback_decay: float = 0.90


func _init() -> void:
	tweaker_category = "Impact Juice"
	tweaker_scope = "feel"


func _ready() -> void:
	add_to_group("feel_settings")
	super._ready()
