class_name HitData
extends RefCounted
## Everything the HitPipeline knows about one hit, collected at the Contact
## stage and enriched as it flows through the stages (DESIGN.md — Hit
## Resolution Pipeline).

var attacker: Node2D
var defender: Node2D
var attack: AttackDefinition
var contact_position: Vector2
## Horizontal facing of the attack at the moment of contact (+1 right / -1 left).
var attack_facing: int = 1
## Final damage after the Damage calc stage.
var damage: float = 0.0
## Final knockback velocity after the Knockback stage (for debugging/inspection).
var knockback_velocity: Vector2 = Vector2.ZERO
