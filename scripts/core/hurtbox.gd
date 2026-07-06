class_name Hurtbox
extends Area2D
## Damage-receiving volume. The pipeline's Filter stage asks it about i-frames
## (tracked by the owning actor's Health component).

var actor: Node2D
var team: int = 0

@onready var shape_node: CollisionShape2D = $CollisionShape2D

var _health: Health


func _ready() -> void:
	if actor == null:
		actor = owner as Node2D
	if actor != null:
		team = actor.get("team")
		_health = actor.get_node_or_null("Health")
	monitoring = false  # hitboxes do the sweeping; we only need to be seen
	monitorable = true
	Dbg.flags_changed.connect(queue_redraw)


func is_invulnerable() -> bool:
	return _health != null and _health.is_invulnerable()


func _process(_delta: float) -> void:
	if Dbg.show_hitboxes:
		queue_redraw()


func _draw() -> void:
	if not Dbg.show_hitboxes:
		return
	var rect := shape_node.shape as RectangleShape2D
	var top_left: Vector2 = shape_node.position - rect.size * 0.5
	var color := Color(0.2, 1.0, 0.3, 0.25)
	if is_invulnerable():
		color = Color(0.3, 0.6, 1.0, 0.35)
	draw_rect(Rect2(top_left, rect.size), color, true)
	draw_rect(Rect2(top_left, rect.size), Color(color.r, color.g, color.b, 0.9), false, 1.0)
