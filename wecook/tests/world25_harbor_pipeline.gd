extends "res://tests/world12_storm_flow.gd"
const Order:=preload("res://levels/world_order.gd")
var directory:=""
var active_game:Game
var crossings:=0

func safe_at(p:Vector3)->bool:
	if not super.safe_at(p):return false
	for d in [Vector3(.29,0,0),Vector3(-.29,0,0),Vector3(0,0,.29),Vector3(0,0,-.29)]:
		if not kitchen.motion.support(p+d):return false
	return true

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

func audit()->Dictionary:
	regions[1]=grid_region(kitchen.spawns[1].position)
	collect_approaches(1)
	var missing:Array=[];var overlaps:Array=[];var ids:=kitchen.stations.keys()
	for i in ids.size():
		if approaches[ids[i]].is_empty():missing.append(ids[i])
		for j in range(i+1,ids.size()):
			if kitchen.stations[ids[i]].position.distance_to(kitchen.stations[ids[j]].position)<.05:overlaps.append([ids[i],ids[j]])
	var preparation:=chain_steps([&"rinse",&"prep",&"assembly"])
	var pass_steps:=chain_steps([&"prep",&"assembly"])
	var top:=chain_steps([&"rice",&"stove",&"plates",&"hatch"])
	print("SUSHI AUDIT stations ",ids.size()," cells ",regions[1].size()," missing ",missing," overlaps ",overlaps," rinse-prep-assembly ",preparation," prep-assembly ",pass_steps," rice-stove-plate-pass ",top)
	return {"missing":missing,"overlaps":overlaps,"preparation":preparation,"pass":pass_steps,"top":top}

var banks:Array[Dictionary]=[]
var throws:=0

func side_at(p:Vector3)->int:
	return 0 if p.x<0 else 1

func nearest(at:Vector3,region:Dictionary)->Vector2i:
	var result:=Vector2i.ZERO;var best:=INF
	for c in region:
		var d:=Vector2(c.x*GRID,c.y*GRID).distance_to(Vector2(at.x,at.z))
		if d<best:best=d;result=c
	return result

func within_bank(actor:int,at:Vector3)->bool:
	var chef=kitchen.cooks[actor];var side:=side_at(chef.position)
	var region:=banks[side]
	var seed:=nearest(chef.position,region)
	var dest:=Vector2i(roundi(at.x/GRID),roundi(at.z/GRID))
	var paths:=distances({seed:0},region)
	if not paths.has(dest) or not safe_at(at):return false
	var old:Vector3=chef.position
	chef.position=at;chef.velocity=Vector3.ZERO
	kitchen.advance_work(maxf(.12,(paths[dest]*GRID+old.distance_to(Vector3(seed.x*GRID,.025,seed.y*GRID)))/4.7),{})
	return true

func cross(actor:int,to_right:bool)->bool:
	if side_at(kitchen.cooks[actor].position)==int(to_right):return true
	var dir:=1.0 if to_right else -1.0
	var row:=.59
	var start:=Vector3(-dir*1.77,.025,row)
	if not within_bank(actor,start):check(false,"actual connected bank approach to bridge");return false
	var chef=kitchen.cooks[actor]
	var held:=kitchen.state.held_item(actor)
	for tick in 100:
		kitchen.drive_actor(actor,Vector2(dir,0),1.0/60.0)
		kitchen.advance_work(1.0/60.0,{})
		if tick%6==0:await physics_frame
		if kitchen.fallen(actor):break
		if chef.position.x*dir>=1.70:
			chef.velocity=Vector3.ZERO
			check(kitchen.state.held_item(actor)==held,"actual bridge preserves held item")
			crossings+=1;return true
	print("CROSS FAIL ",actor," ",chef.position," target ",dir)
	check(false,"actual uninterrupted bridge crossing");return false

func route_use(id:StringName,actor:int,hold:=0.0)->bool:
	var station=kitchen.stations[id];var chef=kitchen.cooks[actor]
	var side:=side_at(station.position)
	if not await cross(actor,side==1):return false
	var region:=banks[side]
	var seed:=nearest(chef.position,region);var paths:=distances({seed:0},region)
	var cells:Array=approaches[id].duplicate()
	cells.sort_custom(func(a,b):return paths.get(a,100000)<paths.get(b,100000))
	var old:Vector3=chef.position
	for c in cells:
		if not paths.has(c):continue
		var at:=Vector3(c.x*GRID,.025,c.y*GRID)
		if kitchen.co_op and at.distance_to(kitchen.cooks[3-actor].position)<.61:continue
		chef.position=at;chef.velocity=Vector3.ZERO;chef.face((station.position-at).slide(Vector3.UP).normalized())
		if kitchen.target_for(chef)!=id or not kitchen.state.can_use(actor,id):continue
		kitchen.advance_work(maxf(.10,(paths[c]*GRID+old.distance_to(Vector3(seed.x*GRID,.025,seed.y*GRID)))/4.7),{})
		if not kitchen.try_interact(actor,id):continue
		if hold>0:kitchen.advance_work(hold+.012,{actor:id})
		kitchen.refresh_world();check(true,"actual interaction "+id);return true
	chef.position=old
	check(false,"actual target unavailable "+id+" P"+str(actor)+" held "+str(kitchen.state.held_item(actor)))
	return false

func guide(token:String)->void:
	report_tip(active_game,token)

func image_at(name:String)->void:
	if directory.is_empty():return
	await snap(directory,name)

func prepare_stock(actor:int,source:StringName)->void:
	await route_use(source,actor)
	if source in [&"fish",&"shrimp"]:
		var dirty:=Item.DIRTY_FISH if source==&"fish" else Item.DIRTY_SHRIMP
		check(kitchen.state.held_item(actor)==dirty,"actual dirty catch")
		check(not kitchen.state.can_use(actor,&"prep"),"dirty catch cannot skip rinse")
		await route_use(&"rinse",actor)
		await route_use(&"rinse",actor,State.RINSE_TIME)
		await route_use(&"rinse",actor)
		check(kitchen.state.held_item(actor)==(Item.FISH if source==&"fish" else Item.SHRIMP),"actual cleaned seafood")
	await route_use(&"prep",actor,kitchen.state.rules.chop_time)
	await route_use(&"prep",actor)
	var sliced:=Item.CUT_FISH if source==&"fish" else (Item.CUT_SHRIMP if source==&"shrimp" else Item.CUT_CUCUMBER)
	check(kitchen.state.held_item(actor)==sliced,"actual cut ingredient")

func throw_to_assembly()->void:
	var held:=kitchen.state.held_item(1)
	check(held in [Item.CUT_FISH,Item.CUT_SHRIMP,Item.CUT_CUCUMBER],"actual chopped seafood/vegetable transferable")
	check(within_bank(1,Vector3(-1.77,.025,1.77)),"left legal approach to moved corner table")
	check(within_bank(2,Vector3(3.54,.025,.59)),"right partner clears landing space")
	var at:Vector3=kitchen.cooks[1].position
	var d:Vector3=kitchen.stations[&"assembly"].position-at
	var heading:=Vector2(d.x,d.z).normalized()
	var parcel:=kitchen.flight.aim_path(1,heading)
	check(parcel.valid and parcel.station==&"assembly","actual diagonal throw to the user-positioned corner table")
	check(String(kitchen.call("_sushi_tip",1)).contains("投掷"),"actual throw advice agrees with legal target")
	check(kitchen.flight.launch(1,heading),"actual shared throw launched")
	kitchen.advance_work(.50,{})
	check(kitchen.state.slots[&"assembly"].item==held and kitchen.state.held_item(1)==Item.EMPTY and kitchen.flight.food.parcels.is_empty(),"actual landed ingredient, no duplicate")
	throws+=1
	kitchen.refresh_world()

func retrieve_plate_if_needed(actor:int,station:StringName)->void:
	if kitchen.state.held_item(actor)==Item.EMPTY:await route_use(station,actor)
	check(State.PLATE_MASK.has(kitchen.state.held_item(actor)),"existing plate after assembly")

func next_recipe()->int:
	for order in kitchen.state.orders:
		var m:int=order.recipe.components
		# The user moved the board and handoff table to the outer row.
		# Do not start a recipe that cannot be completed before the actual bell.
		var reserve:=42.0 if (m&State.Recipe.CUCUMBER)!=0 and (m&State.Recipe.RICE)!=0 else (34.0 if (m&State.Recipe.RICE)!=0 or (m&State.Recipe.CUCUMBER)!=0 else 18.0)
		if minf(order.expires_at,kitchen.state.rules.duration)-kitchen.state.elapsed>=reserve:return kitchen.state.rules.recipes.find(order.recipe)
	return -1

func meal(recipe:int,duo:bool,idx:int)->void:
	var mask:int=kitchen.state.rules.recipes[recipe].components
	var source:=&"shrimp" if (mask&State.Recipe.SHRIMP)!=0 else &"fish"
	var chef:=1
	var server:=2 if duo else 1
	await prepare_stock(chef,source)
	if duo:
		await throw_to_assembly()
		await route_use(&"plates",server)
		await route_use(&"assembly",server);await retrieve_plate_if_needed(server,&"assembly")
	else:
		await route_use(&"plates",server)
	if idx==3:
		check(String(kitchen.call("_sushi_tip",server))==tr("Need sliced cucumber for this order"),"actual fourth ticket needs matching cucumber, not unrelated plate")
	if (mask&State.Recipe.CUCUMBER)!=0:
		# Actual prior loaded plate staged safely as the other fresh ingredient
		# is prepared. Use the canonical countertop merge and recover it.
		var stage:=&"bench_3"
		await route_use(stage,server)
		await prepare_stock(chef,&"cucumber")
		if duo:
			await throw_to_assembly()
			await route_use(stage,server)
			await route_use(&"assembly",server);await retrieve_plate_if_needed(server,&"assembly")
		else:
			await route_use(stage,server);await retrieve_plate_if_needed(server,stage)
	if (mask&State.Recipe.RICE)!=0:
		await route_use(&"assembly",server)
		await route_use(&"rice",server);await route_use(&"stove",server)
		await route_use(&"assembly",server)
		if (mask&State.Recipe.NORI)!=0:
			if idx==2 and kitchen.state.slots[&"stove"].item==Item.POT_RAW:
				check(String(kitchen.call("_sushi_tip",server))==tr("Add nori for this order"),"actual unsettled rice pot gives legitimate nori prompt")
			await route_use(&"nori",server)
		kitchen.advance_work(maxf(0,kitchen.state.rules.boil_time-kitchen.state.slots[&"stove"].timer)+.015,{})
		check(kitchen.state.slots[&"stove"].item==Item.POT_READY,"actual rice ready")
		if idx in [2,3,4]:check(String(kitchen.call("_sushi_tip",server))==tr("Add rice to this plate"),"ready rice real legal matching order priority")
		await route_use(&"stove",server)
	check(State.PLATE_MASK.get(kitchen.state.held_item(server),-1)==mask,"actual five recipe masks")
	while kitchen.state.matching_order(kitchen.state.held_item(server))<0 and kitchen.state.elapsed<kitchen.state.rules.duration-4:kitchen.advance_work(.25,{})
	check(kitchen.state.matching_order(kitchen.state.held_item(server))>=0,"actual live ticket")
	check(String(kitchen.call("_sushi_tip",server))==tr("Serve the finished dish"),"real matching full dish prompts service")
	await route_use(&"hatch",server)
	check(kitchen.state.served==idx+1,"actual order served")
	# This early seafood kitchen intentionally uses the original finite auto
	# return configuration. No manual wash is manufactured by the test.
	check(kitchen.state.clean_plates==3 and kitchen.state.awaiting_pickup==0,"three real plates returned to rack by existing auto-return rule")
	if duo:check(within_bank(2,Vector3(3.54,.025,.59)),"partner clears pass for next throw")
	print("SUSHI MEAL ",idx+1," type ",recipe," duo ",duo," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score)

func setup(duo:bool)->void:
	kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
	var data:=audit()
	banks=[{},{}]
	for c in regions[1]:
		if c.x*GRID<=-.59:banks[0][c]=true
		if c.x*GRID>=.59:banks[1][c]=true
	check(data.missing.is_empty() and data.overlaps.is_empty() and data.preparation==18 and data.pass==10 and data.top==8,"all real targets, user-positioned lower board and corner table, rice line unchanged")
	check(kitchen.state.rules.auto_plates and kitchen.state.rules.plate_stock==3 and kitchen.state.rules.duration==180 and kitchen.state.rules.recipes.size()==5,"original early seafood auto plates and 5 recipes")
	for p in [Vector3(0,0,-1.18),Vector3(0,0,2.36),Vector3(0,0,4.13)]:check(kitchen.motion.support(p)==null,"unsupported original water")

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	if "--measure" in args:
		kitchen=load("res://levels/level_22/kitchen.tscn").instantiate()
		root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false);await physics_frame
		audit();kitchen.free();quit();return
	var paths:=Array(args).filter(func(x):return not x.begins_with("--"))
	directory=paths[0] if not paths.is_empty() else ""
	TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game);active_game=game;await process_frame
	game._show_map(true);await process_frame;game.page.park(Order.stop_for_id(21));game._select_level(21);game._start_shift(true)
	kitchen=game.kitchen;kitchen.set_physics_process(false);await physics_frame
	check(Order.stop_for_id(21)==24 and kitchen.stations.size()==20,"actual displayed25 entrance")
	await setup(true)
	guide("餐盘自动回收")
	# Real pool highlight and the same shared narrow rim opt-in as world24.
	kitchen.cooks[1].position=Vector3(-6.49,.025,-1.77)
	kitchen.cooks[1].face(Vector3.FORWARD);kitchen.focused[1]=kitchen.target_for(kitchen.cooks[1]);kitchen.refresh_world()
	check(kitchen.focused[1]==&"fish" and kitchen.stations[&"fish"].selection.mesh is ArrayMesh,"actual focused fish and narrow pool perimeter")
	await image_at("focus")
	if "--visual" not in args:
		# Actually create a cucumber-only plate while the first live ticket
		# requests fish. The controller must not imply this is a ready dish.
		await setup(false)
		await prepare_stock(1,&"cucumber")
		await route_use(&"plates",1)
		check(kitchen.state.held_item(1)==Item.CUCUMBER_PLATE and kitchen.state.matching_order(kitchen.state.held_item(1))<0,"actual wrong partial plate")
		check(String(kitchen.call("_sushi_tip",1))==tr("Stage plate · free hands to cook"),"unmatched plate may be safely staged")
		await route_use(&"assembly",1)
		check(kitchen.state.slots[&"assembly"].item==Item.CUCUMBER_PLATE,"wrong plate conserved on real table")
	for duo in [false,true]:
		if "--visual" in args and not duo:continue
		await setup(duo)
		var count:=5 if "--visual" in args else 10
		for i in count:
			var recipe:=next_recipe()
			while recipe<0 and kitchen.state.elapsed<150:
				kitchen.advance_work(.25,{});recipe=next_recipe()
			if recipe<0 or kitchen.state.elapsed>150:break
			await meal(recipe,duo,i)
			if i==0:active_game._refresh_hud();await image_at("sashimi")
			if i==2:active_game._refresh_hud();await image_at("sushi")
			if i==3:active_game._refresh_hud();await image_at("deluxe")
			if failures>0:break
		print("SUSHI SERVICE duo ",duo," served ",kitchen.state.served," clean ",kitchen.state.clean_plates," score ",kitchen.state.score," elapsed ",kitchen.state.elapsed," crossings ",crossings," throws ",throws)
		check(kitchen.state.served>=3 and kitchen.state.clean_plates==3,"original minimum and real auto stock")
		if "--visual" not in args:
			if kitchen.state.phase!=State.Phase.FINISHED:kitchen.advance_work(maxf(0,kitchen.state.rules.duration-kitchen.state.elapsed)+.01,{})
			check(kitchen.state.stars()>=1,"original scoring threshold")
			print("SUSHI FINAL duo ",duo," score ",kitchen.state.score," stars ",kitchen.state.stars())
		if failures>0:break
	print("WORLD25 PIPELINE ",checks," checks ",failures," failures; crossings ",crossings," throws ",throws)
	game.queue_free();await process_frame;quit(int(failures>0))
