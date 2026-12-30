extends "res://kitchen/world/kitchen.gd"

const SandboxState := preload("res://modes/free_kitchen/free_state.gd")
const Presets := preload("res://modes/free_kitchen/free_presets.gd")
const Layout := preload("res://modes/free_kitchen/free_layout.gd")
const Batch := preload("res://kitchen/world/static_mesh_batch.gd")
const Scenery := preload("res://kitchen/world/kitchen_scenery.gd")
var preset := &"fresh"
var draft: Array = []


## Must run before entering the tree so the normal asset scope sees the station layout.
func configure(value: StringName, layout: Array) -> void:
	assert(not is_inside_tree())
	preset = value
	draft = layout.duplicate(true)
	level_rules = Presets.rules_for(preset, draft)
	Presets.populate(get_node("World/Stations"), draft)


func _ready() -> void:
	super._ready()
	# Same non-interactive harbor batching policy as the original level.
	if Batch.enabled():
		for region in [$World/Harbor, $World/Market]:
			Scenery._small_shadows(region)
			Batch.batch_region(region, 4.0)
	_register_state()
	refresh_world()


func _register_state() -> void:
	state = SandboxState.new(level_rules)
	for id in stations:
		var station: Station = stations[id]
		if not state.register_station(id, station.kind, station.crate_item):
			push_error("Invalid Free Kitchen station: %s" % id)
	_bind_sink_pairs()


func enter_edit() -> void:
	set_physics_process(false)
	set_shift_paused(true)
	for cook in cooks.values():
		cook.hide()
		cook.collision_layer = 0
		cook.collision_mask = 0


## Preview-only incremental changes. Play always creates a fresh native world/state.
func update_draft(layout: Array) -> void:
	var root := get_node("World/Stations") as Node3D
	var next := {}
	for r in layout:
		next[StringName(r.id)] = r
	for id in stations.keys():
		if not next.has(id):
			var old: Station = stations[id]
			root.remove_child(old)
			old.queue_free()
			stations.erase(id)
	for id in next:
		var r: Dictionary = next[id]
		var station: Station = stations.get(id)
		if station == null:
			station = Presets.spawn_station(root, r)
			stations[id] = station
			station.item_view.models = item_models
		else:
			station.position = Layout.point(Layout.cell_of(r))
			station.rotation.y = int(r.turn) * PI * .5
	draft = layout.duplicate(true)
	level_rules = Presets.rules_for(preset, draft)
	_register_state()
	state.start([1], true)
	refresh_world()
