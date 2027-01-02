extends "res://tests/world12_storm_flow.gd"
## Real collision sampling and shared cooking replay. Interactions are
## placed at reachable grid approaches, not timed human play.
var wheel:Node3D
var waits:=0
var moves:=0
func refresh_region(actor:int)->void:
	var old:Vector3=kitchen.cooks[actor].position
	regions[actor]=grid_region(old)
	if not regions[actor].is_empty():return
	# Fast forwarded phases may overlap a chef's old test position.
	# Select the nearest clear grid sample, only within one station tile.
	var nearest:=Vector3.INF
	var best:=1.18
	var center:=Vector2i(roundi(old.x/.59),roundi(old.z/.59))
	for x in range(center.x-2,center.x+3):
		for z in range(center.y-2,center.y+3):
			var p:=Vector3(x*.59,.025,z*.59)
			if p.distance_to(old)<best and safe_at(p):
				nearest=p;best=p.distance_to(old)
	if nearest!=Vector3.INF:
		kitchen.cooks[actor].position=nearest
		regions[actor]=grid_region(nearest)
func use_dynamic(id:StringName,actor:int,work:=0.0)->void:
	for attempt in 65:
		await physics_frame
		refresh_region(actor);collect_approaches(actor)
		if not approaches[id].is_empty() and kitchen.state.can_use(actor,id):
			use_connected(id,actor,work)
			moves+=1
			return
		kitchen.advance_work(.45,{})
		kitchen.refresh_world()
		waits+=1
	check(false,"actual moving phase never enables "+str(id)+" for "+str(actor))
func wait_until(t:float)->void:
	kitchen.advance_work(maxf(0,t-kitchen.state.elapsed),{})
	kitchen.refresh_world();await physics_frame
func chop_dynamic(id:StringName,actor:int)->void:
	await use_dynamic(id,actor)
	await use_dynamic(&"prep",actor,kitchen.state.rules.chop_time)
	await use_dynamic(&"prep",actor)
func transfer(id:StringName,prep_actor:int,serve_actor:int,item:int)->void:
	check(kitchen.state.held_item(prep_actor)==item,"before moving counter exchange")
	await use_dynamic(id,prep_actor)
	check(kitchen.state.slots[id].item==item and kitchen.state.held_item(prep_actor)==Item.EMPTY,"only one cargo remains on actual counter")
	await use_dynamic(id,serve_actor)
	check(kitchen.state.slots[id].item==Item.EMPTY,"actual cargo removed once")
func cook_burger(duo:bool,which:int,game:Game,dir:String)->void:
	var p:=1
	var q:=2 if duo else 1
	await wait_until(which*22.0+.02)
	await chop_dynamic(&"beef",p)
	await use_dynamic(&"pan",p)
	if which==0 and duo:
		# This staging counter and the pan ride the same real rotating arm.
		await use_dynamic(&"bun",p)
		await use_dynamic(&"west_pan_rest",p)
		var before:Vector3=kitchen.stations[&"west_pan_rest"].position
		var start:=kitchen.state.elapsed
		var pan_timer:float=kitchen.state.slots[&"pan"].timer
		await wait_until(maxf(17.1,start+7.0))
		check(kitchen.state.slots[&"west_pan_rest"].item==Item.BUN,"bun retained throughout actual wheel motion")
		check(kitchen.stations[&"west_pan_rest"].position.distance_to(before)>.5,"real moving cargo position changes")
		check(kitchen.state.slots[&"pan"].timer>pan_timer or kitchen.state.slots[&"pan"].item==Item.HOT_BEEF,"real cooking proceeds while pan rotates")
		await snap(dir,"cargo")
	var left:=maxf(0.0,kitchen.state.rules.cook_time-kitchen.state.slots[&"pan"].timer)
	await wait_until(kitchen.state.elapsed+left+.03)
	await use_dynamic(&"plates" if kitchen.state.rack_count(kitchen.state.slots[&"plates"])>0 else &"drain",q)
	await use_dynamic(&"pan",q)
	if which==0 and duo:await use_dynamic(&"west_pan_rest",q)
	else:await use_dynamic(&"bun",q)
	check(kitchen.state.held_item(q)==Item.BURGER_DISH,"shared real burger")
	var extras:Array[StringName]=[]
	if which in [1,2]:extras.append(&"cheese")
	if which==3:extras.append(&"tomato")
	if which in [2,3]:extras.append(&"lettuce")
	for source in extras:
		await use_dynamic(&"east_pan_rest",q)
		await chop_dynamic(source,p)
		await use_dynamic(&"east_pan_rest",p)
		check(kitchen.state.held_item(p)==Item.EMPTY,"shared combination deposited")
		await use_dynamic(&"east_pan_rest",q)
	var expected:=[Item.BURGER_DISH,Item.CHEESEBURGER_DISH,Item.GREEN_BURGER_DISH,Item.GARDEN_BURGER_DISH]
	check(kitchen.state.held_item(q)==expected[which],"actual four distinct canonical burgers")
	await use_dynamic(&"hatch",q)
	check(kitchen.state.served==which+1,"actual delivery accepted")
	game._refresh_hud()
	if which==3:await snap(dir,"served_%s"%duo)
	await use_dynamic(&"returns",q)
	await use_dynamic(&"sink",q)
	await use_dynamic(&"sink",q,kitchen.state.rules.wash_time)
	check(kitchen.state.plates_washed==which+1,"actual finite plate washed")
func route(source:StringName,goal:StringName,actor:int)->int:
	var from:Dictionary={}
	for cell in approaches[source]:from[cell]=0
	var steps:=distances(from,regions[actor]);var best:=9999
	for cell in approaches[goal]:best=mini(best,steps.get(cell,9999))
	return best
func _run():
	var args:=OS.get_cmdline_user_args()
	var dir:=args[0] if not args.is_empty() and not args[0].begins_with("--") else ""
	TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game);await process_frame
	game._show_map(true);await process_frame
	game.page.park(14);game._select_level(11);game._start_shift(true);kitchen=game.kitchen;kitchen.set_physics_process(false)
	wheel=kitchen.get_node("World/Motion/Turntable")
	check(kitchen.scene_file_path.ends_with("/level_12/kitchen.tscn"),"displayed level 15")
	check(kitchen.stations.size()==32,"unreachable corner replaced with collision-only decor")
	for duo in [true,false]:
		kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
		var union:Dictionary={}
		for t in [0.0,3.0,6.0,9.0,12.0,13.5,14.5,16.0,17.0,20.0,23.0,25.0,28.0,35.0,40.0,50.0]:
			kitchen.motion.seek(t);await physics_frame
			for actor in ([1,2] if duo else [1]):
				regions[actor]=grid_region(kitchen.spawns[actor].position);collect_approaches(actor)
				for id in kitchen.stations:
					if not approaches[id].is_empty():union[id]=true
				if actor==1 and t in [0.0,20.0]:
					var lettuce_steps:=route(&"lettuce",&"prep",1)
					var tomato_steps:=route(&"tomato",&"prep",1)
					print("WHEEL actual prep route ",t," ",lettuce_steps,"/",tomato_steps," cells=",regions[1].size())
					if kitchen.stations[&"prep"].position.x<0:
						check(lettuce_steps==2 and tomato_steps==0,"retain previously authored private prep route")
					else:
						check(lettuce_steps>2 and tomato_steps>0,"retain original intentionally longer public route")
					check(regions[1].size()==(85 if t==0.0 else (392 if duo else 390)),"same closed/open geometry")
		check(union.size()==kitchen.stations.size(),"32/32 real targets during cycle")
		print("WHEEL reachable ",duo," ",union.size(),"/",kitchen.stations.size())
	kitchen.start_shift(true);kitchen.set_physics_process(false);await physics_frame
	check(wheel.get("phase_state")==0,"closed light")
	kitchen.cooks[1].position=Vector3(-3.54,.025,-2.95)
	report_tip(game,"转轮分区");await snap(dir,"phase_0_0")
	await physics_frame
	for i in 72:tick(1,Vector2.DOWN)
	check(kitchen.cooks[1].position.z<-.59,"actual closed wheel blocks passage")
	kitchen.cooks[1].position=Vector3(-3.54,.025,-2.95)
	await wait_until(11.55);check(wheel.get("phase_state")==1,"imminent rotation light")
	report_tip(game,"即将转动");await snap(dir,"phase_11_55")
	await wait_until(14.0);check(wheel.get("phase_state")==2,"moving light")
	report_tip(game,"正在转动");await snap(dir,"phase_14_0")
	await wait_until(17.3);check(wheel.get("phase_state")==3,"clear light")
	report_tip(game,"通道开放");await snap(dir,"phase_17_3")
	# Continuous drive across the now-open original passage, at a clear
	# crossing lane. Choose the nearby south route based on actual grid.
	kitchen.cooks[1].position=Vector3(-3.54,.025,-2.95)
	await physics_frame
	for z in [-2.95,-2.36,-1.77,-1.18,-.59,0.0,.59,1.18,1.77]:print("LANE ",z," ",safe_at(Vector3(-3.54,.025,z)))
	print("PAN ",kitchen.stations[&"pan"].global_position," / ",kitchen.stations[&"pan_3"].global_position)
	var crossed:=await walk_to(1,func():return Vector3(-3.54,.025,1.77),3.5)
	print("WHEEL CROSS ",kitchen.cooks[1].position," time ",kitchen.state.elapsed," reached ",crossed)
	check(crossed,"actual continuous passage from north to south while opened")
	check(not kitchen.fallen(1),"no fall on the original deck")
	# Four live tickets used to suppress all phase advice. Keep the near
	# cook informed without covering cards, at both common viewport sizes.
	kitchen.cooks[1].position=Vector3(-3.54,.025,-2.95)
	await wait_until(67.55)
	check(kitchen.state.orders.size()==4,"real four open tickets")
	report_tip(game,"即将转动")
	var panel:=game.hud.get_node("Layout/LessonCoach")
	for card in game.hud.cards:
		if card.visible:check(not panel.get_global_rect().intersects(card.get_global_rect()),"full row not covered")
	await snap(dir,"phase_67_55")
	root.size=Vector2i(844,390);await process_frame;game._refresh_hud()
	for card in game.hud.cards:
		if card.visible:check(not panel.get_global_rect().intersects(card.get_global_rect()),"small full row not covered")
	await snap(dir,"full_warning_small")
	root.size=Vector2i(1200,675);await process_frame
	await wait_until(70.0);report_tip(game,"正在转动");await snap(dir,"phase_70_0")
	await wait_until(73.3);report_tip(game,"通道开放");await snap(dir,"phase_73_3")
	kitchen.cooks[1].position=kitchen.spawns[1].position
	kitchen.cooks[2].position=kitchen.spawns[2].position
	game._refresh_hud();check(not panel.visible,"late phase hint stays away from distant cooks")
	for duo in [true,false]:
		kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
		for dish in 4:
			await cook_burger(duo,dish,game,dir)
			if failures>0:break
		print("WHEEL actual ",duo," served=",kitchen.state.served," washed=",kitchen.state.plates_washed," elapsed=",kitchen.state.elapsed," score=",kitchen.state.score," use=",moves," wait=",waits)
		if failures>0:break
	print("WORLD15 ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
