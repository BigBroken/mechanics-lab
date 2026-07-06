# Combat Feel & AI Behavior Lab — Phase 1

A Godot 4.x laboratory for exploring combat feel and enemy AI behavior. Fight, tweak sliders live, feel the difference immediately, save recipes as presets. See [DESIGN.md](DESIGN.md) for the full design document and phase plan.

Open the project in Godot 4.3+ and run — `scenes/arena.tscn` is the main scene.

## Controls

| Input | Action |
|---|---|
| A / D | Move left / right |
| Space | Jump |
| J | Light attack (jab: 4/3/8 frames) |
| K | Heavy attack (14/4/18 frames) |
| Tab | Toggle the tweaker panel |
| F1 | Toggle hitbox visualization |
| F2 | Toggle utility-score overlay |

The player tints by attack phase: **yellow** = startup, **red** = active, **gray** = recovery. Enemies tint **orange** while telegraphing an attack.

Use the top-left spawner panel to spawn 1–10 enemies, despawn all, or enable **training dummy mode** (disables every enemy's UtilityBrain so you can practice on passive targets).

## The tweaker panel

Press Tab. Every parameter of every registered component appears automatically, grouped by category and searchable. Changes apply immediately to all live instances — including enemies spawned later. "Pause while open" is a toggle in the panel's title row.

### Presets

The bar at the top of the panel saves/loads named snapshots of all registered parameters as JSON:

- **Location:** `user://presets/*.json` (on Linux: `~/.local/share/godot/app_userdata/Combat Feel & AI Behavior Lab/presets/`)
- **Scope dropdown:** what the preset captures — All, Enemy only, Feel only, or Player only.
- Type a name → **Save**. Pick from the dropdown → **Load** / **Delete**.

Archetypes are presets, not code: a "tank" is a saved enemy-scope preset, not a new script.

## Adding a new TweakableComponent

Extend `TweakableComponent`, give every exported var a range hint (the panel depends on them), set your category in `_init()`, and attach the node to whatever it modifies. It appears in the panel automatically — never hand-build UI.

```gdscript
class_name DashComponent
extends TweakableComponent

@export_range(100, 2000, 10) var dash_speed: float = 900.0
@export var dash_enabled: bool = true

func _init() -> void:
    tweaker_category = "Player Movement"  # panel section
    tweaker_scope = "player"              # preset scoping tag

# If you override _ready(), call super._ready() so the component registers.
```

To drive movement, go through the parent's `VelocityArbiter` (`steer()` for continuous control, `impulse()` for shoves) — components never write velocity directly. To make a resource tweakable (like the `AttackDefinition`s), register it yourself: `TweakerRegistry.register_object(res, "Category/name", "Category", "feel")`.

## Debug overlays

- **F1 — Hitboxes:** active attack hitboxes draw as translucent **red** rects; hurtboxes as **green** (turning **blue** during i-frames).
- **F2 — Utility scores:** each enemy shows its UtilityBrain's live scores for approach / retreat / strafe / attack / idle above its head, with `>` marking the currently winning action. Refreshes every decision tick (150 ms by default).

## Project layout

```
scripts/core/    TweakableComponent, TweakerRegistry, HitPipeline, VelocityArbiter,
                 AttackDefinition, Actor, Hitbox/Hurtbox, Health, presets, debug flags
scripts/player/  player, movement, AttackController (shared with enemies)
scripts/enemy/   universal enemy: Perception, UtilityBrain, Locomotion, EnemyAttack
scripts/juice/   FeelSettings, ScreenShake, HitParticles, FlashFrames, HitSoundHook
scripts/ui/      tweaker panel, spawner UI, utility score readout
resources/attacks/  jab, heavy, enemy_basic (AttackDefinition .tres)
scenes/          arena (main), player, enemy
```

Phase 2/3 extension points are marked with `PHASE 2 HOOK` / `PHASE 3` comments referencing DESIGN.md (damage-calc modifiers, telegraph expansion, input buffering, sound layers).
