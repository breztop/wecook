extends SceneTree

const Game := preload("res://game/game.gd")
const Prompt := Game.Prompt
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error(label)

func _click(window: Window, at: Vector2, touch := false) -> void:
	for pressed in [true, false]:
		var event: InputEvent
		if touch:
			event = InputEventScreenTouch.new()
			event.index = 0
		else:
			event = InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = pressed
		window.push_input(event, true)

func _run() -> void:
	var game: Game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	root.add_child(game)
	await process_frame
	game._select_level(0)
	game._start_shift(false)
	await process_frame
	game._confirm_leave()
	var prompt: Prompt = game.exit_prompt
	check(prompt.visible and prompt._shade.mouse_filter == Control.MOUSE_FILTER_STOP and prompt._veil.visible, "shared modal window")
	check(prompt._accept.theme_type_variation == &"Berry" and prompt._cancel.visible, "destructive action")
	check(prompt._cancel.has_focus() or DisplayServer.get_name() == "headless", "safe default focus")
	_click(root, Vector2(20, 20))
	check(prompt.visible, "destructive confirm is not dismissed by outside clicks")
	prompt._cancel.pressed.emit()
	check(not prompt.visible and not prompt._veil.visible and is_instance_valid(game.kitchen), "cancel preserves kitchen")
	game._confirm_leave()
	check(game.exit_prompt == prompt and prompt.visible, "reuse owned exit prompt")
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not prompt.visible and is_instance_valid(game.kitchen), "Android back closes prompt only")
	game._pause()
	game.page.get_node("Dialog/Map").pressed.emit()
	var map_prompt: Prompt
	for child in game.page.get_children():
		if child is Prompt:
			map_prompt = child
	check(is_instance_valid(map_prompt) and map_prompt.visible, "world map confirmation")
	map_prompt._cancel.pressed.emit()
	await process_frame
	check(game.page is Game.PauseMenu and game.kitchen.shift_paused, "cancel keeps pause")
	game.page.get_node("Dialog/Map").pressed.emit()
	for child in game.page.get_children():
		if child is Prompt:
			child._accept.pressed.emit()
	check(game.page is Game.MapPage and game.kitchen == null, "confirmed map return")
	await process_frame
	var alert := Prompt.new()
	root.add_child(alert)
	alert.configure("Notice", "A short alert", "Back")
	alert.open()
	check(alert.visible and not alert._cancel.visible, "single action alert")
	alert._accept.pressed.emit()
	check(not alert.visible, "acknowledge alert")
	alert.queue_free()
	game._open_lobby()
	game.page.http.cancel_request()
	game.page.http.request_completed.disconnect(game.page._rooms_received)
	await process_frame
	game.page._rooms_received(0, 200, [], JSON.stringify([
		{"room": "ABC12", "level": 0, "players": 4},
		{"room": "XYZ99", "level": 2, "players": 2}
	]).to_utf8_buffer())
	check(game.page.rows.get_child_count() == 2, "public room cards")
	var ticket := game.page.rows.get_child(0) as Button
	check(is_instance_valid(ticket) and ticket.text == "ABC12" and ticket.custom_minimum_size.y >= 70, "room card code and target")
	if is_instance_valid(ticket):
		check(ticket.get_child(0).mouse_filter == Control.MOUSE_FILTER_IGNORE, "player count does not eat clicks")
		await process_frame
		var count := ticket.get_child(0) as Label
		if is_instance_valid(count):
			print("ROOM_ROW ", ticket.get_global_rect(), " COUNT ", count.get_global_rect(), " TEXT ", count.text)
			check(ticket.get_global_rect().encloses(count.get_global_rect()), "room count inside card")
			check(count.text.contains("4"), "numeric room capacity survives JSON decoding")
	var lobby = game.page
	game.page.get_node("Card/Help").pressed.emit()
	var help: Prompt
	for child in game.page.get_children():
		if child is Prompt:
			help = child
	check(is_instance_valid(help) and help.visible and help._body.text.length() > 40, "room help")
	await process_frame
	await process_frame
	check(help._accept.get_global_rect().size.y >= 60 and help._plate.get_global_rect().encloses(help._accept.get_global_rect()), "help close button inside card")
	_click(root, help._accept.get_global_rect().get_center())
	await process_frame
	check(not is_instance_valid(help) and game.page == lobby, "room help closed by real button input")
	lobby._help()
	help = lobby.help_prompt
	await process_frame
	_click(root, Vector2(20, 20), true)
	await process_frame
	check(not is_instance_valid(help) and game.page == lobby and not lobby.busy, "touch outside closes without clicking room")
	lobby._help()
	help = lobby.help_prompt
	await process_frame
	_click(root, Vector2(20, 20))
	await process_frame
	check(not is_instance_valid(help) and game.page == lobby, "mouse outside closes")
	lobby._help()
	help = lobby.help_prompt
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	check(not is_instance_valid(help) and game.page == lobby, "Android back preserves room")
	lobby._help()
	help = lobby.help_prompt
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc, true)
	await process_frame
	check(not is_instance_valid(help) and game.page == lobby, "Escape closes help")
	check(lobby.get_node("Card/Help").visible and not lobby.busy, "room remains available")
	game._show_home()
	print("Prompt flow: %d failures" % failures)
	quit(int(failures > 0))
