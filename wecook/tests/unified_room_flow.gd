extends SceneTree
const Game := preload("res://game/game.gd")
const Lobby := preload("res://ui/network_lobby.gd")
const Map := preload("res://ui/level_select.gd")
var game: Game
var failures := 0
var default_host := false
func _initialize() -> void:
	run.call_deferred()
func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1
func await_map() -> void:
	for i in 240:
		if game.page is Map:
			return
		await process_frame
	check(false,"world map loading")
func run() -> void:
	game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	root.add_child(game)
	game.page.get_node("Briefing/Play").pressed.emit()
	check(game.page is Lobby and game.lan.local_room,"home local button opens shared room")
	var room := game.page as Lobby
	check(game.lan.members.size()==1 and room.get_node("Seat0").visible and not room.get_node("Seat1").visible,"one actual player shown")
	room.host.pressed.emit()
	check(game.lan.members.size()==2 and room.get_node("Seat1").visible,"add local seat")
	room.host.pressed.emit()
	check(game.lan.members.size()==2,"no phantom third local seat")
	room.join.pressed.emit()
	check(game.lan.members.size()==1 and not room.get_node("Seat1").visible,"remove local seat")
	room.get_node("Card/EnterWorld").pressed.emit()
	await await_map()
	var map := game.page as Map
	check(map.room == game.lan and map.room.local_room and map.players==1,"map owns no copied roster")
	map.park(0)
	check(map.get_node("Briefing/CoOp").disabled,"one player cannot start two-player co-op")
	map._enter()
	check(game.kitchen==null,"unsupported forced button cannot open kitchen")
	check(game.lan.supports_players(&"restaurant",1) and not game.lan.supports_players(&"arena",1),"mode player restrictions")
	map.cancelled.emit()
	room=game.page as Lobby
	check(room.room == game.lan and game.lan.local_room and game.lan.members.size()==1,"back returns to original local room")
	room.host.pressed.emit()
	room.get_node("Card/EnterWorld").pressed.emit()
	await await_map()
	map=game.page as Map
	map.park(0)
	check(map.players==2 and not map.get_node("Briefing/CoOp").disabled,"two player co-op unlocked")
	map._enter()
	check(game.kitchen!=null and game.kitchen.co_op and game.kitchen.actor_ids==[1,2],"real local two-player kitchen")
	game._show_home()
	check(game.lan.members.is_empty() and not game.lan.local_room,"leaving clears the one roster")
	var online := load("res://ui/network_lobby.tscn").instantiate() as Lobby
	game.lan.prepare_room(false)
	online.room = game.lan
	online.server = "https://127.0.0.1"
	root.add_child(online)
	online.requested.connect(func(host, internet, _url, _port, _code, _pin): default_host=host and internet)
	online.default_create()
	check(default_host and online.busy and online.join_other.visible,"online default creates host room, can choose join")
	online.queue_free()
	await process_frame
	game._open_lobby("", false, false)
	var lan := game.page as Lobby
	check(not lan.online and lan.address.placeholder_text=="192.168.1.10","LAN join uses IP field")
	game.lan.members = {1:1}
	game.lan.roster_changed.emit()
	check(lan.get_node("Seat0").visible and not lan.get_node("Seat1").visible,"one network seat shown")
	game.lan.members = {1:1,99:2}
	game.lan.roster_changed.emit()
	check(lan.get_node("Seat1").visible,"second connected seat shown")
	game.lan.members = {1:1}
	game.lan.roster_changed.emit()
	check(not lan.get_node("Seat1").visible,"remote departure removes display")
	check(not game.lan.can_start(&"adventure"),"draft or not-yet-connected online room cannot launch")
	game.queue_free()
	await process_frame
	print("Unified room tests: %d failures" % failures)
	quit(int(failures != 0))
