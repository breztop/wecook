extends "res://tests/red_wall_flow.gd"

const LEVEL := 47
const Order := preload("res://levels/world_order.gd")
const Audit := preload("res://tests/support/fixture_footprint.gd")

func belt_move(entry:StringName, exit:StringName, source:int, receiver:int, item:int)->void:
	use_connected(entry, source)
	check(kitchen.state.held_item(source)==Item.EMPTY,"belt accepts dispatched item")
	kitchen.advance_work(1.35*5+.01,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[exit].item==item,"correct directional belt output")
	use_connected(exit, receiver)
	check(kitchen.state.held_item(receiver)==item,"receiver takes actual dispatch")

func wash_one()->void:
	use_connected(&"returns",2)
	belt_move(&"ret_4",&"ret_0",2,1,Item.DIRTY_PLATES)
	use_connected(&"sink",1)
	use_connected(&"sink",1,kitchen.state.rules.wash_time)
	check(kitchen.state.plates_washed==kitchen.state.served,"reverse lane restores finite dirty plate")
	check(kitchen.state.clean_plates==4,"all clean plates conserved")
	use_connected(&"drain",1)
	belt_move(&"out_0",&"out_4",1,2,Item.PLATE)
	use_connected(&"plates",2)
	check(kitchen.state.rack_count(kitchen.state.slots[&"plates"])==4,"clean plate returned east to the actual rack")

func _run()->void:
	root.size=Vector2i(1280,720)
	check(Order.display_number(LEVEL)==48 and Order.physical_stop(47)==44,"stable display and physical identity")
	kitchen=load(Catalog.folder(LEVEL)+"kitchen.tscn").instantiate()
	root.add_child(kitchen)
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	for actor in [1,2]:regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
	var boxes:Array=[]
	for station in kitchen.stations.values():
		var footprint:=Audit.scan(station)
		check(footprint.complete,"full fixture shape coverage "+station.station_id)
		boxes.append_array(footprint.boxes)
	check(boxes.size()==kitchen.stations.size(),"all stations and drain have real collision")
	check(Audit.overlaps(boxes).solid.is_empty(),"no real fixture collision overlap")
	var west:=targets_for(1);var east:=targets_for(2)
	check(regions[1]==regions[2],"both cooks can traverse kitchen when necessary")
	kitchen.set_view(0);kitchen.set_zoom(3)
	for id in kitchen.stations:
		check(west.has(id) and east.has(id),"both cooks can target "+id)
		check(root.get_visible_rect().grow(-12).has_point(kitchen.camera.unproject_position(kitchen.stations[id].item_view.global_position)),"overview "+id)
	check(kitchen.motion.tracks.size()==2 and kitchen.motion.tracks[0].size()==5 and kitchen.motion.tracks[1].size()==5,"two independent opposite lanes")
	# Actual movement around either belt must remain possible in solo play.
	kitchen.start_shift(false);kitchen.set_physics_process(false)
	kitchen.cooks[1].position=Vector3(-5.9,.025,-3.54)
	check(await walk_to(1,func():return Vector3(5.9,0,-3.54),5.),"solo crosses north transport aisle")
	kitchen.cooks[1].position=Vector3(5.9,.025,3.54)
	check(await walk_to(1,func():return Vector3(-5.9,0,3.54),5.),"solo crosses south transport aisle")
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	check_belts()
	# The two lanes can simultaneously carry opposing traffic.
	kitchen.state.slots[&"out_0"].item=Item.CUT_FISH
	kitchen.state.slots[&"ret_4"].item=Item.BOWL
	kitchen.advance_work(1.36,{})
	check(kitchen.state.slots[&"out_1"].item==Item.CUT_FISH and kitchen.state.slots[&"ret_3"].item==Item.BOWL,"simultaneous opposite flows")
	kitchen.start_shift(true);kitchen.set_physics_process(false)
	chop(&"fish",&"prep",1)
	belt_move(&"out_0",&"out_4",1,2,Item.CUT_FISH)
	use_connected(&"steam",2)
	kitchen.advance_work(kitchen.state.rules.steam_time+.01,{});kitchen.refresh_world()
	use_connected(&"plates",2);use_connected(&"steam",2)
	check(kitchen.state.held_item(2)==Item.STEAMED_FISH_DISH,"fish plated via shared cooking")
	use_connected(&"hatch",2)
	check(kitchen.state.served==1,"fish delivered")
	wash_one()
	var stocks:=[&"beef",&"carrot",&"shrimp"]
	var raw:=[Item.RAW_BEEF_DUMPLINGS,Item.RAW_CARROT_DUMPLINGS,Item.RAW_SHRIMP_DUMPLINGS]
	var dishes:=[Item.BEEF_DUMPLINGS_DISH,Item.CARROT_DUMPLINGS_DISH,Item.SHRIMP_DUMPLINGS_DISH]
	for i in 3:
		kitchen.advance_work(maxf(0,20*(i+1)-kitchen.state.elapsed+.01),{})
		use_connected(&"flour",1);use_connected(&"mixer",1)
		chop(stocks[i],&"prep",1);use_connected(&"mixer",1)
		kitchen.advance_work(kitchen.state.rules.mix_time+.01,{});kitchen.refresh_world()
		use_connected(&"mixer",1)
		belt_move(&"out_0",&"out_4",1,2,raw[i])
		use_connected(&"steam",2)
		belt_move(&"ret_4",&"ret_0",2,1,Item.BOWL)
		use_connected(&"mixer",1)
		kitchen.advance_work(kitchen.state.rules.steam_time+.01,{});kitchen.refresh_world()
		use_connected(&"plates",2);use_connected(&"steam",2)
		check(kitchen.state.held_item(2)==dishes[i],"actual dumpling plated")
		use_connected(&"hatch",2)
		check(kitchen.state.served==i+2,"actual ticket served")
		wash_one()
	kitchen.advance_work(maxf(0,85.-kitchen.state.elapsed+.01),{})
	chop(&"fish",&"prep",1)
	belt_move(&"out_0",&"out_4",1,2,Item.CUT_FISH)
	use_connected(&"steam",2)
	kitchen.advance_work(kitchen.state.rules.steam_time+.01,{});kitchen.refresh_world()
	use_connected(&"plates",2);use_connected(&"steam",2);use_connected(&"hatch",2)
	check(kitchen.state.served==kitchen.state.rules.minimum_deliveries,"five actual dishes satisfy minimum delivery count")
	wash_one()
	print("WORLD48_DISPATCH ",checks," checks ",failures," failures; served=",kitchen.state.served," washed=",kitchen.state.plates_washed)
	kitchen.free();quit(int(failures>0))
