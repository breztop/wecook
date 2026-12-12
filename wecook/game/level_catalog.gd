extends RefCounted

const Definition := preload("res://game/level_definition.gd")

const DUPLICATE_ID := "Duplicate level ID."
const MISSING_DEFINITION := "Missing level definition."

## Registration order is display order. Each record is
## { id: StringName, definition: Definition, error: String }.
var entries: Array[Dictionary] = []

var _index: Dictionary[StringName, int] = {}


func _init(definitions: Array) -> void:
	var seen: Dictionary[StringName, bool] = {}
	for item in definitions:
		var definition: Definition = item if item is Definition else null
		var error := MISSING_DEFINITION if definition == null else definition.validation_error()
		var id: StringName = definition.id if definition != null else &""
		if not id.is_empty():
			if seen.has(id):
				error = DUPLICATE_ID
			seen[id] = true
		if error.is_empty():
			_index[id] = entries.size()
		entries.append({"id": id, "definition": definition, "error": error})


## Returns the first usable registration for this ID, or an empty record.
func entry(id: StringName) -> Dictionary:
	return entries[_index[id]] if _index.has(id) else {}


func is_available(id: StringName) -> bool:
	return _index.has(id)


func first_available() -> Dictionary:
	for record in entries:
		if (record.error as String).is_empty():
			return record
	return {}


## Keeps the remembered pick when it is still playable, otherwise falls back.
func resolve(previous: StringName) -> StringName:
	if _index.has(previous):
		return previous
	var first := first_available()
	return first.id if not first.is_empty() else &""


## Downgrades an entry after the scene failed to load at runtime.
func mark_unavailable(id: StringName, message: String) -> void:
	if not _index.has(id):
		return
	entries[_index[id]].error = message
	_index.erase(id)
