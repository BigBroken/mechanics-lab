class_name EnemyAttack
extends TweakableComponent
## Enemy swings use the SAME AttackDefinition resources and HitPipeline as the
## player — this component only adds a cooldown and a telegraph tint before
## handing the swing to the shared AttackController.
##
## PHASE 2 HOOK (DESIGN.md — telegraph system): wind-up variance and punish
## behavior expand the telegraph here; Phase 1 just tints for telegraph_ms.

const TELEGRAPH_TINT := Color(1.0, 0.55, 0.1)

@export_range(0.0, 10.0, 0.05) var cooldown: float = 1.2
@export_range(0, 2000, 10) var telegraph_ms: float = 300.0

var _cooldown_left: float = 0.0
var _telegraph_left_ms: float = -1.0  # >= 0 while telegraphing

@onready var _actor: Actor = get_parent()
@onready var _controller: AttackController = _actor.get_node("AttackController")


func _init() -> void:
	tweaker_category = "Enemy Attack"
	tweaker_scope = "enemy"


func _ready() -> void:
	_controller.attack_finished.connect(_on_attack_finished)
	super._ready()


func reach() -> float:
	if _controller.attack_light == null:
		return 60.0
	return _controller.attack_light.reach()


func is_busy() -> bool:
	return _telegraph_left_ms >= 0.0 or _controller.is_attacking()


func ready_to_attack() -> bool:
	return _cooldown_left <= 0.0 and not is_busy()


## Starts the telegraph; the actual swing fires when it elapses.
func begin_attack() -> void:
	if not ready_to_attack():
		return
	_telegraph_left_ms = telegraph_ms
	_actor.set_tint(TELEGRAPH_TINT)


func _physics_process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left -= delta
	if _telegraph_left_ms >= 0.0:
		_telegraph_left_ms -= delta * 1000.0
		if _telegraph_left_ms < 0.0:
			_actor.clear_tint()
			_controller.try_attack(_controller.attack_light)


func _on_attack_finished(_def: AttackDefinition) -> void:
	_cooldown_left = cooldown
