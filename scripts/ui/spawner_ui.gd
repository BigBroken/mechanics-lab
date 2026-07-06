extends CanvasLayer
## Arena spawner UI (DESIGN.md — Arena): spawn 1–10 enemies, despawn all, and
## toggle training-dummy mode (UtilityBrain disabled lab-wide).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SPAWN_Y := 560.0
const SPAWN_X_MIN := 160.0
const SPAWN_X_MAX := 1120.0

var _count_spin: SpinBox
var _count_label: Label


func _ready() -> void:
	layer = 50
	var panel := PanelContainer.new()
	panel.position = Vector2(8, 8)
	panel.self_modulate = Color(1, 1, 1, 0.85)
	add_child(panel)

	var vbox := VBoxContainer.new()
	panel.add_child(vbox)

	var row := HBoxContainer.new()
	vbox.add_child(row)
	_count_spin = SpinBox.new()
	_count_spin.min_value = 1
	_count_spin.max_value = 10
	_count_spin.value = 3
	row.add_child(_count_spin)
	var spawn_btn := Button.new()
	spawn_btn.text = "Spawn"
	spawn_btn.pressed.connect(_on_spawn_pressed)
	row.add_child(spawn_btn)
	var despawn_btn := Button.new()
	despawn_btn.text = "Despawn all"
	despawn_btn.pressed.connect(_on_despawn_pressed)
	row.add_child(despawn_btn)

	var dummy_check := CheckBox.new()
	dummy_check.text = "Training dummy mode"
	dummy_check.toggled.connect(func(on: bool) -> void: Dbg.training_dummy = on)
	vbox.add_child(dummy_check)

	_count_label = Label.new()
	vbox.add_child(_count_label)


func _process(_delta: float) -> void:
	_count_label.text = "Enemies alive: %d" % get_tree().get_nodes_in_group("enemies").size()


func _on_spawn_pressed() -> void:
	var count := int(_count_spin.value)
	for i in count:
		var enemy: Enemy = ENEMY_SCENE.instantiate()
		var t := float(i) / maxf(count - 1, 1.0)
		enemy.position = Vector2(lerpf(SPAWN_X_MIN, SPAWN_X_MAX, t), SPAWN_Y)
		get_parent().add_child(enemy)


func _on_despawn_pressed() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()
