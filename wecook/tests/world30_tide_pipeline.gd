extends "res://tests/world27_cove_pipeline.gd"
const TIDE_SOURCES:=[ [&"crab_0",&"crab_1",&"crab_2"], [&"lobster_0",&"lobster_1"], [&"clam_0",&"clam_1",&"clam_2",&"clam_3"] ]
const TIDE_DIRTY:=[Item.DIRTY_CRAB,Item.DIRTY_LOBSTER,Item.DIRTY_CLAM]
const TIDE_CLEAN:=[Item.CRAB,Item.LOBSTER_RAW,Item.CLAM_RAW]
const TIDE_DISH:=[Item.STEAMED_CRAB_DISH,Item.STEAMED_LOBSTER_DISH,Item.CLAM_SOUP_DISH]
var baseline:=false
var actual_catches:=0
var tide_wait:=0.0

func tide_audit()->void:
	# Both extreme phases, actual whole-capsule clearance and actual targets.
	var tide=kitchen.motion
	for t in [0.0,20.0]:
		tide.seek(t);kitchen.refresh_world()
		regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
		var missing:Array=[];var visible_count:=0
		for station in kitchen.stations.values():
			if not station.visible:continue
			visible_count+=1
			if approaches[station.station_id].is_empty():missing.append(station.station_id)
		var p2:=kitchen.spawns[2].position
		check(missing.is_empty() and regions[1].has(Vector2i(roundi(p2.x/.59),roundi(p2.z/.59))),"real phase visible targets and connected spawns")
		var paths:Array=[chain_steps([&"washseafood2",&"prep2",&"handoff2",&"steam1",&"serve"]),chain_steps([&"returns",&"sink",&"drain",&"serve"])]
		print("TIDE AUDIT ",t," cells ",regions[1].size()," visible ",visible_count," routes ",paths," missing ",missing)
		check(tide.support(Vector3(20,0,0))==null,"unsafe water outside original beach")
	# Keep high-tide region for all permanent stations; any inland route
	# measured here stays safe throughout the cycle. Beach trips use their
	# separate current-phase graph and a genuine closing-window check.
	tide.seek(kitchen.state.elapsed);kitchen.refresh_world()

func setup(duo:bool)->void:
	kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
	actual_catches=0;tide_wait=0.0
	tide_audit()

func pick(recipe:int,actor:int)->bool:
	var cook=kitchen.cooks[actor];var tide=kitchen.motion
	while kitchen.state.elapsed<kitchen.state.rules.duration-20.0:
		var now:=kitchen.state.elapsed
		var graph:=reachable(kitchen,kitchen.spawns[1].position)
		var seed:=Vector2i.ZERO;var best:=INF
		for g in graph:
			var d:=Vector2(g.x*.59,g.y*.59).distance_to(Vector2(cook.position.x,cook.position.z))
			if d<best:best=d;seed=g
		var routes:=distances({seed:0},graph)
		var old:Vector3=cook.position
		var choice:Dictionary={}
		for id in TIDE_SOURCES[recipe]:
			if not kitchen.state.can_use(actor,id):continue
			var st=kitchen.stations[id]
			if st.submerged:continue
			var remaining:float=tide.seconds_until_close(st.position,now)
			for cell in routes:
				var at:=Vector3(cell.x*.59,.025,cell.y*.59)
				if st.horizontal_offset(at).length()>kitchen.REACH:continue
				if kitchen.co_op and at.distance_to(kitchen.cooks[3-actor].position)<.61:continue
				var step:=maxf(.12,(routes[cell]*.59+best)/4.7)
				if remaining<step+.3:continue
				var arrival:=now+step
				if at.x+.29>tide.shoreline_x(at.z,arrival):continue
				cook.position=at;cook.face((st.position-at).slide(Vector3.UP).normalized())
				if kitchen.target_for(cook)!=id:continue
				if choice.is_empty() or step<choice.cost:choice={"id":id,"at":at,"cost":step}
		cook.position=old
		if not choice.is_empty():
			kitchen.advance_work(choice.cost,{})
			var point:Vector3=choice.at
			var id:StringName=choice.id
			check(tide.support(point)!=null and not kitchen.stations[id].submerged,"arrives before actual water cutoff")
			cook.position=point;cook.face((kitchen.stations[id].position-point).slide(Vector3.UP).normalized())
			if not kitchen.try_interact(actor,id):continue
			kitchen.refresh_world()
			check(kitchen.state.held_item(actor)==TIDE_DIRTY[recipe],"actual live catch depleted by real interaction")
			actual_catches+=1
			return true
		# The next workable catch may be exposed on the receding tide.
		# Wait on the original safe shore; no timer/stock mutation.
		check(tide.support(cook.position)!=null,"wait starts on dry ground")
		kitchen.advance_work(.5,{})
		tide_wait+=.5
		kitchen.refresh_world()
	return false

func clean_seafood(recipe:int,actor:int)->bool:
	if not pick(recipe,actor):return false
	route_use(&"washseafood2",actor);route_use(&"washseafood2",actor,State.RINSE_TIME);route_use(&"washseafood2",actor)
	check(kitchen.state.held_item(actor)==TIDE_CLEAN[recipe],"actual shared rinse")
	if recipe==0:
		route_use(&"prep2",actor,kitchen.state.rules.chop_time);route_use(&"prep2",actor)
		check(kitchen.state.held_item(actor)==Item.CUT_CRAB,"actual crab cut")
	return true

func plate_wash(actor:int)->void:
	var n:=kitchen.state.awaiting_pickup
	if n<=0:return
	route_use(&"returns",actor);check(kitchen.state.dirty_hands[actor]==n,"true finite dirty stack")
	route_use(&"sink",actor);route_use(&"sink",actor,kitchen.state.rules.wash_time*n)
	check(kitchen.state.clean_plates==2 and kitchen.state.drained_plates>0,"same two finite plates return at drain")

func serve_meal(recipe:int,duo:bool)->bool:
	var src:=2 if duo else 1
	if not clean_seafood(recipe,src):return false
	if duo:
		route_use(&"handoff2",2)
		park_actor(2,Vector3(3.54,.025,1.77))
		route_use(&"handoff2",1)
	var hot:=&"soup" if recipe==2 else &"steam1"
	var raw:=Item.CUT_CRAB if recipe==0 else (Item.LOBSTER_RAW if recipe==1 else Item.CLAM_RAW)
	check(kitchen.state.held_item(1)==raw,"actual prepared seafood and shared handoff")
	route_use(hot,1)
	var plate:=&"cleanplates" if kitchen.state.slots[&"cleanplates"].stack>0 else &"drain"
	route_use(plate,1)
	var slot:State.Slot=kitchen.state.slots[hot]
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(slot)-slot.timer)+.02,{})
	kitchen.refresh_world()
	route_use(hot,1)
	check(kitchen.state.held_item(1)==TIDE_DISH[recipe],"actual steamed/soup dish")
	var prior:=kitchen.state.served
	if kitchen.state.matching_order(TIDE_DISH[recipe])<0:
		check(false,"actual matching ticket remained");return false
	route_use(&"serve",1)
	check(kitchen.state.served==prior+1,"actual legal service")
	if kitchen.state.phase==State.Phase.RUNNING and kitchen.state.awaiting_pickup==2:plate_wash(1)
	print("TIDE MEAL ",recipe," duo ",duo," served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score," wait ",tide_wait)
	return true

func _run()->void:
	var args:=OS.get_cmdline_user_args();baseline="--baseline" in args
	directory="" if args.is_empty() or args[0].begins_with("--") else args[0]
	TranslationServer.set_locale("zh_CN")
	active_game=load("res://game/game.tscn").instantiate();active_game.campaign_path="";active_game.audio.silent=true;root.add_child(active_game);await process_frame
	active_game._show_map(true);await process_frame;active_game.page.park(Order.stop_for_id(26));active_game._select_level(26);active_game._start_shift(true);kitchen=active_game.kitchen
	for duo in [false,true]:
		if "--visual" in args and not duo:continue
		await setup(duo)
		check(Order.stop_for_id(26)==29 and kitchen.state.rules.duration==300 and kitchen.state.rules.plate_stock==2 and not kitchen.state.rules.auto_plates and kitchen.state.rules.order_schedule.size()==16,"original displayed30 finite rules")
		var old_count:=0;var types:Dictionary={}
		while kitchen.state.elapsed<250.0 and kitchen.state.phase==State.Phase.RUNNING:
			var recipe:=-1
			for ticket in kitchen.state.orders:
				if ticket.expires_at-kitchen.state.elapsed>45.0:
					recipe=kitchen.state.rules.recipes.find(ticket.recipe);break
			if recipe<0:
				kitchen.advance_work(.5,{});continue
			if not serve_meal(recipe,duo):break
			types[recipe]=true
			if kitchen.state.served!=old_count and kitchen.state.served<=5:
				active_game._refresh_hud();await snap("meal_%d"%kitchen.state.served)
			old_count=kitchen.state.served
			if "--visual" in args and old_count>=3:break
			if failures>0:break
		if kitchen.state.phase==State.Phase.RUNNING and kitchen.state.awaiting_pickup>0 and kitchen.state.elapsed<290:plate_wash(1)
		print("TIDE SERVICE duo ",duo," served ",kitchen.state.served," washed ",kitchen.state.plates_washed," stock ",kitchen.state.clean_plates," score ",kitchen.state.score," catches ",actual_catches," wait ",tide_wait," elapsed ",kitchen.state.elapsed," types ",types)
		check(types.size()==3,"all three actual original recipes")
		check(kitchen.state.clean_plates+kitchen.state.awaiting_pickup==2,"two plate conservation")
		if "--visual" not in args:
			kitchen.advance_work(maxf(0,kitchen.state.rules.duration-kitchen.state.elapsed)+.025,{})
			check(kitchen.state.served>=kitchen.state.rules.minimum_deliveries and kitchen.state.stars()>=1,"actual original score and minimum at full duration")
			print("TIDE FINAL duo ",duo," elapsed ",kitchen.state.elapsed," stars ",kitchen.state.stars()," missed ",kitchen.state.missed)
	active_game.queue_free();await process_frame;print("TIDE PIPELINE ",checks," checks ",failures," failures");quit(int(failures>0))
