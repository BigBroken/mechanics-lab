class_name AttackController
extends Node
## Frame-accurate attack state machine (DESIGN.md — Attack Anatomy). Frames are
## physics ticks at 60/s. Used by BOTH the player (player_controlled = true,
## reads J/K) and the universal enemy (EnemyAttack calls try_attack()).
##
## The controller itself has no feel knobs — attacks are data. It registers its
## AttackDefinition resources with the TweakerRegistry so every field of every
## attack is live-tweakable under the "Attacks" category.

signal attack_started(def: AttackDefinition)
signal attack_finished(def: AttackDefinition)

enum Phase { IDLE, STARTUP, ACTIVE, RECOVERY }

## Attack-phase debug tints (yellow=startup, red=active, gray=recovery).
const TINT_STARTUP := Color(1.0, 0.9, 0.2)
const TINT_ACTIVE := Color(1.0, 0.25, 0.2)
const TINT_RECOVERY := Color(0.55, 0.55, 0.55)

@export var attack_light: AttackDefinition
@export var attack_heavy: AttackDefinition
@export var player_controlled: bool = false

var phase: Phase = Phase.IDLE
var current_attack: AttackDefinition
var _frames_left: int = 0

@onready var _actor: Actor = get_parent()
@onready var _hitbox: Hitbox = _actor.get_node("Hitbox")


func _ready() -> void:
	for def: AttackDefinition in [attack_light, attack_heavy]:
		if def != null:
			TweakerRegistry.register_object(def, "Attacks/%s" % def.attack_name, "Attacks", "feel")


func is_attacking() -> bool:
	return phase != Phase.IDLE


func can_attack() -> bool:
	return phase == Phase.IDLE


func try_attack(def: AttackDefinition) -> bool:
	if def == null or not can_attack():
		return false
	current_attack = def
	phase = Phase.STARTUP
	_frames_left = def.startup_frames
	_actor.set_tint(TINT_STARTUP)
	attack_started.emit(def)
	return true


func _physics_process(_delta: float) -> void:
	if player_controlled and not Dbg.gameplay_input_blocked():
		# PHASE 2 HOOK (DESIGN.md — input buffering + combo chains): buffered
		# inputs and chain windows replace these direct calls.
		if Input.is_action_just_pressed("attack_light"):
			try_attack(attack_light)
		elif Input.is_action_just_pressed("attack_heavy"):
			try_attack(attack_heavy)
	if phase == Phase.IDLE:
		return
	_frames_left -= 1
	while _frames_left <= 0 and phase != Phase.IDLE:
		_advance_phase()


func _advance_phase() -> void:
	match phase:
		Phase.STARTUP:
			phase = Phase.ACTIVE
			_frames_left = current_attack.active_frames
			_actor.set_tint(TINT_ACTIVE)
			_hitbox.activate(current_attack, _actor.facing)
		Phase.ACTIVE:
			phase = Phase.RECOVERY
			_frames_left = current_attack.recovery_frames
			_actor.set_tint(TINT_RECOVERY)
			_hitbox.deactivate()
		Phase.RECOVERY:
			phase = Phase.IDLE
			_actor.clear_tint()
			attack_finished.emit(current_attack)
			current_attack = null
