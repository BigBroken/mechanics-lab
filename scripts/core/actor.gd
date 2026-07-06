class_name Actor
extends CharacterBody2D
## Shared base for the player and the universal enemy: gravity, arbiter-driven
## horizontal velocity, tinting (attack phases / telegraphs), and a white flash
## overlay driven by the FlashFrames juice component.

@export var team: int = 0

var facing: int = 1
var base_color: Color = Color.WHITE
var flash_overlay: ColorRect

@onready var visual: ColorRect = $Visual
@onready var arbiter: VelocityArbiter = $VelocityArbiter
@onready var hurtbox: Hurtbox = $Hurtbox

var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)


func _ready() -> void:
	# Resolve the arbiter AFTER all child components have steered this tick.
	process_physics_priority = 10
	base_color = visual.color
	flash_overlay = ColorRect.new()
	flash_overlay.position = visual.position
	flash_overlay.size = visual.size
	flash_overlay.color = Color(1.0, 1.0, 1.0, 0.0)
	flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash_overlay)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += _gravity * delta
	var resolved: Dictionary = arbiter.resolve(delta)
	if resolved.has_x:
		velocity.x = resolved.x
	if resolved.has_y:
		velocity.y = resolved.y
	move_and_slide()


func set_tint(color: Color) -> void:
	visual.color = color


func clear_tint() -> void:
	visual.color = base_color
