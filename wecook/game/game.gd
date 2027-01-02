extends Node

const SaveIO := preload("res://game/save_io.gd")
const Life := preload("res://game/activity_lifecycle.gd")
const ArenaCatalog := preload("res://modes/versus/arena_catalog.gd")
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
const Prompt := preload("res://ui/game_prompt.gd")
const PracticeResult := preload("res://ui/practice_result.gd")
const ShiftResult := preload("res://ui/shift_result.gd")

const MAP_SCENE := "res://ui/level_select.tscn"
const HUD_SCENE := "res://ui/gameplay_hud.tscn"
const PAUSE_SCENE := "res://ui/pause_menu.tscn"
const PRACTICE_RESULT_SCENE := "res://ui/practice_result.tscn"
const SHIFT_RESULT_SCENE := "res://ui/shift_result.tscn"
const Catalog := preload("res://levels/catalog.gd")
const WorldOrder := preload("res://levels/world_order.gd")
const LocalModes := preload("res://modes/local_mode_catalog.gd")
const DuelRules := preload("res://modes/versus/versus_match.gd")
var local_activity: Node

@export var level_rules: Kitchen.State.Rules = preload("res://levels/level_01/level_01.tres")
@export var record_path := "user://release/level_01.cfg"
@export var level_02_record_path := "user://release/level_02.cfg"

const Pad := preload("res://ui/touch_pad.gd")
var touch: Pad
var zoom := 1.0
var zoom_local := 3.0
var score_panel: Control
var sensitivity := 1
var vibration := true
var exit_prompt: Prompt
var _hud_time := 0.0
var server := Preferences.DEFAULT
var performance_monitor := preload("res://game/performance_monitor.gd").new()
var audio := preload("res://game/sound_stage.gd").new()
var lan := Session.new()
var kitchen: Kitchen
var page: Control
var _prepared_map: MapPage
var hud: HUD
var records: Record
var _presenter := Presenter.new()
var record_prefix := "user://release/level_"
const MapPage := preload("res://ui/level_select.gd")
const Saves := preload("res://game/save_policy.gd")
var session_records: Dictionary[int,Record] = {}
const Progress := preload("res://game/campaign_progress.gd")
var regular_campaign := Progress.new()
var campaign := regular_campaign
var campaign_path := "user://release/campaign.cfg"
var testing := false
var _level_index := 0
var _level_valid := false
var _active_rules: Kitchen.State.Rules
var _local_duel := false
var _arena_duration := 300

@onready var interface: CanvasLayer = $Interface


func _ready() -> void:
	Controls.new().install_actions()
	lan.name = "NetworkSession"
	add_child(audio)
	add_child(performance_monitor)
	var prefs := Preferences.new()
	prefs.load_options(audio)
	_apply_options(prefs)
	prefs.free()
	get_tree().quit_on_go_back = false
	add_child(lan)
	lan.can_enter = _can_enter_mode
	lan.prepare_switch = _prepare_world
	lan.mode_entered.connect(func(mode): mode.bind_ui(self))
	lan.mode_leaving.connect(_leaving_mode)
	lan.switch_failed.connect(func(_id):
		_discard_prepared_map()
		if page is MapPage:
			page.picker.disabled = page.guest
	)
	lan.roster_changed.connect(_roster_changed)
	lan.prepared.connect(_prepare_network)
	lan.started.connect(_show_round)
	lan.finished.connect(_show_result)
	lan.paused_changed.connect(_pause_screen)
	lan.disconnected.connect(_open_lobby)
	lan.map_entered.connect(_network_map)
	lan.motion.connect(_motion)
	lan.gate_opened.connect(func(g): page.open_gate(g))
	if not Saves.testing() and campaign_path != "":
		regular_campaign.restore(campaign_path)
	_show_home()


func _apply_options(prefs: Preferences) -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND if prefs.fullscreen else Window.CONTENT_SCALE_ASPECT_KEEP
	if prefs.all_levels != campaign.all_levels:
		campaign = regular_campaign
		if prefs.all_levels:
			campaign = Progress.new()
			campaign.all_levels = true
			campaign.gates = 15
	server = prefs.server
	performance_monitor.configure(prefs.performance_monitor, server, _performance_context)
	zoom = prefs.zoom
	zoom_local = prefs.zoom_local
	sensitivity = prefs.sensitivity
	preload("res://ui/screen_layout.gd").user_margin = prefs.ui_margin
	vibration = prefs.vibration
	if OS.has_feature("android"):
		Engine.max_fps = 30 if prefs.low_power else 60


func _performance_context() -> Dictionary:
	var tag := "menu"
	if page is MapPage:
		tag = "map"
	elif page and page.has_meta("restaurant"):
		tag = "restaurant"
	elif is_instance_valid(local_activity):
		tag = "local"
	elif is_instance_valid(kitchen):
		tag = "duel" if _local_duel or (lan.active and lan.mode.id in ArenaCatalog.MODES) else "kitchen"
	return {"tag": tag, "level": _level_index + 1, "protocol": Session.VERSION,
		"role": ("host" if lan.hosting else "guest") if lan.active else "local",
		"mode": ("online" if lan.online else "lan") if lan.active else "practice"}


func _confirm_leave() -> void:
	if not is_instance_valid(exit_prompt):
		exit_prompt = Prompt.new()
		add_child(exit_prompt)
		exit_prompt.confirmed.connect(_leave_confirmed)
		exit_prompt.canceled.connect(func():
			if page is MapPage:
				page.set_physics_process(true)
		)
	if is_instance_valid(touch):
		touch._reset_controls()
	if page is MapPage:
		page.set_physics_process(false)
	var message := lan.mode.leave_prompt() if lan.active else "Leave this game?"
	var action := "Forfeit" if message == "Forfeit this duel?" else "Leave game"
	exit_prompt.configure(tr(action), tr(message), tr("Forfeit" if action == "Forfeit" else "Exit"), tr("Back"), true)
	exit_prompt.open()


func _leave_confirmed() -> void:
	if lan.active:
		lan.mode.leave()
	else:
		_show_home()


func _physics_process(_delta: float) -> void:
	if _active_prompt() != null or int(get_tree().root.get_meta(&"modal_cancel_frame", -10)) >= Engine.get_process_frames() - 1:
		return
	if _flying or (page and page.has_meta("restaurant")) or is_instance_valid(local_activity):
		return
	if lan.active and lan.mode.handles_page(page):
		if Input.is_action_just_pressed(&"pause_shift"):
			lan.mode.back()
		return
	if choosing:
		if Input.is_action_just_pressed(&"pause_shift"):
			if lan.active and not lan.hosting:
				_confirm_leave()
			else:
				_return_to_map()
		return
	if page is MapPage:
		if is_instance_valid(exit_prompt) and exit_prompt.visible:
			return
		if Input.is_action_just_pressed(&"pause_shift"):
			if lan.active:
				_confirm_leave()
			else:
				_show_home()
		elif lan.on_map and lan.hosting and Engine.get_physics_frames() % 4 == 0:
			var route = page.route
			lan.drive(route.target,route.heading,page.selected,route.vehicle.velocity,route.relocation)
		return
	if page is Lobby or page is Preferences:
		if Input.is_action_just_pressed(&"pause_shift"):
			_show_home()
		return
	if lan.active:
		if kitchen == null or not kitchen.visible:
			return
		if Input.is_action_just_pressed(&"pause_shift"):
			_pause()
		elif lan.mode.room_controls and page == null and lan.hosting and (Input.is_action_just_pressed(&"restart_shift") or (
				kitchen.state.phase == Kitchen.State.Phase.FINISHED and Input.is_action_just_pressed(&"start_shift"))):
			lan.start_round()
		return
	if kitchen == null:
		if not page is Home and Input.is_action_just_pressed(&"pause_shift"):
			_show_home()
		return
	if is_instance_valid(score_panel) and page == score_panel and Input.is_action_just_pressed(&"pause_shift"):
		score_panel.closed.emit()
		return
	if Input.is_action_just_pressed(&"restart_shift"):
		_restart()
	elif kitchen.state.phase == Kitchen.State.Phase.FINISHED:
		if _local_duel and Input.is_action_just_pressed(&"pause_shift"):
			_return_to_map()
		elif Input.is_action_just_pressed(&"start_shift"):
			_start_shift(kitchen.co_op)
	elif Input.is_action_just_pressed(&"pause_shift"):
		if kitchen.shift_paused:
			_resume()
		else:
			_pause()


func _process(_delta: float) -> void:
	if kitchen != null and lan.match_log.performance != null:
		lan.sample_performance(kitchen.shift_paused or kitchen.state.phase != Kitchen.State.Phase.RUNNING)
	if OS.has_feature("android") and (page is Lobby or page is Preferences):
		var focus := get_viewport().gui_get_focus_owner()
		var height := DisplayServer.virtual_keyboard_get_height()
		if height > 0 and focus is LineEdit and page.is_ancestor_of(focus):
			var limit := get_viewport().get_visible_rect().size.y * (1.0 - float(height) / maxf(get_window().size.y, 1)) - 12.0
			page.position.y = minf(0, limit - (focus.get_global_rect().end.y - page.position.y))
		else:
			page.position.y = 0
	if kitchen != null and not kitchen.shift_paused and kitchen.state.phase == Kitchen.State.Phase.RUNNING:
		_hud_time += _delta
		if _hud_time >= 1.0 / 30.0:
			_hud_time = fmod(_hud_time, 1.0 / 30.0)
			_refresh_hud()


func _clear_game() -> void:
	_end_flight()
	_discard_prepared_map()
	_district = &"adventure"
	testing = false
	_parking.clear()
	if is_instance_valid(local_activity):
		_remove(local_activity)
	local_activity = null
	lan.close()
	_leave_activity()


func _leave_activity() -> void:
	audio.end()
	_unload_kitchen()


func _unload_kitchen() -> void:
	_local_duel = false
	choosing = false
	_set_page(null)
	if kitchen != null:
		_remove(kitchen)
		_remove(hud)
		kitchen = null
		hud = null


func _show_home() -> void:
	if page is Preferences:
		page.load_options(audio)
		_apply_options(page)
	_clear_game()
	var home: Home = load("res://ui/home.tscn").instantiate()
	_set_page(home)
	home.multiplayer_requested.connect(func(): _open_lobby("", true))
	home.get_node("Briefing/Settings").pressed.connect(_options.bind(false))
	home.get_node("Briefing/About").pressed.connect(_options.bind(true))
	home.play_requested.connect(func(): _open_room(true))
	home.local_mode_requested.connect(_open_local_activity)
	home.get_node("Briefing/Cookbook").pressed.connect(_open_cookbook)
	home.get_node("Test").visible = OS.is_debug_build() and Saves.testing()
	home.get_node("Test").pressed.connect(_start_map.bind(true))
	_select_level(_level_index)


func _open_local_activity(id: StringName) -> void:
	if not page is Home or lan.active or kitchen != null or is_instance_valid(local_activity):
		return
	var activity := LocalModes.create(id)
	if activity == null:
		return
	# The staged campaign map is only a home-to-map optimization. A local
	# activity does not consume it and must not retain its detached world.
	_discard_prepared_map()
	_set_page(null)
	local_activity = activity
	activity.back_requested.connect(_local_activity_back.bind(activity), CONNECT_DEFERRED)
	add_child(activity)


func _local_activity_back(activity: Node) -> void:
	if activity == local_activity:
		_show_home()


func _open_cookbook() -> void:
	if not page is Home or lan.active or kitchen != null:
		return
	_discard_prepared_map()
	var book: Control = load("res://cookbook/cookbook.tscn").instantiate()
	_set_page(book)
	book.back.connect(_show_home)


# Build the island in batches, only after the room chooses to enter.
func _start_map(test_mode: bool) -> void:
	if not page is Home or not test_mode or not Saves.testing():
		return
	lan.prepare_room(true)
	_prepare_map_from(page, true)


func _prepare_map_from(origin: Control, test_mode: bool) -> void:
	if _prepared_map != null or page != origin:
		return
	_prepared_map = load(MAP_SCENE).instantiate()
	var route = _prepared_map.get_node("Route")
	while not route.prepare_next():
		await get_tree().process_frame
		if not is_instance_valid(route) or page != origin:
			return
	_show_map(test_mode)


func _exit_tree() -> void:
	_discard_prepared_map()


func _discard_prepared_map() -> void:
	_preparing = false
	if _prepared_map != null:
		_prepared_map.free()
		_prepared_map = null


func _options(about: bool) -> void:
	var prefs := Preferences.new()
	prefs.load_options(audio)
	prefs.build(about)
	_set_page(prefs)
	prefs.back.connect(_show_home)


func _active_prompt() -> Prompt:
	var prompts := get_tree().get_nodes_in_group(&"game_modal_prompt")
	for i in range(prompts.size() - 1, -1, -1):
		var prompt := prompts[i] as Prompt
		if is_instance_valid(prompt) and prompt.is_visible_in_tree():
			return prompt
	return null


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var prompt := _active_prompt()
		if prompt != null:
			prompt._cancel_prompt()
			return
	if is_instance_valid(local_activity):
		if what == NOTIFICATION_WM_GO_BACK_REQUEST:
			local_activity.request_back()
		elif what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
			local_activity.suspend_for_background()
		elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
			local_activity.resume_from_background()
		return
	if what == NOTIFICATION_OS_MEMORY_WARNING:
		_discard_prepared_map()
	elif what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if lan.active:
			lan.release_controls()
		if is_instance_valid(touch):
			touch._reset_controls()
		if kitchen and page == null and not kitchen.shift_paused and (not lan.active or lan.hosting):
			_pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _flying:
			return
		if page and page.has_meta("restaurant") and not (is_instance_valid(exit_prompt) and exit_prompt.visible):
			var restaurant = page.get_child(0)
			if restaurant.playing:
				restaurant.command("menu")
			else:
				restaurant.leave_restaurant()
			return
		if is_instance_valid(exit_prompt) and exit_prompt.visible:
			exit_prompt.hide()
			exit_prompt.canceled.emit()
			return
		if lan.active and lan.mode.handles_page(page):
			lan.mode.back()
			return
		if page is MapPage and lan.active:
			_confirm_leave()
			return
		if kitchen and lan.active and not lan.hosting and kitchen.visible and not page is ShiftResult:
			if choosing:
				_confirm_leave()
			else:
				_guest_menu()
			return
		if is_instance_valid(score_panel) and page == score_panel:
			score_panel.closed.emit()
			return
		if page is PauseMenu:
			if page.local_only:
				_close_personal()
			else:
				_resume()
			return
		if _local_duel and page is ShiftResult:
			_return_to_map()
			return
		if page is Home:
			get_tree().quit()
		elif kitchen and page == null and (not lan.active or lan.hosting):
			_pause()
		else:
			_show_home()


var _district := &"adventure"
var _parking := {}
var _flying := false
var _preparing := false
var _flight: Control


func _roster_changed() -> void:
	if page is Lobby:
		page.show_members()
	elif page is MapPage:
		page.refresh_room()


func _leaving_mode() -> void:
	if not page is MapPage or not _prepared_map:
		_leave_activity()


func _network_map(_data: PackedInt32Array) -> void:
	if page is MapPage and page.district != lan.mode_id:
		_fly(lan.mode_id)
	else:
		_district = lan.mode_id
		_show_map(false)


func _prepare_world(id: StringName) -> bool:
	if not page is MapPage or id not in MapPage.District.IDS:
		return true
	_discard_prepared_map()
	_preparing = true
	page.picker.disabled = true
	_prepared_map = load(MAP_SCENE).instantiate()
	var route = _prepared_map.get_node("Route")
	route.district = id
	while not route.prepare_next():
		await get_tree().process_frame
		if not is_instance_valid(route) or not page is MapPage:
			return false
	_preparing = false
	if not is_instance_valid(route.van):
		_discard_prepared_map()
		page.picker.disabled = page.guest
		return false
	return true


func _travel(id: StringName) -> void:
	if id not in MapPage.District.IDS or _preparing or _flying or not page is MapPage or page.guest or id == _district:
		return
	if lan.active:
		lan.switch_mode(id)
	elif await _prepare_world(id):
		_fly(id)


func _remember_stop() -> void:
	if page is MapPage:
		if page.district == &"arena":
			_arena_duration = page.arena_duration
		_parking[page.district] = [page.route.target, page.route.heading, page.selected]


func _fly(id: StringName) -> void:
	_flying = true
	_remember_stop()
	page.set_physics_process(false)
	page.route.vehicle.velocity = Vector3.ZERO
	_flight = preload("res://ui/world_flight.gd").new()
	interface.add_child(_flight)
	var overlay := _flight
	await overlay.depart(page.route, tr(MapPage.District.TITLES[MapPage.District.IDS.find(id)]))
	if not _flying or _flight != overlay:
		return
	_district = id
	_show_map(testing)
	page.set_physics_process(false)
	await overlay.arrive(page.route)
	if not _flying or _flight != overlay:
		return
	page.set_physics_process(true)
	_end_flight()


func _end_flight() -> void:
	_flying = false
	if is_instance_valid(_flight):
		_flight.queue_free()
	_flight = null


func _visit(index: int) -> void:
	if _flying or _preparing or not lan.can_start(_district, testing):
		return
	_remember_stop()
	if _district == &"arena":
		if not ArenaCatalog.valid(index):
			return
		if lan.active:
			lan.switch_mode(ArenaCatalog.MODES[index], _arena_duration)
		elif testing and Saves.testing() and index == 0:
			_local_duel = true
			_start_shift(false)
		elif not testing:
			_open_local_duel()
	elif lan.active:
		lan.mode.visit(index)
	else:
		_open_restaurant(index)


func _open_local_duel() -> void:
	if _flying or _preparing or lan.active or _district != &"arena" or not page is MapPage or is_instance_valid(local_activity) or not lan.can_start(&"arena"):
		return
	var selected: int = page.selected
	if not ArenaCatalog.valid(selected):
		return
	_remember_stop()
	_discard_prepared_map()
	var scene := load(ArenaCatalog.LOCAL_SCENES[selected]) as PackedScene
	var activity: Node = scene.instantiate() if scene else null
	if activity == null:
		return
	local_activity = activity
	activity.duration_seconds = _arena_duration
	activity.sensitivity = sensitivity
	activity.audio = audio
	activity.back_requested.connect(_local_duel_back.bind(activity),CONNECT_DEFERRED)
	_set_page(null)
	add_child(activity)


func _local_duel_back(activity: Node) -> void:
	if activity != local_activity:
		return
	_remove(local_activity)
	local_activity = null
	_show_map(testing)


func _open_restaurant(index: int) -> void:
	# A delayed guest may receive the host's venue entry before the
	# district-flight animation completes. The activity wins over the
	# cosmetic transition; the suspended _fly coroutine must not replace it.
	if _flying:
		_end_flight()
	_district = &"restaurant"
	var container := Control.new()
	container.set_meta("restaurant", true)
	container.set_meta("independent_layout", true)
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var restaurant = load("res://modes/restaurant/game/game.tscn").instantiate()
	restaurant.embedded = true
	restaurant.audio = audio
	restaurant.view_owner = self
	restaurant.stop = index
	restaurant.session = lan if not lan.members.is_empty() else null
	restaurant.returned.connect(func():
		if lan.active:
			lan.back_to_map()
		else:
			_show_map()
	)
	container.add_child(restaurant)
	_set_page(container)


func _motion(d: PackedFloat32Array) -> void:
	if page is MapPage and page.guest:
		page.receive_drive(d)


func _show_map(test_mode := false) -> void:
	var map := _prepared_map
	_prepared_map = null
	_leave_activity()
	# Direct test/preview entry uses exactly the same local room as Home.
	if not lan.active and (lan.members.is_empty() or testing != test_mode):
		lan.prepare_room(true)
		if not test_mode:
			lan.change_local_players(1)
	testing = test_mode
	if map == null:
		map = load(MAP_SCENE).instantiate()
	map.testing = testing
	map.district = _district
	if _district == &"arena":
		map.arena_duration = _arena_duration
	map.get_node("Route").district = _district
	map.room = lan
	map.travel.connect(_travel)
	map.visit.connect(_visit)
	map.guest = lan.active and not lan.hosting
	map.progress = lan.campaign if lan.active else campaign
	if testing:
		map.progress = Progress.new()
		map.progress.gates = 15
		map.progress.stars.fill(3)
		map.progress.last = _level_index
	map.mobile = OS.has_feature("android") or "--touch" in OS.get_cmdline_user_args()
	map.sensitivity = sensitivity
	map.status = lan.roster_title()
	map.level_requested.connect(_load_level)
	map.start_requested.connect(_enter_kitchen)
	map.practice_requested.connect(_start_practice)
	map.cancelled.connect(_confirm_leave if lan.active else (_show_home if testing else _show_room))
	map.gate_opened.connect(func(g):
		audio.play(&"unlock")
		if lan.active:
			lan.open_gate(g)
	)
	_set_page(map)
	if _parking.has(_district) and not map.guest:
		var parked: Array = _parking[_district]
		map.route.target = parked[0]
		map.route.previous = parked[0]
		map.route.heading = parked[1]
		map.select_level(parked[2])
		_parking.erase(_district)


func _enter_kitchen(duo: bool) -> void:
	if _flying or _preparing or not lan.can_start(&"adventure", testing):
		return
	if not testing:
		if not campaign.available(_level_index) or (lan.active and not lan.hosting):
			return
		campaign.last = _level_index
		campaign.save()
	if lan.active:
		lan.select_kitchen(_level_index)
	else:
		if duo and _active_rules.swap_spawns:
			_create_kitchen()
			kitchen.start_shift(true)
			_choose_sides()
		else:
			_start_shift(duo)


func _open_lobby(message := "", auto_create := false, online_entry := true) -> void:
	_open_room(false, message, auto_create, online_entry if message.is_empty() else lan.online)


func _open_room(local: bool, message := "", auto_create := false, online_entry := true) -> void:
	_clear_game()
	lan.prepare_room(local)
	_show_room(message, auto_create, online_entry)


func _show_room(message := "", auto_create := false, online_entry := true) -> void:
	_discard_prepared_map()
	_leave_activity()
	var lobby: Lobby = load("res://ui/network_lobby.tscn").instantiate()
	lobby.room = lan
	lobby.server = server
	lobby.online = online_entry
	_set_page(lobby)
	lobby.cancelled.connect(_show_home)
	if lan.local_room:
		lobby.enter_requested.connect(func(): _prepare_map_from(lobby, false))
		return
	lobby.requested.connect(func(host, internet, address, port, code, password):
		lan.campaign = campaign if host else Progress.new()
		if not host:
			lan.capacity = 2
		lan.connect_room(host, internet, address, port, code, password)
	)
	lan.net.room_code_ready.connect(lobby.allocated)
	lobby.switch_requested.connect(func(want_online): _open_room(false, "", false, want_online))
	if not message.is_empty():
		lobby.status.text = message
	elif auto_create:
		lobby.default_create.call_deferred()


func _can_enter_mode(mode: Session.Mode) -> bool:
	if page is MapPage and mode.id in MapPage.District.IDS:
		if _flying or page.district == mode.id:
			return false
		return true
	# Check the actual configured level on both peers before removing the current page.
	if not mode.kitchen_scene_path.is_empty() and not ResourceLoader.exists(mode.kitchen_scene_path):
		return false
	if mode.kitchen_rules_override and not mode.kitchen_rules_override.validation_error().is_empty():
		return false
	return mode.entry_level == -1 or _valid_network_level(mode.entry_level, mode.team_size)


func _valid_network_level(index: int, players: int) -> bool:
	if index not in range(Catalog.NAMES.size()) or not ResourceLoader.exists(Catalog.folder(index) + "kitchen.tscn"):
		return false
	var rules := _rules_for_level(index)
	return rules != null and rules.validation_error().is_empty() and rules.resolved(players).validation_error().is_empty()


func _prepare_network(index: int) -> void:
	if not _valid_network_level(index, lan.mode.team_size):
		lan.fail("Level configuration error.")
		return
	_load_level(index)
	_create_kitchen()
	kitchen.hide()
	hud.hide()
	lan.attach(kitchen)
	if not lan.hosting and kitchen.level_rules.swap_spawns:
		_choose_sides()


var choosing := false


func _choose_sides() -> void:
	choosing = true
	kitchen.set_shift_paused(true)
	kitchen.set_view(0)
	kitchen.show()
	kitchen.camera.make_current()
	hud.hide()
	var overlay := Control.new()
	var row := HBoxContainer.new()
	row.position = Vector2(310, 650)
	row.size = Vector2(660, 54)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	overlay.add_child(row)
	if lan.active and not lan.hosting:
		_tool(row, tr("Waiting for host"), _confirm_leave).disabled = true
		_tool(row, tr("Exit"), _confirm_leave)
	else:
		_tool(row, tr("World map"), _return_to_map)
		_tool(row, tr("Swap positions"), func():
			if lan.active:
				lan.swap_sides()
			else:
				kitchen.set_spawn_order(kitchen.spawns[1] == kitchen.get_node("World/Spawn"))
		)
		_tool(row, tr("Start"), func():
			choosing = false
			if lan.active:
				lan.start_round()
			else:
				hud.show()
				_start_shift(true)
		)
	_set_page(overlay)


func _show_round() -> void:
	choosing = false
	_set_page(null)
	kitchen.show()
	kitchen.camera.make_current()
	kitchen.set_view(lan.local_actor())
	audio.begin(_level_index)
	hud.show()
	_refresh_hud()


func record_for(index: int) -> Record:
	if Saves.testing():
		if not session_records.has(index):
			session_records[index] = Record.new("")
		return session_records[index]
	var path := record_prefix + "%02d.cfg" % (index + 1)
	if index < 2:
		path = record_path if index == 0 else level_02_record_path
	var result := Record.new(path)
	if result.load_from_disk() != OK:
		push_warning("Could not load the local level record.")
	return result


func _rules_for_level(index: int) -> Kitchen.State.Rules:
	return level_rules if index == 0 else Catalog.rules(index)


func _load_level(index: int) -> void:
	if records == null or index != _level_index:
		records = record_for(index)
	_level_index = index
	_active_rules = _rules_for_level(index)


func _select_level(index: int) -> void:
	_load_level(index)
	if page is MapPage:
		page.park(WorldOrder.stop_for_id(index) if page.district == &"adventure" else index)
	var error := _active_rules.validation_error() if _active_rules != null else "Assign a level resource."
	_level_valid = error.is_empty()
	if not _level_valid and page is Home:
		page.show_configuration_error(error)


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
	# Direct/test entry may bypass the campaign map that would own this.
	_discard_prepared_map()
	if kitchen == null:
		_create_kitchen()
	else:
		_set_page(null)
	if not _local_duel:
		var mode := "practice" if practice else ("duo" if local_co_op else "solo")
		lan.match_log.begin(Crypto.new().generate_random_bytes(16).hex_encode(), "local", mode, _level_index, Session.VERSION)
	else:
		local_co_op = false
		practice = false
	kitchen.start_shift(local_co_op, practice)
	kitchen.set_view(0 if local_co_op else 1, not local_co_op)
	kitchen.set_zoom(zoom_local)
	audio.begin(0 if _local_duel else _level_index)
	_refresh_hud()


func _create_kitchen() -> void:
	# Retain just the matching resource across map teardown, never its preview world.
	var scene: PackedScene
	if lan.active and not lan.mode.kitchen_scene_path.is_empty():
		scene = load(lan.mode.kitchen_scene_path) as PackedScene
	elif _local_duel:
		scene = load(ArenaCatalog.SCENES[0]) as PackedScene
	elif page is MapPage:
		scene = page.preview.cached_scene(_level_index)
	_set_page(null)
	if scene == null:
		scene = load(Catalog.folder(0 if _local_duel else _level_index) + "kitchen.tscn")
	kitchen = scene.instantiate()
	kitchen.level_rules = lan.mode.rules_for(lan.mode.kitchen_rules_override if lan.mode.kitchen_rules_override else _active_rules) if lan.active else _active_rules
	if _local_duel:
		kitchen.level_rules = DuelRules.rules_for(_rules_for_level(0), _arena_duration)
	kitchen.zoom_index = zoom
	add_child(kitchen)
	kitchen.effects.sound.connect(audio.play)
	if OS.has_feature("android") and vibration:
		kitchen.effects.sound.connect(func(cue):
			if cue in [&"dash", &"hit", &"serve", &"combo"]:
				Input.vibrate_handheld(24 if cue == &"dash" else 42)
		)
	if not lan.active or not lan.mode.custom_result:
		kitchen.shift_finished.connect(_show_result)

	hud = load(HUD_SCENE).instantiate()
	interface.add_child(hud)
	if OS.has_feature("android") or "--touch" in OS.get_cmdline_user_args():
		touch = Pad.new()
		touch.controls = kitchen.controls
		touch.sensitivity = sensitivity
		hud.mobile_layout(lan.local_actor() if lan.active else 1, lan.active and lan.mode.team_size == 2)
		hud.add_child(touch)
	if lan.active:
		lan.mode.setup_hud()
	_build_tools()
	hud.top.get_node("Pause").pressed.connect(_pause)
	hud.top.get_node("Pause").text = "Menu"
	hud.bottom.get_node("ScoreBadge/Hit").pressed.connect(_show_scores)


var second_face: Button
var face_button: Button
var cooldown_until := {1: 0, 2: 0}


func _tool(parent: Control, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(56, 48)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 19)
	parent.add_child(button)
	button.pressed.connect(callback)
	button.button_down.connect(audio.play.bind(&"button"))
	return button


func _build_tools() -> void:
	second_face = null
	cooldown_until = {1: 0, 2: 0}
	var x: float = hud.top.get_node("Pause").position.x
	var actor := lan.local_actor() if lan.active else 1
	face_button = _tool(hud.top, ":D", _laugh.bind(actor))
	face_button.position = Vector2(x, 68)
	face_button.tooltip_text = tr("Laugh")
	if not lan.active:
		second_face = _tool(hud.top, "P2 :D", _laugh.bind(2))
		second_face.position = Vector2(x - 74, 68)
	hud.top.get_node("Link").size.x = x - (6 if lan.active else 80)


func _eligible(actor: int) -> bool:
	return kitchen.can_laugh(actor) and Time.get_ticks_msec() >= cooldown_until[actor]


func _laugh(actor: int) -> void:
	if not _eligible(actor):
		return
	cooldown_until[actor] = Time.get_ticks_msec() + 1000
	if lan.active:
		lan._request(Session.Action.LAUGH, Vector2.ZERO, 0)
	else:
		kitchen.laugh(actor)


func _return_to_map() -> void:
	if lan.active:
		if lan.hosting:
			lan.back_to_map()
	else:
		_show_map(testing)


func _confirm_map() -> void:
	var prompt := Prompt.new()
	var destination := tr("Arena") if _local_duel else tr("World map")
	prompt.configure(destination, tr("Discard this duel test?") if _local_duel else tr("Discard this round and return to the world map?"), destination, tr("Back"), true)
	prompt.confirmed.connect(_return_to_map)
	prompt.canceled.connect(prompt.queue_free)
	page.add_child(prompt)
	prompt.open()


func _pause() -> void:
	if kitchen == null or kitchen.state.phase != Kitchen.State.Phase.RUNNING:
		return
	if is_instance_valid(score_panel) and page == score_panel:
		score_panel.closed.emit()
		return
	if lan.active:
		if page is PauseMenu and page.local_only:
			_close_personal()
		else:
			_show_menu(true)
	elif kitchen.shift_paused:
		_resume()
	else:
		_pause_screen(true)


func _pause_screen(paused: bool) -> void:
	if kitchen == null:
		return
	audio.pause(paused)
	Life.pause_world(kitchen,paused,[],false)
	if page is PauseMenu and page.local_only:
		page.get_node("Dialog/Heading").text = "Room paused" if paused else "Personal settings"
	if not paused:
		if page is PauseMenu and not page.local_only:
			_set_page(null)
		_refresh_hud()
		return
	_refresh_hud()
	if not (page is PauseMenu and page.local_only) and page != score_panel:
		_show_menu(false)
	elif page == null:
		_show_menu(false)


func _guest_menu() -> void:
	_pause()


func _close_personal() -> void:
	if kitchen.shift_paused:
		_show_menu(false)
	else:
		_set_page(null)


func _room_settings() -> void:
	if not lan.active or not lan.hosting or not lan.mode.room_controls:
		return
	if not kitchen.shift_paused:
		lan.set_paused(true)
	_show_menu(false)


func _set_local_zoom(value: float) -> void:
	if lan.active:
		zoom = value
	else:
		zoom_local = value
	if is_instance_valid(kitchen): kitchen.set_zoom(value)
	var cfg := ConfigFile.new()
	SaveIO.load_config(cfg,Preferences.FILE)
	cfg.set_value("game", "zoom" if lan.active else "zoom_local", value)
	SaveIO.save_config(cfg,Preferences.FILE)


func _show_menu(local_only: bool) -> void:
	var menu: PauseMenu = load(PAUSE_SCENE).instantiate()
	var guest := lan.active and not lan.hosting
	menu.configure(audio, lan.active, guest, local_only)
	if lan.active:
		lan.mode.configure_menu(menu)
	menu.set_zoom(kitchen.zoom_index, _set_local_zoom)
	menu.get_node("Dialog/Primary").pressed.connect(_close_personal if local_only else _resume)
	menu.get_node("Dialog/Secondary").pressed.connect(_restart)
	menu.get_node("Dialog/Map").pressed.connect(_confirm_map)
	menu.get_node("Dialog/Room").pressed.connect(_room_settings)
	menu.get_node("Dialog/Personal").pressed.connect(_show_menu.bind(true))
	if _local_duel:
		menu.get_node("Dialog/Map").text = tr("Arena")
		menu.get_node("Dialog/Leave").pressed.connect(_confirm_map)
	else:
		menu.get_node("Dialog/Leave").pressed.connect(_confirm_leave if lan.active else _show_home)
	_set_page(menu)


func _resume() -> void:
	if lan.active:
		if lan.hosting:
			lan.set_paused(false)
	else:
		_pause_screen(false)


func _show_scores() -> void:
	if kitchen == null or _local_duel or (lan.active and not lan.mode.uses_campaign) or kitchen.state.practice or kitchen.state.phase != Kitchen.State.Phase.RUNNING:
		return
	var panel := preload("res://ui/score_panel.gd").new()
	panel.closed.connect(func():
		if kitchen.shift_paused:
			_show_menu(false)
		else:
			_set_page(null)
	)
	panel.setup(Catalog.NAMES[_level_index], records, campaign.stars[_level_index], campaign.scores[_level_index])
	score_panel = panel
	_set_page(panel)
	panel.refresh(kitchen.state)


func _show_result() -> void:
	if _local_duel:
		audio.end()
		_refresh_hud()
		var solo_result: ShiftResult = load(SHIFT_RESULT_SCENE).instantiate()
		solo_result.restart_requested.connect(_restart)
		solo_result.home_requested.connect(_return_to_map)
		solo_result.get_node("Dialog/Secondary").text = tr("Arena")
		_set_page(solo_result)
		var solo_state := kitchen.state
		solo_result.display(tr("Duel test complete"), tr("Score: %d  •  Served: %d  •  Missed: %d") % [solo_state.score, solo_state.served, solo_state.missed])
		return
	lan.match_log.finish(server, kitchen.state)
	kitchen.effects.sample()
	audio.end()
	if lan.active and lan.mode.custom_result:
		lan.mode.show_result()
		return
	_refresh_hud()
	if kitchen.state.practice:
		var result: PracticeResult = load(PRACTICE_RESULT_SCENE).instantiate()
		result.start_requested.connect(_start_solo)
		result.home_requested.connect(_return_to_map)
		_set_page(result)
		return

	var state := kitchen.state
	if lan.active:
		lan.finish_round()
	var progress = lan.campaign if lan.active else campaign
	var track_progress := not lan.active or lan.mode.uses_campaign
	if track_progress and not progress.all_levels and records.save_result(state, kitchen.co_op, lan.active) != OK:
		push_warning("Could not save the local level record.")
	var result: ShiftResult = load(SHIFT_RESULT_SCENE).instantiate()
	result.restart_requested.connect(_restart)
	if track_progress and kitchen.co_op and (not lan.active or lan.hosting):
		campaign.stars[_level_index] = maxi(campaign.stars[_level_index],state.stars())
		campaign.scores[_level_index] = maxi(campaign.scores[_level_index],state.score)
		campaign.save()
		result.get_node("Dialog/Secondary").text = "World map"
		result.home_requested.connect(_return_to_map)
	else:
		if lan.active:
			result.get_node("Dialog/Secondary").text = "Exit"
		else:
			result.get_node("Dialog/Secondary").text = "World map"
		result.home_requested.connect(_confirm_leave if lan.active else _return_to_map)
	_set_page(result)
	result.display(_presenter.shift_title(state), _presenter.shift_summary(state, records.score(kitchen.co_op, lan.active)))
	if lan.active and not lan.hosting:
		result.get_node("Dialog/Primary").hide()


func _set_page(next: Control) -> void:
	if page is Home or page is MapPage:
		_discard_prepared_map()
	if is_instance_valid(kitchen):
		kitchen.controls.reset_context(next != null,touch if lan.active else null,lan.release_controls if lan.active else Callable())
	if is_instance_valid(exit_prompt):
		exit_prompt.hide()
	if page != null:
		_remove(page)
	page = next
	if is_instance_valid(hud):
		hud.bubble.hide()
	if is_instance_valid(touch):
		touch.visible = page == null
	if page != null:
		interface.add_child(page)
		if not page.has_meta("independent_layout"):
			preload("res://ui/screen_layout.gd").fit_page(page)
		for button in page.find_children("*", "BaseButton", true, false):
			if not button.button_down.is_connected(audio.play):
				button.button_down.connect(audio.play.bind(&"button"))


func _refresh_hud() -> void:
	if is_instance_valid(score_panel) and page == score_panel:
		score_panel.refresh(kitchen.state)
	var actor := lan.local_actor() if lan.active else 0
	face_button.disabled = not _eligible(maxi(actor, 1))
	if second_face:
		second_face.visible = kitchen.co_op
		second_face.disabled = not _eligible(2)
		face_button.text = "P1 :D" if kitchen.co_op else ":D"
	var view := _presenter.hud_view(kitchen.state, kitchen.focused, kitchen.shift_paused, kitchen.co_op, actor, lan.active and lan.mode.id in ArenaCatalog.MODES and lan.mode.id != &"versus_shared")
	if lan.active and lan.mode.id == &"versus_shared":
		var active_order := kitchen.state.matching_order(kitchen.state.held_item(actor))
		for i in view.tickets.size():
			view.tickets[i].can_serve = i == active_order
	for id in kitchen.actor_ids:
		if kitchen.flight.nearby(id):
			view.hints[id - 1] = "Use   Pick up food"
		elif kitchen.flight.water_risk.get(id,false):
			view.hints[id - 1] = kitchen.motion.landing_warning() if kitchen.motion.has_method("landing_warning") else tr("May land in water")
		elif kitchen.cooks[id].aiming:
			view.hints[id - 1] = "Release to throw"
	if lan.active and not lan.action_error().is_empty():
		view.hints[actor - 1] = lan.action_error()
	if is_instance_valid(touch):
		touch.update_actions(kitchen, maxi(1, actor))
		for i in view.hints.size():
			if "WASD" in view.hints[i] or "Arrows" in view.hints[i]:
				view.hints[i] = "Move to a station and tap Use"
	# The two player cards occupy the ordinary bottom coach area. Put the
	# early main kitchens' current hints into the existing shared lesson panel.
	if _level_index in [0,1,2,3,4,6,7,8] and kitchen.co_op and not _local_duel and (not lan.active or lan.mode.uses_campaign):
		view.lesson_tip=tr(view.coach)
	if WorldOrder.tutorial(_level_index) and not _local_duel:
		if _level_index == 44:
			view.coach = tr("Chop shrimp · plate · serve" if kitchen.state.served==0 else "Wash the plate · serve again")
			view.lesson_tip = _presenter.plate_lesson_tip(kitchen.state)
		elif _level_index == 45:
			view.coach = tr("Boil pasta · chop and fry tomato · combine")
			view.lesson_tip = _presenter.pasta_lesson_tip(kitchen.state, kitchen.co_op)
		elif _level_index == 46:
			view.coach = tr("Chop potato · pass to fryer · plate and serve")
			view.lesson_tip = _presenter.fryer_lesson_tip(kitchen.state, kitchen.co_op)
	if kitchen.has_method("phase_tip") and not _local_duel:
		view.lesson_tip=kitchen.phase_tip()
		# Keep phase countdowns authoritative; reuse the live coach in quiet storm phases.
		if _level_index==5 and kitchen.state.phase==Kitchen.State.Phase.RUNNING and kitchen.co_op and view.lesson_tip.is_empty() and (not lan.active or lan.mode.uses_campaign):
			view.lesson_tip=tr(view.coach)
	if _local_duel:
		view.stars = ""
		view.goals = ""
	hud.display(view, 0 if _local_duel else _level_index, lan.status() if lan.active else "")
	if _local_duel:
		hud.top.get_node("LevelBadge/Shift").text = tr("Duel test")
		hud.bottom.get_node("ScoreBadge/Hit").hide()
	if lan.active:
		lan.mode.update_hud(view)


func _remove(node: Node) -> void:
	Life.dispose(node)
