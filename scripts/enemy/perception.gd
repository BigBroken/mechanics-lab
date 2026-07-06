class_name Perception
extends TweakableComponent
## Enemy senses: sight range + facing cone, and a short memory of the player's
## last known position after losing sight (DESIGN.md — Enemy AI).

@export_range(0, 2000, 10) var sight_range: float = 500.0
## Full cone width centered on facing — even in side view, facing matters.
@export_range(10, 360, 5) var cone_angle_deg: float = 150.0
@export_range(0, 10, 0.1) var memory_duration: float = 2.0

var can_see: bool = false
var last_known_position: Vector2 = Vector2.ZERO
var time_since_seen: float = INF

@onready var _actor: Actor = get_parent()


func _init() -> void:
	tweaker_category = "Enemy Perception"
	tweaker_scope = "enemy"


func player() -> Node2D:
	return get_tree().get_first_node_in_group("player")


## True while the player is seen OR still remembered.
func has_target() -> bool:
	return time_since_seen <= memory_duration


func _physics_process(delta: float) -> void:
	var target := player()
	can_see = false
	if target != null:
		var to_target: Vector2 = target.global_position - _actor.global_position
		if to_target.length() <= sight_range:
			var facing_dir := Vector2(_actor.facing, 0.0)
			var angle := absf(rad_to_deg(facing_dir.angle_to(to_target)))
			can_see = angle <= cone_angle_deg * 0.5
	if can_see:
		last_known_position = target.global_position
		time_since_seen = 0.0
	elif time_since_seen != INF:
		time_since_seen += delta
