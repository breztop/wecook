extends SceneTree
const Game = preload("res://modes/restaurant/game/game.tscn")
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Cook = preload("res://modes/restaurant/rules/cooking.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(why)

func setup():
	var game=Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.begin(2,{"mode":"practice","family":2,"layout":0,"seed":1})
	var r=game.rules
	var s=r.s
	var players:Array=Rules_spawns()
	check(r.buy("cleaner",players)=="已购买","real shop purchase 1")
	check(r.buy("cleaner",players)=="已购买","real shop purchase 2")
	game.room.reset(s,false)
	game.command("advance")
	game.set_physics_process(false)
	check(s.phase=="open","real restaurant opens")
	s.total=32;s.spawned=32
	return game

func Rules_spawns()->Array:
	return [Vector2i(-1,-2),Vector2i(1,-2)]

func focus(game,id:int)->bool:
	var s=game.rules.s
	var room=game.room
	var taken:=Map.occupied(s.stations)
	var m:Dictionary=s.stations[id]
	for d in Map.DIRECTIONS:
		var cell:Vector2i=m.cell+d
		if Map.BOUNDS.has_point(cell) and not taken.has(cell):
			room.chefs[0].position=Map.world(cell)
			room.chefs[0].face(-Vector3(d.x,0,d.y))
			if room.aim(0,s).id==id:return true
	return false

func run():
	var args:=OS.get_cmdline_user_args()
	var game=setup()
	var r=game.rules
	var s=r.s
	var ids:Array[int]=[]
	for i in s.stations.size():
		if s.stations[i].kind=="cleaner":ids.append(i)
	var a:Vector2i
	var b:Vector2i
	var c:Vector2i
	var cells:Array=Map.routes(s.stations).keys()
	cells=cells.filter(func(cell):return cell!=Map.DOOR and cell not in Rules_spawns())
	# Actual reachable, unoccupied floor; choose near the cleaner for the
	# focused visual fixture and away from the focus interaction cell.
	cells.sort_custom(func(x,y):return Vector2(x).distance_to(Vector2(s.stations[ids[0]].cell))<Vector2(y).distance_to(Vector2(s.stations[ids[0]].cell)))
	a=cells[1];b=cells[2];c=cells[3]
	check(ids.size()==2,"two real cleaning carts")
	if args.size()>1 and args[0]=="--render":
		s.spills=[a,b]
		r.tick(1.65)
		game.room.draw(s,.04)
		focus(game,ids[0])
		TranslationServer.set_locale("zh_CN")
		game.room.draw(s,.04)
		game.ui.update(s,game.contexts())
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[1])
		if args.size()>2:
			game.ui.root.hide()
			var center:Vector3=game.room.stations[ids[0]].root.global_position
			game.room.camera.position=center+Vector3(0,3.7,4.9)
			game.room.camera.look_at(center+Vector3.UP*.65)
			game.room.camera.size=4.2
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(args[2])
		game.queue_free();await process_frame;quit();return
	s.spills=[a]
	r.tick(2.8)
	check(r.cleaner_targets.size()==1 and r.cleaner_targets.get(ids[0])==a,"one cleaner reserves sole actual spill")
	check(is_equal_approx(s.stations[ids[0]].time,2.8) and s.stations[ids[1]].time==0,"second cleaner idle")
	# Actual manual work clears the original assigned puddle. A new spill
	# must not inherit almost three seconds of work from the old one.
	game.room.chefs[0].position=Map.world(a)
	game.act(0,"use","")
	game.drive(0,Vector2.ZERO,true,1.51)
	check(not s.spills.has(a),"real manual cleaning removes assigned spill")
	s.spills=[b]
	r.tick(.21)
	check(s.spills.has(b) and is_equal_approx(s.stations[ids[0]].time,.21),"new spill starts its own full cycle")
	s.spills.append(c)
	r.tick(1.1)
	check(r.cleaner_targets.get(ids[0])==b and r.cleaner_targets.get(ids[1])==c,"distinct concurrent targets")
	check(is_equal_approx(s.stations[ids[0]].time,1.31) and is_equal_approx(s.stations[ids[1]].time,1.1),"independent progress")
	game.room.draw(s,.04)
	for id in ids:
		var v=game.room.stations[id]
		check(v.meter.visible and v.cleaner_lamp.visible,"real shared cart meter and activity lamp")
		check(is_equal_approx(v.meter.scale.x,s.stations[id].time/Cook.CLEAN_TIME),"meter follows authority")
		check(v.root.find_child("CleanerCart",true,false)!=null,"actual dedicated TSCN")
	var model_a=game.room.stations[ids[0]].root.find_child("CleanerCart",true,false)
	var model_b=game.room.stations[ids[1]].root.find_child("CleanerCart",true,false)
	check(model_a.get_node("Base").mesh==model_b.get_node("Base").mesh,"both carts share the same scene mesh")
	var before:float=s.stations[ids[0]].time
	s.paused=true
	r.tick(1.0);game.room.draw(s,.04)
	check(s.stations[ids[0]].time==before and not game.room.stations[ids[0]].cleaner_lamp.visible,"pause freezes cleaning and activity")
	s.paused=false;game.room.draw(s,.04)
	# Focus without standing on the test spill (HUD prioritizes manual cleaning there).
	check(focus(game,ids[0]),"real cleaner interaction target")
	var focus_cell:=Map.grid(game.room.chefs[0].position)
	if focus_cell in s.spills:
		# Pick a different valid service approach.
		var m:Dictionary=s.stations[ids[0]]
		for d in Map.DIRECTIONS:
			var at:Vector2i=m.cell+d
			if at in s.spills or Map.occupied(s.stations).has(at) or not Map.BOUNDS.has_point(at):continue
			game.room.chefs[0].position=Map.world(at)
			game.room.chefs[0].face(-Vector3(d.x,0,d.y))
			if game.room.aim(0,s).id==ids[0]:break
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		game.room.draw(s,.04)
		var hint:String=game.context(0).hint
		check(hint.contains("43%") and hint.contains("自动清扫中" if locale=="zh_CN" else "Cleaning automatically"),"localized real focus progress "+locale+" "+hint)
	r.tick(1.70)
	check(not s.spills.has(b) and s.spills.has(c),"first cleaner finishes, second still working")
	r.tick(.21)
	check(s.spills.is_empty(),"second independent cycle completes")
	r.tick(.1)
	game.room.draw(s,.04)
	for id in ids:
		check(s.stations[id].time==0 and not game.room.stations[id].meter.visible and not game.room.stations[id].cleaner_lamp.visible,"idle meter hidden and no banked progress")
	var idle_keys:Array=ids.map(func(id):return game.room.stations[id].draw_key)
	for j in 100:game.room.draw(s,.04)
	for k in ids.size():check(is_same(idle_keys[k],game.room.stations[ids[k]].draw_key),"idle cleaner reuses presentation key")
	print("CLEANER FLOW ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
