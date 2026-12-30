extends "res://tests/world01_pier_flow.gd"
const Order:=preload("res://levels/world_order.gd")
var directory:=""
var pair_count:=0
var active_game:Game

func chain_steps(keys:Array)->int:
	var start:Dictionary={}
	for cell in approaches[keys[0]]:start[cell]=0
	var current:=start
	for i in range(1,keys.size()):
		current=distances(current,regions[1])
		var targets:Dictionary={}
		for cell in approaches[keys[i]]:
			if current.has(cell):targets[cell]=current[cell]
		current=targets
	var best:=100000
	for value in current.values():best=mini(best,value)
	return best

func route_audit()->Dictionary:
	regions[1]=reachable(kitchen,kitchen.spawns[1].position)
	collect_approaches(1)
	var missing:Array=[]
	var overlaps:Array=[]
	var ids:Array=kitchen.stations.keys()
	for i in ids.size():
		if approaches[ids[i]].is_empty():missing.append(ids[i])
		for j in range(i+1,ids.size()):
			if kitchen.stations[ids[i]].position.distance_to(kitchen.stations[ids[j]].position)<.05:overlaps.append([ids[i],ids[j]])
	var crab:=mini(chain_steps([&"rinse",&"prep",&"steam"]),chain_steps([&"rinse",&"prep_2",&"steam"]))
	var wash:=chain_steps([&"returns",&"sink",&"drain",&"plates"])
	print("HARBOR AUDIT stations ",ids.size()," cells ",regions[1].size()," missing ",missing," overlaps ",overlaps," crab rinse-board-steam ",crab," wash return-sink-drain-rack ",wash)
	return {"missing":missing,"overlaps":overlaps,"crab":crab,"wash":wash}

func route_use(id:StringName,actor:int,hold:=0.0)->bool:
	var cook=kitchen.cooks[actor];var station=kitchen.stations[id]
	var seed:=Vector2i.ZERO;var best:=INF
	for cell in regions[1]:
		var d:=Vector2(cell.x*.59,cell.y*.59).distance_to(Vector2(cook.position.x,cook.position.z))
		if d<best:best=d;seed=cell
	var routes:=distances({seed:0},regions[1])
	var cells:Array=approaches[id].duplicate()
	cells.sort_custom(func(a,b):return routes.get(a,100000)<routes.get(b,100000))
	var old:Vector3=cook.position
	for cell in cells:
		if not routes.has(cell):continue
		var at:=Vector3(cell.x*.59,.025,cell.y*.59)
		if kitchen.co_op and at.distance_to(kitchen.cooks[3-actor].position)<.61:continue
		cook.position=at;cook.face((station.position-at).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)!=id or not kitchen.state.can_use(actor,id):continue
		# Same connected physical kitchen only. Account for actual shortest
		# grid walk and use the existing station/rule/clock instead of inventing
		# dish state. Real continuous dual keyboard input is tested separately.
		kitchen.advance_work(maxf(.12,(routes[cell]*.59+best)/4.7),{})
		if not kitchen.try_interact(actor,id):continue
		if hold>0:kitchen.advance_work(hold+.012,{actor:id})
		kitchen.refresh_world()
		check(true,"actual use "+id);return true
	cook.position=old;check(false,"no legal connected use "+id+" actor "+str(actor)+" item "+str(kitchen.state.held_item(actor)))
	return false

func park_actor(actor:int,at:Vector3)->void:
	if not kitchen.co_op:return
	var cook=kitchen.cooks[actor]
	var src:=Vector2i.ZERO;var best:=INF
	for cell in regions[1]:
		var d:=Vector2(cell.x*.59,cell.y*.59).distance_to(Vector2(cook.position.x,cook.position.z))
		if d<best:best=d;src=cell
	var target:=Vector2i(roundi(at.x/.59),roundi(at.z/.59))
	var route:=distances({src:0},regions[1])
	check(route.has(target) and at.distance_to(kitchen.cooks[3-actor].position)>.61,"same-floor clear waiting spot")
	if not route.has(target):return
	cook.position=at
	kitchen.advance_work(maxf(.12,(route[target]*.59+best)/4.7),{})
	kitchen.refresh_world()

func guide(game:Game,token:String)->void:
	game._refresh_hud()
	var panel:Control=game.hud.get_node("Layout/LessonCoach")
	var label:Label=panel.get_node("Text")
	check(panel.visible and label.text.contains(token),"actual harbor lesson hint "+token)
	for ch in label.text:check(label.get_theme_font("font").has_char(ch.unicode_at(0)),"actual hint glyph "+ch)

func snap(name:String)->void:
	if directory.is_empty():return
	await process_frame;await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(directory.path_join(name+".png"))==OK,"actual harbor capture")

func outline_audit()->void:
	for id in [&"catch_crab",&"catch_lobster"]:
		var station=kitchen.stations[id]
		var mesh:Mesh=station.selection.mesh
		check(mesh is ArrayMesh,"real reusable perimeter replaces opaque box")
		var area:=0.0;var faces:=mesh.get_faces()
		for i in range(0,faces.size(),3):
			var uv_a:=Vector2(faces[i].x,faces[i].z)
			var uv_b:=Vector2(faces[i+1].x,faces[i+1].z)
			var uv_c:=Vector2(faces[i+2].x,faces[i+2].z)
			area+=absf((uv_b-uv_a).cross(uv_c-uv_a))*.5
		check(area<2.0 and area>.3,"actual both-sided projected outline not-filled center")
		station.render_slot(kitchen.state,1)
		check(station.selection.visible and station.selection.position.y>=.48 and not station.title.visible and station.selection.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"real focus above rim without duplicate title or shadow")
		check(station.selection.material_override.albedo_color==station.MINT,"actual original actor color")
		station.render_slot(kitchen.state,0)
		check(not station.selection.visible,"outline only when actually focused")
		print("HARBOR outline ",id," projected triangles m2 ",area," old solid box 11.3288")

func grab_and_rinse(actor:int,recipe:int,game:Game)->void:
	var source:=&"catch_crab" if recipe==0 else &"catch_lobster"
	var dirty:=Item.DIRTY_CRAB if recipe==0 else Item.DIRTY_LOBSTER
	var clean:=Item.CRAB if recipe==0 else Item.LOBSTER_RAW
	route_use(source,actor);check(kitchen.state.held_item(actor)==dirty,"actual dirty seafood caught")
	check(not kitchen.state.can_use(actor,&"steam") and not kitchen.state.can_use(actor,&"prep_2"),"dirty seafood cannot bypass rinse")
	if kitchen.state.elapsed<20 and actor==1:guide(game,"清洗台")
	route_use(&"rinse",actor);route_use(&"rinse",actor,State.RINSE_TIME);route_use(&"rinse",actor)
	check(kitchen.state.held_item(actor)==clean,"actual rinse transforms seafood")
	if recipe==0:
		if kitchen.state.elapsed<25 and actor==1:guide(game,"切配")
		route_use(&"prep_2",actor,kitchen.state.rules.chop_time);route_use(&"prep_2",actor)
		check(kitchen.state.held_item(actor)==Item.CUT_CRAB,"real clean crab cut at new board")

func place_steam(actor:int,id:StringName,recipe:int)->void:
	route_use(id,actor)
	check(kitchen.state.slots[id].item==(Item.CUT_CRAB if recipe==0 else Item.LOBSTER_RAW),"actual canonical steam input")

func plate_serve(actor:int,id:StringName,recipe:int)->void:
	route_use(&"drain" if kitchen.state.drained_plates>0 else &"plates",actor)
	check(kitchen.state.held_item(actor)==Item.PLATE,"actual finite plate")
	kitchen.advance_work(maxf(0.0,kitchen.state.rules.steam_time-kitchen.state.slots[id].timer)+.012,{})
	var hot:=Item.HOT_STEAMED_CRAB if recipe==0 else Item.HOT_STEAMED_LOBSTER
	check(kitchen.state.slots[id].item==hot,"actual steam ready")
	if actor==1 and kitchen.state.orders.size()<=2:guide(active_game,"蒸笼")
	route_use(id,actor)
	var dish:=Item.STEAMED_CRAB_DISH if recipe==0 else Item.STEAMED_LOBSTER_DISH
	check(kitchen.state.held_item(actor)==dish,"actual matching plated seafood")
	while kitchen.state.matching_order(dish)<0 and kitchen.state.elapsed<kitchen.state.rules.duration-4:kitchen.advance_work(.25,{})
	route_use(&"hatch" if actor==1 else &"hatch_end",actor)

func wash(actor:int,n:int)->void:
	route_use(&"returns",actor)
	check(kitchen.state.held_item(actor)==Item.DIRTY_PLATES and kitchen.state.dirty_hands[actor]==n,"actual dirty plate stack")
	if actor==1 and kitchen.state.orders.size()<=2:guide(active_game,"脏盘")
	route_use(&"sink",actor);route_use(&"sink",actor,kitchen.state.rules.wash_time*n)
	check(kitchen.state.clean_plates==4,"all four real plates conserved")

func parallel_pair(game:Game)->void:
	route_use(&"catch_crab",1);route_use(&"rinse",1)
	route_use(&"catch_lobster",2)
	check(not kitchen.state.can_use(2,&"rinse"),"occupied rinse rejects second raw item")
	check(kitchen._seafood_tip(2).contains("暂放"),"actual valid staging guidance while rinse occupied")
	route_use(&"bench",2)
	check(kitchen.state.slots[&"bench"].item==Item.DIRTY_LOBSTER,"second dirty catch staged without bypass")
	route_use(&"rinse",1,State.RINSE_TIME);route_use(&"rinse",1)
	route_use(&"prep_2",1,kitchen.state.rules.chop_time);route_use(&"prep_2",1)
	park_actor(1,Vector3(1.18,.025,.59))
	route_use(&"bench",2);route_use(&"rinse",2);route_use(&"rinse",2,State.RINSE_TIME);route_use(&"rinse",2)
	park_actor(2,Vector3(3.54,.025,.59))
	place_steam(1,&"steam",0);place_steam(2,&"steam_2",1)
	check(kitchen.state.slots[&"steam"].item==Item.CUT_CRAB and kitchen.state.slots[&"steam_2"].item==Item.LOBSTER_RAW,"actual differently timed simultaneous steam")
	pair_count+=1
	game._refresh_hud();await snap("parallel_steam")
	plate_serve(1,&"steam",0)
	park_actor(1,Vector3(-2.36,.025,.59))
	plate_serve(2,&"steam_2",1)
	check(kitchen.state.served==2,"actual independent two seafood dishes")
	wash(2,2)
	game._refresh_hud();await snap("parallel_wash")
	park_actor(2,Vector3(2.36,.025,.59))

func actual_throw()->void:
	route_use(&"catch_crab",1)
	var chef=kitchen.cooks[1]
	var target=kitchen.stations[&"waste_right_bench"].position
	var delta:=Vector2(target.x-chef.position.x,target.z-chef.position.z).normalized()
	var path=kitchen.flight.aim_path(1,delta)
	check(path.valid and path.station==&"waste_right_bench","actual legal cross-kitchen dirty crab throw aims at existing bench")
	check(kitchen.flight.launch(1,delta),"actual raw seafood throw")
	kitchen.advance_work(.50,{})
	check(kitchen.state.slots[&"waste_right_bench"].item==Item.DIRTY_CRAB,"actual original raw item lands on existing counter")
	route_use(&"waste_right_bench",2)
	check(kitchen.state.held_item(2)==Item.DIRTY_CRAB and kitchen.state.held_item(1)==Item.EMPTY,"actual other chef recovers thrown food without duplication")

func next_recipe()->int:
	for order in kitchen.state.orders:
		if order.expires_at-kitchen.state.elapsed>=24.0:return kitchen.state.rules.recipes.find(order.recipe)
	return -1

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	if "--measure" in args:
		kitchen=load("res://levels/level_21/kitchen.tscn").instantiate()
		root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false);await physics_frame
		route_audit();kitchen.free();quit();return
	var paths:=Array(args).filter(func(x):return not x.begins_with("--"))
	directory=paths[0] if not paths.is_empty() else ""
	TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game);active_game=game;await process_frame
	game._show_map(true);await process_frame;game.page.park(Order.stop_for_id(20));game._select_level(20);game._start_shift(true)
	kitchen=game.kitchen;kitchen.set_physics_process(false);await physics_frame
	check(Order.stop_for_id(20)==23 and kitchen.stations.size()==18 and kitchen.level_rules.duration==180,"actual displayed24")
	var audit:=route_audit()
	check(audit.missing.is_empty() and audit.overlaps.is_empty(),"no overlapping or unreachable real station")
	check(audit.crab==4 and audit.wash==10,"actual improved crab and unchanged wash routes")
	outline_audit()
	guide(game,"抓蟹")
	# Actual actor focus selection and world transform, not an overlay mockup.
	kitchen.cooks[1].position=Vector3(-5.31,.025,-1.18)
	kitchen.cooks[1].face(Vector3.FORWARD);kitchen.focused[1]=kitchen.target_for(kitchen.cooks[1])
	kitchen.refresh_world();game._refresh_hud();await snap("pool_focus")
	if "--visual" not in args:
		kitchen.start_shift(true);kitchen.set_physics_process(false);await physics_frame;route_audit()
		actual_throw()
	for duo in [false,true]:
		if "--visual" in args and not duo:continue
		kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame;route_audit()
		if duo:await parallel_pair(game)
		if "--visual" in args:break
		var first:=kitchen.state.served
		for i in range(first,8):
			var recipe:=next_recipe()
			while recipe<0 and kitchen.state.elapsed<150:
				kitchen.advance_work(.5,{});recipe=next_recipe()
			if recipe<0 or kitchen.state.elapsed>150:break
			var actor:=1 if not duo else 1+i%2
			grab_and_rinse(actor,recipe,game);place_steam(actor,&"steam" if actor==1 else &"steam_2",recipe)
			plate_serve(actor,&"steam" if actor==1 else &"steam_2",recipe)
			if kitchen.state.phase==State.Phase.FINISHED:
				# Original non-fixed schedule ends instantly at the final
				# ticket; the returned last plate still exists, but the
				# game no longer permits washing after the terminal state.
				check(kitchen.state.clean_plates+kitchen.state.dirty_plates==4 and kitchen.state.awaiting_pickup==1,"terminal final dirty plate conserved")
				break
			wash(actor,1)
			if duo:park_actor(actor,Vector3(-2.36 if actor==1 else 2.36,.025,.59))
			if failures>0:break
		print("HARBOR SERVICE duo ",duo," actual ",kitchen.state.served," washed ",kitchen.state.plates_washed," clean ",kitchen.state.clean_plates," score ",kitchen.state.score," elapsed ",kitchen.state.elapsed)
		var terminal_plate:=1 if kitchen.state.phase==State.Phase.FINISHED and kitchen.state.awaiting_pickup==1 else 0
		check(kitchen.state.served>=2 and kitchen.state.plates_washed==kitchen.state.served-terminal_plate,"actual required meals and permitted washes")
		check(kitchen.state.clean_plates+kitchen.state.dirty_plates==4,"all plates conserved at terminal state")
		kitchen.advance_work(maxf(0,kitchen.state.rules.duration-kitchen.state.elapsed)+.012,{})
		check(kitchen.state.stars()>=1,"original shift threshold after actual time and penalties")
		print("HARBOR FINAL duo ",duo," score ",kitchen.state.score," stars ",kitchen.state.stars())
		if failures>0:break
	print("WORLD24 ",checks," checks ",failures," failures parallel ",pair_count)
	game.queue_free();await process_frame;quit(int(failures>0))
