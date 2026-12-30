extends "res://tests/world25_harbor_pipeline.gd"
const HOT := [&"steam",&"soup",&"grill",&"grill_2"]
const SOURCES := [&"catch_lobster",&"catch_clam",&"scallop",&"squid"]
const RAW := [Item.LOBSTER_RAW,Item.CLAM_RAW,Item.SCALLOP_RAW,Item.CUT_SQUID]
const DISH := [Item.STEAMED_LOBSTER_DISH,Item.CLAM_SOUP_DISH,Item.GARLIC_SCALLOPS_DISH,Item.GRILLED_SQUID_DISH]
const COOKED := [Item.HOT_STEAMED_LOBSTER,Item.HOT_CLAM_SOUP,Item.HOT_GARLIC_SCALLOPS,Item.HOT_GRILLED_SQUID]
var sections:Array[Dictionary]=[]
var hot_bridges:=0
var hot_game:Game
var visual_dir:=""
func hot_audit()->Dictionary:
	regions[1]=grid_region(kitchen.spawns[1].position)
	collect_approaches(1)
	var missing:Array=[]
	for id in kitchen.stations:
		if approaches[id].is_empty():missing.append(id)
	var loops:Array=[]
	for id in HOT:loops.append(chain_steps([id,&"plates",id,&"hatch"]))
	var prep:Array=[]
	for r in [[&"catch_lobster",&"rinse",&"steam"],[&"catch_clam",&"rinse",&"soup"],[&"scallop",&"grill"],[&"squid",&"prep",&"grill_2"]]:
		prep.append(chain_steps(r))
	print("HOT AUDIT cells ",regions[1].size()," stations ",kitchen.stations.size()," missing ",missing," loops ",loops," prep ",prep)
	return {"missing":missing,"loops":loops,"prep":prep}
func sector(p:Vector3)->int:
	return 0 if p.x< -1.77 else (2 if p.x>4.13 else 1)

func set_sections()->void:
	sections=[{}, {}, {}]
	for cell:Vector2i in regions[1]:
		var at:=Vector3(cell.x*GRID,.025,cell.y*GRID)
		sections[sector(at)][cell]=true

func walk_section(actor:int,at:Vector3)->bool:
	var chef=kitchen.cooks[actor];var from:Vector3=chef.position
	if sector(from)!=sector(at):return false
	var region:=sections[sector(at)];var seed:=nearest(from,region);var to:=nearest(at,region)
	var cost:=distances({seed:0},region)
	if not cost.has(to) or not safe_at(at):return false
	if kitchen.co_op and at.distance_to(kitchen.cooks[3-actor].position)<.61:return false
	chef.position=at;chef.velocity=Vector3.ZERO
	kitchen.advance_work(maxf(.10,(cost[to]*GRID+from.distance_to(Vector3(seed.x*GRID,.025,seed.y*GRID)))/4.7),{})
	return true

func bridge_to(actor:int,wanted:int)->bool:
	while sector(kitchen.cooks[actor].position)!=wanted:
		var from:=sector(kitchen.cooks[actor].position);var sign:=1 if wanted>from else -1
		var pair:=mini(from,from+sign);var left:float=-2.95 if pair==0 else 2.95;var right:float=-.59 if pair==0 else 5.31
		var z:float=-.59 if pair==0 else .59
		var start:=Vector3(left if sign>0 else right,.025,z)
		var target:=Vector3(right if sign>0 else left,.025,z)
		if kitchen.co_op:
			var other=kitchen.cooks[3-actor]
			if other.position.distance_to(target)<.8:
				var park:=Vector3(target.x,.025,target.z+1.18 if pair==0 else target.z-1.18)
				if not walk_section(3-actor,park):park=Vector3(target.x+sign*.59,.025,target.z-1.18)
				check(walk_section(3-actor,park) or other.position.distance_to(target)>.8,"other chef clears physical bridge")
		if not walk_section(actor,start):check(false,"actual safe bridge approach P%d %s"%[actor,start]);return false
		var chef=kitchen.cooks[actor];var held:=kitchen.state.held_item(actor)
		var arrived:=false
		for frame in 100:
			kitchen.drive_actor(actor,Vector2(sign,0),1.0/60.0);kitchen.advance_work(1.0/60.0,{})
			if frame%6==0:await physics_frame
			if kitchen.fallen(actor):break
			if absf(chef.position.x-target.x)<.15 or (chef.position.x-target.x)*sign>=0.0:arrived=true;break
		chef.velocity=Vector3.ZERO
		check(arrived and not kitchen.fallen(actor) and kitchen.state.held_item(actor)==held,"actual uninterrupted bridge keeps ingredients")
		if not arrived:return false
		hot_bridges+=1
	return true

func hot_use(id:StringName,actor:int,hold:=0.0)->bool:
	var station=kitchen.stations[id];var chef=kitchen.cooks[actor]
	# Select among actual interaction positions; a station is never assumed
	# to be approachable from the authored center on a narrow pier.
	var candidates:Array=approaches[id].duplicate()
	var preferred:=sector(station.position)
	if not await bridge_to(actor,preferred):return false
	var region:=sections[preferred];var seed:=nearest(chef.position,region);var costs:=distances({seed:0},region)
	candidates.sort_custom(func(a,b):return costs.get(a,100000)<costs.get(b,100000))
	var old:Vector3=chef.position
	for c in candidates:
		if not costs.has(c):continue
		var pos:=Vector3(c.x*GRID,.025,c.y*GRID)
		if kitchen.co_op and pos.distance_to(kitchen.cooks[3-actor].position)<.61:continue
		chef.position=pos;chef.velocity=Vector3.ZERO;chef.face((station.position-pos).slide(Vector3.UP).normalized())
		if kitchen.target_for(chef)!=id or not kitchen.state.can_use(actor,id):continue
		kitchen.advance_work(maxf(.10,(costs[c]*GRID+old.distance_to(Vector3(seed.x*GRID,.025,seed.y*GRID)))/4.7),{})
		if not kitchen.try_interact(actor,id):continue
		if hold>0:kitchen.advance_work(hold+.015,{actor:id})
		kitchen.refresh_world();check(true,"actual action "+String(id));return true
	chef.position=old
	check(false,"unusable actual station %s held %d P%d"%[id,kitchen.state.held_item(actor),actor]);return false

func assert_tip(actor:int,token:String)->void:
	var tip:String=kitchen.call("_hot_tip",actor)
	check(tip.contains(token),"real phase cue %s actual %s"%[token,tip])

func prepare_hot(recipe:int,actor:int)->void:
	await hot_use(SOURCES[recipe],actor)
	if recipe<=1:
		check(State.RINSE_MAP.has(kitchen.state.held_item(actor)),"real dirty catch")
		check(not kitchen.state.can_use(actor,HOT[recipe]),"dirty catch cannot bypass rinse")
		assert_tip(actor,"清洗")
		await hot_use(&"rinse",actor);await hot_use(&"rinse",actor,State.RINSE_TIME);await hot_use(&"rinse",actor)
	elif recipe==3:
		check(not kitchen.state.can_use(actor,&"grill_2"),"whole squid requires cut")
		assert_tip(actor,"先切")
		await hot_use(&"prep",actor,kitchen.state.rules.chop_time);await hot_use(&"prep",actor)
	check(kitchen.state.held_item(actor)==RAW[recipe],"canonical real prepared seafood")
	assert_tip(actor,["蒸","汤","烤盘","烤盘"][recipe])

func hot_meal(recipe:int,duo:bool)->void:
	var cook:=2 if duo else 1
	await prepare_hot(recipe,1)
	if duo:
		await hot_use(&"bench_4",1)
		check(kitchen.state.slots[&"bench_4"].item==RAW[recipe],"actual shared staging")
		await bridge_to(1,0)
		await hot_use(&"bench_4",2)
		check(kitchen.state.held_item(2)==RAW[recipe],"actual handoff no duplicate")
	await hot_use(HOT[recipe],cook)
	check(kitchen.state.slots[HOT[recipe]].item==RAW[recipe],"actual proper appliance")
	if duo:await bridge_to(1,0)
	await hot_use(&"plates",cook)
	check(kitchen.state.held_item(cook)==Item.PLATE,"real finite plate")
	var slot:State.Slot=kitchen.state.slots[HOT[recipe]]
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(slot)-slot.timer)+.025,{})
	kitchen.refresh_world()
	check(slot.item==COOKED[recipe],"exact shared cooked item")
	assert_tip(cook,"先装盘")
	await hot_use(HOT[recipe],cook)
	check(kitchen.state.held_item(cook)==DISH[recipe],"canonical plated dish")
	assert_tip(cook,"出餐")
	await hot_use(&"hatch",cook)
	check(kitchen.state.held_item(cook)==Item.EMPTY and kitchen.state.clean_plates==4 and kitchen.state.awaiting_pickup==0 and kitchen.state.plates_washed==0,"original auto return all four")
	print("HOT MEAL ",recipe," duo ",duo," served ",kitchen.state.served," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score)

func hot_priority_and_recovery()->void:
	await hot_setup(false)
	await prepare_hot(0,1);await hot_use(&"steam",1)
	await prepare_hot(1,1);await hot_use(&"soup",1)
	var a:State.Slot=kitchen.state.slots[&"steam"]
	var b:State.Slot=kitchen.state.slots[&"soup"]
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(b)-b.timer)+.025,{})
	check(a.item==COOKED[0] and b.item==COOKED[1],"two actual heat appliances ready at different clocks")
	await hot_use(&"plates",1)
	assert_tip(1,"蒸笼")
	check(await hot_use(&"steam",1),"save actual older steamer")
	await hot_use(&"hatch",1)
	check(kitchen.state.served==1,"older lobster actual serve")
	# Leave soup until actual burn; the other appliance was freed by
	# plating. Discard the real burnt food, then cook the same clam again.
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(b)+kitchen.state.rules.burn_grace-b.timer)+.04,{})
	check(b.item==Item.BURNT,"real soup burns on canonical clock")
	assert_tip(1,"焦海鲜")
	await hot_use(&"soup",1)
	check(kitchen.state.held_item(1)==Item.BURNT,"real burnt item removed")
	assert_tip(1,"丢弃")
	await hot_use(&"waste",1)
	check(kitchen.state.held_item(1)==Item.EMPTY and b.item==Item.EMPTY,"same cooker free, no phantom food")
	await prepare_hot(1,1);await hot_use(&"soup",1);await hot_use(&"plates",1)
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(b)-b.timer)+.025,{})
	await hot_use(&"soup",1);check(kitchen.state.held_item(1)==DISH[1],"same soup kettle reused")
	await hot_use(&"hatch",1);check(kitchen.state.served==2 and kitchen.state.clean_plates==4,"recovered original clam ticket and auto plate")
	print("HOT PRIORITY/RECOVERY real two appliances and discarded soup, served ",kitchen.state.served)
func hot_setup(duo:bool)->void:
	kitchen.start_shift(duo);kitchen.set_physics_process(false);await physics_frame
	var info:=hot_audit();check(info.missing.is_empty() and kitchen.stations.size()==23,"original stations and two requested counters")
	set_sections()

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	TranslationServer.set_locale("zh_CN")
	if "--measure" in args:
		kitchen=load("res://levels/level_23/kitchen.tscn").instantiate()
		root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false);await physics_frame
		var info:=hot_audit();check(info.missing.is_empty() and kitchen.stations.size()==23,"all original stations and both additional counters")
		kitchen.free();quit(int(failures>0));return
	if not args.is_empty() and not args[0].begins_with("--"):visual_dir=args[0]
	hot_game=load("res://game/game.tscn").instantiate();hot_game.campaign_path="";hot_game.audio.silent=true;root.add_child(hot_game);await process_frame
	hot_game._show_map(true);await process_frame;hot_game.page.park(25);hot_game._select_level(22);hot_game._start_shift(true)
	kitchen=hot_game.kitchen
	await hot_setup(true)
	report_tip(hot_game,"自动回盘")
	kitchen.cooks[1].position=Vector3(-7.08,.025,-.59);kitchen.cooks[1].face(Vector3.FORWARD);kitchen.focused[1]=kitchen.target_for(kitchen.cooks[1]);kitchen.refresh_world()
	check(kitchen.focused[1]==&"catch_lobster" and kitchen.stations[&"catch_lobster"].selection.mesh is ArrayMesh,"shared narrow focus on actual pool")
	await snap(visual_dir,"focus")
	if "--visual" not in args:await hot_priority_and_recovery()
	for duo in [false,true]:
		if "--visual" in args and not duo:continue
		await hot_setup(duo)
		var served_before:=0
		for i in (4 if "--visual" in args else 9):
			while kitchen.state.orders.is_empty() and kitchen.state.elapsed<160.0:kitchen.advance_work(.25,{})
			if kitchen.state.orders.is_empty() or kitchen.state.elapsed>160.0:break
			var recipe:int=kitchen.state.rules.recipes.find(kitchen.state.orders[0].recipe)
			await hot_meal(recipe,duo)
			check(kitchen.state.served>served_before,"real ticket satisfied")
			served_before=kitchen.state.served
			if i<4:hot_game._refresh_hud();await snap(visual_dir,"dish_%d"%i)
			if failures>0:break
		print("HOT SERVICE duo ",duo," served ",kitchen.state.served," score ",kitchen.state.score," elapsed ",kitchen.state.elapsed," bridges ",hot_bridges)
		check(kitchen.state.served>=3 and kitchen.state.clean_plates==4,"original minimum and four plates")
		if "--visual" not in args:
			if kitchen.state.phase!=State.Phase.FINISHED:kitchen.advance_work(maxf(0,kitchen.state.rules.duration-kitchen.state.elapsed)+.01,{})
			check(kitchen.state.stars()>=1,"actual scoring")
			print("HOT FINAL duo ",duo," score ",kitchen.state.score," stars ",kitchen.state.stars())
		if failures>0:break
	print("WORLD26 HOT PIPELINE ",checks," checks ",failures," failures; bridges ",hot_bridges)
	hot_game.queue_free();await process_frame;quit(int(failures>0))
