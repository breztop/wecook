extends SceneTree

const Game := preload("res://game/game.gd")
const Order := preload("res://levels/world_order.gd")
var failures := 0
func _initialize(): call_deferred("run")
func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)
func run():
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="host"
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path=""
	game.audio.silent=true
	game.lan.match_log.enabled=false
	root.add_child(game)
	if not host: await create_timer(.65).timeout
	game._open_lobby("",false,false)
	game.page.set_online(false)
	game.page.port.text=args[1]
	if host:
		game.campaign.all_levels=true
		game.campaign.last=44
		game.page.host.pressed.emit()
	else:
		game.page.address.text="127.0.0.1"
		game.page.join.pressed.emit()
	await game.lan.map_entered
	await process_frame
	check(game.page.progress.stars.size()==47 and game.page.progress.last==44,"47 id campaign sync")
	if host:
		game.page.park(Order.stop_for_id(44))
		await create_timer(.4).timeout
		game.page.get_node("Briefing/CoOp").pressed.emit()
	await game.lan.started
	check(game._level_index==44 and game.kitchen.networked and game.kitchen.state.rules.duration==50,"actual network lesson load")
	check(game.kitchen.cooks[2].visible and game.kitchen.follow_actor==(1 if host else 2),"two independent cameras")
	if host:
		await create_timer(.8).timeout
		game._return_to_map()
	else:
		await game.lan.map_entered
	await process_frame
	check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(44),"return to displayed lesson flag")
	print("TRAINING LAN ",args[0],": ",failures," failures")
	await create_timer(.8).timeout
	quit(int(failures>0))
