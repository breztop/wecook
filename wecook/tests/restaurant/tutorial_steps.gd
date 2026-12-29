extends "res://tests/restaurant/tutorial_course_flow.gd"
const Game = preload("res://modes/restaurant/game/game.tscn")
var checks := 0
var dish := ""
var history: Array[String] = []
var game
func check(ok:bool,why:String):
	checks+=1
	super.check(ok,why)
func record(r):
	var before = r.s.duplicate(true)
	var message := Course.hint(r.s)
	check(r.s == before,"guidance never mutates restaurant state")
	history.append(message)
	check(not message.is_empty(),"nonempty guidance")
	if r.s.hands[0] == dish:
		check(message.contains("送到"),"finished order has serve prompt")
	elif r.s.hands[0] != "" and r.s.hands[0] != dish:
		check(not message.contains("送到") and not message.contains("送给"),"intermediate isn't a finished order: "+r.s.hands[0]+" for "+dish)
func use(r,kind:String):
	super.use(r,kind)
	record(r)
func process(r,kind:String,time:float):
	super.process(r,kind,time)
	record(r)
func run():
	if "--render" in OS.get_cmdline_user_args(): TranslationServer.set_locale("zh_CN")
	for ch in range(1,7):
		for target in Course.menu(ch):
			dish=target
			history.clear()
			var r := Rules.new(2,"quick",0,0,0,1,"standard",12,ch)
			r.advance(Rules.Layout.SPAWNS.slice(0,2))
			for i in 300:
				r.tick(.1)
				if not r.s.guests.is_empty() and r.s.guests[0].state=="order":break
			var g=r.s.guests[0]
			g.dish=dish
			check(r.use(0,g.table)=="已点餐","real order")
			record(r)
			prepare(r,dish)
			check(r.s.hands[0]==dish,"actual complete recipe "+dish)
			check(r.use(0,g.table)=="上菜","serve")
			print(dish," | "," | ".join(history))
	# Explicit first lesson: one player picked up the chopped leaf;
	# the other can supply a clean plate, or the player can stage it.
	game=Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.begin(2,{"mode":"quick","chapter":1})
	game.command("advance")
	var r=game.rules
	for i in 300:
		r.tick(.1)
		if not r.s.guests.is_empty() and r.s.guests[0].state=="order":break
	var g=r.s.guests[0]
	dish=g.dish
	r.use(0,g.table)
	cut(r,"lettuce")
	use(r,"board")
	var direct := Rules.Cooking.simulate(r.s,r.s.stations[find(r,"rack")],r.s.hands[0])
	check(not direct.is_empty() and (direct.hand == dish or direct.item == dish),"shared rack actually supports direct plating")
	check((Course.hint(r.s).contains("盘架") or Course.hint(r.s).contains("Plates")) and Course.hint(r.s).contains("装盘"),"guide directly to plate rack, not impossible second pickup: "+Course.hint(r.s))
	if "--render" in OS.get_cmdline_user_args():
		game.room.chefs[0].position=preload("res://modes/restaurant/levels/corner.gd").world(Vector2i(-1,-3))
		game.room.chefs[0].face(Vector3.FORWARD)
		game.room.draw(r.s,1)
		game.ui.update(r.s,game.contexts())
		await create_timer(.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/restaurant_tutorial_direct_24.png")
	use(r,"counter")
	check(Course.hint(r.s).contains("装盘") and Course.hint(r.s).contains("取"),"already staged chopped leaf recommends plate")
	r.use(1,find(r,"rack"))
	check(Course.hint(r.s).contains("面向") and Course.hint(r.s).contains("装盘"),"actual staged leaf + second player's plate")
	r.use(1,find(r,"counter"))
	check(Course.hint(r.s).contains("送到"),"second player's complete dish")
	if "--render" in OS.get_cmdline_user_args():
		game.room.draw(r.s,1)
		game.ui.update(r.s,game.contexts())
		await create_timer(.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/restaurant_tutorial_24.png")
	game.queue_free()
	game=null
	r=null
	await process_frame
	print("Tutorial guidance full recipe flow: %d checks, %d failures"%[checks,errors])
	quit.call_deferred(int(errors>0))
