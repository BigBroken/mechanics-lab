class_name HitParticles
extends TweakableComponent
## Juice dispatch (pipeline stage 7): one-shot spark burst at the contact point
## on hit_confirmed. Pure CPUParticles2D squares — no art dependencies.

@export var enabled: bool = true
@export_range(1, 64, 1) var amount: int = 14
@export_range(0.05, 2.0, 0.05) var lifetime: float = 0.35
@export_range(0, 1200, 10) var speed: float = 280.0
@export_range(0, 180, 5) var spread_deg: float = 60.0
@export_range(1, 12, 1) var particle_size: float = 4.0


func _init() -> void:
	tweaker_category = "Impact Juice"
	tweaker_scope = "feel"


func _ready() -> void:
	HitPipeline.hit_confirmed.connect(_on_hit_confirmed)
	super._ready()


func _on_hit_confirmed(hit: HitData) -> void:
	if not enabled:
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 1.0
	p.direction = Vector2(hit.attack_facing, -0.4)
	p.spread = spread_deg
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 900)
	p.scale_amount_min = particle_size * 0.5
	p.scale_amount_max = particle_size
	p.color = Color(1.0, 0.9, 0.4)
	p.global_position = hit.contact_position
	get_tree().current_scene.add_child(p)
	p.finished.connect(p.queue_free)
