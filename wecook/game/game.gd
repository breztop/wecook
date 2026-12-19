extends Node

const Preferences := preload("res://ui/preferences.gd")
const Session := preload("res://network/network_session.gd")
const Lobby := preload("res://ui/network_lobby.gd")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Controls := preload("res://game/local_input.gd")
const Record := preload("res://game/kitchen_record.gd")
const Presenter := preload("res://ui/kitchen_presenter.gd")
const Home := preload("res://ui/home.gd")
const HUD := preload("res://ui/kitchen_hud.gd")
const PauseMenu := preload("res://ui/pause_menu.gd")
const PracticeResult := preload("res://ui/practice_result.gd")
const ShiftResult := preload("res://ui/shift_result.gd")

const HOME_SCENE := preload("res://ui/home.tscn")
const MAP_SCENE := preload("res://ui/level_select.tscn")
const LOBBY_SCENE := preload("res://ui/network_lobby.tscn")
const HUD_SCENE := preload("res://ui/gameplay_hud.tscn")
const PAUSE_SCENE := preload("res://ui/pause_menu.tscn")
const PRACTICE_RESULT_SCENE := preload("res://ui/practice_result.tscn")
const SHIFT_RESULT_SCENE := preload("res://ui/shift_result.tscn")
const LEVEL_02_RULES := preload("res://levels/level_02/level_02.tres")
const KITCHEN_PATHS := [
	"res://levels/level_01/kitchen.tscn",
	"res://levels/level_02/kitchen.tscn",
]

@export var level_rules: Kitchen.State.Rules = preload("res://levels/level_01/level_01.tres")
@export var record_path := "user://level_01.cfg"
@export var level_02_record_path := "user://level_02.cfg"

var touch: Control
var server := Preferences.DEFAULT
var audio := preload("res://game/sound_stage.gd").new()
var lan := Session.new()
var kitchen: Kitchen
var page: Control
var hud: HUD
var records: Record
var _presenter := Presenter.new()
var _level_index := 0
var _level_valid := false
var _active_rules: Kitchen.State.Rules

@onready var interface: CanvasLayer = $Interface


func _ready() -> void:
	Controls.new().install_actions()
	lan.name = "NetworkSession"
	add_child(audio)
	var prefs := Preferences.new()
	prefs.load_options(audio)
	server = prefs.server
	prefs.free()
	get_tree().quit_on_go_back = false
	add_child(lan)
	lan.prepared.connect(_prepare_network)
	lan.ready_to_start.connect(_ready_to_start)
	lan.started.connect(_show_round)
	lan.finished.connect(_show_result)
	lan.paused_changed.connect(_pause_screen)
	lan.disconnected.connect(_open_lobby)
	_show_home()


func _physics_process(_delta: float) -> void:
	if page is Lobby or page is Preferences:
		if Input.is_action_just_pressed(&"pause_shift"):
			_show_home()
		return
	if lan.active:
		if Input.is_action_just_pressed(&"pause_shift"):
			if not lan.hosting:
				_show_home()
			elif kitchen.state.phase == Kitchen.State.Phase.RUNNING:
				lan.set_paused(not kitchen.shift_paused)
		elif lan.hosting and (Input.is_action_just_pressed(&"restart_shift") or (
				kitchen.state.phase == Kitchen.State.Phase.FINISHED and Input.is_action_just_pressed(&"start_shift"))):
			lan.start_round()
		return
	if kitchen == null:
		if Input.is_action_just_pressed(&"pause_shift") and not page is Home:
			_show_home()
		elif not _level_valid:
			return
		elif Input.is_action_just_pressed(&"practice_shift"):
			_start_practice()
		elif Input.is_action_just_pressed(&"start_shift") or Input.is_action_just_pressed(&"restart_shift"):
			_start_solo()
		return
	if Input.is_action_just_pressed(&"restart_shift"):
		_restart()
	elif kitchen.state.phase == Kitchen.State.Phase.FINISHED:
		if Input.is_action_just_pressed(&"start_shift"):
			_start_shift(kitchen.co_op)
	elif Input.is_action_just_pressed(&"pause_shift"):
		if kitchen.shift_paused:
			_resume()
		else:
			_pause()


func _process(_delta: float) -> void:
	if OS.has_feature("android") and (page is Lobby or page is Preferences):
		var focus := get_viewport().gui_get_focus_owner()
		var height := DisplayServer.virtual_keyboard_get_height()
		if height > 0 and focus is LineEdit and page.is_ancestor_of(focus):
			var limit := 720.0 * (1.0 - float(height) / maxf(get_window().size.y, 1)) - 12.0
			page.position.y = minf(0, limit - (focus.get_global_rect().end.y - page.position.y))
		else:
			page.position.y = 0
	if kitchen != null and not kitchen.shift_paused and kitchen.state.phase == Kitchen.State.Phase.RUNNING:
		_refresh_hud()


func _clear_game() -> void:
	audio.end()
	lan.close()
	_set_page(null)
	if kitchen != null:
		_remove(kitchen)
		_remove(hud)
		kitchen = null
		hud = null


func _show_home() -> void:
	if page is Preferences:
		page.load_options(audio)
		server = page.server
	_clear_game()
	var home: Home = HOME_SCENE.instantiate()
	_set_page(home)
	home.multiplayer_requested.connect(_open_lobby)
	home.get_node("Briefing/Settings").pressed.connect(_options.bind(false))
	home.get_node("Briefing/About").pressed.connect(_options.bind(true))
	home.play_requested.connect(_show_map)
	_select_level(_level_index)


func _options(about: bool) -> void:
	var prefs := Preferences.new()
	prefs.load_options(audio)
	_set_page(prefs)
	prefs.build(about)
	prefs.back.connect(_show_home)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if page is Home:
			get_tree().quit()
		elif kitchen and page == null and (not lan.active or lan.hosting):
			_pause()
		else:
			_show_home()


func _show_map() -> void:
	var map := MAP_SCENE.instantiate()
	_set_page(map)
	map.level_requested.connect(_select_level)
	map.start_requested.connect(_start_shift)
	map.practice_requested.connect(_start_practice)
	map.cancelled.connect(_show_home)
	_select_level(_level_index)


func _open_lobby(message := "") -> void:
	_clear_game()
	var lobby: Lobby = LOBBY_SCENE.instantiate()
	_set_page(lobby)
	lobby.level.select(_level_index)
	lobby.setup_online(server)
	lobby.room_requested.connect(lan.open_room)
	lan.net.room_code_ready.connect(lobby.allocated)
	if message:
		if not lan.online:
			lobby.set_online(false)
		lobby.status.text = message
	lobby.requested.connect(lan.open)
	lobby.cancelled.connect(_show_home)
	lobby.start_requested.connect(lan.start_round)


func _prepare_network(index: int) -> void:
	_load_level(index)
	if _active_rules == null or not _active_rules.validation_error().is_empty():
		lan.fail("Level configuration error.")
		return
	_create_kitchen()
	kitchen.hide()
	hud.hide()
	page.connected_to_partner()
	page.level.select(index)
	page.status.text = "Both kitchens loaded. Waiting for the host…"
	lan.attach(kitchen)


func _ready_to_start() -> void:
	page.status.text = "P2 connected. Ready to start."
	page.ready_to_start()


func _show_round() -> void:
	_set_page(null)
	kitchen.show()
	kitchen.camera.make_current()
	if is_instance_valid(touch):
		kitchen.set_view(1 if lan.hosting else 2)
	audio.begin(_level_index == 1)
	hud.show()
	_refresh_hud()


func _load_level(index: int) -> void:
	if records == null or index != _level_index:
		records = Record.new(record_path if index == 0 else level_02_record_path)
		if records.load_from_disk() != OK:
			push_warning("Could not load the local level record.")
	_level_index = index
	_active_rules = level_rules if index == 0 else LEVEL_02_RULES


func _select_level(index: int) -> void:
	_load_level(index)
	if not page is Home:
		page.select_level(index)
	var error := _active_rules.validation_error() if _active_rules != null else "Assign a level resource."
	_level_valid = error.is_empty()
	if not error.is_empty():
		page.show_configuration_error(error)
		return
	if not page is Home:
		page.display(_presenter.briefing(_active_rules), _presenter.best_scores(records))


func _start_solo() -> void:
	_start_shift(false)


func _start_shift(local_co_op: bool) -> void:
	_begin(local_co_op, false)


func _start_practice() -> void:
	_begin(false, true)


func _restart() -> void:
	if lan.active:
		lan.start_round()
		return
	_begin(kitchen.co_op, kitchen.state.practice)


func _begin(local_co_op: bool, practice: bool) -> void:
	_set_page(null)
	if kitchen == null:
		_create_kitchen()
	var mode := "practice" if practice else ("duo" if local_co_op else "solo")
	lan.match_log.begin(Crypto.new().generate_random_bytes(16).hex_encode(), "local", mode, _level_index, Session.VERSION)
	kitchen.start_shift(local_co_op, practice)
	kitchen.set_view(1 if is_instance_valid(touch) and not local_co_op else 0)
	audio.begin(_level_index == 1)
	_refresh_hud()


func _create_kitchen() -> void:
	var scene := load(KITCHEN_PATHS[_level_index]) as PackedScene
	kitchen = scene.instantiate()
	kitchen.level_rules = _active_rules
	add_child(kitchen)
	kitchen.effects.sound.connect(audio.play)
	kitchen.shift_finished.connect(_show_result)

	hud = HUD_SCENE.instantiate()
	interface.add_child(hud)
	if OS.has_feature("android") or "--touch" in OS.get_cmdline_user_args():
		touch = preload("res://ui/touch_pad.gd").new()
		hud.add_child(touch)
	hud.top.get_node("Pause").pressed.connect(_show_home if lan.active and not lan.hosting else _pause)
	if lan.active and not lan.hosting:
		hud.top.get_node("Pause").text = "Exit"


func _pause() -> void:
	if lan.active:
		lan.set_paused(true)
	else:
		_pause_screen(true)


func _pause_screen(paused: bool) -> void:
	audio.pause(paused)
	kitchen.set_shift_paused(paused)
	if not paused:
		_set_page(null)
		_refresh_hud()
		return
	_refresh_hud()
	var menu: PauseMenu = PAUSE_SCENE.instantiate()
	menu.resume_requested.connect(_resume)
	menu.restart_requested.connect(_restart)
	_set_page(menu)
	menu.get_node("Dialog/Details").text = hud.pause_details
	if lan.active and not lan.hosting:
		menu.get_node("Dialog/Primary").hide()
		menu.get_node("Dialog/Secondary").hide()
		menu.get_node("Dialog/Details").text = "Waiting for the host to resume."
	menu.get_node("Dialog/Leave").pressed.connect(_show_home)


func _resume() -> void:
	if lan.active:
		lan.set_paused(false)
	else:
		_pause_screen(false)


func _show_result() -> void:
	lan.match_log.finish(server, kitchen.state)
	kitchen.effects.sample()
	audio.end()
	_refresh_hud()
	if kitchen.state.practice:
		var result: PracticeResult = PRACTICE_RESULT_SCENE.instantiate()
		result.start_requested.connect(_start_solo)
		result.home_requested.connect(_show_home)
		_set_page(result)
		return

	var state := kitchen.state
	if lan.active:
		lan.finish_round()
	if records.save_result(state, kitchen.co_op, lan.active) != OK:
		push_warning("Could not save the local level record.")
	var result: ShiftResult = SHIFT_RESULT_SCENE.instantiate()
	result.restart_requested.connect(_restart)
	result.home_requested.connect(_show_home)
	_set_page(result)
	result.display(_presenter.shift_title(state), _presenter.shift_summary(state, records.score(kitchen.co_op, lan.active)))
	if lan.active and not lan.hosting:
		result.get_node("Dialog/Primary").hide()


func _set_page(next: Control) -> void:
	if page != null:
		_remove(page)
	page = next
	if is_instance_valid(touch):
		touch.visible = page == null
	if page != null:
		interface.add_child(page)
		for button in page.find_children("*", "BaseButton", true, false):
			button.button_down.connect(audio.play.bind(&"button"))


func _refresh_hud() -> void:
	var actor := (1 if lan.hosting else 2) if lan.active else 0
	var view := _presenter.hud_view(kitchen.state, kitchen.focused, kitchen.shift_paused, kitchen.co_op, actor)
	for id in kitchen.actor_ids:
		if kitchen.flight.nearby(id):
			view.hints[id - 1] = "Use   Pick up food"
		elif kitchen.cooks[id].aiming:
			view.hints[id - 1] = "Release to throw"
	if lan.active and not lan.action_error().is_empty():
		view.hints[actor - 1] = lan.action_error()
	if is_instance_valid(touch):
		for i in view.hints.size():
			if "WASD" in view.hints[i] or "Arrows" in view.hints[i]:
				view.hints[i] = "Move to a station and tap Use"
		view.controls = "Move with the stick. Hold Use to chop or wash."
		view.shortcuts = "Tap Dash or hold Throw and release to toss."
	hud.display(view, _level_index, lan.status() if lan.active else "")
	if is_instance_valid(touch):
		hud.pause_details = hud.pause_details.replace(tr("M   Mute     - / +   Volume"), "")


func _remove(node: Node) -> void:
	node.get_parent().remove_child(node)
	node.queue_free()
