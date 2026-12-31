extends "res://tests/restaurant/finale_service_flow.gd"
## Shared two-chef lesson replay: real rule actions and grid movement budgets.
const Game:=preload("res://modes/restaurant/game/game.tscn")
var game
var output:=""
var handoffs:=0
var washed:=0

# No autonomous task selection: each cooperative step is explicitly queued.
func pick_tasks(_p: int):pass

func use_kind(kind:String,nth:=0)->Dictionary:
	return action("use",find_kind(kind,nth))

func work_kind(kind:String,seconds:float)->Dictionary:
	return action("work",find_kind(kind),seconds+DT)

func execute(first:Array,second:Array)->bool:
	queues=[first.duplicate(),second.duplicate()]
	active=[{},{}]
	for tick in 1600:
		if failures>0:return false
		if queues[0].is_empty() and queues[1].is_empty() and active[0].is_empty() and active[1].is_empty():return true
		for p in 2:step_actor(p)
		r.tick(DT)
		if r.s.phase!="open":break
	check(false,"cooperative service steps completed")
	return false

func snap(name:String):
	if output.is_empty():return
	TranslationServer.set_locale("zh_CN")
	game.screen()
	for p in 2:game.room.chefs[p].position=Map.world(Vector2(positions[p]))
	game.room.draw(r.s,1.0)
	game.ui.update(r.s,game.contexts())
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output.path_join(name+".png"))
	print("LESSON_RENDER ",name," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"/",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func wash_available()->bool:
	for i in r.s.stations.size():
		if r.s.stations[i].kind!="table" or r.s.stations[i].item!="dirty":continue
		var before:int=r.s.stock
		if not execute([action("collect",i),use_kind("sink"),work_kind("sink",Menu.rules(r.s.family).wash_time)],[]):return false
		check(r.s.stock==before+1,"finite dirty plate returned")
		washed+=1
	return true

func lesson_number()->int:return 0
func expected_customers()->Array:return []
func detail_dish()->String:return ""
func validate_layout()->void:pass
func before_placement()->void:pass
func decoration_target(cell:Vector2i)->Vector2i:return cell
func validate_totals()->void:pass
func meal(_g:Dictionary,_render_order:bool)->bool:return false

func run():
	var args:=OS.get_cmdline_user_args()
	for arg in args:
		if not arg.begins_with("--"):output=arg;break
	if not output.is_empty():root.size=Vector2i(1200,675)
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate()
	root.add_child(game);game.set_physics_process(false)
	game.begin(2,{"mode":"quick","chapter":lesson_number()})
	r=game.rules
	var spawn:=Rules.Layout.SPAWNS.slice(0,2)
	positions=spawn.duplicate()
	# Exercise the same decoration placement interaction as the first lesson.
	var decor:=find_kind("decor")
	var cell:Vector2i=r.s.stations[decor].cell
	await before_placement()
	check(r.arrange(0,decor,Vector2i.ZERO,false,spawn).begins_with("面向"),"pick decoration")
	check(r.arrange(0,-1,decoration_target(cell),false,spawn)=="已放置","place decoration")
	await snap("prep")
	var expected:=expected_customers()
	for day in range(1,expected.size()+1):
		if day>1:check(r.advance(spawn)=="准备开店","next day")
		positions=spawn.duplicate()
		check(r.advance(spawn)=="开始营业","open lesson")
		check(Rules.Day.arrival_menu(r.s).size()==mini(day,Rules.Day.menu(r.s).size()),"progressive lesson menu")
		check(r.s.total==expected[day-1],"progressive guest totals")
		check(Map.accessible(r.s.stations,spawn),"all devices reachable")
		validate_layout()
		occupied=Map.occupied(r.s.stations)
		var before:int=r.s.served
		var shown:=false
		for i in 4500:
			if r.s.phase!="open" or failures>0:break
			# Once all remaining guests are eating or leaving, the
			# day can close during a cleaning animation. Do not initiate
			# a new wash that will be interrupted by day end.
			if r.s.served-before==r.s.total or (r.s.spawned==r.s.total and not r.s.guests.any(func(g):return g.state in ["enter","queue","order","wait"])):
				r.tick(DT);continue
			# Front cook takes each seated group's order before the next
			# production batch. This avoids an unrelated ordering timeout
			# while waiting for a longer cheese burger to finish.
			var orders: Array=[]
			for candidate in r.s.guests:
				if candidate.state=="order":orders.append(action("order",candidate.table))
			if orders.size()>1 and not execute([],orders):break
			if not wash_available():break
			var guest={}
			for g in r.s.guests:
				if g.state in ["order","wait"]:
					guest=g;break
			if guest.is_empty():
				r.tick(DT)
				continue
			var take_image:bool=day==expected.size() and guest.dish==detail_dish() and not shown
			if take_image:shown=true
			if not await meal(guest,take_image):break
		total_time+=r.s.elapsed
		print("Lesson ",lesson_number()," day ",day," ",r.s.elapsed,"s served=",r.s.served-before,"/",r.s.total," missed=",r.s.missed," clean=",r.s.stock)
		check(r.s.phase==("won" if day==expected.size() else "summary"),"day finished")
		check(r.s.served-before==r.s.total,"all actual orders fulfilled")
		check(r.s.accounted_day==day,"daily accounting")
		if failures>0:break
	check(r.s.served==expected.reduce(func(a,b):return a+b,0) and r.s.missed==0,"all lesson guests served")
	check(handoffs>=r.s.served and washed>0,"real handoffs and clean plate cycles")
	validate_totals()
	print("LESSON ",lesson_number(),": ",checks," checks ",failures," failures; ",total_time,"s; handoffs=",handoffs," washed=",washed)
	game.queue_free();await process_frame;quit(int(failures>0))
