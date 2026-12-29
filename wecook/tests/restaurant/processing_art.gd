extends SceneTree
const Game = preload("res://modes/restaurant/game/game.tscn")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Cooking = preload("res://modes/restaurant/rules/cooking.gd")
var game
var checks:=0
var failures:=0
func _initialize(): run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(what)
func station(kind:String)->int:
	for i in game.rules.s.stations.size():
		if game.rules.s.stations[i].kind==kind:return i
	return -1
func use(kind:String):game.rules.use(0,station(kind))
func draw(dt:=.04):game.room.draw(game.rules.s,dt)
func process(kind:String,seconds:float):
	game.rules.workers[0]=station(kind)
	Cooking.tick(game.rules.s,game.rules.workers,seconds)
	game.rules.workers[0]=-1
	draw()
func visual(kind:String):return game.room.stations[station(kind)]
func capture(name:String):
	if "--render" not in OS.get_cmdline_user_args():return
	await create_timer(.55).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/restaurant_fx_"+name+".png")
func run():
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.begin(2,{"mode":"practice","family":4,"seed":1})
	game.command("advance")
	await process_frame
	# Disable gameplay's continuous loop: deterministic fixture test of visual
	# snapshots (including a released work button) rather than timing estimates.
	game.set_physics_process(false)
	use("dirty_crab")
	use("rinse")
	draw()
	var rinse=visual("rinse")
	check(is_instance_valid(rinse.rinse),"reuse original wash appliance")
	check(not rinse.rinse.washing,"idle rinse")
	process("rinse",.6)
	check(rinse.rinse.washing,"wash water appears while progress advances")
	await capture("rinse")
	draw(.25)
	check(not rinse.rinse.washing,"release stops water")
	process("rinse",Menu.State.RINSE_TIME)
	check(not rinse.rinse.washing,"clean seafood stops water")
	var cleaner:Vector3=rinse.rinse.get_node("CleanOutputAnchor").global_position
	check(rinse.item.global_position.distance_to(cleaner)<.02,"clean output anchor")
	use("rinse")
	use("board")
	draw()
	process("board",.3)
	check(absf(visual("board").knife.rotation.z)>.01,"shared knife moves during work")
	draw(.25)
	check(is_zero_approx(visual("board").knife.rotation.z),"knife stops on release")
	process("board",Menu.rules(4).chop_time)
	use("board")
	use("steam")
	draw()
	var steam=visual("steam")
	check(steam.steam.visible and steam.steam.emitting,"cooking smoke on")
	process("steam",2)
	await capture("steam")
	process("steam",Menu.rules(4).steam_time-2+.01)
	check(not steam.steam.visible and not steam.steam.emitting,"cooked food stops steam")
	use("rack")
	use("steam")
	check(game.rules.s.hands[0]=="steamed_crab_dish","visual effects do not alter recipes")
	draw()
	check(not steam.steam.visible,"empty steamer no effect")
	print("Restaurant shared processing visual: %d checks, %d failures"%[checks,failures])
	quit(int(failures>0))
