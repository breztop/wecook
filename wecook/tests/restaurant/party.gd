extends SceneTree
const MapPage = preload("res://ui/level_select.gd")


func _initialize():
	run.call_deferred()


func run():
	var args = OS.get_cmdline_user_args()
	var host = args[0] == "0"
	var count = int(args[1])
	var chapter := int(args[6]) if args.size() > 6 else 1
	var game = load("res://game/game.tscn").instantiate()
	root.add_child(game)
	create_timer(100 if "--cook" in args else 40).timeout.connect(func(): quit(1))
	var online = args[3] != "lan"
	game._open_lobby("", false, online)
	if not host:
		await create_timer(2.5 if online else .8).timeout
	var lan = game.lan
	lan.disconnected.connect(func(reason): print("Disconnected ", reason))
	var lobby = game.page
	lan.relay_test = args[3] == "relay"
	lobby.set_online(online)
	lobby.address.text = args[4] if online else "127.0.0.1"
	lobby.port.text = args[5] if online else args[2]
	if host:
		lobby.mode.select(count - 2)
		lobby.mode.item_selected.emit(count - 2)
		lobby.host.pressed.emit()
	else:
		lobby.join.pressed.emit()
	await lan.map_entered
	assert(lan.members.size() == count)
	if count == 2:
		if host:
			while not game.page is MapPage or game._flying:
				await process_frame
			game._travel(&"restaurant")
		# A slow guest can already have received the next activity by the
		# time the map flight completes. Accept that real destination too.
		while not (game.page is MapPage and game.page.district == &"restaurant" and not game._flying) and not game.page.has_meta("restaurant"):
			await process_frame
	else:
		assert(not lan.switch_mode(&"versus"))
		assert(not lan.switch_mode(&"adventure"))
	assert(game.page.has_meta("restaurant") or (game.page is MapPage and game.page.district == &"restaurant"))
	await create_timer(.45).timeout
	if host:
		game._visit(chapter-1)
	while not game.page.has_meta("restaurant"):
		await process_frame
	var restaurant = game.page.get_child(0)
	while not restaurant.link.playing:
		await process_frame
	if host:
		restaurant.command("advance")
	await create_timer(1).timeout
	assert(restaurant.rules.s.players == count)
	assert(restaurant.rules.s.chapter == chapter)
	assert(restaurant.rules.s.phase == "open")
	if "--cook" in args:
		var meal := preload("res://tests/restaurant/party_meal.gd").new(self,restaurant)
		if not await meal.cook():
			quit(1)
			return
		await create_timer(.9).timeout
	if count > 2:
		if args[0] == "1":
			game._show_home()
			print("PARTY OK left ",count)
			quit()
			return
		var slot = restaurant.link.local_slot
		await create_timer(.8).timeout
		assert(lan.members.size() == count-1 and restaurant.link.local_slot == slot)
		assert(restaurant.rules.s.offline.size() == 1)
	if host:
		await create_timer(.5).timeout
		restaurant.command("leave")
	while not game.page is MapPage or game.page.district != &"restaurant" or game._flying:
		await process_frame
	assert(lan.active and game.page.district == &"restaurant")
	if count == 2:
		if host:
			game._travel(&"arena")
		while not game.page is MapPage or game.page.district != &"arena" or game._flying:
			await process_frame
		assert(game.page.district == &"arena")
	await create_timer(.25 if host else .65).timeout
	game._show_home()
	print("PARTY OK ",count)
	quit()
