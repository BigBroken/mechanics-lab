extends Node
## Autoload: central registry of tweakable objects (DESIGN.md — Component System,
## Tweaker Panel). Components register on _ready(); AttackDefinition resources are
## registered explicitly by the components that own them.
##
## Objects sharing a key stay in sync: the panel edits the key, the registry fans
## the value out to every live instance and remembers it as an override so
## late-spawned instances (e.g. freshly spawned enemies) adopt it on register.

signal entry_added(key: String)
signal entry_removed(key: String)
signal value_changed(key: String, property: String, value: Variant)


class Entry:
	var key: String
	var category: String
	var scope: String
	var objects: Array[Object] = []
	var properties: Array[Dictionary] = []  # cached exported-property descriptors


var _entries: Dictionary = {}   # key: String -> Entry
var _overrides: Dictionary = {} # key: String -> {property: value}


func register_object(obj: Object, key: String, category: String, scope: String = "misc") -> void:
	var entry: Entry = _entries.get(key)
	if entry == null:
		entry = Entry.new()
		entry.key = key
		entry.category = category
		entry.scope = scope
		entry.properties = _tweakable_properties(obj)
		_entries[key] = entry
		# Late joiners adopt any override recorded before this key existed
		# (e.g. a preset loaded while no enemy was alive).
		for prop: String in _overrides.get(key, {}):
			obj.set(prop, _overrides[key][prop])
		entry.objects.append(obj)
		entry_added.emit(key)
		return
	if entry.objects.has(obj):
		return
	for prop: String in _overrides.get(key, {}):
		obj.set(prop, _overrides[key][prop])
	entry.objects.append(obj)


func unregister_object(obj: Object) -> void:
	for key: String in _entries.keys():
		var entry: Entry = _entries[key]
		if entry.objects.has(obj):
			entry.objects.erase(obj)
			if entry.objects.is_empty():
				_entries.erase(key)
				entry_removed.emit(key)
			return


func keys() -> Array:
	var out := _entries.keys()
	out.sort()
	return out


func get_entry(key: String) -> Entry:
	return _entries.get(key)


## Sets a property on every live instance under `key` and records it as an
## override for future registrants. Values are cast to the property's declared
## type (JSON round-trips turn ints into floats).
func set_value(key: String, property: String, value: Variant) -> void:
	var entry: Entry = _entries.get(key)
	if entry == null:
		if not _overrides.has(key):
			_overrides[key] = {}
		_overrides[key][property] = value
		return
	value = _cast_for(entry, property, value)
	for obj: Object in entry.objects:
		if is_instance_valid(obj):
			obj.set(property, value)
	if not _overrides.has(key):
		_overrides[key] = {}
	_overrides[key][property] = value
	value_changed.emit(key, property, value)


func get_value(key: String, property: String) -> Variant:
	var entry: Entry = _entries.get(key)
	if entry == null:
		return null
	for obj: Object in entry.objects:
		if is_instance_valid(obj):
			return obj.get(property)
	return null


## Captures current values of all registered parameters. scope_filter:
## "all", or a specific scope tag ("enemy", "feel", "player", "misc").
func snapshot(scope_filter: String = "all") -> Dictionary:
	var out := {}
	for key: String in _entries:
		var entry: Entry = _entries[key]
		if scope_filter != "all" and entry.scope != scope_filter:
			continue
		var values := {}
		for p: Dictionary in entry.properties:
			values[p.name] = get_value(key, p.name)
		out[key] = values
	return out


func apply_snapshot(data: Dictionary) -> void:
	for key: String in data:
		var values: Dictionary = data[key]
		for prop: String in values:
			set_value(key, prop, values[prop])


func _cast_for(entry: Entry, property: String, value: Variant) -> Variant:
	for p: Dictionary in entry.properties:
		if p.name == property:
			match p.type:
				TYPE_INT:
					return int(value)
				TYPE_FLOAT:
					return float(value)
				TYPE_BOOL:
					return bool(value)
			break
	return value


## Reflection over exported script variables the panel can render:
## floats/ints (sliders — range hints required), bools (checkboxes),
## int enums (option buttons).
func _tweakable_properties(obj: Object) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Dictionary in obj.get_property_list():
		if (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
			continue
		if (p.usage & PROPERTY_USAGE_EDITOR) == 0:
			continue
		if p.name in ["tweaker_category", "tweaker_scope"]:
			continue
		if p.type in [TYPE_FLOAT, TYPE_INT, TYPE_BOOL]:
			out.append(p)
	return out
