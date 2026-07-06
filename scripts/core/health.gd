class_name Health
extends TweakableComponent
## Hit points + post-hit i-frames. Damage is applied by the HitPipeline's
## Hit-confirm stage via apply_hit().

signal damaged(hit: HitData)
signal died(actor: Node2D)

@export_range(1, 1000, 1) var max_health: float = 40.0
## Brief invulnerability after taking a hit (0 = none). Phase 2's dodge
## i-frames will reuse the same window via grant_iframes().
@export_range(0, 1000, 10) var post_hit_iframes_ms: float = 0.0

var current: float
var _invulnerable_until_ms: int = 0


func _ready() -> void:
	current = max_health
	super._ready()


func is_invulnerable() -> bool:
	return Time.get_ticks_msec() < _invulnerable_until_ms


func grant_iframes(ms: float) -> void:
	_invulnerable_until_ms = maxi(_invulnerable_until_ms, Time.get_ticks_msec() + int(ms))


func apply_hit(hit: HitData) -> void:
	current -= hit.damage
	if post_hit_iframes_ms > 0.0:
		grant_iframes(post_hit_iframes_ms)
	damaged.emit(hit)
	if current <= 0.0:
		died.emit(get_parent())
