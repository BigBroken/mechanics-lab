class_name PlayerMovement
extends TweakableComponent
## Run + jump. Horizontal control goes through the VelocityArbiter (steer,
## low priority) so knockback impulses can outrank it cleanly.

@export_range(50, 1000, 10) var move_speed: float = 340.0
@export_range(100, 8000, 50) var acceleration: float = 2800.0
@export_range(100, 8000, 50) var deceleration: float = 3400.0
@export_range(100, 1500, 10) var jump_velocity: float = 620.0
## Horizontal control multiplier while airborne.
@export_range(0.0, 1.0, 0.05) var air_control: float = 0.8

const STEER_PRIORITY := 10

var _vx: float = 0.0

@onready var _actor: Actor = get_parent()


func _init() -> void:
	tweaker_category = "Player Movement"
	tweaker_scope = "player"


func _physics_process(delta: float) -> void:
	var axis := 0.0
	if not Dbg.gameplay_input_blocked():
		axis = Input.get_axis("move_left", "move_right")
		if Input.is_action_just_pressed("jump") and _actor.is_on_floor():
			_actor.velocity.y = -jump_velocity
	var control := 1.0 if _actor.is_on_floor() else air_control
	var target := axis * move_speed
	var rate := (acceleration if absf(target) > 0.01 else deceleration) * control
	_vx = move_toward(_vx, target, rate * delta)
	_actor.arbiter.steer("player_movement", STEER_PRIORITY, _vx)
	if absf(axis) > 0.01:
		_actor.facing = 1 if axis > 0.0 else -1
