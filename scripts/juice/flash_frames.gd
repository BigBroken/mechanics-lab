class_name FlashFrames
extends TweakableComponent
## Juice dispatch (pipeline stage 7): flashes the defender white on
## hit_confirmed. Drives each actor's flash overlay from here (this node keeps
## processing) so the flash still displays while the defender is frozen by
## hitstop.

@export var enabled: bool = true
@export_range(0, 500, 5) var flash_ms: float = 80.0
@export_range(0.1, 1.0, 0.05) var flash_alpha: float = 0.85

var _active: Dictionary = {}  # Actor -> seconds remaining


func _init() -> void:
	tweaker_category = "Impact Juice"
	tweaker_scope = "feel"


func _ready() -> void:
	HitPipeline.hit_confirmed.connect(_on_hit_confirmed)
	super._ready()


func _on_hit_confirmed(hit: HitData) -> void:
	if not enabled:
		return
	var defender := hit.defender as Actor
	if defender == null or defender.flash_overlay == null:
		return
	_active[defender] = flash_ms / 1000.0
	defender.flash_overlay.color.a = flash_alpha


func _process(delta: float) -> void:
	for defender: Variant in _active.keys():
		if not is_instance_valid(defender):
			_active.erase(defender)
			continue
		_active[defender] -= delta
		if _active[defender] <= 0.0:
			defender.flash_overlay.color.a = 0.0
			_active.erase(defender)
