class_name Hitbox
extends Area2D
## Attack collision volume (DESIGN.md — Hit Resolution Pipeline, stage 1).
## Configured per-swing by AttackController; only monitors during active frames.
## Detection is a per-tick overlap sweep so attacks that activate while already
## overlapping a hurtbox still connect; the pipeline's Filter stage dedupes via
## hit_list.

var actor: Node2D
var team: int = 0
var attack: AttackDefinition
var facing: int = 1
var hit_list: Array[Node] = []  # defenders already hit this swing

@onready var shape_node: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	if actor == null:
		actor = owner as Node2D
	if actor != null:
		team = actor.get("team")
	monitoring = false
	monitorable = false
	Dbg.flags_changed.connect(queue_redraw)


## Called by AttackController when active frames begin.
func activate(def: AttackDefinition, attack_facing: int) -> void:
	attack = def
	facing = attack_facing
	hit_list.clear()
	var rect := shape_node.shape as RectangleShape2D
	rect.size = Vector2(def.hitbox_width, def.hitbox_height)
	shape_node.position = Vector2(def.hitbox_offset_x * attack_facing, def.hitbox_offset_y)
	monitoring = true
	queue_redraw()


func deactivate() -> void:
	monitoring = false
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if not monitoring:
		return
	for area in get_overlapping_areas():
		if area is Hurtbox:
			HitPipeline.process_hit(self, area)
	if Dbg.show_hitboxes:
		queue_redraw()


func _draw() -> void:
	if not Dbg.show_hitboxes or not monitoring:
		return
	var rect := shape_node.shape as RectangleShape2D
	var top_left: Vector2 = shape_node.position - rect.size * 0.5
	draw_rect(Rect2(top_left, rect.size), Color(1.0, 0.2, 0.1, 0.4), true)
	draw_rect(Rect2(top_left, rect.size), Color(1.0, 0.2, 0.1, 0.9), false, 1.0)
