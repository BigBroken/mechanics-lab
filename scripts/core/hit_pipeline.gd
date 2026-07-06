extends Node
## Autoload: THE hit resolution pipeline (DESIGN.md — Hit Resolution Pipeline).
## The stage order below is sacred; each stage is a named function so it can be
## read, reordered deliberately, and tuned individually.
##
## Stage 7 (Juice dispatch) lives in the juice components — they all connect to
## hit_confirmed and fire from it (screenshake, particles, flash, sound hook).

signal hit_confirmed(hit: HitData)


func process_hit(hitbox: Hitbox, hurtbox: Hurtbox) -> void:
	# 1. Contact
	var hit := _stage_contact(hitbox, hurtbox)
	if hit == null:
		return
	# 2. Filter
	if not _stage_filter(hitbox, hurtbox, hit):
		return
	hitbox.hit_list.append(hit.defender)
	# 3. Damage calc
	_stage_damage_calc(hit)
	# 4. Hit confirm
	_stage_hit_confirm(hit)
	# 5. Hitstop
	_stage_hitstop(hit)
	# 6. Knockback
	_stage_knockback(hit)
	# 7. Juice dispatch — see hit_confirmed subscribers (scripts/juice/).


# --- Stage 1: Contact -------------------------------------------------------

func _stage_contact(hitbox: Hitbox, hurtbox: Hurtbox) -> HitData:
	if hitbox.actor == null or hurtbox.actor == null or hitbox.attack == null:
		return null
	var hit := HitData.new()
	hit.attacker = hitbox.actor
	hit.defender = hurtbox.actor
	hit.attack = hitbox.attack
	hit.attack_facing = hitbox.facing
	hit.contact_position = hitbox.global_position + hitbox.shape_node.position
	return hit


# --- Stage 2: Filter --------------------------------------------------------

func _stage_filter(hitbox: Hitbox, hurtbox: Hurtbox, hit: HitData) -> bool:
	if hit.attacker == hit.defender:
		return false
	if hitbox.team == hurtbox.team:
		return false
	if hitbox.hit_list.has(hit.defender):
		return false  # already hit this swing
	if hurtbox.is_invulnerable():
		return false  # i-frames
	return true


# --- Stage 3: Damage calc ---------------------------------------------------

func _stage_damage_calc(hit: HitData) -> void:
	var multiplier := 1.0
	# PHASE 2 HOOK (DESIGN.md — Hit Resolution Pipeline): crits and status
	# effects plug in here as additional multipliers/modifiers on `hit` before
	# damage is finalized.
	hit.damage = hit.attack.damage * multiplier


# --- Stage 4: Hit confirm ---------------------------------------------------

func _stage_hit_confirm(hit: HitData) -> void:
	var health: Health = hit.defender.get_node_or_null("Health")
	if health != null:
		health.apply_hit(hit)
	hit_confirmed.emit(hit)


# --- Stage 5: Hitstop -------------------------------------------------------
# Per-node pause (Engine.time_scale untouched) so the tweaker panel, camera,
# and juice keep running while the combatants freeze.

var _freeze_tokens: Dictionary = {}  # instance_id -> int


func _stage_hitstop(hit: HitData) -> void:
	var feel: FeelSettings = _feel()
	var scale_factor: float = 1.0
	if feel != null:
		if not feel.hitstop_enabled:
			return
		scale_factor = feel.hitstop_scale
	var ms: float = hit.attack.hitstop_ms * scale_factor
	if ms <= 0.0:
		return
	_freeze(hit.attacker, ms)
	_freeze(hit.defender, ms)


func _freeze(node: Node, ms: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	var id := node.get_instance_id()
	var token: int = _freeze_tokens.get(id, 0) + 1
	_freeze_tokens[id] = token
	node.process_mode = Node.PROCESS_MODE_DISABLED
	_unfreeze_later(node, id, token, ms)


func _unfreeze_later(node: Node, id: int, token: int, ms: float) -> void:
	await get_tree().create_timer(ms / 1000.0, true, false, true).timeout
	if _freeze_tokens.get(id, -1) != token:
		return  # a newer freeze took over this node
	_freeze_tokens.erase(id)
	if is_instance_valid(node):
		node.process_mode = Node.PROCESS_MODE_INHERIT


# --- Stage 6: Knockback -----------------------------------------------------

func _stage_knockback(hit: HitData) -> void:
	var arbiter: VelocityArbiter = hit.defender.get_node_or_null("VelocityArbiter")
	if arbiter == null:
		return
	var feel: FeelSettings = _feel()
	var direction_mix := 0.35
	var decay := 0.90
	if feel != null:
		if not feel.knockback_enabled:
			return
		direction_mix = feel.knockback_direction_mix
		decay = feel.knockback_decay
	var angle := deg_to_rad(hit.attack.knockback_angle_deg)
	var attack_dir := Vector2(cos(angle) * hit.attack_facing, -sin(angle))
	var radial: Vector2 = hit.defender.global_position - hit.attacker.global_position
	radial = attack_dir if radial.is_zero_approx() else radial.normalized()
	var dir := attack_dir.lerp(radial, direction_mix).normalized()
	hit.knockback_velocity = dir * hit.attack.knockback_force
	arbiter.impulse("knockback", 100, hit.knockback_velocity, decay)


# --- helpers ----------------------------------------------------------------

## The arena's FeelSettings component (group "feel_settings"); null-safe so the
## pipeline still works in scenes without one.
func _feel() -> FeelSettings:
	return get_tree().get_first_node_in_group("feel_settings") as FeelSettings
