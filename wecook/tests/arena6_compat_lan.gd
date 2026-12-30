extends "res://tests/lan_flow.gd"
## Run a current host and an actual preceding-checkout guest (which lacks
## the new mode directory), not a fabricated reply from a fake peer.
const Modes:=preload("res://modes/mode_catalog.gd")
var rejected:=false
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	host=args[0]=="host"
	_check((Modes.create(&"versus_pizza")!=null)==host,"only current host knows new arena mode")
	game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.lan.match_log.enabled=false
	root.add_child(game)
	var watchdog:=create_timer(38)
	watchdog.timeout.connect(func():push_error("compatibility LAN timed out");quit(1))
	game.lan.switch_failed.connect(func(id):
		if id==&"versus_pizza":rejected=true)
	if not host:await create_timer(.75).timeout
	game._open_lobby("",false,false)
	game.page.address.text="127.0.0.1"
	game.page.port.text=args[1]
	if host:game.page.host.pressed.emit()
	else:game.page.join.pressed.emit()
	await game.lan.map_entered
	if host:_check(game.lan.switch_mode(&"arena"),"enter old shared district")
	while game.lan.mode_id!=&"arena" or not game.page is Game.MapPage or game.page.district!=&"arena" or game._flying or game._preparing:
		await process_frame
	if host:_check(game.lan.switch_mode(&"versus_pizza",300),"host offers actual new pizza mode to old guest")
	var deadline:=Time.get_ticks_msec()+8000
	while not rejected and Time.get_ticks_msec()<deadline:await process_frame
	_check(rejected and game.lan.active and game.lan.mode_id==&"arena" and not game.lan._offered,"new mode rejected safely, both remain in existing district")
	if host:_check(game.lan.switch_mode(&"versus",300),"same room can enter old race after rejection")
	while game.lan.mode_id!=&"versus":await process_frame
	var duel=game.lan.mode
	if duel.phase!=duel.Phase.ROOM:await duel.room_opened
	_check(game.lan.active and game.kitchen!=null and game.kitchen.scene_file_path.ends_with("sashimi_arena/kitchen.tscn"),"actual previous race still opens with same two peers")
	if host:
		await create_timer(.5).timeout
		game._show_home()
	else:
		while game.lan.active:await process_frame
	print("ARENA6 OLD PEER ", "host" if host else "guest", ": ",failures," failures")
	quit(int(failures!=0))
