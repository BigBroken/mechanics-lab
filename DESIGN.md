# Combat Feel & AI Behavior Lab — Design Document

## Purpose

A single-developer learning laboratory built in Godot 4.x for exploring combat feel and enemy AI behavior. The player fights configurable enemies in a 2D side-view arena while every meaningful parameter is exposed in a live, in-game tweaker panel. The core loop: fight → tweak sliders → feel the difference immediately → save interesting recipes as presets.

This is NOT a game. There is no progression, no menus beyond the lab itself, no win state. Prioritize iteration speed, parameter legibility, and architectural cleanliness over content or polish.

## Core Principles

**Archetypes are presets, not code.** There is ONE universal enemy scene with every behavior knob exposed. A "tank" and a "swarmling" are JSON preset files, not separate scripts. Same for player weapons: one attack system, different numbers.

**Everything tweakable at runtime.** Any exported parameter on a registered component appears automatically in the tweaker panel. Adding a new mechanic must never require hand-building UI.

**The hit pipeline is sacred.** Combat feel lives in the ordering and timing of hit resolution. The pipeline stages are explicit, named, and individually tunable.

**Each phase ships playable.** No phase depends on unbuilt future work.

## Architecture

### Tech

Godot 4.x, GDScript, 2D side-view (gravity-based platformer physics).

Placeholder art only: ColorRects/Polygon2D shapes. Player = blue rectangle, enemies = red shapes, hitboxes visualized as translucent overlays (toggleable).

### Component System

Mechanics are self-contained scenes attached as child nodes of the player or enemy.

Every tweakable component extends a base class `TweakableComponent` (extends Node) which:

- Declares exported parameters with `@export` and range hints (e.g. `@export_range(0, 500, 5) var hitstop_ms: float = 80`).
- Registers itself with the global `TweakerRegistry` autoload on `_ready()` under a category name (e.g. "Impact Juice", "Enemy Perception").

A mediator (`VelocityArbiter`) on each character resolves competing velocity requests by priority so components never fight over velocity directly.

### Tweaker Panel (the keystone)

An autoload + CanvasLayer UI that reads `TweakerRegistry`, inspects each registered component's property list via reflection (`get_property_list()`), and auto-generates controls: sliders for floats/ints (using range hints), checkboxes for bools, option buttons for enums.

- Grouped by category, collapsible sections, searchable.
- Toggleable with Tab. Game continues running (or optionally pauses — expose as a toggle).
- Changes apply immediately to live instances.

### Preset System

- Save/load named presets as JSON to `user://presets/`.
- A preset captures the current values of all registered parameters (or a scoped subset: "enemy only", "feel only", "all").
- Preset bar in the tweaker panel: name field, Save, Load dropdown, Delete.

### Hit Resolution Pipeline

Explicit ordered stages, each a function in `HitPipeline` (autoload or per-hit resolver object):

1. **Contact** — Hitbox (Area2D) overlaps Hurtbox. Collect hit data (attacker, defender, attack definition).
2. **Filter** — Check i-frames, team, already-hit-this-swing list.
3. **Damage calc** — Base damage × multipliers. (Crits/status effects arrive in Phase 2 — leave hooks.)
4. **Hit confirm** — The moment a hit "counts." All juice triggers key off this event via a signal `hit_confirmed(hit_data)`.
5. **Hitstop** — Freeze attacker and defender (`Engine.time_scale` untouched; use per-node pause or a scaled-time approach so the tweaker panel stays responsive) for `hitstop_ms`.
6. **Knockback** — Apply force to defender through its `VelocityArbiter`. Force, direction mix (attack direction vs radial), and decay curve are all parameters.
7. **Juice dispatch** — Screenshake, hit particles, flash frames, hit-sound hook fire from the `hit_confirmed` signal.

### Attack Anatomy

Attacks are data resources (`AttackDefinition` custom Resource): startup frames, active frames, recovery frames, damage, knockback force/angle, hitstop override, hitbox shape/offset. The player's `AttackController` component executes definitions through a frame-accurate state machine (use physics ticks at 60fps as the frame unit). Current attack phase must be visually debuggable (color-tint the player: yellow=startup, red=active, gray=recovery).

### Enemy AI (universal enemy)

One Enemy scene composed of:

- **Perception** component: sight range (and cone angle — even in side view, facing matters), memory duration for last-known player position.
- **UtilityBrain** component: scores candidate actions every N ms (approach, retreat, strafe/reposition, attack, idle) from weighted considerations (distance to player, own cooldowns, aggression slider, caution slider). Highest score wins. Scores must be inspectable in a debug overlay.
- **Locomotion** component: movement style parameter — rush (close distance directly), spacing (maintain preferred distance band), kite (retreat while player approaches). Move speed, acceleration, preferred-distance parameters.
- **EnemyAttack** component: uses the same `AttackDefinition` resources and `HitPipeline` as the player. Attack cooldown, telegraph duration (Phase 2 expands telegraphs; Phase 1 just tints the enemy before attacking).
- **Health + death** (fade out, notify spawner).

### Arena

Single scene: flat ground, two platforms, two walls usable for knockback experiments, a spawner UI (spawn 1–10 enemies, despawn all, toggle training-dummy mode where the UtilityBrain is disabled).

## Phase Plan

**Phase 1 (this phase):** Spine (`TweakableComponent`, `TweakerRegistry`, tweaker panel, presets, `VelocityArbiter`), player controller (run/jump), `AttackController` with 2 attack definitions (fast jab, slow heavy), full `HitPipeline`, juice basics (hitstop, screenshake, hit particles, flash), universal enemy (perception, utility brain, 3 locomotion styles, basic attack), arena + spawner, debug overlays (hitbox visualization, utility score readout).

**Phase 2:** Player defense (dodge with i-frames, block, parry window), poise/stagger, status effects (burn, slow, stun) with hooks into damage calc, input buffering + combo chains, telegraph system (wind-up variance, punish behavior), expanded juice (hit-direction particles, knockback trails, sound layer hooks).

**Phase 3:** Group dynamics (attack token system limiting simultaneous attackers, surround positioning, morale/flee), archetype preset library (grunt, tank, skirmisher, sniper, swarm shipped as JSON), weapon archetype presets for the player (dagger, greatsword, spear), preset A/B quick-swap for comparison.

## Conventions

- GDScript, typed where practical. Signals over polling for events. snake_case files, PascalCase classes.
- Every component's exported vars get range hints — the tweaker panel depends on them.
- No art dependencies, no third-party addons.
