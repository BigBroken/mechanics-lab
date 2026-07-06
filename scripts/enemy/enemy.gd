class_name Enemy
extends Actor
## The universal enemy (DESIGN.md — Enemy AI). ONE scene; a "tank" or a
## "swarmling" is a preset over these components' parameters, never a new
## script. Composition: Perception, UtilityBrain, Locomotion, EnemyAttack,
## AttackController (shared with the player), Health.

signal enemy_died(enemy: Enemy)

const DEATH_FADE_SECONDS := 0.45

var is_dying := false

@onready var health: Health = $Health


func _ready() -> void:
	super._ready()
	# team (= 1) is set in enemy.tscn so Hitbox/Hurtbox read it in their own
	# _ready(), which runs before this one.
	facing = -1  # spawns facing the arena center-ish; Locomotion re-faces
	health.died.connect(_on_died)


func _on_died(_actor: Node2D) -> void:
	if is_dying:
		return
	is_dying = true
	enemy_died.emit(self)
	remove_from_group("enemies")
	# Stop fighting: no collision, no brain, no hurtbox.
	$CollisionShape2D.set_deferred("disabled", true)
	hurtbox.set_deferred("monitorable", false)
	($Hitbox as Hitbox).deactivate()  # a mid-swing death must not keep hitting
	for component in [$UtilityBrain, $Locomotion, $EnemyAttack, $AttackController, $Perception]:
		component.set_physics_process(false)
	arbiter.release("locomotion")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, DEATH_FADE_SECONDS)
	tween.tween_callback(queue_free)
