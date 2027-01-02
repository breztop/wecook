extends "res://tests/world01_pier_flow.gd"
const GRID:=.59
func safe_at(p:Vector3)->bool:
	if not kitchen.motion.support(p):return false
	var q:=PhysicsShapeQueryParameters3D.new()
	var c:=CapsuleShape3D.new();c.radius=.29;c.height=1.13
	q.shape=c;q.collision_mask=1;q.transform=Transform3D(Basis.IDENTITY,p+Vector3(0,.59,0))
	return kitchen.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func grid_region(start:Vector3)->Dictionary:
	var origin:=Vector2i(roundi(start.x/GRID),roundi(start.z/GRID))
	var found:Dictionary={};var q:Array[Vector2i]=[]
	if safe_at(Vector3(origin.x*GRID,.025,origin.y*GRID)):found[origin]=true;q.append(origin)
	var k:=0
	while k<q.size():
		var cell:=q[k];k+=1
		for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next:Vector2i=cell+d
			if found.has(next):continue
			var p:=Vector3(next.x*GRID,.025,next.y*GRID)
			if safe_at(p):found[next]=true;q.append(next)
	return found

func scan(seed:=Vector3(-2.36,.025,1.18))->Dictionary:
	regions[1]=grid_region(seed)
	collect_approaches(1)
	var missing:Dictionary={}
	for id in kitchen.stations:
		if kitchen.stations[id].visible and approaches[id].is_empty():missing[id]=kitchen.stations[id].position
	return missing

func snap(dir:String,name:String)->void:
	if dir.is_empty():return
	await process_frame;await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dir.path_join(name+".png"))==OK,"actual capture")

func feed(item:int,actor:int)->StringName:
	var motion=kitchen.motion
	for attempt in 8:
		for id in kitchen.stations:
			if not kitchen.stations[id].visible or not motion.Timeline.on_belt(id):continue
			if kitchen.state.slots[id].item==item and not approaches[id].is_empty() and kitchen.state.can_use(actor,id):
				return id
		kitchen.advance_work(1.35,{})
		kitchen.refresh_world();await physics_frame
	check(false,"actual reachable belt food "+str(item))
	return &""

func report_tip(game:Game,token:String)->void:
	game._refresh_hud()
	var panel:Control=game.hud.get_node("Layout/LessonCoach")
	var label:Label=panel.get_node("Text")
	check(panel.visible and label.text.contains(token),"actual phase hint "+token)
	for ch in label.text:check(label.get_theme_font("font").has_char(ch.unicode_at(0)),"phase hint glyph "+ch)

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var dir:=args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
	TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game);await process_frame
	game._show_map(true);await process_frame
	game.page.park(11);game._select_level(5);game._start_shift(true);kitchen=game.kitchen;kitchen.set_physics_process(false)
	await physics_frame
	check(game._level_index==5 and kitchen.scene_file_path.ends_with("/level_06/kitchen.tscn"),"displayed world12 real entry")
	for duo in [true,false]:
		kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
		check(scan().is_empty(),"all airborne fixtures reachable")
		if duo:regions[2]=grid_region(kitchen.spawns[2].position)
		report_tip(game,"空中阶段")
		check(kitchen.state.can_use(1,&"lettuce") and kitchen.state.resolve_hand(1,&"lettuce")==State.HandAction.CRATE_TAKE,"actual airborne stock still usable")
		await snap(dir,"air_%s"%duo)
		chop(&"lettuce",&"prep",1);use_connected(&"plates",1)
		check(kitchen.state.held_item(1)==Item.SALAD_DISH,"actual airborne salad")
		var hot:=2 if duo else 1
		if duo:handoff(&"work",1,2,Item.SALAD_DISH)
		use_connected(&"hatch",hot);check(kitchen.state.served==1,"actual salad served")
		use_connected(&"returns",hot);use_connected(&"sink",hot);use_connected(&"sink",hot,kitchen.state.rules.wash_time)
		check(kitchen.state.plates_washed==1,"actual cabin wash")
		use_connected(&"drain",1)
		check(kitchen.state.held_item(1)==Item.PLATE,"clean plate held before descent")
		kitchen.advance_work(120.0-kitchen.state.elapsed,{})
		var missed:=kitchen.state.missed
		report_tip(game,"暂停订单")
		kitchen.advance_work(5.0,{})
		report_tip(game,"5秒后")
		check(kitchen.state.orders.is_empty() and kitchen.state.missed==missed,"no new penalty during descent")
		await snap(dir,"descent_%s"%duo)
		kitchen.advance_work(5.0,{})
		await physics_frame
		report_tip(game,"街市寿司")
		check(kitchen.state.held_item(1)==Item.PLATE and kitchen.state.orders.size()==2,"actual held plate preserved and new orders")
		var empty_actor:=2 if duo else 1
		if duo:
			for retired in [&"lettuce",&"tomato",&"cucumber"]:
				check(not kitchen.state.can_use(empty_actor,retired) and kitchen.state.resolve_hand(empty_actor,retired)==State.HandAction.REJECT,"actual retired stock must be rejected by canonical decision")
				kitchen.state.interact(empty_actor,retired)
				check(kitchen.state.held_item(empty_actor)==Item.EMPTY,"retired stock cannot be obtained by shared state interaction")
		var missing:=scan()
		print("STREET missing ",missing," region ",regions[1].size())
		check(missing.size()==6 and missing.keys().all(func(id):return kitchen.motion.Timeline.on_belt(id)),"only six inaccessible transit belt cells; all nonbelt workstations accessible")
		check(approaches[&"hatch"].size()>0 and approaches[&"returns"].size()>0 and approaches[&"edge_22"].size()>0,"both hatches returns and new staging accessible")
		# Precisely touching authored seam, not extending any outside ledge.
		check(safe_at(Vector3(2.95,.025,-2.95)) and not kitchen.motion.support(Vector3(8,.025,-2.951)),"touching seam only")
		var cook=kitchen.cooks[1]
		cook.position=Vector3(2.95,.025,-4.13)
		var frames:=0
		while cook.position.z< -1.85 and frames<90:
			kitchen.drive_actor(1,Vector2.DOWN,1.0/60);kitchen.advance_work(1.0/60,{})
			frames+=1
		check(cook.position.z>=-1.85 and not kitchen.fallen(1),"actual uninterrupted arcade-to-square crossing")
		if duo:regions[2]=grid_region(Vector3(2.95,.025,-1.77))
		await snap(dir,"street_%s"%duo)
		use_connected(&"edge_22",1)
		var rice:=await feed(Item.RICE,hot)
		if rice==&"":break
		use_connected(rice,hot);use_connected(&"stove",hot)
		var fish:=await feed(Item.FISH,1)
		if fish==&"":break
		use_connected(fish,1);use_connected(&"prep",1,kitchen.state.rules.chop_time)
		use_connected(&"edge_22",1);use_connected(&"prep",1)
		check(kitchen.state.held_item(1)==Item.FISH_PLATE,"real sliced fish plated")
		var nori:=await feed(Item.NORI,1)
		if nori==&"":break
		use_connected(nori,1)
		check(kitchen.state.held_item(1)==Item.FISH_NORI,"real nori from conveyor")
		kitchen.advance_work(maxf(0,kitchen.state.rules.boil_time-kitchen.state.slots[&"stove"].timer)+.01,{})
		kitchen.refresh_world();use_connected(&"stove",1)
		check(kitchen.state.held_item(1)==Item.FISH_ROLL,"actual sushi made from moving supply")
		if duo:
			kitchen.advance_work(maxf(0.,142.01-kitchen.state.elapsed),{})
			game._refresh_hud()
			var panel:=game.hud.get_node("Layout/LessonCoach")
			check(panel.visible and panel.get_node("Text").text==tr("Your dish matches a ticket. Take it to the courier hatch."),"actual finished sushi receives shared serve guidance after phase introduction")
			await snap(dir,"sushi_ready")
		use_connected(&"hatch_2",1)
		check(kitchen.state.served==2,"second actual service after transition")
		use_connected(&"returns",1);use_connected(&"street_sink",1);use_connected(&"street_sink",1,kitchen.state.rules.wash_time)
		check(kitchen.state.plates_washed==2 and kitchen.state.slots[&"street_drain"].stack>=1,"actual street sink routes to own drain")
		game._refresh_hud();await snap(dir,"served_%s"%duo)
		if duo:
			# After both actual services, check the real later order schedule and HUD.
			kitchen.advance_work(maxf(0.,205.01-kitchen.state.elapsed),{});game._refresh_hud()
			var panel:=game.hud.get_node("Layout/LessonCoach")
			check(kitchen.state.orders.size()>=4 and panel.visible,"actual late full-row shared hint")
			for card in game.hud.cards:
				if card.visible:check(not panel.get_global_rect().intersects(card.get_global_rect()),"actual full row remains visible")
			await snap(dir,"street_full")
			root.size=Vector2i(844,390);await process_frame;game._refresh_hud()
			for card in game.hud.cards:
				if card.visible:check(not panel.get_global_rect().intersects(card.get_global_rect()),"small street row remains visible")
			await snap(dir,"street_full_small");root.size=Vector2i(1200,675)
		if failures>0:break
	print("WORLD12 ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
