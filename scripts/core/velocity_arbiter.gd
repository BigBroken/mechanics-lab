class_name VelocityArbiter
extends Node
## Mediator that resolves competing velocity requests by priority so components
## never fight over velocity directly (DESIGN.md — Component System).
##
## Two claim kinds:
##  - steer():   continuous horizontal control (movement/locomotion),
##               re-asserted every physics tick.
##  - impulse(): full-vector shove (knockback) that decays each tick and
##               releases itself when spent. Controls Y only on its first
##               resolved tick (the launch), then gravity takes over.
##
## Each tick the owning Actor calls resolve(); the highest-priority live claim
## wins the horizontal channel.

class Claim:
	var source: String
	var priority: int = 0
	var velocity: Vector2 = Vector2.ZERO
	var is_impulse: bool = false
	var decay: float = 1.0     # per-tick multiplier for impulses
	var fresh: bool = true     # impulse launch tick (controls Y once)


const IMPULSE_DEAD_SPEED := 15.0

var _claims: Dictionary = {}  # source: String -> Claim


func steer(source: String, priority: int, velocity_x: float) -> void:
	var c: Claim = _claims.get(source)
	if c == null:
		c = Claim.new()
		c.source = source
		_claims[source] = c
	c.priority = priority
	c.velocity = Vector2(velocity_x, 0.0)
	c.is_impulse = false


func impulse(source: String, priority: int, velocity: Vector2, decay: float) -> void:
	var c := Claim.new()
	c.source = source
	c.priority = priority
	c.velocity = velocity
	c.is_impulse = true
	c.decay = clampf(decay, 0.0, 1.0)
	_claims[source] = c


func release(source: String) -> void:
	_claims.erase(source)


## Returns {"has_x": bool, "x": float, "has_y": bool, "y": float}.
func resolve(_delta: float) -> Dictionary:
	var best: Claim = null
	for c: Claim in _claims.values():
		if best == null or c.priority > best.priority:
			best = c
	var result := {"has_x": false, "x": 0.0, "has_y": false, "y": 0.0}
	if best != null:
		result.has_x = true
		result.x = best.velocity.x
		if best.is_impulse and best.fresh:
			result.has_y = true
			result.y = best.velocity.y
			best.fresh = false
	# Decay all impulses (even outprioritized ones) so stale shoves fade out.
	for source: String in _claims.keys():
		var c: Claim = _claims[source]
		if c.is_impulse:
			c.velocity *= c.decay
			if c.velocity.length() < IMPULSE_DEAD_SPEED:
				_claims.erase(source)
	return result
