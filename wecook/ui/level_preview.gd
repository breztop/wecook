extends TextureRect

const Catalog := preload("res://levels/catalog.gd")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const FRAME_TIME := 1.0 / 12.0
const SETTLE_TIME := 0.30
var driving := false

@onready var viewport: SubViewport = $KitchenView
var kitchen: Kitchen
var _wanted := ""
var _loading := ""
var _delay := 0.0
var _clock := 0.0
var _next_frame := 0.0


func _ready() -> void:
	set_process(false)


func show_level(index: int) -> void:
	var path := Catalog.folder(index) + "kitchen.tscn" if index >= 0 else ""
	if path == _wanted:
		return
	_wanted = path
	_delay = SETTLE_TIME
	texture = null
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if kitchen != null:
		viewport.remove_child(kitchen)
		kitchen.queue_free()
		kitchen = null
	set_process(not _wanted.is_empty() or not _loading.is_empty())


func _process(delta: float) -> void:
	if kitchen != null:
		_clock += delta
		if _clock >= _next_frame:
			_draw_preview()
		return

	# Let short drive-bys pass. Only one request can be outstanding, and
	# switching flags while it loads never instantiates the obsolete scene.
	if driving:
		_delay = SETTLE_TIME
		return
	_delay -= delta
	if not _loading.is_empty():
		if ResourceLoader.load_threaded_get_status(_loading) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		var scene := ResourceLoader.load_threaded_get(_loading) as PackedScene
		var requested := _loading
		_loading = ""
		if requested == _wanted:
			if scene == null:
				set_process(false)
				return
			_mount(scene)
			return
	if _wanted.is_empty():
		set_process(false)
	elif _delay <= 0:
		if ResourceLoader.load_threaded_request(_wanted, "PackedScene") == OK:
			_loading = _wanted
		else:
			set_process(false)


# Offline captures don't need the drive-by delay or intermediate redraws.
func render_now() -> void:
	if kitchen == null and not _wanted.is_empty() and _loading.is_empty():
		_mount(load(_wanted) as PackedScene)


func _mount(scene: PackedScene) -> void:
	kitchen = scene.instantiate() as Kitchen
	kitchen.process_mode = Node.PROCESS_MODE_DISABLED
	viewport.add_child(kitchen)
	kitchen.prepare_preview()
	_clock = 0.0
	_draw_preview()
	texture = viewport.get_texture()


func _draw_preview() -> void:
	# Advance the platforms without simulating a shift.
	if kitchen.motion:
		kitchen.motion.seek(_clock)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_next_frame = _clock + FRAME_TIME


func _exit_tree() -> void:
	if not _loading.is_empty():
		ResourceLoader.load_threaded_get(_loading)
		_loading = ""
