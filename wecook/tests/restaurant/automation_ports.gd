extends SceneTree
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")
const Menu = Rules.Menu
const I = Menu.I
const Cook = Rules.Cooking
const Map = Rules.Map
const A = Rules.Automation
const Game = preload("res://modes/restaurant/game/game.tscn")
var checks := 0
var errors := 0
func _initialize():run.call_deferred()
func check(ok: bool, what: String):
	checks += 1
	if not ok:
		errors += 1
		push_error(what)
func put(s,kind:String,cell:Vector2i,rot:=1) -> Dictionary:
	var m := Rules.Layout.machine(kind,cell,rot)
	s.stations.append(m)
	return m
func run():
	var r=Rules.new(2,"practice",2)
	var s=r.s
	s.stations.clear()
	var source=put(s,"lettuce",Vector2i(-1,0))
	var grab=put(s,"grab",Vector2i(0,0))
	var counter=put(s,"counter",Vector2i(1,0))
	put(s,"research",Vector2i(0,2))
	var choices:=Menu.filter_choices(s)
	check("lettuce" in choices and Menu.key(I.CUT_LETTUCE) in choices and Menu.key(I.SALAD_DISH) in choices and not "meat" in choices,"canonical salad filter options")
	check(Rules.Economy.manage(s,"upgrade","",1,[])=="研究完成" and grab.level==2,"upgrade through actual economy")
	var found:=false
	for i in choices.size():
		Rules.Economy.manage(s,"filter","",1,[])
		if grab.filter=="redfruit":found=true;break
	check(found,"cycle reaches real tomato filter")
	s.phase="open"
	var before=source.duplicate(true)
	A.step(s,r.kitchen)
	check(grab.item=="" and source==before,"unmatched source not consumed")
	s.phase="prep"
	for i in choices.size():
		Rules.Economy.manage(s,"filter","",1,[])
		if grab.filter=="lettuce":break
	s.phase="open"
	A.step(s,r.kitchen)
	check(grab.item=="lettuce" and counter.item=="","matched stock retrieved by public plan one step only")
	for i in 4:A.step(s,r.kitchen)
	check(counter.item=="lettuce","auto output follows orientation")
	check(r.use(1,2)=="拿取" and s.hands[1]=="lettuce","other player receives actual ingredient")
	s.stations.clear()
	# Earlier transfer owns the preferred splitter destination. Use the
	# available alternate rather than blocking a complete tick unnecessarily.
	var feeder=put(s,"belt",Vector2i(1,1),3)
	var split=put(s,"split",Vector2i(0,0),1)
	var south=put(s,"counter",Vector2i(0,1))
	var north=put(s,"counter",Vector2i(0,-1))
	feeder.item="redfruit"
	split.item="lettuce"
	r.kitchen.rebuild_slots(s)
	A.step(s,r.kitchen)
	check(south.item=="redfruit" and north.item=="lettuce" and split.item=="","splitter uses free alternate when preferred is reserved")
	check(A.outputs(split)[0]==Vector2i.DOWN,"next preference is opposite actual output")
	# Automatic trash obeys the same five-discard limit as manual use.
	s.stations.clear()
	var belt=put(s,"belt",Vector2i(0,0),1)
	var bin=put(s,"trash",Vector2i(1,0),0)
	belt.item="lettuce"
	r.kitchen.rebuild_slots(s)
	s.bin=4
	A.step(s,r.kitchen)
	check(belt.item=="" and s.bin==5,"automatic discard counted")
	belt.item="redfruit"
	r.kitchen.rebuild_slots(s)
	belt.cooldown=0
	A.step(s,r.kitchen)
	check(belt.item=="redfruit" and s.bin==5,"full bin blocks transport")
	check(r.use(0,1)=="垃圾已清空","player clears bin")
	A.step(s,r.kitchen)
	check(belt.item=="" and s.bin==1,"transport resumes")
	# Render the same direction vectors from the actual existing station art.
	var game=Game.instantiate()
	root.add_child(game)
	game.begin(2,{"mode":"practice","family":2})
	game.set_physics_process(false)
	var room=game.room
	var original: int=room.zone.get_child_count()
	for kind in Menu.Book.AUTO:
		for rot in 4:
			var m:=Rules.Layout.machine(kind,Vector2i.ZERO,rot)
			var v=room._build_station(m,game.rules.s,[])
			var expected:=A.outputs(m)
			check(v.ports.size()==expected.size(),"one arrow per output")
			for i in expected.size():
				var arrow: MeshInstance3D=v.ports[i]
				var direction:=Vector3(expected[i].x,0,expected[i].y)
				check(arrow.basis.z.distance_to(direction)<.001 and arrow.position.slide(Vector3.UP).dot(direction)>.4,"exact direction and positioning")
				check(arrow.mesh==room.station_art._port_mesh,"one shared marker mesh")
			if kind=="grab":
				check(v.root.has_node("CoopVisual") and v.item.position.y > .85 and v.item.position.y < 1.0 and v.item.position.slide(Vector3.UP).dot(Vector3(Map.DIRECTIONS[rot].x,0,Map.DIRECTIONS[rot].y))>.29,"portion near claw rather than floating over arm")
			room.zone.remove_child(v.root)
			v.root.queue_free()
	check(room.zone.get_child_count()==original,"no test scene leftovers")
	if "--render" in OS.get_cmdline_user_args():
		var scene_state = game.rules.s
		for kind in ["grab","belt","split"]:
			check(game.rules.buy(kind,Rules.Layout.SPAWNS.slice(0,2))=="已购买","live purchase "+kind)
		room.draw(scene_state,0)
		game.ui.update(scene_state,game.contexts())
		var index: int = scene_state.stations.find_custom(func(m):return m.kind=="grab")
		var center: Vector3 = room.stations[index].root.global_position
		game.ui.root.hide()
		room.camera.position=center+Vector3(0,7,7.5)
		room.camera.rotation_degrees=Vector3(-43,0,0)
		room.camera.size=5.7
		await create_timer(.65).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/restaurant_logistics_16.png")
	game.queue_free()
	await process_frame
	print("Restaurant automation: %d checks, %d failures"%[checks,errors])
	quit(int(errors>0))
