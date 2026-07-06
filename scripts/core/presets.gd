extends Node
## Autoload: saves/loads named parameter presets as JSON in user://presets/
## (DESIGN.md — Preset System). A preset is a TweakerRegistry snapshot plus meta.

signal presets_changed

const PRESET_DIR := "user://presets"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(PRESET_DIR)


func save_preset(preset_name: String, scope: String = "all") -> bool:
	preset_name = preset_name.strip_edges()
	if preset_name.is_empty():
		return false
	var data := {
		"name": preset_name,
		"scope": scope,
		"values": TweakerRegistry.snapshot(scope),
	}
	var file := FileAccess.open(_path_for(preset_name), FileAccess.WRITE)
	if file == null:
		push_error("Presets: cannot write %s" % _path_for(preset_name))
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	presets_changed.emit()
	return true


func load_preset(preset_name: String) -> bool:
	var file := FileAccess.open(_path_for(preset_name), FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or not parsed.get("values") is Dictionary:
		push_error("Presets: malformed preset '%s'" % preset_name)
		return false
	TweakerRegistry.apply_snapshot(parsed["values"])
	return true


func delete_preset(preset_name: String) -> void:
	DirAccess.remove_absolute(_path_for(preset_name))
	presets_changed.emit()


func list_presets() -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(PRESET_DIR)
	if dir == null:
		return out
	for file_name in dir.get_files():
		if file_name.ends_with(".json"):
			out.append(file_name.get_basename())
	out.sort()
	return out


func _path_for(preset_name: String) -> String:
	return "%s/%s.json" % [PRESET_DIR, preset_name.validate_filename()]
