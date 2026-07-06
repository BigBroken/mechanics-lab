class_name Locomotion
extends TweakableComponent
## Executes the UtilityBrain's chosen action as horizontal movement through the
## VelocityArbiter. movement_style shapes HOW the enemy moves (DESIGN.md):
##  RUSH    — close distance directly.
##  SPACING — hold a preferred distance band.
##  KITE    — keep extra distance, backing away as the player closes in.

enum MovementStyle { RUSH, SPACING, KITE }

const STEER_PRIORITY := 10
const STRAFE_FLIP_SECONDS := 0.8

@export var movement_style: MovementStyle = MovementStyle.RUSH
@export_range(0, 800, 5) var move_speed: float = 220.0
@export_range(100, 8000, 50) var acceleration: float = 1800.0
## Distance band center for SPACING (KITE holds 1.6× this).
@export_range(20, 600, 10) var preferred_distance: float = 150.0
@export_range(10, 400, 10) var preferred_band: float = 60.0

var _vx: float = 0.0
var _strafe_dir: int = 1
var _strafe_timer: float = 0.0

@onready var _actor: Actor = get_parent()
@onready var _perception: Perception = _actor.get_node("Perception")
@onready var _brain: UtilityBrain = _actor.get_node("UtilityBrain")
@onready var _enemy_attack: EnemyAttack = _actor.get_node("EnemyAttack")


func _init() -> void:
	tweaker_category = "Enemy Locomotion"
	tweaker_scope = "enemy"


func _physics_process(delta: float) -> void:
	var axis := 0.0
	if _perception.has_target() and not _enemy_attack.is_busy():
		var to_target: float = _perception.last_known_position.x - _actor.global_position.x
		var toward: int = 1 if to_target > 0.0 else -1
		_actor.facing = toward
		axis = _axis_for(_brain.current_action, absf(to_target), toward, delta)
	var target_vx := axis * move_speed
	_vx = move_toward(_vx, target_vx, acceleration * delta)
	_actor.arbiter.steer("locomotion", STEER_PRIORITY, _vx)


func _axis_for(action: String, dist: float, toward: int, delta: float) -> float:
	match action:
		"approach":
			# RUSH goes all the way in; SPACING/KITE approach only down to
			# their hold distance.
			var stop_at := 0.0
			if movement_style == MovementStyle.SPACING:
				stop_at = preferred_distance
			elif movement_style == MovementStyle.KITE:
				stop_at = preferred_distance * 1.6
			if dist <= stop_at:
				return _hold_band(dist, stop_at, toward)
			return float(toward)
		"retreat":
			return float(-toward)
		"strafe":
			_strafe_timer -= delta
			if _strafe_timer <= 0.0:
				_strafe_timer = STRAFE_FLIP_SECONDS
				_strafe_dir = -_strafe_dir
			return 0.6 * float(_strafe_dir)
		_:
			# idle / attack: KITE still backs off from a closing player.
			if movement_style == MovementStyle.KITE and dist < preferred_distance * 1.6:
				return float(-toward)
			return 0.0


## Drift back toward the edge of the hold distance without jittering.
func _hold_band(dist: float, hold: float, toward: int) -> float:
	if dist < hold - preferred_band * 0.5:
		return float(-toward)
	return 0.0
