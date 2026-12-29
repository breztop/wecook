extends SceneTree
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")
const Room = preload("res://modes/restaurant/world/dining_room.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(why)

func render(game, file: String):
	if not "--render" in OS.get_cmdline_user_args():return
	game.ui.toast.text=""
	await create_timer(.35).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(file)

func run():
	var game=preload("res://modes/restaurant/game/game.tscn").instantiate()
	root.add_child(game)
	game.begin(2,{"mode":"career","family":2,"layout":1,"seed":2})
	game.command("advance")
	game.set_physics_process(false)
	var r=game.rules
	var s=r.s
	s.day=4
	s.total=12
	while s.spawned<s.total:r.customers.arrive(s)
	for i in 160:r.customers.tick(s,.05)
	game.room.draw(s,1.0)
	game.ui.update(s,game.contexts())
	var seated=s.guests.filter(func(g):return g.state=="order")
	check(seated.size()>=3,"adjacent real table orders")
	for locale in ["en","zh_CN"]:
		TranslationServer.set_locale(locale)
		game.room.draw(s,0)
		for c in game.room.customers:
			check(c.label.text.is_empty() or Room.badge_width(c.label,c.label.text)*c.label.pixel_size<=.941,"bounded real label")
		for g in seated:
			var c=game.room.customers[s.guests.find(g)]
			check(c.label.text.contains("\n") and c.label.text.ends_with("s"),"separate order from countdown")
	await render(game,"/tmp/restaurant_order_badges_19.png")
	for g in seated:
		if g.state=="order":check(r.use(0,g.table)=="已点餐","take actual order")
	game.room.draw(s,.03)
	var tickets=[]
	for g in seated:
		var c=game.room.customers[s.guests.find(g)]
		check(c.ticket!=null and c.ticket.food._displayed==Menu.item_id(g.dish),"actual canonical dish ticket")
		check(c.label.text.ends_with("s") and not c.label.text.contains(" "),"only timer over shared dish")
		check(game.room.stations[g.table].hint.contains(game.tr(Menu.ITEMS[g.dish][0])),"full dish name when facing station")
		var target: Vector2i = s.stations[g.table].cell
		var found := false
		for dir in Map.DIRECTIONS:
			if Map.occupied(s.stations).has(target+dir):continue
			game.room.chefs[0].position=Map.world(target+dir)
			game.room.chefs[0].face(-Vector3(dir.x,0,dir.y))
			if game.room.aim(0,s).id==g.table:
				found=true
				break
		check(found and game.context(0).hint.contains(game.tr(Menu.ITEMS[g.dish][0])),"actual target HUD includes full dish")
		tickets.append(c.ticket)
	check(tickets.all(func(t):return t.fill.mesh==tickets[0].fill.mesh and t.fill.material_override==tickets[0].fill.material_override),"shared ticket materials and mesh")
	tickets[0].show_order(true,.25)
	check(is_equal_approx(tickets[0].fill.scale.x,.22) and is_equal_approx(tickets[0].fill.position.x,-.33),"bar shrinks from the same left edge")
	check(tickets[0].fill.material_override!=tickets[1].fill.material_override,"urgency independent of other guest")
	game.ui.update(s,game.contexts())
	await render(game,"/tmp/restaurant_wait_badges_19.png")
	game.room.view_camera.set_view(0,0.0)
	game.room.draw(s,1.0)
	game.ui.update(s,game.contexts())
	await render(game,"/tmp/restaurant_personal_badges_19.png")
	game.queue_free()
	await process_frame
	print("Restaurant order badges: %d checks, %d failures"%[checks,failures])
	quit(int(failures!=0))
