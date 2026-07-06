class_name AttackDefinition
extends Resource
## Attacks are data, not code (DESIGN.md — Attack Anatomy). Executed by
## AttackController through a frame-accurate state machine; frames are physics
## ticks at 60/s. Components that own one of these register it with the
## TweakerRegistry so every field below is live-tweakable.

@export var attack_name: String = "attack"

@export_group("Frame Data")
@export_range(0, 60, 1) var startup_frames: int = 4
@export_range(1, 60, 1) var active_frames: int = 3
@export_range(0, 120, 1) var recovery_frames: int = 8

@export_group("Damage")
@export_range(0, 100, 0.5) var damage: float = 6.0

@export_group("Knockback")
@export_range(0, 2000, 10) var knockback_force: float = 250.0
## Degrees above horizontal, along attack facing.
@export_range(-90, 90, 1) var knockback_angle_deg: float = 30.0

@export_group("Feel")
@export_range(0, 500, 5) var hitstop_ms: float = 70.0
@export_range(0, 30, 0.5) var shake_amplitude: float = 4.0

@export_group("Hitbox")
@export_range(4, 300, 2) var hitbox_width: float = 44.0
@export_range(4, 300, 2) var hitbox_height: float = 26.0
## Offset from the attacker's origin, flipped with facing.
@export_range(-100, 200, 2) var hitbox_offset_x: float = 34.0
@export_range(-200, 200, 2) var hitbox_offset_y: float = -6.0


func total_frames() -> int:
	return startup_frames + active_frames + recovery_frames


## Rough horizontal reach, used by the enemy UtilityBrain to score `attack`.
func reach() -> float:
	return hitbox_offset_x + hitbox_width * 0.5
