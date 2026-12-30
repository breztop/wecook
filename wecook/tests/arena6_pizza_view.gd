extends "res://tests/arena3_route_flow.gd"
const Modes := preload("res://modes/mode_catalog.gd")
const Match := preload("res://modes/versus/versus_match.gd")
const District := preload("res://ui/district.gd")
func snap(dir:String,name:String)->void:
	if dir.is_empty():return
	await process_frame;await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dir.path_join(name+".png"))==OK,"actual screenshot")
func feedback(local,side:int,token:String,urgent:=false)->void:
	local._update_hud()
	var panel:Control=local.huds[side].bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	check(panel.visible and label.text.contains(token),"real pizza feedback "+token+": "+label.text)
	check(not panel.get_global_rect().intersects(local.huds[side].players[0].get_global_rect()),"clear hand panel")
	# Empty plate stock and overheated food independently mark this panel.
	if urgent:check(label.modulate.is_equal_approx(Color("#ffd785")),"actual urgent pizza panel")
	var lines:=label.text.split("\n")
	var font:=label.get_theme_font("font");var size:=label.get_theme_font_size("font_size")
	check(lines.size()>=2 and lines.size()<=3 and font.get_height(size)*lines.size()+label.get_theme_constant("line_spacing")*(lines.size()-1)<=label.size.y,"actual pizza text height")
	if side<local.pads.size():
		var pad:Control=local.pads[side];var t:=pad.get_global_transform()
		var at:Vector2=t*pad.buttons[&"dash"];var radius:=Vector2(t.x.length(),t.y.length())*54.0
		var box:=panel.get_global_rect();var nearest:=at.clamp(box.position,box.end)
		check(((at-nearest)/radius).length_squared()>=1.0,"actual dash clear")
	for line in lines:
		check(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=label.size.x,"actual pizza line fits "+line)
		for ch in line:check(font.has_char(ch.unicode_at(0)),"glyph "+ch)
func reset_room(room:Kitchen)->void:
	kitchen=room;kitchen.set_physics_process(false);kitchen.set_shift_paused(false)
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	for id in approaches:check(not approaches[id].is_empty(),"actual reachable "+str(id))
func topping(stock:StringName,tray:StringName,board:StringName)->void:
	chop(stock,board,1);use_connected(tray,1)
func load_pizza(tray:StringName,oven:StringName,extra:StringName)->void:
	# Same canonical tray can receive toppings in any valid order.
	var toppings:=[&"dough",&"tomato",&"cheese"]
	if extra!=&"":toppings=[extra,&"cheese",&"dough",&"tomato"]
	for source in toppings:topping(source,tray,&"prep_2" if source in [&"sausage",&"chicken"] else &"prep")
	use_connected(tray,1)
	check(kitchen.state.held_item(1)==(Item.BASE_7 if extra==&"" else Item.BASE_15 if extra==&"sausage" else Item.BASE_23),"canonical actual full pizza tray")
	use_connected(oven,1)
	check(kitchen.state.held_item(1)==Item.EMPTY,"raw pizza loaded to oven")
func finish_pizza(tray:StringName,oven:StringName,dish:Item,local,dir:String,label:String)->void:
	use_connected(&"drain" if kitchen.state.drained_plates>0 else &"plates",1)
	kitchen.advance_work(maxf(0,kitchen.state.rules.bake_time-kitchen.state.slots[oven].timer)+.02,{})
	kitchen.refresh_world()
	feedback(local,0,tr("Plate the baked pizza"))
	await snap(dir,label)
	use_connected(oven,1)
	check(kitchen.state.held_item(1)==dish and kitchen.state.slots[oven].item==Item.TRAY_0,"real baked pizza and empty tray remains")
	# In a new round of the same venue, actual order release may lag prep.
	while kitchen.state.matching_order(dish)<0 and kitchen.state.elapsed<kitchen.state.rules.duration:
		kitchen.advance_work(.1,{})
	feedback(local,0,tr("Serve the finished dish"))
	use_connected(&"hatch",1)
	use_connected(oven,1)
	feedback(local,0,tr("Return the empty tray"))
	use_connected(tray,1)
	check(kitchen.state.slots[tray].item==Item.TRAY_0 and kitchen.state.slots[oven].item==Item.EMPTY,"actual empty tray restored, not duplicated")
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(arg):return not arg.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var source:State.Rules=load(Arena.SOURCES[5])
	check(source.validation_error().is_empty(),"valid pizza schedule")
	for seconds in Match.DURATIONS:
		var rules:=Match.rules_for(source,seconds)
		check(rules.order_schedule.size()==Match.ticket_count(seconds,32) and rules.ticket_lifetime==110 and rules.order_schedule[2].y==2 and not rules.auto_plates and rules.plate_stock==2,"actual fair fixed pizza timetable")
	check(Modes.create(&"versus_pizza").kitchen_scene_path==Arena.SCENES[5] and Modes.create(&"versus_pizza").independent_local,"actual registered sixth mode")
	check(Modes.create(&"versus_nonexistent")==null,"unknown modes safely refused")
	check(District.ARENA_STOPS.slice(0,5)==[Vector3(-8,0,0),Vector3(8,0,0),Vector3(0,0,7.4),Vector3(8,0,7.4),Vector3(-8,0,7.4)],"five original flag positions unchanged")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	var road=game.page.route
	game.page.park(0)
	for i in 480:
		var delta:Vector3=road.stop(5)-road.target
		if delta.length()<.24:break
		road.drive(Vector2(delta.x,delta.z).limit_length(),1.0/60.0,15)
	check(road.target.distance_to(road.stop(5))<.35,"van actually drives to sixth central flag")
	game.page.park(5);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[5],"real sixth kitchen preview")
	game.page.preview.render_now()
	check(game.page.preview.kitchen!=null and game.page.preview.kitchen.stations.size()==20,"actual pizza preview")
	await snap(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	var local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2,"actual sixth split entry")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	var measurements:Array=[]
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.scene_file_path==Arena.SCENES[5] and kitchen.stations.size()==20 and kitchen.state.clean_plates==2,"real independent kitchen, two finite plates")
		check(kitchen.state.slots[&"tray"].item==Item.TRAY_0 and kitchen.state.slots[&"tray_2"].item==Item.TRAY_0,"two real trays")
		var plain:=route([&"dough",&"prep",&"tray",&"tomato",&"prep",&"tray",&"cheese",&"prep",&"tray",&"oven",&"plates",&"oven",&"hatch",&"oven",&"tray"])
		var meat:=route([&"sausage",&"prep_2",&"tray_2",&"dough",&"prep",&"tray_2",&"tomato",&"prep",&"tray_2",&"cheese",&"prep",&"tray_2",&"oven_2",&"plates",&"oven_2",&"hatch",&"oven_2",&"tray_2"])
		var wash:=route([&"hatch",&"returns",&"sink",&"drain",&"oven_2"])
		measurements.append([regions[1].size(),plain,meat,wash])
		print("PIZZA actual capsule cells and routes ",measurements.back())
		check(plain<100000 and meat<100000 and wash<100000,"complete routes through real geometry")
	check(measurements[0]==measurements[1],"identical actual routes for both rivals")
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual desktop or touch controls")
	feedback(local,0,"2/2");feedback(local,1,"2/2")
	await snap(dir,"ready")
	kitchen=local.kitchens[0]
	load_pizza(&"tray",&"oven",&"")
	feedback(local,0,tr("bake %ds")%10)
	await snap(dir,"baking")
	await finish_pizza(&"tray",&"oven",Item.PIZZA_DISH,local,dir,"plain")
	kitchen.advance_work(maxf(0,32.01-kitchen.state.elapsed),{})
	load_pizza(&"tray_2",&"oven_2",&"sausage")
	await finish_pizza(&"tray_2",&"oven_2",Item.SALAMI_PIZZA_DISH,local,dir,"salami")
	check(kitchen.state.clean_plates==0 and kitchen.state.awaiting_pickup==2,"two dishes exhaust two actual plates")
	feedback(local,0,tr("Collect dirty plates at the return"),true)
	use_connected(&"returns",1)
	feedback(local,0,tr("Bring dirty plates to the sink"),true)
	use_connected(&"sink",1)
	feedback(local,0,tr("Wash a plate at the sink"),true)
	use_connected(&"sink",1,kitchen.state.rules.wash_time*2)
	check(kitchen.state.plates_washed==2 and kitchen.state.drained_plates==2,"actual two dirty plates washed into drain")
	feedback(local,0,"2/2")
	feedback(local,0,tr("Take a plate beside the sink"))
	await snap(dir,"wash")
	kitchen.advance_work(maxf(0,64.01-kitchen.state.elapsed),{})
	load_pizza(&"tray",&"oven",&"chicken")
	await finish_pizza(&"tray",&"oven",Item.CHICKEN_PIZZA_DISH,local,dir,"chicken")
	check(kitchen.state.served==3 and kitchen.state.score==635 and local.kitchens[1].state.served==0 and kitchen.state.plates_washed==2,"three genuine dishes, independent rival, shared physical wash")
	local._update_hud();await snap(dir,"score")
	var empty:Dictionary[int,StringName]={}
	for room in local.kitchens:room.advance_work(300,empty)
	local._finish()
	check(local.phase==local.Phase.RESULTS and local.round_data.winner()==1,"actual bell and result")
	local.restart()
	check(local.kitchens[0].state.served==0 and local.kitchens[0].state.slots[&"tray"].item==Item.TRAY_0 and local.kitchens[0].state.clean_plates==2,"rematch inventory")
	local.phase=local.Phase.PLAYING;local._set_blocked(false);reset_room(local.kitchens[0])
	# Real incomplete tray rejects oven insertion, then duplicate topping is
	# rejected rather than consumed. Build both independent trays afterward.
	topping(&"cheese",&"tray",&"prep")
	use_connected(&"tray",1)
	check(not kitchen.state.can_use(1,&"oven"),"shared oven rejects incomplete tray")
	use_connected(&"tray",1)
	chop(&"cheese",&"prep",1)
	check(not kitchen.state.can_use(1,&"tray"),"shared topping plan rejects duplicate")
	use_connected(&"waste",1)
	for source_id in [&"tomato",&"dough"]:topping(source_id,&"tray",&"prep")
	use_connected(&"tray",1);use_connected(&"oven",1)
	load_pizza(&"tray_2",&"oven_2",&"chicken")
	check(kitchen.state.slots[&"oven"].item in [Item.BASE_7,Item.HOT_PIZZA] and kitchen.state.slots[&"oven_2"].item in [Item.BASE_23,Item.HOT_CHICKEN_PIZZA],"two real trays bake independently")
	local._update_hud();await snap(dir,"dual_ovens")
	kitchen.advance_work(maxf(0,kitchen.state.rules.bake_time+kitchen.state.rules.burn_grace-kitchen.state.slots[&"oven"].timer)+.02,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[&"oven"].item==Item.BURNT_TRAY,"real missed baking window")
	use_connected(&"oven",1);check(kitchen.state.held_item(1)==Item.TRAY_0,"burnt tray recovered through shared rule")
	use_connected(&"tray",1)
	check(kitchen.state.slots[&"tray"].item==Item.TRAY_0 and kitchen.state.slots[&"oven"].item==Item.EMPTY,"burn cleanup keeps the vessel")
	feedback(local,0,tr("idle"))
	await snap(dir,"recovery")
	print("ARENA6 ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
