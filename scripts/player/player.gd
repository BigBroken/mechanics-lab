class_name Player
extends Actor
## The blue rectangle. All behavior lives in child components (PlayerMovement,
## AttackController, Health); this script only handles lab-style death (refill
## and flash — there is no fail state in the lab).

@onready var health: Health = $Health


func _ready() -> void:
	super._ready()
	health.died.connect(_on_died)  # team stays 0 (the Actor default)


func _on_died(_actor: Node2D) -> void:
	# NOT a game: no death, just a reset so the fight keeps flowing.
	health.current = health.max_health
	if flash_overlay != null:
		flash_overlay.color = Color(1.0, 0.3, 0.3, 0.9)
		var tween := create_tween()
		tween.tween_property(flash_overlay, "color:a", 0.0, 0.5)
		tween.tween_callback(func() -> void: flash_overlay.color = Color(1, 1, 1, 0))
