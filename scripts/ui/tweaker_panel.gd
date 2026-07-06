extends CanvasLayer
## Autoload: the tweaker panel (DESIGN.md — Tweaker Panel, the keystone).
## Reads the TweakerRegistry and auto-generates controls via reflection —
## sliders for floats/ints (range hints), checkboxes for bools, option buttons
## for enums. Grouped by category, collapsible, searchable. Toggle with Tab.
## Adding a new mechanic must never require touching this file.

const PANEL_WIDTH := 460.0
const SCOPES := ["all", "enemy", "feel", "player"]
const SCOPE_LABELS := ["All", "Enemy only", "Feel only", "Player only"]

var is_open: bool = false
var pause_while_open: bool = false

var _root: PanelContainer
var _sections_box: VBoxContainer
var _search: LineEdit
var _preset_name: LineEdit
var _preset_scope: OptionButton
var _preset_list: OptionButton
var _rebuild_queued: bool = false
var _syncing: bool = false
## row records: {key, prop, row: Control, control: Control, value_label: Label}
var _rows: Array[Dictionary] = []
var _category_boxes: Dictionary = {}  # category -> {section, content, header}


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_shell()
	_root.visible = false
	TweakerRegistry.entry_added.connect(func(_k: String) -> void: _queue_rebuild())
	TweakerRegistry.entry_removed.connect(func(_k: String) -> void: _queue_rebuild())
	TweakerRegistry.value_changed.connect(_on_registry_value_changed)
	Presets.presets_changed.connect(_refresh_preset_list)
	_queue_rebuild()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_tweaker"):
		set_open(not is_open)
		get_viewport().set_input_as_handled()


func set_open(open: bool) -> void:
	is_open = open
	_root.visible = open
	if open:
		_sync_all_controls()
	_apply_pause()


func _apply_pause() -> void:
	get_tree().paused = is_open and pause_while_open


# --- UI shell ---------------------------------------------------------------

func _build_shell() -> void:
	_root = PanelContainer.new()
	_root.name = "TweakerRoot"
	_root.anchor_left = 1.0
	_root.anchor_right = 1.0
	_root.anchor_top = 0.0
	_root.anchor_bottom = 1.0
	_root.offset_left = -PANEL_WIDTH
	_root.offset_right = 0.0
	_root.offset_top = 0.0
	_root.offset_bottom = 0.0
	_root.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_root.self_modulate = Color(1, 1, 1, 0.94)
	add_child(_root)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_root.add_child(vbox)

	var title_row := HBoxContainer.new()
	vbox.add_child(title_row)
	var title := Label.new()
	title.text = "TWEAKER  [Tab]"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var pause_check := CheckBox.new()
	pause_check.text = "Pause while open"
	pause_check.button_pressed = pause_while_open
	pause_check.toggled.connect(func(on: bool) -> void:
		pause_while_open = on
		_apply_pause())
	title_row.add_child(pause_check)

	_search = LineEdit.new()
	_search.placeholder_text = "Search parameters…"
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_t: String) -> void: _apply_search())
	vbox.add_child(_search)

	_build_preset_bar(vbox)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)
	_sections_box = VBoxContainer.new()
	_sections_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sections_box.add_theme_constant_override("separation", 4)
	scroll.add_child(_sections_box)


func _build_preset_bar(parent: VBoxContainer) -> void:
	var row1 := HBoxContainer.new()
	parent.add_child(row1)
	_preset_name = LineEdit.new()
	_preset_name.placeholder_text = "Preset name"
	_preset_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(_preset_name)
	_preset_scope = OptionButton.new()
	for i in SCOPE_LABELS.size():
		_preset_scope.add_item(SCOPE_LABELS[i], i)
	row1.add_child(_preset_scope)
	var save_btn := Button.new()
	save_btn.text = "Save"
	save_btn.pressed.connect(_on_save_pressed)
	row1.add_child(save_btn)

	var row2 := HBoxContainer.new()
	parent.add_child(row2)
	_preset_list = OptionButton.new()
	_preset_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(_preset_list)
	var load_btn := Button.new()
	load_btn.text = "Load"
	load_btn.pressed.connect(_on_load_pressed)
	row2.add_child(load_btn)
	var delete_btn := Button.new()
	delete_btn.text = "Delete"
	delete_btn.pressed.connect(_on_delete_pressed)
	row2.add_child(delete_btn)
	_refresh_preset_list()


# --- preset bar actions -----------------------------------------------------

func _on_save_pressed() -> void:
	var scope: String = SCOPES[_preset_scope.selected] if _preset_scope.selected >= 0 else "all"
	if Presets.save_preset(_preset_name.text, scope):
		_preset_name.release_focus()


func _on_load_pressed() -> void:
	if _preset_list.selected < 0:
		return
	Presets.load_preset(_preset_list.get_item_text(_preset_list.selected))
	_sync_all_controls()


func _on_delete_pressed() -> void:
	if _preset_list.selected < 0:
		return
	Presets.delete_preset(_preset_list.get_item_text(_preset_list.selected))


func _refresh_preset_list() -> void:
	_preset_list.clear()
	for preset_name in Presets.list_presets():
		_preset_list.add_item(preset_name)


# --- section building -------------------------------------------------------

func _queue_rebuild() -> void:
	if _rebuild_queued:
		return
	_rebuild_queued = true
	call_deferred("_rebuild")


func _rebuild() -> void:
	_rebuild_queued = false
	for child in _sections_box.get_children():
		child.queue_free()
	_rows.clear()
	_category_boxes.clear()
	for key: String in TweakerRegistry.keys():
		var entry: Variant = TweakerRegistry.get_entry(key)
		if entry == null or entry.properties.is_empty():
			continue
		var content := _category_content(entry.category)
		var entry_label := Label.new()
		entry_label.text = key.get_slice("/", 1) if key.contains("/") else key
		entry_label.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
		content.add_child(entry_label)
		for p: Dictionary in entry.properties:
			content.add_child(_build_row(key, p))
	_apply_search()


func _category_content(category: String) -> VBoxContainer:
	if _category_boxes.has(category):
		return _category_boxes[category].content
	var section := VBoxContainer.new()
	_sections_box.add_child(section)
	var header := Button.new()
	header.text = "▼  " + category
	header.toggle_mode = true
	header.button_pressed = true
	header.alignment = HORIZONTAL_ALIGNMENT_LEFT
	section.add_child(header)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 2)
	section.add_child(content)
	header.toggled.connect(func(open: bool) -> void:
		content.visible = open
		header.text = ("▼  " if open else "▶  ") + category)
	_category_boxes[category] = {"section": section, "content": content, "header": header}
	return content


func _build_row(key: String, p: Dictionary) -> Control:
	var row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = p.name
	name_label.custom_minimum_size.x = 170
	name_label.clip_text = true
	row.add_child(name_label)

	var control: Control
	var value_label: Label = null
	if p.type == TYPE_BOOL:
		var check := CheckBox.new()
		check.button_pressed = bool(TweakerRegistry.get_value(key, p.name))
		check.toggled.connect(func(on: bool) -> void: _on_control_changed(key, p.name, on))
		control = check
	elif p.type == TYPE_INT and p.hint == PROPERTY_HINT_ENUM:
		var opt := OptionButton.new()
		for entry_str in String(p.hint_string).split(","):
			opt.add_item(entry_str.get_slice(":", 0))
		opt.selected = int(TweakerRegistry.get_value(key, p.name))
		opt.item_selected.connect(func(idx: int) -> void: _on_control_changed(key, p.name, idx))
		control = opt
	else:
		var slider := HSlider.new()
		var range_hint := _parse_range(p)
		slider.min_value = range_hint.x
		slider.max_value = range_hint.y
		slider.step = range_hint.z
		var current: Variant = TweakerRegistry.get_value(key, p.name)
		slider.set_value_no_signal(float(current) if current != null else range_hint.x)
		value_label = Label.new()
		value_label.custom_minimum_size.x = 52
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_label.text = _format_value(slider.value, p.type)
		slider.value_changed.connect(func(v: float) -> void:
			value_label.text = _format_value(v, p.type)
			_on_control_changed(key, p.name, v))
		control = slider
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	if value_label != null:
		row.add_child(value_label)

	_rows.append({"key": key, "prop": p.name, "row": row, "control": control,
			"value_label": value_label, "type": p.type})
	return row


func _parse_range(p: Dictionary) -> Vector3:
	if p.hint == PROPERTY_HINT_RANGE and not String(p.hint_string).is_empty():
		var parts := String(p.hint_string).split(",")
		var lo := float(parts[0]) if parts.size() > 0 else 0.0
		var hi := float(parts[1]) if parts.size() > 1 else 100.0
		var step := float(parts[2]) if parts.size() > 2 else 0.01
		return Vector3(lo, hi, step)
	return Vector3(0.0, 100.0, 0.01)  # no range hint — see DESIGN.md Conventions


func _format_value(v: float, type: int) -> String:
	if type == TYPE_INT:
		return str(int(v))
	return String.num(v, 2)


# --- syncing ----------------------------------------------------------------

func _on_control_changed(key: String, prop: String, value: Variant) -> void:
	if _syncing:
		return
	TweakerRegistry.set_value(key, prop, value)


func _on_registry_value_changed(key: String, prop: String, value: Variant) -> void:
	if _syncing:
		return
	for r: Dictionary in _rows:
		if r.key == key and r.prop == prop:
			_set_control_value(r, value)
			return


func _sync_all_controls() -> void:
	for r: Dictionary in _rows:
		var value: Variant = TweakerRegistry.get_value(r.key, r.prop)
		if value != null:
			_set_control_value(r, value)


func _set_control_value(r: Dictionary, value: Variant) -> void:
	_syncing = true
	var control: Control = r.control
	if control is HSlider:
		control.set_value_no_signal(float(value))
		if r.value_label != null:
			r.value_label.text = _format_value(float(value), r.type)
	elif control is CheckBox:
		control.set_pressed_no_signal(bool(value))
	elif control is OptionButton:
		control.selected = int(value)
	_syncing = false


# --- search -----------------------------------------------------------------

func _apply_search() -> void:
	var query := _search.text.strip_edges().to_lower()
	var visible_categories := {}
	for r: Dictionary in _rows:
		var haystack: String = (r.key + "/" + r.prop).to_lower()
		var show := query.is_empty() or haystack.contains(query)
		r.row.visible = show
		if show:
			var entry: Variant = TweakerRegistry.get_entry(r.key)
			if entry != null:
				visible_categories[entry.category] = true
	for category: String in _category_boxes:
		_category_boxes[category].section.visible = \
				query.is_empty() or visible_categories.has(category)
