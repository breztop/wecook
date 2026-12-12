extends Node

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Controls := preload("res://game/local_input.gd")
const Record := preload("res://game/kitchen_record.gd")
const Definition := preload("res://game/level_definition.gd")
const Catalog := preload("res://game/level_catalog.gd")
const Presenter := preload("res://ui/kitchen_presenter.gd")
const Home := preload("res://ui/home.gd")
const LevelSelect := preload("res://ui/level_select.gd")
const HUD := preload("res://ui/kitchen_hud.gd")
const PauseMenu := preload("res://ui/pause_menu.gd")
const PracticeResult := preload("res://ui/practice_result.gd")
const ShiftResult := preload("res://ui/shift_result.gd")
const Shift := preload("res://game/shift_controller.gd")
const OnlineSession := preload("res://game/online_session.gd")
const OnlineLobby := preload("res://ui/online_lobby.gd")
const ComponentTag := preload("res://levels/components/component_tag.gd")

const HOME_SCENE := preload("res://ui/home.tscn")
const LEVEL_SELECT_SCENE := preload("res://ui/level_select.tscn")
const HUD_SCENE := preload("res://ui/gameplay_hud.tscn")
const PAUSE_SCENE := preload("res://ui/pause_menu.tscn")
const PRACTICE_RESULT_SCENE := preload("res://ui/practice_result.tscn")
const SHIFT_RESULT_SCENE := preload("res://ui/shift_result.tscn")

enum Screen { HOME, LEVEL_SELECT, GAMEPLAY, PAUSED, RESULT, ONLINE }

## Registered in display order. The first playable entry is the default pick.
@export var level_definitions: Array[Definition] = []
## Prepended to every record file name. Tests isolate their saves with this.
@export var record_prefix := ""

## Explicit path overrides keyed by level ID. Tests and migrations only.
var record_paths: Dictionary[StringName, String] = {}

var screen := Screen.HOME
var level_id: StringName
var catalog: Catalog
var kitchen: Kitchen:
	get:
		return _shift.kitchen if _shift != null else null
var page: Control
var hud: HUD
var records: Record
var online: OnlineSession

var _presenter := Presenter.new()
var _shift: Shift
var _records: Dictionary[StringName, Record] = {}
var _local_level_pick: StringName
var _online_notice := ""
var _online_notice_until := 0


## Kept so existing tools and tests can address the first level's file.
var record_path: String:
	get:
		return record_path_for(&"level_01")
	set(value):
		record_paths[&"level_01"] = value

@onready var interface: CanvasLayer = $Interface


func _ready() -> void:
	Controls.new().install_actions()
	catalog = Catalog.new(level_definitions)
	level_id = catalog.resolve(&"")
	_shift = Shift.new()
	_shift.name = "Shift"
	add_child(_shift)
	_shift.completed.connect(_show_result)
	online = OnlineSession.new()
	online.name = "OnlineSession"
	add_child(online)
	online.configure(_shift, _prepare_online_level)
	online.changed.connect(_online_changed)
	online.started.connect(_show_gameplay)
	online.closed.connect(_online_closed)
	online.notice.connect(_show_online_notice)
	_show_home()


func _physics_process(_delta: float) -> void:
	match screen:
		Screen.HOME:
			if Input.is_action_just_pressed(&"practice_shift"):
				_begin(level_id, false, true)
			elif Input.is_action_just_pressed(&"start_shift") or Input.is_action_just_pressed(&"restart_shift"):
				_begin(level_id, false, false)
		Screen.LEVEL_SELECT:
			if Input.is_action_just_pressed(&"pause_shift"):
				_back_to_home()
		Screen.GAMEPLAY:
			if not _shift.is_online() and Input.is_action_just_pressed(&"restart_shift"):
				_restart()
			elif Input.is_action_just_pressed(&"pause_shift"):
				_pause()
		Screen.PAUSED:
			if Input.is_action_just_pressed(&"pause_shift"):
				_resume()
		Screen.RESULT:
			if Input.is_action_just_pressed(&"start_shift"):
				if _shift.is_online():
					online.back_to_room(true)
				else:
					_start_shift_from_result()
		Screen.ONLINE:
			if Input.is_action_just_pressed(&"pause_shift"):
				_leave_online()


func _unhandled_input(event: InputEvent) -> void:
	# Every level component carries a hidden name tag. F3 shows or hides them all.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		ComponentTag.set_enabled(not ComponentTag.enabled())


func _process(_delta: float) -> void:
	if _shift.is_running():
		_refresh_hud()


func _show_home() -> void:
	_set_page(null)
	_unload_level()
	screen = Screen.HOME

	var home: Home = HOME_SCENE.instantiate()
	_set_page(home)
	home.play_requested.connect(_show_level_select)
	home.online_requested.connect(_enter_online)

	var pick := catalog.resolve(level_id)
	var entry := catalog.entry(pick)
	if entry.is_empty():
		home.show_configuration_error("Register at least one playable level.")
		return
	level_id = pick
	_set_level(pick)
	home.display(_presenter.briefing(entry.definition.rules), _presenter.best_scores(records))


func _show_level_select() -> void:
	_set_page(null)
	_unload_level()
	screen = Screen.LEVEL_SELECT

	var select: LevelSelect = LEVEL_SELECT_SCENE.instantiate()
	_set_page(select)
	select.start_requested.connect(_start_level)
	select.back_requested.connect(_back_to_home)
	if catalog.entries.is_empty():
		select.show_empty("No shifts are registered yet.")
		return
	select.display(_entries_view(), catalog.resolve(level_id))


func _back_to_home() -> void:
	var select := page as LevelSelect
	if select != null and catalog.is_available(select.selected_id):
		level_id = select.selected_id
	_show_home()


func _start_level(id: StringName, co_op: bool, practice: bool) -> void:
	_begin(id, co_op, practice)


func _start_shift_from_result() -> void:
	if kitchen == null:
		_begin(level_id, false, false)
		return
	_shift.start_scored_local()
	_show_gameplay()


func _begin(id: StringName, local_co_op: bool, practice: bool) -> void:
	var entry := catalog.entry(id)
	if entry.is_empty():
		push_warning("Level %s is not available." % id)
		if screen != Screen.LEVEL_SELECT:
			_show_level_select()
		return

	level_id = id
	_set_level(id)
	if not _shift.prepare(entry.definition, Shift.Mode.LOCAL, records):
		catalog.mark_unavailable(id, "The level scene could not be loaded.")
		push_warning("Could not load %s." % entry.definition.scene_path)
		_show_level_select()
		return
	_shift.start_local(local_co_op, practice)
	_show_gameplay()


func _restart() -> void:
	if kitchen == null:
		_begin(level_id, false, false)
		return
	_shift.restart_local()
	_show_gameplay()


func _pause() -> void:
	if kitchen == null:
		return
	var is_online := _shift.is_online()
	_shift.set_menu_open(true)
	_refresh_hud()
	screen = Screen.PAUSED
	var menu: PauseMenu = PAUSE_SCENE.instantiate()
	menu.resume_requested.connect(_resume)
	menu.restart_requested.connect(_leave_online if is_online else _restart)
	_set_page(menu)
	if is_online:
		menu.display_online()


func _resume() -> void:
	if kitchen == null:
		return
	_shift.set_menu_open(false)
	screen = Screen.GAMEPLAY
	_set_page(null)
	_refresh_hud()


func _show_result(completion: Shift.Result) -> void:
	screen = Screen.RESULT
	_refresh_hud()
	# The result page carries the score and stars, so the live tickets would only
	# clutter the backdrop behind it.
	if hud != null:
		hud.hide()
	if completion.state.practice:
		var practice_page: PracticeResult = PRACTICE_RESULT_SCENE.instantiate()
		practice_page.start_requested.connect(_start_shift_from_result)
		practice_page.home_requested.connect(_show_level_select)
		_set_page(practice_page)
		practice_page.display(_presenter.practice_result_view(completion.state))
		return

	var result: ShiftResult = SHIFT_RESULT_SCENE.instantiate()
	if completion.online:
		if online.hosting:
			result.restart_requested.connect(online.back_to_room.bind(true))
			result.home_requested.connect(online.back_to_room)
		else:
			result.home_requested.connect(_leave_online)
	else:
		result.restart_requested.connect(_restart)
		result.home_requested.connect(_show_level_select)
	_set_page(result)
	if completion.online:
		result.display_online(online.hosting)
	result.display(_presenter.shift_result_view(completion.state, completion.best_score, completion.roster_changed))


func _enter_online() -> void:
	_local_level_pick = level_id
	_show_online_lobby()


func _show_online_lobby(reason := "") -> void:
	screen = Screen.ONLINE
	var lobby := page as OnlineLobby
	if lobby == null:
		lobby = OnlineLobby.new()
		_set_page(lobby)
		lobby.open_requested.connect(online.open)
		lobby.level_requested.connect(online.select_level)
		lobby.start_requested.connect(online.start_match)
		lobby.leave_requested.connect(_leave_online)
	lobby.display(online, _entries_view(), reason)


func _leave_online() -> void:
	if online.phase == OnlineSession.Phase.CLOSED:
		level_id = _local_level_pick
		_show_home()
	else:
		online.close()


func _online_changed() -> void:
	if online.phase == OnlineSession.Phase.LOBBY:
		_unload_level()
		if online.hosting and online.level_id.is_empty():
			online.select_level(catalog.resolve(_local_level_pick))
	if online.phase != OnlineSession.Phase.RUNNING:
		_show_online_lobby()


func _prepare_online_level(id: StringName, hosting: bool) -> bool:
	_unload_level()
	var entry := catalog.entry(id)
	if entry.is_empty():
		return false
	var mode := Shift.Mode.HOST if hosting else Shift.Mode.GUEST
	if not _shift.prepare(entry.definition, mode, _record_for(id)):
		return false
	level_id = id
	_set_level(id)
	return true


func _show_gameplay() -> void:
	screen = Screen.GAMEPLAY
	_online_notice = ""
	_online_notice_until = 0
	_set_page(null)
	if hud == null:
		hud = HUD_SCENE.instantiate()
		interface.add_child(hud)
	hud.show()
	hud.display_title(_level_title(level_id))
	_refresh_hud()


## Reads the running level's own title so solo, co-op and online shifts share it.
func _level_title(id: StringName) -> String:
	var entry := catalog.entry(id)
	if entry.is_empty():
		return ""
	var definition: Definition = entry.definition
	return definition.title if definition != null else ""


func _online_closed(reason: String) -> void:
	_unload_level()
	level_id = _local_level_pick
	_show_online_lobby(reason)


func _show_online_notice(message: String) -> void:
	if screen == Screen.ONLINE:
		_show_online_lobby(message)
	else:
		_online_notice = message
		_online_notice_until = Time.get_ticks_msec() + 3500


func record_path_for(id: StringName) -> String:
	if record_paths.has(id):
		return record_paths[id]
	return "user://%s%s.cfg" % [record_prefix, id]


func _set_level(id: StringName) -> void:
	records = _record_for(id)


func _record_for(id: StringName) -> Record:
	if not _records.has(id):
		var record := Record.new(record_path_for(id))
		if record.load_from_disk() != OK:
			push_warning("Could not load the local record for %s." % id)
		_records[id] = record
	return _records[id]


func _entries_view() -> Array[Dictionary]:
	var view: Array[Dictionary] = []
	for record in catalog.entries:
		var definition: Definition = record.definition
		var available: bool = (record.error as String).is_empty()
		var rules = definition.rules if definition != null else null
		var record_file := _record_for(record.id)
		view.append({
			"id": record.id,
			"title": definition.title if definition != null else "Unknown shift",
			"goal_text": _presenter.level_goal(rules) if rules != null else "Cannot start this shift",
			"record_text": _presenter.best_scores(record_file) if available else record.error,
			"available": available,
			"solo_score": record_file.score(false),
			"co_op_score": record_file.score(true),
		})
	return view


func _set_page(next: Control) -> void:
	if page != null:
		_remove(page)
	page = next
	if page != null:
		interface.add_child(page)


func _refresh_hud() -> void:
	if hud == null or kitchen == null:
		return
	var seat := online.local_seat() if _shift.is_online() else 0
	var paused := _shift.menu_open or kitchen.shift_paused
	var view := _presenter.hud_view(kitchen.state, kitchen.focused, paused, kitchen.co_op, seat)
	if Time.get_ticks_msec() < _online_notice_until:
		view.coach = _online_notice
	hud.display(view)


func _unload_level() -> void:
	_shift.unload()
	if hud != null:
		_remove(hud)
		hud = null


func _remove(node: Node) -> void:
	var parent := node.get_parent()
	if parent != null:
		parent.remove_child(node)
	node.queue_free()
