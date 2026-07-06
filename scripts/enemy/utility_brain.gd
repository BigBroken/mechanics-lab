class_name UtilityBrain
extends TweakableComponent
## Utility-AI action selection (DESIGN.md — Enemy AI). Every decision_tick_ms
## it scores the candidate actions from weighted considerations (distance,
## cooldowns, aggression, caution, health) and the highest score wins. Scores
## stay in `scores` for the F2 debug overlay.
##
## Disabled entirely in training-dummy mode (Dbg.training_dummy).

const ACTIONS := ["approach", "retreat", "strafe", "attack", "idle"]

@export_range(16, 2000, 1) var decision_tick_ms: float = 150.0
## Appetite for closing in and swinging.
@export_range(0.0, 1.0, 0.05) var aggression: float = 0.6
## Appetite for backing off, especially when hurt or crowded.
@export_range(0.0, 1.0, 0.05) var caution: float = 0.3

var current_action: String = "idle"
var scores: Dictionary = {}

var _since_decision_ms: float = 0.0

@onready var _actor: Actor = get_parent()
@onready var _perception: Perception = _actor.get_node("Perception")
@onready var _enemy_attack: EnemyAttack = _actor.get_node("EnemyAttack")
@onready var _locomotion: Locomotion = _actor.get_node("Locomotion")
@onready var _health: Health = _actor.get_node("Health")


func _init() -> void:
	tweaker_category = "Enemy Brain"
	tweaker_scope = "enemy"


func _physics_process(delta: float) -> void:
	if Dbg.training_dummy:
		current_action = "idle"
		scores = {}
		return
	_since_decision_ms += delta * 1000.0
	if _since_decision_ms < decision_tick_ms:
		return
	_since_decision_ms = 0.0
	_decide()
	if current_action == "attack":
		_enemy_attack.begin_attack()


func _decide() -> void:
	scores = {}
	var has_target := _perception.has_target()
	var dist: float = _actor.global_position.distance_to(_perception.last_known_position)
	var health_frac: float = clampf(_health.current / _health.max_health, 0.0, 1.0)
	var reach: float = _enemy_attack.reach()
	var in_reach := has_target and dist <= reach * 1.1
	var attack_ready: bool = _enemy_attack.ready_to_attack()
	var preferred: float = _locomotion.preferred_distance
	var band: float = maxf(_locomotion.preferred_band, 1.0)

	if not has_target:
		scores = {"approach": 0.0, "retreat": 0.0, "strafe": 0.0, "attack": 0.0, "idle": 1.0}
	else:
		# Considerations, each 0..1, mixed with the aggression/caution sliders.
		var far := clampf((dist - reach) / 400.0, 0.0, 1.0)
		var crowded := clampf((preferred - dist) / preferred, 0.0, 1.0)
		var in_band := 1.0 - clampf(absf(dist - preferred) / band, 0.0, 1.0)
		scores["approach"] = far * (0.45 + 0.55 * aggression)
		scores["retreat"] = caution * (0.35 + 0.65 * crowded) + (1.0 - health_frac) * caution * 0.5
		scores["strafe"] = in_band * (0.25 + 0.35 * (1.0 - aggression))
		scores["attack"] = (0.55 + 0.65 * aggression) if (in_reach and attack_ready) else 0.0
		scores["idle"] = 0.05

	var best_action := "idle"
	var best_score := -INF
	for action: String in ACTIONS:
		if scores.get(action, 0.0) > best_score:
			best_score = scores[action]
			best_action = action
	current_action = best_action
