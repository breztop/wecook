extends SceneTree
## One real two-peer campaign lifecycle for the movement/recipe fixtures.
## Each level keeps its own operations and authority assertions; the common
## driver enters it through the lobby and the displayed flag, then returns
## through the same room before closing either endpoint.
const Game := preload("res://game/game.gd")
const Order := preload("res://levels/world_order.gd")
const Item := Game.Kitchen.State.Item
var room: Game.Kitchen
var game: Game
var motion
var actor: int
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func start_lan_level(level_id: int, timeout_ms := 11000, campaign_sync := false, watchdog := 0.0, watchdog_label := "") -> bool:
	var args := OS.get_cmdline_user_args()
	var host := args[0] == "host"
	actor = 1 if host else 2
	game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	game.audio.silent = true
	game.lan.match_log.enabled = false
	root.add_child(game)
	if watchdog > 0:
		create_timer(watchdog).timeout.connect(func(): push_error(watchdog_label); quit(1))
	if not host:
		await create_timer(.65).timeout
	game._open_lobby("", false, false)
	game.page.set_online(false)
	game.page.port.text = args[1]
	if host:
		game.campaign.all_levels = true
		game.campaign.last = level_id
		game.page.host.pressed.emit()
	else:
		game.page.address.text = "127.0.0.1"
		game.page.join.pressed.emit()
	await game.lan.map_entered
	await process_frame
	if campaign_sync:
		check(game.page.progress.stars.size() == Order.IDS.size(), "actual campaign sync")
	if host:
		game.page.park(Order.stop_for_id(level_id))
		await create_timer(.4).timeout
		game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline := Time.get_ticks_msec() + timeout_ms
	while not game.lan._round_live and Time.get_ticks_msec() < deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*", "Button", true, false):
				if button.text == tr("Start"):
					button.pressed.emit()
					break
		await process_frame
	if not game.lan._round_live:
		check(false, "actual level %d starts" % Order.display_number(level_id))
		quit(1)
		return false
	room = game.kitchen
	motion = room.motion
	return true

func return_lan_map(level_id: int, host_delay := 0.0) -> void:
	if actor == 1:
		if host_delay > 0:
			await create_timer(host_delay).timeout
		game._return_to_map()
	else:
		await game.lan.map_entered
	await process_frame
	check(game.page is Game.MapPage and game.page.selected == Order.stop_for_id(level_id),
		"actual return to display %d" % Order.display_number(level_id))

func close_lan_game(map_delay := 0.0, deferred_frames := 1, exit_delay := 0.0) -> void:
	if map_delay > 0:
		await create_timer(map_delay).timeout
	if actor == 1:
		game._show_home()
	else:
		while game.lan.active:
			await process_frame
	game.queue_free()
	for _i in deferred_frames:
		await process_frame
	if exit_delay > 0:
		await create_timer(exit_delay).timeout
	quit(int(failures > 0))
