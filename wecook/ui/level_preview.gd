extends TextureRect

const Catalog := preload("res://levels/catalog.gd")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const FRAME_TIME := 1.0 / 8.0
const ARENA_SCENES := [
	"res://levels/level_01/kitchen.tscn",
	"res://modes/versus/levels/shared_arena/kitchen.tscn",
]

@onready var viewport: SubViewport = $KitchenView
@onready var loading_label: Label = $Loading
@onready var dots: Timer = $Loading/Dots
var kitchen: Kitchen
var index := -1
var _wanted := ""
var _request_frame := 0
var _loading := ""
var _scene: PackedScene
var _pending: Kitchen
var _clock := 0.0
var _next_frame := 0.0


func _ready() -> void:
	viewport.set_meta("kitchen_preview", true)
	set_process(false)
	dots.timeout.connect(_animate_dots)
	visibility_changed.connect(_sync_loading)
	_sync_loading()


func _sync_loading() -> void:
	var waiting := texture == null and is_visible_in_tree()
	if waiting == loading_label.visible:
		return
	loading_label.visible = waiting
	if waiting:
		loading_label.visible_characters = -1
		dots.start()
	else:
		dots.stop()


func _animate_dots() -> void:
	var total := loading_label.get_total_character_count()
	var shown := loading_label.visible_characters
	loading_label.visible_characters = total - 2 if shown == -1 or shown >= total else shown + 1


func cached_scene(level: int) -> PackedScene:
	return _scene if level == index else null


var restaurant_preview: Node3D


func show_restaurant(stop: int) -> void:
	show_level(-1)
	var opts = preload("res://modes/restaurant/data/tutorial_course.gd").options(stop)
	var rules = load("res://modes/restaurant/rules/restaurant.gd").new(
		2,opts.mode,0,opts.get("layout",0),0,1,"standard",12,opts.get("chapter",1))
	restaurant_preview = load("res://modes/restaurant/world/dining_room.gd").new()
	restaurant_preview.process_mode = Node.PROCESS_MODE_DISABLED
	viewport.add_child(restaurant_preview)
	restaurant_preview.reset(rules.s, false)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	if texture == null:
		texture = viewport.get_texture()
		_sync_loading()


func show_level(next: int) -> void:
	_show_scene(next, Catalog.folder(next) + "kitchen.tscn" if next >= 0 else "")


func show_arena(next: int) -> void:
	_show_scene(next, ARENA_SCENES[next] if next in range(ARENA_SCENES.size()) else "")


func _show_scene(next: int, path: String) -> void:
	if restaurant_preview:
		viewport.remove_child(restaurant_preview)
		restaurant_preview.queue_free()
		restaurant_preview = null
	elif index == next and _wanted == path:
		return
	index = next
	_request_frame = Engine.get_process_frames() + 1
	_wanted = path
	texture = null
	_sync_loading()
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_scene = null
	if _pending:
		_pending.queue_free()
		_pending = null
	if kitchen:
		viewport.remove_child(kitchen)
		kitchen.queue_free()
		kitchen = null
	set_process(index >= 0 or not _loading.is_empty())


func _process(delta: float) -> void:
	if kitchen:
		if is_visible_in_tree():
			_clock += delta
			if _clock >= _next_frame:
				_draw_preview()
		return
	# Finish on the next frame so the first render stays separate from setup.
	if _pending:
		_finish()
		return
	if _scene:
		_instantiate()
		return
	if not _loading.is_empty():
		if ResourceLoader.load_threaded_get_status(_loading) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		var scene := ResourceLoader.load_threaded_get(_loading) as PackedScene
		var requested := _loading
		_loading = ""
		if requested == _wanted:
			_scene = scene
			set_process(scene != null)
			return
	if index < 0 or not ResourceLoader.exists(_wanted):
		set_process(false)
	elif Engine.get_process_frames() < _request_frame:
		return
	elif ResourceLoader.load_threaded_request(_wanted, "PackedScene") == OK:
		_loading = _wanted
	else:
		set_process(false)


func _instantiate() -> void:
	# Keep the PackedScene for the match until the van leaves this stop.
	_pending = _scene.instantiate() as Kitchen
	_pending.process_mode = Node.PROCESS_MODE_DISABLED
	_pending.preview_only = true
	# _ready attaches the kitchen's helper nodes. Never leave a detached
	# instance across frames where a cancelled preview could orphan them.
	viewport.add_child(_pending)


func _finish() -> void:
	kitchen = _pending
	_pending = null
	kitchen.prepare_preview()
	kitchen.prewarm_food_for_match()
	_clock = 0.0
	_next_frame = 0.0
	if is_visible_in_tree():
		_draw_preview()


# Offline captures use the same scene without waiting for process frames.
func render_now() -> void:
	if kitchen or index < 0 or not ResourceLoader.exists(_wanted):
		return
	if not _loading.is_empty():
		ResourceLoader.load_threaded_get(_loading)
		_loading = ""
	if not _pending:
		_scene = load(_wanted)
		_instantiate()
	_finish()


func _draw_preview() -> void:
	if kitchen.motion:
		kitchen.motion.seek(_clock)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	if texture == null:
		texture = viewport.get_texture()
		_sync_loading()
	_next_frame = _clock + FRAME_TIME


# Balance the threaded request after leaving the map without blocking the UI.
static func _discard(tree: SceneTree, path: String) -> void:
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await tree.process_frame
	ResourceLoader.load_threaded_get(path)


func _exit_tree() -> void:
	if not _loading.is_empty():
		_discard(get_tree(), _loading)
