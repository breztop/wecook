extends "res://tests/restaurant/shared_cooking.gd"
const Game=preload("res://modes/restaurant/game/game.tscn")
const Map=preload("res://modes/restaurant/levels/corner.gd")
const Cook=Rules.Cooking
var checks:=0
func check(ok:bool,why:String):
	checks+=1
	super.check(ok,why)
func run():
	if "--render" in OS.get_cmdline_user_args(): TranslationServer.set_locale("zh_CN")
	var game=Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.begin(2,{"mode":"practice","family":8,"seed":1})
	game.command("advance")
	var r=game.rules
	var s=r.s
	var fryer=find(r,"fryer")
	var m=s.stations[fryer]
	# Real shared potato recipe becomes burnt, then restaurant hazard.
	use(r,"potato")
	use(r,"board")
	process(r,"board",Menu.rules(s.family).chop_time)
	use(r,"board")
	use(r,"fryer")
	process(r,"fryer",Menu.rules(s.family).cook_time)
	check(m.item==Menu.key(I.HOT_POTATO),"actual cooked potatoes")
	r.cook_tick([-1,-1],Menu.rules(s.family).burn_grace+.02)
	check(Menu.item_id(m.item) in State.BURNT,"canonical burnt food")
	r.cook_tick([-1,-1],Cook.FIRE_IGNITION_TIME-.1)
	check(not m.get("fire",false),"not early fire")
	r.cook_tick([-1,-1],.11)
	check(m.fire and m.time==0.0,"real ignition after burnt delay")
	game.room.draw(s,.04)
	var visual=game.room.stations[fryer]
	check(visual.has("flame") and visual.fire_smoke.effect_type==3 and visual.fire_smoke.emitting,"real flame and smoke spawned")
	check(visual.fire_smoke.mesh==visual.fire_smoke._mesh_for(0),"smoke uses shared steam mesh")
	check(visual.meter.visible and is_equal_approx(visual.meter.scale.x,.03),"visible initial extinction progress")
	var original:Vector3=visual.flame.scale
	s.elapsed+=.09
	game.room.draw(s,.04)
	check(visual.flame.scale!=original and m.time==0.0,"flame moves while no work is held")
	# Stand at an actual unoccupied adjacent tile and face the real fryer.
	var taken=Map.occupied(s.stations)
	for dir in Map.DIRECTIONS:
		var cell:Vector2i=m.cell+dir
		if Map.BOUNDS.has_point(cell) and not taken.has(cell):
			game.room.chefs[0].position=Map.world(cell)
			game.room.chefs[0].face(-Vector3(dir.x,0,dir.y))
			break
	check(game.room.aim(0,s).id==fryer,"valid actual work target")
	check(game.context(0).hint.contains("0%"),"HUD initial progress")
	r.kitchen.set_hand(s,0,r.Menu.I.PLATE)
	game.drive(0,Vector2.ZERO,true,.1)
	check(r.workers[0]==-1,"occupied hands cannot extinguish")
	r.kitchen.set_hand(s,0,r.Menu.I.EMPTY)
	game.drive(0,Vector2.ZERO,false,.1)
	game.act(0,"use","")
	game.drive(0,Vector2.ZERO,true,.1)
	check(r.workers[0]==fryer,"actual work button targets fire")
	r.cook_tick(r.workers,1.0)
	game.room.draw(s,.04)
	check(m.fire and is_equal_approx(visual.meter.scale.x,.5),"actual half progress")
	check(game.context(0).hint.contains("50%"),"HUD half progress")
	if "--render" in OS.get_cmdline_user_args():
		game.ui.update(s,game.contexts())
		await create_timer(.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/restaurant_fire_overview_26.png")
		game.ui.root.hide()
		game.room.camera.position=visual.root.global_position+Vector3(0,6,7)
		game.room.camera.rotation_degrees=Vector3(-41,0,0)
		game.room.camera.size=4.4
		await create_timer(.6).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/restaurant_fire_detail_26.png")
		game.ui.root.show()
	game.drive(0,Vector2.ZERO,false,.1)
	r.cook_tick(r.workers,.3)
	check(m.fire and is_equal_approx(m.time,1.0),"released work does not advance")
	game.act(0,"use","")
	game.drive(0,Vector2.ZERO,true,.1)
	r.cook_tick(r.workers,1.01)
	game.room.draw(s,.04)
	check(not m.fire and not visual.has("flame") and not visual.meter.visible,"actual extinguish clears effect/meter")
	check(Menu.item_id(m.item) in State.BURNT,"burnt item remains for disposal")
	game.drive(0,Vector2.ZERO,false,.1)
	check(r.use(0,fryer)=="拿取","remove charred food using common interaction")
	check(Menu.item_id(s.hands[0]) in State.BURNT,"carried charred food")
	game.room.draw(s,.04)
	check(not visual.has("flame"),"removed burnt item does not leave fire art")
	game.queue_free()
	await process_frame
	print("Restaurant fire: %d checks, %d failures"%[checks,errors])
	quit.call_deferred(int(errors>0))
