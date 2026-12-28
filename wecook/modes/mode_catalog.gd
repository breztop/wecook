extends RefCounted

const Mode := preload("res://modes/room_mode.gd")
const DEFAULT := &"adventure"
const ROOT := "res://modes/"
const MAX_ID_BYTES := 64


# ResourceLoader also sees remapped scripts in exported PCKs. Only registered
# local folders can be instantiated, never a path supplied by another peer.
static func ids() -> Array[StringName]:
	var result: Array[StringName] = [DEFAULT]
	var entries := ResourceLoader.list_directory(ROOT)
	entries.sort()
	for entry in entries:
		var id := entry.trim_suffix("/")
		if not entry.ends_with("/") or id == DEFAULT or not id.is_valid_identifier():
			continue
		if id.to_utf8_buffer().size() <= MAX_ID_BYTES and ResourceLoader.exists(ROOT + entry + "mode.gd"):
			result.append(StringName(id))
	return result


static func create(id: StringName) -> Mode:
	if not id in ids():
		return null
	var script := load(ROOT + String(id) + "/mode.gd") as GDScript
	if script == null or not script.can_instantiate():
		return null
	var mode := script.new() as Mode
	if mode:
		mode.id = id
		if mode.directory.is_empty():
			mode.directory = "wecook-" + String(id)
		# New modes get distinct LAN handshakes even when their versions match.
		if id != DEFAULT and mode.hello_suffix.is_empty():
			mode.hello_suffix = PackedInt32Array([mode.version]).to_byte_array() + String(id).to_utf8_buffer()
	return mode
