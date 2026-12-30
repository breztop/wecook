extends "res://tests/world27_cove_pipeline.gd"
const REEF_RAW:=[Item.LOBSTER_RAW,Item.CLAM_RAW,Item.CUT_SHRIMP,Item.CUT_SQUID]
const REEF_DISH:=[Item.STEAMED_LOBSTER_DISH,Item.CLAM_SOUP_DISH,Item.SHRIMP_PLATE,Item.GRILLED_SQUID_DISH]
const REEF_HOT:=[Item.HOT_STEAMED_LOBSTER,Item.HOT_CLAM_SOUP,Item.EMPTY,Item.HOT_GRILLED_SQUID]
const SOURCES:=[&"catchlobster",&"catchclam",&"shrimp",&"squid"]
const HEAT:=[&"steam1",&"soup1",&"plates",&"grill1"]
var baseline:=false

func reef_audit()->void:
	regions[1]=reachable(kitchen,kitchen.spawns[1].position)
	collect_approaches(1)
	var missing:Array=[]
	for id in approaches:
		if approaches[id].is_empty():missing.append(id)
	print("REEF AUDIT cells ",regions[1].size()," stations ",approaches.size()," missing ",missing)
	check(missing.is_empty(),"all stations physically accessible")
	var p2:=kitchen.spawns[2].position
	check(regions[1].has(Vector2i(roundi(p2.x/.59),roundi(p2.z/.59))),"both spawns connected")
	check(not kitchen.motion.support(Vector3(-4.13,0,2.6)),"water remains unsafe")
	var loops:Array=[]
	for id in [&"steam1",&"steam2",&"soup1",&"grill1",&"grill2"]:
		loops.append(chain_steps([id,&"plates",id,&"hatch"]))
	check(loops==[78,72,66,60,51],"intentionally long three-island heat routes unchanged")
	print("REEF HOT loops ",loops," shrimp prep/plate/hatch ",chain_steps([&"shrimp",&"prep",&"plates",&"hatch"])," dirty ",chain_steps([&"returns",&"sink",&"plates"]))
	for id in [&"catchlobster",&"catchclam"]:
		var st=kitchen.stations[id]
		var mesh:Mesh=st.selection.mesh
		var area:=0.0;var f:=mesh.get_faces()
		for j in range(0,f.size(),3):
			var a:=Vector2(f[j].x,f[j].z);var b:=Vector2(f[j+1].x,f[j+1].z);var c:=Vector2(f[j+2].x,f[j+2].z);area+=absf((b-a).cross(c-a))*.5
		print("REEF pool outline ",id," area ",area)
		if not baseline:
			check(mesh is ArrayMesh and area<2.0,"reusable thin real pool outline")
			st.render_slot(kitchen.state,1)
			check(st.selection.visible and not st.title.visible,"single visible focus label")
			st.render_slot(kitchen.state,0)
			check(not st.selection.visible,"hidden when not selected")

func reef_setup(duo:bool)->void:
	kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
	reef_audit()

func reef_prep(recipe:int,actor:int)->void:
	route_use(SOURCES[recipe],actor)
	if recipe<2:
		var dirty:=Item.DIRTY_LOBSTER if recipe==0 else Item.DIRTY_CLAM
		check(kitchen.state.held_item(actor)==dirty and not kitchen.state.can_use(actor,HEAT[recipe]),"caught item requires rinse")
		route_use(&"rinse",actor);route_use(&"rinse",actor,State.RINSE_TIME);route_use(&"rinse",actor)
	else:
		var board:=&"prep" if recipe==2 else &"prep2"
		route_use(board,actor,kitchen.state.rules.chop_time);route_use(board,actor)
	check(kitchen.state.held_item(actor)==REEF_RAW[recipe],"actual prepared ingredient %d"%recipe)

func reef_wash(actor:int)->void:
	var n:=kitchen.state.awaiting_pickup
	if n<1:return
	route_use(&"returns",actor);check(kitchen.state.dirty_hands[actor]==n,"actual dirty stack")
	route_use(&"sink",actor);route_use(&"sink",actor,kitchen.state.rules.wash_time*n)
	check(kitchen.state.clean_plates==4,"restored four real plates")

func reef_meal(recipe:int,duo:bool)->void:
	reef_prep(recipe,1)
	if duo:
		route_use(&"benchc",1)
		park_actor(1,Vector3(-5.90,.025,-.59))
		route_use(&"benchc",2);check(kitchen.state.held_item(2)==REEF_RAW[recipe],"actual handoff")
	var actor:=2 if duo else 1
	if recipe==2:
		if not baseline and kitchen.state.rack_count(kitchen.state.slots[&"plates"])==0 and kitchen.state.drained_plates>0:
			check(kitchen.call("_reef_tip",actor)==tr("Take a plate beside the sink"),"actual washed plate destination for held shrimp")
		route_use(&"plates" if kitchen.state.rack_count(kitchen.state.slots[&"plates"])>0 else &"drain",actor)
	else:
		var id:StringName=HEAT[recipe]
		print("REEF plate rack ",kitchen.state.slots[&"plates"].stack," drain ",kitchen.state.drained_plates)
		route_use(id,actor)
		if not baseline and kitchen.state.rack_count(kitchen.state.slots[&"plates"])==0 and kitchen.state.drained_plates>0:
			var src:State.Slot=kitchen.state.slots[id]
			kitchen.advance_work(maxf(0,kitchen.state.heat_time(src)-src.timer)+.025,{})
			check(kitchen.call("_reef_tip",actor)==tr("Take a plate beside the sink"),"actual ready seafood with washed plates at drain")
			if not directory.is_empty():
				active_game._refresh_hud();await snap("drain_guide")
		route_use(&"plates" if kitchen.state.rack_count(kitchen.state.slots[&"plates"])>0 else &"drain",actor)
		var s:State.Slot=kitchen.state.slots[id]
		kitchen.advance_work(maxf(0,kitchen.state.heat_time(s)-s.timer)+.025,{})
		kitchen.refresh_world()
		check(s.item==REEF_HOT[recipe],"actual canonical cooked ingredient")
		route_use(id,actor)
	check(kitchen.state.held_item(actor)==REEF_DISH[recipe],"actual canonical dish")
	var before:=kitchen.state.served
	route_use(&"hatch",actor);check(kitchen.state.served==before+1,"actual matching delivery")
	if kitchen.state.phase==State.Phase.RUNNING and kitchen.state.awaiting_pickup>=2:reef_wash(actor)
	if duo:park_actor(2,Vector3(8.26,.025,0))
	print("REEF meal ",recipe," duo ",duo," served ",kitchen.state.served," score ",kitchen.state.score," elapsed ",kitchen.state.elapsed)

func reef_focus()->void:
	var st=kitchen.stations[&"catchlobster"]
	var cells:Array=approaches[&"catchlobster"]
	var cell:Vector2i=cells[0]
	var cook=kitchen.cooks[1];cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
	cook.face((st.position-cook.position).slide(Vector3.UP).normalized())
	kitchen.focused[1]=kitchen.target_for(cook)
	kitchen.refresh_world();active_game._refresh_hud()
	check(kitchen.focused[1]==&"catchlobster","actual lobster focus")
	await snap("focus")

func reef_rinse_conflict()->void:
	await reef_setup(true)
	route_use(&"catchlobster",1);route_use(&"rinse",1)
	park_actor(1,Vector3(-8.26,.025,-.59))
	route_use(&"catchclam",2)
	check(kitchen.state.held_item(2)==Item.DIRTY_CLAM and not kitchen.state.can_use(2,&"rinse"),"actual occupied rinse blocks second dirty catch")
	check(kitchen.call("_reef_tip",2)==tr("Rinse occupied · stage seafood"),"actual valid handoff while rinse occupied")
	route_use(&"bencha",2)
	check(kitchen.state.slots[&"bencha"].item==Item.DIRTY_CLAM,"real dirty catch staged without bypass")

func _run()->void:
	var args:=OS.get_cmdline_user_args();baseline="--baseline" in args
	directory="" if args.is_empty() or args[0].begins_with("--") else args[0]
	TranslationServer.set_locale("zh_CN")
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(24));active_game._select_level(24);active_game._start_shift(true);kitchen=active_game.kitchen
	await reef_setup(true)
	check(Order.stop_for_id(24)==27 and kitchen.state.rules.duration==420.0 and not kitchen.state.rules.auto_plates,"actual displayed28 finite plates")
	await reef_focus()
	if not baseline:
		var title:Label=active_game.hud.get_node("Layout/Top/LevelBadge/Shift")
		check(title.text=="潮水三岛","actual localized level title")
		for ch in title.text:check(title.get_theme_font("font").has_char(ch.unicode_at(0)),"actual level title glyph "+ch)
	if "--measure" in args:
		active_game.queue_free();await process_frame;quit(int(failures>0));return
	if not baseline and "--visual" not in args:await reef_rinse_conflict()
	for duo in [false,true]:
		if "--visual" in args and not duo:continue
		await reef_setup(duo)
		var count:=5 if "--visual" in args else kitchen.state.rules.order_schedule.size()
		while kitchen.state.served<count and kitchen.state.elapsed<kitchen.state.rules.duration-22 and kitchen.state.phase==State.Phase.RUNNING:
			var recipe:=next_recipe()
			while recipe<0 and kitchen.state.elapsed<kitchen.state.rules.duration-22:
				kitchen.advance_work(.5,{});recipe=next_recipe()
			if recipe<0 or kitchen.state.elapsed>=kitchen.state.rules.duration-22:break
			await reef_meal(recipe,duo)
			if "--visual" in args:
				active_game._refresh_hud();await snap("meal_%02d"%kitchen.state.served)
			if failures>0:break
		if kitchen.state.phase==State.Phase.RUNNING and kitchen.state.awaiting_pickup>0:reef_wash(2 if duo else 1)
		print("REEF SERVICE duo ",duo," served ",kitchen.state.served," score ",kitchen.state.score," washes ",kitchen.state.plates_washed," clean ",kitchen.state.clean_plates," elapsed ",kitchen.state.elapsed)
		check(kitchen.state.served==count,"full original service")
		check(kitchen.state.clean_plates+kitchen.state.awaiting_pickup==4,"plate conservation")
		if "--visual" not in args:
			kitchen.advance_work(maxf(0,kitchen.state.rules.duration-kitchen.state.elapsed)+.025,{})
			check(kitchen.state.stars()==3,"actual original stars")
	active_game.queue_free();await process_frame;print("REEF PIPELINE ",checks," checks ",failures," failures");quit(int(failures>0))
