class_name ScreenShake
extends TweakableComponent
## Juice dispatch (pipeline stage 7): shakes the parent Camera2D on
## hit_confirmed. Amplitude comes from the attack (shake_amplitude), scaled and
## decayed by the knobs here.

@export var enabled: bool = true
## Multiplier on the attack's shake_amplitude.
@export_range(0.0, 4.0, 0.05) var intensity: float = 1.0
## Per-frame (60fps-normalized) amplitude multiplier.
@export_range(0.5, 0.99, 0.01) var decay: float = 0.85

var _amplitude: float = 0.0
var _camera: Camera2D
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	tweaker_category = "Impact Juice"
	tweaker_scope = "feel"


func _ready() -> void:
	_camera = get_parent() as Camera2D
	HitPipeline.hit_confirmed.connect(_on_hit_confirmed)
	super._ready()


func _on_hit_confirmed(hit: HitData) -> void:
	if not enabled:
		return
	_amplitude = maxf(_amplitude, hit.attack.shake_amplitude * intensity)


func _process(delta: float) -> void:
	if _camera == null:
		return
	if _amplitude < 0.05:
		_amplitude = 0.0
		_camera.offset = Vector2.ZERO
		return
	_camera.offset = Vector2(
		_rng.randf_range(-_amplitude, _amplitude),
		_rng.randf_range(-_amplitude, _amplitude)
	)
	_amplitude *= pow(decay, delta * 60.0)
