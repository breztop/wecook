extends "res://tests/restaurant/tutorial_course_flow.gd"
const Game := preload("res://modes/restaurant/game/game.tscn")
const View := preload("res://modes/restaurant/world/kitchen_item_view.gd")
const StationArt := preload("res://modes/restaurant/world/station_art.gd")
var total := 0

func check(ok: bool, why: String):
	total += 1
	super.check(ok,why)

func capture(name: String, game, world: Vector3):
	if "--render" not in OS.get_cmdline_user_args(): return
	# A close-up inspection camera only; actual scene, anchor, food and HUD.
	game.ui.update(game.rules.s,game.contexts())
	game.ui.root.hide()
	game.room.camera.position = world + Vector3(0,8,9)
	game.room.camera.rotation_degrees = Vector3(-42,0,0)
	game.room.camera.size = 6.4
	await create_timer(.65).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/restaurant_food_"+name+".png")
	game.ui.root.show()

func run():
	var game = Game.instantiate()
	root.add_child(game)
	game.begin(2,{"mode":"quick","chapter":6})
	game.command("advance")
	game.set_physics_process(false)
	var r = game.rules
	var s = r.s
	var oven_id := find(r,"oven")
	var ov = game.room.stations[oven_id]
	check(is_instance_valid(ov.pizza_oven) and ov.item.oven,"campaign pizza hearth and portion scale")
	for step in 300:
		r.tick(.1)
		if not s.guests.is_empty() and s.guests[0].state == "order": break
	var guest = s.guests[0]
	check(guest.state == "order","guest sits")
	check(r.use(0,guest.table) == "已点餐","order")
	for raw in ["dough","redfruit","cheese"]:
		cut(r,raw)
		use(r,"board")
		use(r,"tray")
	use(r,"tray")
	use(r,"oven")
	game.room.draw(s,.04)
	check(ov.item._displayed == I.BASE_7 and ov.pizza_oven.fire.scale.y > .6,"raw assembled pizza hearth visible")
	process(r,"oven",Menu.rules(3).bake_time)
	game.room.draw(s,.04)
	check(ov.item._displayed == I.HOT_PIZZA,"baked pizza at hearth anchor")
	check(ov.item.position.is_equal_approx(Vector3(0,1.01,.355).rotated(Vector3.UP,s.stations[oven_id].rot*PI/2.0)),"exact rotated oven anchor")
	await capture("oven",game,ov.root.global_position)
	use(r,"rack")
	use(r,"oven")
	check(s.hands[0] == guest.dish,"assembled real pizza plated")
	game.room.draw(s,.04)
	check(game.room.chefs[0].hand_view._displayed == I.PIZZA_DISH,"same hand model")
	check(r.use(0,guest.table) == "上菜","actual serve")
	game.room.draw(s,1)
	var table = game.room.stations[guest.table]
	check(table.item._displayed == I.PIZZA_DISH and table.item.position.y >= .885,"same serving on actual tabletop %s %s" % [table.item._displayed,table.item.position])
	await capture("served",game,table.root.global_position)
	r.tick(5.2)
	game.room.draw(s,.04)
	check(table.item._displayed == I.DIRTY_PLATES,"served plate becomes dirty")
	var stock := View.new()
	root.add_child(stock)
	stock.display_plates(3,Menu.key(I.PIZZA_DISH))
	check(stock.get_child_count() == 5,"pizza and its plate plus three clean plates")
	check(stock.get_child(0).position.y > .21 and stock.get_child(1).position.y > .21,"whole pizza raised above stack")
	stock.queue_free()
	# Inspect all four orientations of the original floor anchors, including
	# the nonzero x/z offsets which a height-only adapter used to discard.
	var art := StationArt.new()
	for name in ["seafood_catch","seafood_floor_steam","seafood_floor_soup","seafood_floor_grill","seafood_floor_rinse","bao_roll","bao_form","bao_proof"]:
		for rot in 4:
			var node := Node3D.new()
			root.add_child(node)
			var at: Vector3 = art.mount(node,name,rot*PI/2)
			var target := node.find_child("FoodAnchor",true,false) as Node3D
			if target == null: target = node.find_child("DirtyInputAnchor",true,false) as Node3D
			check(target != null and at.distance_to(node.to_local(target.global_position)) < .005,"full anchor %s rotation %d" % [name,rot])
			node.queue_free()
	# Same cell in next cuisine must not retain a pizza-specific hearth.
	game.begin(2,{"mode":"practice","family":6,"seed":1})
	var cake_oven := find(game.rules,"oven")
	check(not is_instance_valid(game.room.stations[cake_oven].pizza_oven),"generic cake oven retained")
	game.queue_free()
	await process_frame
	print("Restaurant food presentation: %d checks, %d failures" % [total,errors])
	quit(int(errors>0))
