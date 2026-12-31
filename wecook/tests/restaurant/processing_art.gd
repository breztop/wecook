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
	game.rules.cook_tick(game.rules.workers,seconds)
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
	check(is_instance_valid(rinse.fixture.rinse_machine),"reuse original wash appliance")
	check(not rinse.fixture.rinse_machine.washing,"idle rinse")
	process("rinse",.6)
	check(rinse.fixture.rinse_machine.washing,"wash water appears while progress advances")
	await capture("rinse")
	draw(.25)
	check(not rinse.fixture.rinse_machine.washing,"release stops water")
	process("rinse",Menu.State.RINSE_TIME)
	check(not rinse.fixture.rinse_machine.washing,"clean seafood stops water")
	var cleaner:Vector3=rinse.fixture.rinse_machine.get_node("CleanOutputAnchor").global_position
	check(rinse.item.global_position.distance_to(cleaner)<.02,"clean output anchor")
	use("rinse")
	use("board")
	draw()
	process("board",.3)
	check(absf(visual("board").fixture.knife.rotation.z)>.01,"shared knife moves during work")
	draw(.25)
	check(is_zero_approx(visual("board").fixture.knife.rotation.z),"knife stops on release")
	process("board",Menu.rules(4).chop_time)
	use("board")
	use("steam")
	draw()
	var steam=visual("steam")
	check(steam.fixture.process_fx.visible and steam.fixture.process_fx.emitting,"cooking smoke on")
	process("steam",2)
	await capture("steam")
	process("steam",Menu.rules(4).steam_time-2+.01)
	check(not steam.fixture.process_fx.visible and not steam.fixture.process_fx.emitting,"cooked food stops steam")
	use("rack")
	use("steam")
	check(game.rules.s.hands[0]=="steamed_crab_dish","visual effects do not alter recipes")
	draw()
	check(not steam.fixture.process_fx.visible,"empty steamer no effect")
	print("Restaurant shared processing visual: %d checks, %d failures"%[checks,failures])
	quit(int(failures>0))
