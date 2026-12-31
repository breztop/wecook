extends "res://tests/world46_divider_lan.gd"
const LEVEL := 47

func dispatch(entry:StringName, prefix:String, item:int)->bool:
	if not await auto_target(entry):return false
	await action()
	# A real conveyor tick can move the item before a peer samples the
	# entry. Still require empty sender and the actual item on that lane.
	var delivered:=await until_done(func():
		if room.state.held_item(actor)!=Item.EMPTY:return false
		for i in 5:
			if room.state.slots[StringName(prefix+str(i))].item==item:return true
		return room.state.held_item(3-actor)==item)
	var cargo:Array=[]
	for i in 5:cargo.append(room.state.slots[StringName(prefix+str(i))].item)
	print("WORLD48 dispatch ",actor," ",entry," item ",item," hand ",room.state.held_item(actor)," lane ",cargo," peer ",room.state.held_item(3-actor))
	return delivered

func host_flow()->void:
	if not require(await chop(&"fish",Item.FISH,Item.CUT_FISH),"west cook prepares real fish"):return
	if not require(await dispatch(&"out_0","out_",Item.CUT_FISH),"west dispatch deposits fish"):return
	if not require(await go(Vector2i(-10,0)),"west cook clears dispatch lane"):return
	if not require(await until_done(func():return room.state.slots[&"ret_0"].item==Item.DIRTY_PLATES,90000),"return belt brings actual dirty plate"):return
	if not require(await auto_take(&"ret_0",Item.DIRTY_PLATES) and await auto_target(&"sink"),"west cook retrieves dirty plate and reaches sink"):return
	await action()
	if not require(await until_done(func():return room.state.in_sink==1),"dirty plate deposited"):return
	await action(room.state.rules.wash_time+.45)
	if not require(await until_done(func():return room.state.plates_washed==1),"plate genuinely washed"):return
	if not require(await auto_take(&"drain",Item.PLATE) and await dispatch(&"out_0","out_",Item.PLATE),"west sends clean plate back to service"):return

func guest_flow()->void:
	if not require(await until_done(func():return room.state.slots[&"out_4"].item==Item.CUT_FISH,60000),"guest sees prepared fish at east dispatch"):return
	if not require(await auto_take(&"out_4",Item.CUT_FISH) and await put(&"steam",Item.CUT_FISH),"east cook loads actual steamer"):return
	if not require(await auto_take(&"plates",Item.PLATE),"east cook takes finite plate"):return
	if not require(await until_done(func():return room.state.slots[&"steam"].item==Item.HOT_STEAMED_FISH,20000),"fish steamed"):return
	if not require(await auto_take(&"steam",Item.STEAMED_FISH_DISH) and await auto_target(&"hatch"),"east cook plates and reaches service"):return
	await action()
	if not require(await until_done(func():return room.state.served==1),"real delivery"):return
	if not require(await auto_take(&"returns",Item.DIRTY_PLATES) and await dispatch(&"ret_4","ret_",Item.DIRTY_PLATES),"east cook returns actual dish via reverse belt"):return
	if not require(await until_done(func():return room.state.slots[&"out_4"].item==Item.PLATE,60000),"east sees clean plate recirculate"):return
	if not require(await auto_take(&"out_4",Item.PLATE) and await auto_target(&"plates"),"east retrieves returned clean plate"):return
	await action()
	if not require(await until_done(func():return room.state.rack_count(room.state.slots[&"plates"])==4),"clean plate rack replenished"):return

func run()->void:
	var args:=OS.get_cmdline_user_args()
	root.size=Vector2i(1280,720)
	if not await start_lan_level(LEVEL,15000,true,150.,"world48 watchdog"):return
	build_safe()
	if not require(game._level_index==LEVEL and Order.display_number(LEVEL)==48 and room.scene_file_path=="res://levels/level_48/kitchen.tscn" and room.networked and room.state.rules.plate_stock==4 and motion.tracks.size()==2,"formal new display48 and two lanes"):return
	if actor==1:await host_flow()
	else:await guest_flow()
	if failures>0:return
	if not require(await until_done(func():return room.state.served==1 and room.state.plates_washed==1 and room.state.clean_plates==4 and room.state.rack_count(room.state.slots[&"plates"])==4,60000),"both clients agree meal, wash and finite stock"):return
	print("WORLD48 LAN ",args[0]," served ",room.state.served," washed ",room.state.plates_washed," clean ",room.state.clean_plates," elapsed ",room.state.elapsed," failures ",failures)
	await return_lan_map(LEVEL,1.)
	await close_lan_game(0.,1,.25)
