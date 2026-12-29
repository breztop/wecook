extends "res://tests/restaurant/tutorial_course_flow.gd"
const Game = preload("res://modes/restaurant/game/game.tscn")
const Shared = preload("res://kitchen/world/kitchen_item_view.gd")
var game
var checks := 0

func check(ok: bool, why: String):
	checks += 1
	super.check(ok,why)

func use(r,kind:String):
	super.use(r,kind)
	game.room.draw(r.s,.04)

func process(r,kind:String,time:float):
	super.process(r,kind,time)
	game.room.draw(r.s,.04)

func run():
	game=Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var scope: int = game.room.get_instance_id()
	var max_scope := 0
	var misses := 0
	for chapter in range(1,7):
		game.begin(2,{"mode":"quick","chapter":chapter})
		game.command("advance")
		var r=game.rules
		var s=r.s
		var wanted: Dictionary=Shared._scopes[scope]
		max_scope=maxi(max_scope,wanted.size())
		check(wanted.size() < Shared.FOOD_PATHS.size()/3,"not whole catalog loaded")
		check(wanted.keys().all(func(id): return Shared.FOOD.has(id)),"current cuisine already loaded")
		# Furniture rotation changes rendering revision but not the food scope.
		var before: Dictionary=Shared.FOOD.duplicate()
		s.revision+=1
		game.room.draw(s,0)
		check(before==Shared.FOOD,"unchanged layout doesn't reload food")
		for step in 300:
			r.tick(.1)
			if not s.guests.is_empty() and s.guests[0].state=="order":break
		game.room.draw(s,1.0)
		var guest=s.guests[0]
		check(guest.state=="order" and game.room.customers[0].ticket==null,"no hidden order mesh before order")
		var first := Shared.misses
		check(r.use(0,guest.table)=="已点餐","take real order")
		game.room.draw(s,.04)
		check(is_instance_valid(game.room.customers[0].ticket) and game.room.customers[0].ticket.food._displayed == Menu.item_id(guest.dish),"visible canonical waiting food")
		if "--render" in OS.get_cmdline_user_args() and chapter in [1,4,6]:
			game.ui.update(s,game.contexts())
			game.ui.toast.text = ""
			await create_timer(.45).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/restaurant_lesson_%d_15.png"%chapter)
		prepare(r,guest.dish)
		check(s.hands[0]==guest.dish,"actual recipe")
		check(r.use(0,guest.table)=="上菜","actual serve")
		game.room.draw(s,.04)
		check(game.room.customers[0].ticket==null,"remove ticket on serving")
		var table=game.room.stations[guest.table]
		check(table.item._displayed==Menu.item_id(guest.dish),"served food displayed")
		var cloth=table.root.get_node("Linen")
		check(cloth.material_override is ShaderMaterial,"shared themed woven cloth")
		r.tick(5.2)
		game.room.draw(s,.04)
		check(table.item._displayed==I.DIRTY_PLATES,"actual dirty plate")
		misses+=Shared.misses-first
		print("Chapter ",chapter," scoped=",wanted.size()," gameplay misses=",Shared.misses-first)
		await process_frame
	check(misses==0,"all six first recipes use preloaded food "+str(Shared.misses_by_id))
	game.queue_free()
	await process_frame
	check(not Shared._scopes.has(scope) and Shared.FOOD.is_empty(),"release food cache when leaving restaurant")
	print("Restaurant food scope: %d checks, %d failures, max scoped=%d, gameplay misses=%d" % [checks,errors,max_scope,misses])
	quit(int(errors>0))
