extends "res://tests/lan_flow.gd"

const Duel := preload("res://modes/versus/mode.gd")
const Match := Duel.Match


func _sashimi_feedback(token:String)->void:
	game._refresh_hud()
	var panel:Control=game.hud.bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	_check(panel.visible and label.text.contains(token),"real LAN sashimi feedback "+token)
	_check(not panel.get_global_rect().intersects(game.hud.players[0].get_global_rect()),"LAN feedback clear of held item")


# Real keyboard route and regular press (touch in --touch) over the
# service-side staging counters. The second cooked plate is retrieved
# with an actual empty-plate exchange, preserving the spare container.
func _make_staged_sashimi(recipe:int)->void:
	var fish:=recipe==0
	var stock:=&"fish" if fish else &"shrimp"
	var board:=&"prep" if fish else &"prep_3"
	var surface:=&"work_8" if fish else &"work_11"
	var dish:=State.Item.FISH_PLATE if fish else State.Item.SHRIMP_PLATE
	var title:="Fish sashimi" if fish else "Shrimp sashimi"
	if fish:
		# Both real auto-return plates are staged as blanks, so the rack
		# is genuinely empty. Recover one and finish the actual cut board.
		await _sushi_visit(&"plates");await _sushi_visit(&"work_8")
		await _sushi_visit(&"plates");await _sushi_visit(&"work_11")
		_check(kitchen.state.clean_plates==0 and kitchen.state.slots[&"work_8"].item==State.Item.PLATE and kitchen.state.slots[&"work_11"].item==State.Item.PLATE,"both actual staged blank plates")
		await _sushi_visit(stock)
		await _sushi_visit(board,ceili(kitchen.state.rules.chop_time*60)+6)
		_sashimi_feedback(tr("Take staged clean plate"))
		await _sushi_visit(surface)
		_sashimi_feedback(tr("Plate sliced fish"))
		_check(kitchen.state.resolve_hand_plan(1,board).y==State.FoodOp.COMBINE_HAND,"real clean plate onto cut board")
		await _sushi_visit(board)
		_check(kitchen.state.held_item(1)==dish,"actual fish made from board")
		await _sushi_visit(surface)
	else:
		# The first served plate returned to the rack; leave it there.
		# Combine shrimp straight onto the other real blank still staged
		# on the counter. Do not repeat the old extra swap route during
		# a timed ticket: the original 8/32 window must remain meaningful.
		_check(kitchen.state.clean_plates==1 and kitchen.state.slots[surface].item==State.Item.PLATE,"real spare counter plate and one automatically returned plate")
		await _sushi_visit(stock)
		await _sushi_visit(board,ceili(kitchen.state.rules.chop_time*60)+6)
		await _use(board,1,driver)
		_sashimi_feedback(tr("Use staged clean plate"))
		_check(kitchen.state.resolve_hand_plan(1,surface).y==State.FoodOp.COMBINE_SURFACE,"actual sliced shrimp onto counter plate")
		await _sushi_visit(surface)
	_check(kitchen.state.held_item(1)==State.Item.EMPTY and kitchen.state.slots[surface].item==dish,"actual staged plate")
	_sashimi_feedback(tr("Take staged %s")%tr(title))
	await _sushi_visit(surface)
	_check(kitchen.state.held_item(1)==dish and kitchen.state.slots[surface].item==State.Item.EMPTY,"actual staged dish recovered without loss")
	_sashimi_feedback(tr("Serve the finished dish"))
	await _sushi_visit(&"hatch" if fish else &"hatch_2")
	if not fish:
		_check(kitchen.state.clean_plates==2 and kitchen.state.food_discarded==0,"actual automatic plates restored, no waste")
	print("SASHIMI PREP LAN ",title," score ",kitchen.state.score," elapsed ",kitchen.state.elapsed)


func _heat_ledger(token:String="") -> void:
	game._refresh_hud()
	var panel:Control=game.hud.bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	var expected:=tr("Clean %d/%d · Return %d · Sink %d")%[kitchen.state.clean_plates,kitchen.state.rules.plate_stock,kitchen.state.awaiting_pickup,kitchen.state.in_sink]
	_check(panel.visible and label.text.begins_with(expected),"real LAN local plate counts")
	_check(not panel.get_global_rect().intersects(game.hud.players[0].get_global_rect()),"LAN plate feedback clear of held item")
	if not token.is_empty():_check(label.text.contains(tr(token)),"LAN plate action "+token)
	var names:=[tr("N pot"),tr("W pot"),tr("E pot")]
	var ids:=[&"stove",&"stove_2",&"stove_3"]
	for i in ids.size():
		var slot:State.Slot=kitchen.state.slots[ids[i]]
		var summary: String
		match slot.item:
			State.Item.POT:summary=tr("idle")
			State.Item.POT_RAW:summary=tr("cook %ds")%maxi(0,ceili(kitchen.state.heat_time(slot)-slot.timer))
			State.Item.POT_READY:summary=tr("hot %ds")%maxi(0,ceili(kitchen.state.heat_time(slot)+kitchen.state.rules.burn_grace-slot.timer))
			State.Item.POT_BURNT:summary=tr("burnt")
			_:summary=tr("off")
		_check(label.text.contains(names[i]+" "+summary),"real LAN local rice timer "+str(ids[i]))


func _fry_feedback(token:String)->void:
	game._refresh_hud()
	var panel:Control=game.hud.bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	_check(panel.visible and label.text.contains(tr(token)),"true LAN fryer feedback "+token)
	_check(not panel.get_global_rect().intersects(game.hud.players[0].get_global_rect()),"LAN fryer feedback clear of hand")


func _bao_feedback(token:String="")->void:
	game._refresh_hud()
	var panel:Control=game.hud.bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	_check(panel.visible and not panel.get_global_rect().intersects(game.hud.players[0].get_global_rect()),"real LAN bao feedback clear of held item")
	if not token.is_empty():_check(label.text.contains(token),"real LAN bao feedback "+token)
	var proof:=PackedStringArray()
	var steam:=PackedStringArray()
	for id in [&"proof1",&"proof2"]:
		var slot:State.Slot=kitchen.state.slots[id]
		match slot.item:
			State.Item.BAO_KNEADED:proof.append(tr("proof %ds")%maxi(0,ceili(State.BAO_PROOF_TIME-slot.timer)))
			State.Item.BAO_PROOFED:proof.append(tr("risen"))
			_:proof.append(tr("idle"))
	for id in [&"steam",&"steam_2"]:
		var slot:State.Slot=kitchen.state.slots[id]
		if slot.item in State.BAO_RAW:
			steam.append(tr("steam %ds")%maxi(0,ceili(kitchen.state.heat_time(slot)-slot.timer)))
		elif slot.item in State.BAO_HOT:
			steam.append(tr("ready %ds left")%maxi(0,ceili(kitchen.state.heat_time(slot)+kitchen.state.rules.burn_grace-slot.timer)))
		elif slot.item in State.BURNT:steam.append(tr("burnt"))
		else:steam.append(tr("idle"))
	_check(label.text.contains(tr("Proof 1 %s · 2 %s")%[proof[0],proof[1]]) and label.text.contains(tr("Steam 1 %s · 2 %s")%[steam[0],steam[1]]),"real LAN two proof and steam clocks")


func _pizza_feedback(token:String="")->void:
	game._refresh_hud()
	var panel:Control=game.hud.bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	var expected:=tr("Clean %d/%d · Return %d · Sink %d")%[kitchen.state.clean_plates,kitchen.state.rules.plate_stock,kitchen.state.awaiting_pickup,kitchen.state.in_sink]
	_check(panel.visible and label.text.begins_with(expected) and not panel.get_global_rect().intersects(game.hud.players[0].get_global_rect()),"actual LAN pizza inventory and HUD")
	if not token.is_empty():_check(label.text.contains(token),"actual pizza advice "+token)
	var ovens:=PackedStringArray()
	for id in [&"oven",&"oven_2"]:
		var slot:State.Slot=kitchen.state.slots[id]
		if slot.item==State.Item.TRAY_0:ovens.append(tr("tray inside"))
		elif slot.item==State.Item.BURNT_TRAY:ovens.append(tr("burnt"))
		elif slot.item in [State.Item.BASE_7,State.Item.BASE_15,State.Item.BASE_23]:
			ovens.append(tr("bake %ds")%maxi(0,ceili(kitchen.state.heat_time(slot)-slot.timer)))
		elif slot.item in [State.Item.HOT_PIZZA,State.Item.HOT_SALAMI_PIZZA,State.Item.HOT_CHICKEN_PIZZA]:
			ovens.append(tr("ready %ds left")%maxi(0,ceili(kitchen.state.heat_time(slot)+kitchen.state.rules.burn_grace-slot.timer)))
		else:ovens.append(tr("idle"))
	_check(label.text.contains(tr("Oven 1 %s · 2 %s")%[ovens[0],ovens[1]]),"actual LAN two oven clocks")


func _make_pizza(recipe:int)->void:
	var tray:=&"tray_2" if recipe==1 else &"tray"
	var oven:=&"oven_2" if recipe==1 else &"oven"
	var extra:=&"sausage" if recipe==1 else &"chicken" if recipe==2 else &""
	var toppings:=[&"dough",&"tomato",&"cheese"] if recipe in [0,1] else [extra,&"cheese",&"dough",&"tomato"]
	var surface:=tray
	for stock in toppings:
		if recipe==1 and stock==&"cheese":
			# Actual partial tray is moved off holder; canonical counter
			# assembly must still advertise the same legal topping action.
			await _sushi_visit(tray)
			await _sushi_visit(&"bench_3")
			surface=&"bench_3"
		var board:=&"prep_2" if stock in [&"sausage",&"chicken"] else &"prep"
		await _sushi_visit(stock)
		await _sushi_visit(board,ceili(kitchen.state.rules.chop_time*60)+6)
		await _use(board,1,driver)
		_pizza_feedback(tr("Add topping to tray"))
		await _sushi_visit(surface)
	if recipe==1:
		await _sushi_visit(&"sausage")
		await _sushi_visit(&"prep_2",ceili(kitchen.state.rules.chop_time*60)+6)
		await _sushi_visit(surface)
		_check(kitchen.state.held_item(1)==State.Item.BASE_7 and kitchen.state.resolve_hand_plan(1,&"prep_2").y==State.FoodOp.JOIN_HAND,"actual held plain tray upgrades with prepared sausage")
		_pizza_feedback(tr("Add topping to tray"))
		await _sushi_visit(&"prep_2")
	else:await _sushi_visit(tray)
	_check(kitchen.state.held_item(1)==[State.Item.BASE_7,State.Item.BASE_15,State.Item.BASE_23][recipe],"real pizza assembled")
	_pizza_feedback(tr("Load a complete pizza tray"))
	if recipe==1:
		await _sushi_visit(&"bench_3")
		_check(kitchen.state.slots[&"bench_3"].item==State.Item.BASE_15,"real complete second tray safely staged")
		_pizza_feedback(tr("Take staged pizza tray"))
		await _sushi_visit(&"bench_3")
	await _sushi_visit(oven)
	_pizza_feedback()
	if recipe==0:
		# If the next ticket is released while the first pizza genuinely bakes,
		# the advice should reflect the uncovered meat recipe, not first pizza.
		while kitchen.state.elapsed<32.05 and kitchen.state.slots[oven].item==State.Item.BASE_7:await process_frame
		if kitchen.state.slots[oven].item==State.Item.BASE_7:
			_pizza_feedback(tr("Next tray: %s")%tr("Salami pizza"))
	await _sushi_visit(&"drain" if kitchen.state.drained_plates>0 else &"plates")
	while kitchen.state.slots[oven].item not in [State.Item.HOT_PIZZA,State.Item.HOT_SALAMI_PIZZA,State.Item.HOT_CHICKEN_PIZZA] and kitchen.state.phase==State.Phase.RUNNING:
		await process_frame
	_pizza_feedback(tr("Plate the baked pizza"))
	await _sushi_visit(oven)
	var dish:State.Item=[State.Item.PIZZA_DISH,State.Item.SALAMI_PIZZA_DISH,State.Item.CHICKEN_PIZZA_DISH][recipe]
	_check(kitchen.state.held_item(1)==dish and kitchen.state.slots[oven].item==State.Item.TRAY_0,"actual baked and plated pizza")
	if "--pizza-tray-reject" in OS.get_cmdline_user_args():
		var state:=kitchen.state
		await physics_frame
		_check(kitchen.target_for(kitchen.cooks[1])==oven and kitchen.focused.get(1)==oven and state.resolve_hand(1,oven)==State.HandAction.REJECT,"actual full dish cannot take spent tray")
		_check(state.action_hint(1,oven)=="Set down your held item first","actual spent oven rejection hint")
		game._refresh_hud()
		var label:Label=game.hud.players[0].get_node("InteractionHint")
		_check(label.tr(label.text)==tr("Set down your held item first"),"actual visible spent tray hint")
		if is_instance_valid(game.touch):
			game.touch.update_actions(kitchen,1)
			_check(not game.touch.available,"actual unavailable spent tray button")
		print("PIZZA LAN SPENT TRAY ",oven," hand ",state.held_item(1)," tray ",state.slots[oven].item," hint ",state.action_hint(1,oven)," elapsed ",state.elapsed)

	while kitchen.state.matching_order(dish)<0 and kitchen.state.phase==State.Phase.RUNNING:await process_frame
	_pizza_feedback(tr("Serve the finished dish"))
	if recipe==0:
		await _sushi_visit(&"bench")
		_check(kitchen.state.slots[&"bench"].item==dish,"real matching plated pizza safely staged")
		_pizza_feedback(tr("Take staged %s")%tr("Pizza"))
		await _sushi_visit(oven)
		await _sushi_visit(&"bench_2")
		_check(kitchen.state.slots[&"bench_2"].item==State.Item.TRAY_0,"real empty tray temporarily staged")
		await _sushi_visit(&"plates")
		_check(kitchen.state.resolve_hand(1,&"bench")==State.HandAction.PLATE_SWAP,"actual clean plate exchange for staged pizza")
		await _sushi_visit(&"bench")
		_pizza_feedback(tr("Serve the finished dish"))
		await _sushi_visit(&"hatch")
		await _sushi_visit(&"bench")
		_check(kitchen.state.resolve_hand(1,&"bench_2")==State.HandAction.REJECT and kitchen.state.resolve_hand(1,&"plates")==State.HandAction.RACK_TRANSFER,"actual staged tray needs free hands")
		_pizza_feedback(tr("Return clean plate"))
		await _sushi_visit(&"plates")
		_pizza_feedback(tr("Return tray from counter"))
		await _sushi_visit(&"bench_2")
	else:
		await _sushi_visit(&"hatch")
		await _sushi_visit(oven)
	_pizza_feedback(tr("Return the empty tray"))
	await _sushi_visit(tray)
	_check(kitchen.state.slots[tray].item==State.Item.TRAY_0 and kitchen.state.slots[oven].item==State.Item.EMPTY,"actual oven tray returned")
	print("PIZZA PIPELINE LAN dish ",recipe," served ",kitchen.state.served," score ",kitchen.state.score," elapsed ",kitchen.state.elapsed)


# Seafood floor pools span 2x2 tiles, so route along the clear main aisle
# and approach the actual reach footprint; never use the 1x1 grid shortcut.
func _sea_visit(id:StringName,hold:=0.0,expect_reject:=false)->void:
	var station=kitchen.stations[id]
	var signz:=1.0 if station.position.z<0 else -1.0
	var target:Vector3=station.position+Vector3(0,0,signz*(station.reach_size.y*.5+.43))
	var cook=kitchen.cooks[1]
	var north_lane:float=-1.20
	var south_lane:float=1.95
	var from_south:bool=cook.position.z>1.5
	var to_south:bool=station.position.z>1.5
	var start_lane:=south_lane if from_south else north_lane
	var end_lane:=south_lane if to_south else north_lane
	await _go(Vector2(cook.position.x,start_lane),1)
	if from_south!=to_south:
		# Cross west of the center clean rack; same-side travel does not
		# cross the rack or unnecessarily leave the current aisle.
		await _go(Vector2(2.95,start_lane),1)
		await _go(Vector2(2.95,end_lane),1)
	await _go(Vector2(target.x,end_lane),1)
	await _go(Vector2(target.x,target.z),1)
	if kitchen.focused.get(1)!=id:
		await _press(&"move_forward" if signz>0 else &"move_back",4)
	_check(kitchen.focused.get(1)==id,"seafood focus "+str(id))
	_check(not kitchen.fallen(1) and kitchen.flight._clear(cook.position),"seafood real supported walk")
	var slot=kitchen.state.slots[id]
	var hand:=kitchen.state.held_item(1)
	var item:int=slot.item
	var timer:float=slot.timer
	var washed_before:int=kitchen.state.plates_washed
	var plan:=kitchen.state.resolve_hand_plan(1,id)
	if expect_reject:
		_check(plan.x==State.HandAction.REJECT,"actual full seafood station rejects")
		if is_instance_valid(game.touch):
			game.touch.update_actions(kitchen,1)
			_check(not game.touch.available,"actual unavailable seafood touch")
		_press_station(true);await create_timer(.12).timeout;_press_station(false)
		await create_timer(.10).timeout
		_check(kitchen.state.held_item(1)==hand and slot.item==item and is_equal_approx(slot.timer,timer),"actual full surface input preserves food and work")
		print("SEAFOOD STORAGE LAN REJECT ",id," hand ",hand," item ",item," elapsed ",kitchen.state.elapsed)
		return
	var title:=""
	if id==&"rinse" and plan.x==State.HandAction.HOLD:title="Rinse now"
	elif slot.kind==State.Kind.STEAM and plan.y==State.FoodOp.LOAD_APPLIANCE:title="Steam now"
	elif slot.kind==State.Kind.STEAM and plan.y==State.FoodOp.PLATE_COOKED:title="Plate"
	elif plan.x==State.HandAction.PLATE_SWAP:title="Swap"
	if not title.is_empty():
		_check(kitchen.state.touch_action_label(1,id)==title,"canonical seafood label "+title)
		if is_instance_valid(game.touch):
			game.touch.update_actions(kitchen,1)
			_check(game.touch.available and game.touch._button_title(&"use_station")==tr(title),"visible actual seafood button "+title)
		print("SEAFOOD TOUCH ACTION ",title," elapsed ",kitchen.state.elapsed)
	_press_station(true)
	await create_timer(maxf(.12,hold+.12)).timeout
	_press_station(false)
	await create_timer(.10).timeout
	_check(kitchen.state.held_item(1)!=hand or slot.item!=item or slot.timer>timer+.01 or kitchen.state.plates_washed>washed_before,"seafood real action "+str(id))


func _sea_feedback(token:String="")->void:
	game._refresh_hud()
	var panel:Control=game.hud.bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	var expected:=tr("Clean %d/%d · Return %d · Sink %d")%[kitchen.state.clean_plates,kitchen.state.rules.plate_stock,kitchen.state.awaiting_pickup,kitchen.state.in_sink]
	_check(panel.visible and label.text.begins_with(expected) and not panel.get_global_rect().intersects(game.hud.players[0].get_global_rect()),"actual LAN seafood plate and two steamer HUD")
	if not token.is_empty():_check(label.text.contains(token),"actual seafood advice "+token)
	var status:=PackedStringArray()
	for id in [&"steam",&"steam_2"]:
		var slot:State.Slot=kitchen.state.slots[id]
		if slot.item in [State.Item.CUT_CRAB,State.Item.LOBSTER_RAW]:status.append(tr("steam %ds")%maxi(0,ceili(kitchen.state.heat_time(slot)-slot.timer)))
		elif slot.item in [State.Item.HOT_STEAMED_CRAB,State.Item.HOT_STEAMED_LOBSTER]:status.append(tr("ready %ds left")%maxi(0,ceili(kitchen.state.heat_time(slot)+kitchen.state.rules.burn_grace-slot.timer)))
		elif slot.item==State.Item.BURNT:status.append(tr("burnt"))
		else:status.append(tr("idle"))
	_check(label.text.contains(tr("Steam 1 %s · 2 %s")%[status[0],status[1]]),"real independent two steamer timers")


func _sea_load(crab:bool,id:StringName)->void:
	await _sea_visit(&"catch_crab" if crab else &"catch_lobster")
	_check(kitchen.state.held_item(1)==(State.Item.DIRTY_CRAB if crab else State.Item.DIRTY_LOBSTER),"actual catch dirty seafood")
	_sea_feedback(tr("Rinse seafood"))
	await _sea_visit(&"rinse")
	_sea_feedback(tr("Hold to rinse"))
	if crab:
		var basin:State.Slot=kitchen.state.slots[&"rinse"]
		var partial:float=basin.timer
		await create_timer(0.8).timeout
		_check(basin.item==State.Item.DIRTY_CRAB and is_equal_approx(basin.timer,partial),"real release does not rinse")
		_sea_feedback(tr("Hold to rinse"))
	await _sea_visit(&"rinse",State.RINSE_TIME)
	var hot_a:bool=kitchen.state.slots[&"steam"].item in [State.Item.HOT_STEAMED_CRAB,State.Item.HOT_STEAMED_LOBSTER]
	var hot_b:bool=kitchen.state.slots[&"steam_2"].item in [State.Item.HOT_STEAMED_CRAB,State.Item.HOT_STEAMED_LOBSTER]
	# Unlike the immediate local fixture actions, real walking can let
	# the first cooker become hot during the second rinse; hot rescue is
	# correctly advised ahead of taking the already-safe rinsed seafood.
	_sea_feedback(tr("Take plate for hot seafood") if hot_a or hot_b else tr("Take rinsed seafood"))
	await _sea_visit(&"rinse")
	_check(kitchen.state.held_item(1)==(State.Item.CRAB if crab else State.Item.LOBSTER_RAW),"actual clean seafood")
	if crab:
		_sea_feedback(tr("Chop the clean crab"))
		await _sea_visit(&"prep",0.8)
		var board:State.Slot=kitchen.state.slots[&"prep"]
		_check(board.item==State.Item.CRAB and board.timer>0.0,"actual partially chopped crab")
		_sea_feedback(tr("Finish chopping crab"))
		await _sea_visit(&"prep",kitchen.state.rules.chop_time)
		_sea_feedback(tr("Take chopped crab"))
		await _sea_visit(&"prep")
		_check(kitchen.state.held_item(1)==State.Item.CUT_CRAB,"actual clean crab chopped")
	else:_check(kitchen.state.can_use(1,id),"actual cleaned lobster needs no chop")
	_sea_feedback(tr("Steam the prepared seafood"))
	await _sea_visit(id)
	_sea_feedback()


func _sea_first()->void:
	var first:=&"steam" if host else &"steam_2"
	var second:=&"steam_2" if host else &"steam"
	await _sea_load(true,first)
	await _sea_load(false,second)
	await _sea_visit(&"plates")
	while kitchen.state.slots[second].item==State.Item.LOBSTER_RAW and kitchen.state.phase==State.Phase.RUNNING:await process_frame
	_check(kitchen.state.slots[first].item==State.Item.HOT_STEAMED_CRAB and kitchen.state.slots[second].item==State.Item.HOT_STEAMED_LOBSTER,"actual dual hot seafood")
	_sea_feedback(tr("Plate steamer %d first")%(1 if host else 2))
	await _sea_visit(first)
	_check(kitchen.state.held_item(1)==State.Item.STEAMED_CRAB_DISH,"actual plated crab")
	_sea_feedback(tr("Serve the finished dish"))
	await _sea_visit(&"hatch")
	print("SEAFOOD LAN crab ",kitchen.state.score," elapsed ",kitchen.state.elapsed)


func _sea_second()->void:
	var second:=&"steam_2" if host else &"steam"
	await _sea_visit(&"plates")
	_sea_feedback(tr("Plate the hot seafood"))
	await _sea_visit(second)
	_check(kitchen.state.held_item(1)==State.Item.STEAMED_LOBSTER_DISH,"actual plated lobster")
	while kitchen.state.matching_order(State.Item.STEAMED_LOBSTER_DISH)<0 and kitchen.state.phase==State.Phase.RUNNING:await process_frame
	_sea_feedback(tr("Serve the finished dish"))
	await _sea_visit(&"hatch")
	_check(kitchen.state.served==2 and kitchen.state.score==280 and kitchen.state.clean_plates==1 and kitchen.state.awaiting_pickup==2,"real two seafood dishes consume two plates")
	await _sea_visit(&"returns")
	_sea_feedback(tr("Bring dirty plates to the sink"))
	await _sea_visit(&"sink")
	await _sea_visit(&"sink",kitchen.state.rules.wash_time*2)
	_check(kitchen.state.plates_washed==2 and kitchen.state.clean_plates==3 and kitchen.state.drained_plates==2,"actual two rinsed dish plates restored")
	await _sea_visit(&"drain")
	await _sea_visit(&"plates")
	_check(kitchen.state.held_item(1)==State.Item.EMPTY and kitchen.state.clean_plates==3,"real drained clean plate back on rack")
	print("SEAFOOD LAN lobster+wash ",kitchen.state.score," elapsed ",kitchen.state.elapsed)


# Actual rematch with full counters. Each independent chef demonstrates
# one full path: the manual rinse or both steamers. Never inject state.
func _sea_storage_catch(id:StringName)->void:
	while kitchen.state.slots[id].item==State.Item.EMPTY:await process_frame
	await _sea_visit(id)

func _sea_storage_lobster()->void:
	await _sea_storage_catch(&"catch_lobster")
	await _sea_visit(&"rinse");await _sea_visit(&"rinse",State.RINSE_TIME);await _sea_visit(&"rinse")
	_check(kitchen.state.held_item(1)==State.Item.LOBSTER_RAW,"real extra washed lobster")

func _sea_storage_rematch(barrier:String)->void:
	var state:=kitchen.state
	# Three genuine staged food items occupy every counter, not a synthetic fixture.
	for id in [&"bench",&"bench_2",&"bench_3"]:
		await _sea_storage_catch(&"catch_crab" if id==&"bench_2" else &"catch_lobster")
		await _sea_visit(id)
		_check(state.slots[id].item!=State.Item.EMPTY,"actual counter filled "+str(id))
	var tag:="rinse" if host else "steam"
	if host:
		await _sea_storage_catch(&"catch_crab");await _sea_visit(&"rinse")
		await _sea_storage_catch(&"catch_lobster")
		_check(state.held_item(1)==State.Item.DIRTY_LOBSTER and state.slots[&"rinse"].item==State.Item.DIRTY_CRAB and not state.can_use(1,&"rinse"),"actual full manual rinse")
		_sea_feedback(tr("No storage · may discard"))
		await _sea_visit(&"rinse",0.0,true)
	else:
		for id in [&"steam",&"steam_2"]:
			await _sea_storage_lobster();await _sea_visit(id)
		await _sea_storage_lobster()
		_check(not state.can_use(1,&"steam") and not state.can_use(1,&"steam_2") and not state.can_use(1,&"prep"),"actual occupied steamers and unavailable board")
		_sea_feedback(tr("No storage · may discard"))
		await _sea_visit(&"bench",0.0,true)
	for id in [&"bench",&"bench_2",&"bench_3"]:
		_check(state.slots[id].item!=State.Item.EMPTY and state.resolve_hand(1,id)==State.HandAction.REJECT,"actual all counters still reject")
	_check(state.resolve_hand(1,&"waste")==State.HandAction.DISCARD,"actual optional waste action")
	_sea_feedback(tr("No storage · may discard"))
	await _sea_visit(&"waste")
	_check(state.held_item(1)==State.Item.EMPTY and state.food_discarded==1 and state.clean_plates==3,"actual chosen discard, no extra food or plate loss")
	print("SEAFOOD STORAGE LAN VERIFIED ",tag," elapsed ",state.elapsed," discarded ",state.food_discarded)
	if host:
		# Keep the existing full counters and still-dirty crab through
		# the first discard. Rinse that real crab and occupy the board.
		await _sea_visit(&"rinse",State.RINSE_TIME);await _sea_visit(&"rinse")
		await _sea_visit(&"prep",0.8)
		var board:=state.slots[&"prep"]
		var progress:float=board.timer
		_check(board.item==State.Item.CRAB and progress>0.0,"actual crab occupies partially worked board")
		await _sea_storage_catch(&"catch_crab")
		await _sea_visit(&"rinse");await _sea_visit(&"rinse",State.RINSE_TIME);await _sea_visit(&"rinse")
		_check(state.held_item(1)==State.Item.CRAB and state.resolve_hand(1,&"prep")==State.HandAction.REJECT and state.resolve_hand(1,&"waste")==State.HandAction.DISCARD,"real clean crab has blocked board and legal waste")
		for id in [&"bench",&"bench_2",&"bench_3"]:
			_check(state.resolve_hand(1,id)==State.HandAction.REJECT,"all counters reject held crab")
		_sea_feedback(tr("No storage · may discard"))
		await _sea_visit(&"prep",0.0,true)
		await _sea_visit(&"waste")
		_check(state.held_item(1)==State.Item.EMPTY and state.food_discarded==2 and state.clean_plates==3 and board.item==State.Item.CRAB and is_equal_approx(board.timer,progress),"actual optional extra crab discard preserves board progress and plates")
		# Complete the original crab immediately using the real input path.
		await _sea_visit(&"prep",state.rules.chop_time);await _sea_visit(&"prep")
		_check(state.held_item(1)==State.Item.CUT_CRAB,"original crab can resume")
		await _sea_visit(&"steam")
		_check(state.slots[&"steam"].item==State.Item.CUT_CRAB,"real same crab steams after recovery")
		print("SEAFOOD CRAB BOARD LAN VERIFIED ",state.elapsed," discarded ",state.food_discarded," clean ",state.clean_plates)
	if failures!=0:quit(1);return
	# Different real rematch routes have different durations. Let the other
	# process complete its own assertions before either forfeits.
	var role:="host" if host else "guest"
	var marker:=barrier.path_join(role+".storage.ok")
	var peer:=barrier.path_join(("guest" if host else "host")+".storage.ok")
	_check(not FileAccess.file_exists(marker),"fresh rematch storage marker")
	var f:=FileAccess.open(marker+".tmp",FileAccess.WRITE)
	_check(f!=null,"write exact storage marker")
	if f==null:quit(1);return
	f.store_string(tag);f.close()
	_check(DirAccess.rename_absolute(marker+".tmp",marker)==OK,"atomic storage marker")
	var deadline:=Time.get_ticks_msec()+55000
	while not FileAccess.file_exists(peer) and Time.get_ticks_msec()<deadline:await process_frame
	_check(FileAccess.file_exists(peer) and FileAccess.get_file_as_string(peer)==("steam" if host else "rinse"),"both actual storage routes verified before forfeit")
	if failures!=0:quit(1);return


# Actual independent burger race uses the existing orthogonal station driver,
# shared preparation/cooking/assembly and the finite plate cycle.
func _burger_feedback(token:String="")->void:
	game._refresh_hud()
	var panel:Control=game.hud.bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	_check(panel.visible and label.text.contains(tr("Clean %d/%d · Return %d · Sink %d")%[kitchen.state.clean_plates,kitchen.state.rules.plate_stock,kitchen.state.awaiting_pickup,kitchen.state.in_sink]),"actual burger finite plate HUD")
	_check(not panel.get_global_rect().intersects(game.hud.players[0].get_global_rect()),"burger race HUD clear of hand")
	if not token.is_empty():_check(label.text.contains(token),"actual burger coach "+token)
	var desc:=PackedStringArray()
	for id in [&"pan",&"pan_2"]:
		var slot:State.Slot=kitchen.state.slots[id]
		if slot.item==State.Item.PAN_BEEF:desc.append(tr("cook %ds")%maxi(0,ceili(kitchen.state.heat_time(slot)-slot.timer)))
		elif slot.item==State.Item.HOT_BEEF:desc.append(tr("ready %ds left")%maxi(0,ceili(kitchen.state.heat_time(slot)+kitchen.state.rules.burn_grace-slot.timer)))
		elif slot.item==State.Item.PAN_BURNT:desc.append(tr("burnt"))
		else:desc.append(tr("idle"))
	_check(label.text.contains(tr("Pan 1 %s · 2 %s")%[desc[0],desc[1]]),"actual dual skillet HUD timers")

func _burger_load(pan:StringName)->void:
	await _sushi_visit(&"beef")
	await _sushi_visit(&"prep",ceili(kitchen.state.rules.chop_time*60)+6)
	await _use(&"prep",1,driver)
	_check(kitchen.state.held_item(1)==State.Item.CUT_BEEF,"actual cut beef")
	_burger_feedback(tr("Cook the cut beef"))
	await _sushi_visit(pan)
	_check(kitchen.state.slots[pan].item==State.Item.PAN_BEEF,"real skillet loaded")
	_burger_feedback()

func _burger_plate(pan:StringName,rack:StringName)->void:
	await _sushi_visit(rack)
	while kitchen.state.slots[pan].item==State.Item.PAN_BEEF:await process_frame
	_check(kitchen.state.slots[pan].item==State.Item.HOT_BEEF,"actual patty still hot")
	await _sushi_visit(pan)
	_check(kitchen.state.held_item(1)==State.Item.BEEF_DISH and kitchen.state.slots[pan].item==State.Item.SKILLET,"real plated beef and retained skillet")
	await _sushi_visit(&"bun")
	_check(kitchen.state.held_item(1)==State.Item.BURGER_DISH,"actual canonical burger")

func _burger_topping(source:StringName)->void:
	await _sushi_visit(&"bench_2")
	await _sushi_visit(source)
	await _sushi_visit(&"prep_2",ceili(kitchen.state.rules.chop_time*60)+6)
	await _use(&"prep_2",1,driver)
	_check(kitchen.state.held_item(1)==(State.Item.CUT_CHEESE if source==&"cheese" else State.Item.CUT_LETTUCE),"real chopped burger topping")
	await _sushi_visit(&"bench_2")
	_check(kitchen.state.held_item(1)==State.Item.EMPTY,"actual canonical surface assembly")
	await _sushi_visit(&"bench_2")

func _burger_first()->void:
	var first:=&"pan" if host else &"pan_2"
	var second:=&"pan_2" if host else &"pan"
	await _burger_load(first)
	await _burger_load(second)
	await _sushi_visit(&"plates")
	while kitchen.state.slots[second].item==State.Item.PAN_BEEF:await process_frame
	_check(kitchen.state.slots[first].item==State.Item.HOT_BEEF and kitchen.state.slots[second].item==State.Item.HOT_BEEF,"both actual hot pans")
	_burger_feedback(tr("Plate pan %d first")%(1 if host else 2))
	await _sushi_visit(first)
	await _sushi_visit(&"bun")
	_check(kitchen.state.held_item(1)==State.Item.BURGER_DISH,"true first burger")
	await _sushi_visit(&"bench")
	await _burger_plate(second,&"plates")
	await _sushi_visit(&"bench_2")
	_check(kitchen.state.slots[&"bench"].item==State.Item.BURGER_DISH and kitchen.state.slots[&"bench_2"].item==State.Item.BURGER_DISH and kitchen.state.clean_plates==0,"both real cooked plates staged")
	_burger_feedback(tr("Take staged %s")%tr(kitchen.state.orders[0].recipe.title))
	await _sushi_visit(&"bench")
	_burger_feedback(tr("Serve the finished dish"))
	await _sushi_visit(&"hatch")
	print("BURGER LAN first ",kitchen.state.score," elapsed ",kitchen.state.elapsed)

func _burger_rest()->void:
	await _sushi_visit(&"bench_2")
	await _burger_topping(&"cheese")
	_check(kitchen.state.held_item(1)==State.Item.CHEESEBURGER_DISH,"actual cheese burger")
	while kitchen.state.matching_order(State.Item.CHEESEBURGER_DISH)<0:await process_frame
	_burger_feedback(tr("Serve the finished dish"))
	await _sushi_visit(&"hatch")
	_check(kitchen.state.served==2 and kitchen.state.score==370 and kitchen.state.clean_plates==0 and kitchen.state.awaiting_pickup==2,"actual second dish and two used plates")
	print("BURGER LAN cheese ",kitchen.state.score," elapsed ",kitchen.state.elapsed)
	_burger_feedback(tr("Collect dirty plates at the return"))
	await _sushi_visit(&"returns")
	_burger_feedback(tr("Bring dirty plates to the sink"))
	await _sushi_visit(&"sink")
	await _sushi_visit(&"sink",ceili(kitchen.state.rules.wash_time*2*60)+10)
	_check(kitchen.state.plates_washed==2 and kitchen.state.clean_plates==2 and kitchen.state.drained_plates==2,"two actual washed plates")
	while kitchen.state.elapsed<56:await process_frame
	var first:=&"pan" if host else &"pan_2"
	await _burger_load(first)
	await _burger_plate(first,&"drain")
	await _burger_topping(&"cheese")
	await _burger_topping(&"lettuce")
	_check(kitchen.state.held_item(1)==State.Item.GREEN_BURGER_DISH,"actual green burger")
	_burger_feedback(tr("Serve the finished dish"))
	await _sushi_visit(&"hatch")
	_check(kitchen.state.served==3 and kitchen.state.score==600 and kitchen.state.plates_washed==2 and kitchen.state.clean_plates==1,"three genuine burger dishes and reused washed plate")
	print("BURGER LAN green ",kitchen.state.score," elapsed ",kitchen.state.elapsed)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	host = args[0] == "host"
	var full := "--full-duel" in args
	var heat := "--heat" in args
	var heat_burnt:=heat and "--heat-burnt-recovery" in args
	var fry := "--fry" in args
	var fry_rescue := fry and "--fry-burnt-rescue" in args
	var bao := "--bao" in args
	var bao_reject := bao and "--bao-reject-hint" in args
	var pizza := "--pizza" in args
	var pizza_reject := pizza and "--pizza-tray-reject" in args
	var seafood := "--seafood" in args
	var seafood_storage := seafood and "--seafood-storage" in args
	var burger := "--burger" in args
	var burger_burnt := burger and "--burger-burnt" in args
	var online := "--online" in args
	var seconds := 600
	var verify_barrier:=""
	for arg in args:
		if arg.begins_with("--minutes="):
			seconds = int(arg.trim_prefix("--minutes=")) * 60
		elif arg.begins_with("--verification-barrier="):
			verify_barrier=arg.trim_prefix("--verification-barrier=")
	assert(Match.valid_duration(seconds))
	game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	game.lan.match_log.enabled=false
	game.lan.relay_test = "--relay" in args
	game.record_path = "user://duel_test.cfg"
	root.add_child(game)
	var watchdog := create_timer(seconds + 50 if full else 280 if burger_burnt else 240 if burger else 220 if pizza else 260 if seafood_storage else 145 if seafood else 280 if bao_reject else 190 if bao else 210 if fry_rescue else 130 if fry else 170 if heat_burnt else 115 if heat else 135 if "--sashimi-covered" in args or "--sashimi-later-plate" in args else 85)
	watchdog.timeout.connect(func(): push_error("Duel timed out"); quit(1))
	game.lan.disconnected.connect(func(message): print("DISCONNECT ", message))
	if not host:
		TranslationServer.set_locale("en")
		await create_timer(2.5 if online else 0.75).timeout
	game._open_lobby("",false,online)
	var lobby: Game.Lobby = game.page
	lobby.set_online(online)
	lobby.address.text = args[1] if online else "127.0.0.1"
	lobby.port.text = args[2] if online else args[1]
	if host:
		lobby.host.pressed.emit()
	else:
		lobby.join.pressed.emit()
	await game.lan.map_entered
	var stop := 7 if burger else 6 if seafood else 5 if pizza else 4 if bao else 3 if fry else 2 if heat else 0
	var mode_id := &"versus_burger" if burger else &"versus_seafood" if seafood else &"versus_pizza" if pizza else &"versus_bao" if bao else &"versus_fry" if fry else &"versus_heat" if heat else &"versus"
	if host:
		_check(game.lan.switch_mode(&"arena"),"enter arena district")
	while game.lan.mode_id != &"arena" or not game.page is Game.MapPage or game.page.district != &"arena" or game._flying or game._preparing:
		await process_frame
	if host:
		game.page.park(stop)
		game._visit(stop)
	while game.lan.mode_id != mode_id:
		await process_frame
	var duel := game.lan.mode as Duel
	if duel.phase != Duel.Phase.ROOM:
		await duel.room_opened
	await process_frame
	kitchen = game.kitchen
	_check(kitchen.scene_file_path==Duel.Arena.SCENES[stop],"both peers use registered actual venue")
	_check(game.page is Duel.PanelPage and kitchen.shift_paused, "waiting room")
	_check(kitchen.actor_ids == [1] and not kitchen.co_op, "solo seat")
	_check(duel.independent_local and game.lan.players.is_empty() and not kitchen.flight.replica, "no opponent actor or state replication")
	for child in kitchen.get_children():
		_check(not child is SubViewport, "no hidden opponent kitchen")
	_check(game.lan._sender_channel(game.lan.guest) == null, "reject generic peer kitchen actions")
	if host:
		var picker: OptionButton = game.page.duration_picker
		picker.select(Match.DURATIONS.find(seconds))
		picker.item_selected.emit(picker.selected)
	while duel.duration_seconds != seconds:
		await process_frame
	_check(game.page.duration_picker.disabled != host, "host-only duration selection")
	if not host:
		while duel.seats != 1:
			await process_frame
	game.page.ready_button.pressed.emit()
	await game.lan.started
	_check(kitchen.state.rules.duration == seconds and kitchen.state.rules.order_schedule.size() == Match.ticket_count(seconds,28 if burger else 24 if seafood else 32 if pizza else 30 if bao else 18 if fry else 14 if heat else Match.INTERVAL), "shared selected schedule")
	_check(not duel.set_duration(300), "duration locked while playing")
	if heat:_heat_ledger()
	if fry:_fry_feedback("Empty fryer")
	if bao:_bao_feedback(tr("idle"))
	if pizza:_pizza_feedback(tr("idle"))
	if seafood:_sea_feedback(tr("idle"))
	if burger:_burger_feedback(tr("idle"))
	if not (heat or fry or bao or pizza or seafood or burger):_sashimi_feedback(tr("Streak %d")%0)
	var sender: int = game.lan.guest if host else 1
	var score_before := duel.opponent_score
	var hand_before := kitchen.state.held_item(1)
	# Wrong epoch and malformed counters must never alter the kitchen or public tally.
	duel.receive(sender, PackedInt32Array([Duel.Event.PROGRESS, game.lan.epoch-1, 99999, 100, 1, 0, 1, 0]).to_byte_array())
	duel.receive(sender, PackedInt32Array([Duel.Event.PROGRESS, game.lan.epoch, 99999, -1, 999, 0, 0, 0]).to_byte_array())
	_check(duel.opponent_score == score_before and kitchen.state.held_item(1) == hand_before, "stale/malformed metrics ignored")
	await create_timer(0.2).timeout
	game._pause()
	_check(not kitchen.shift_paused and not game.page.get_node("Dialog/Room").visible, "personal menu does not pause race")
	game._pause()
	if burger:await _burger_first()
	elif seafood:await _sea_first()
	elif pizza:await _make_pizza(0)
	elif bao:await _make_bao(false)
	elif fry:await _make_fry(0)
	elif heat:
		# Cook the first rice while the other plate makes real sashimi.
		await _sushi_visit(&"rice")
		await _sushi_visit(&"stove")
		await _make_sushi(0)
	else:await _make_staged_sashimi(0)
	_check(kitchen.state.served == 1 and kitchen.state.score == (170 if burger else 120 if seafood else 185 if pizza else 105 if bao else 110 if fry else 100), "actual locally simulated first dish")
	var expected_served := 1
	var expected_score := 170 if burger else 120 if seafood else 185 if pizza else 105 if bao else 110 if fry else 100
	if not (heat or fry or bao or pizza or seafood or burger):
		_sashimi_feedback(tr("Streak %d")%1)
		while kitchen.state.elapsed<8:await process_frame
		await _make_staged_sashimi(1)
		expected_served=2
		expected_score=215
		_check(kitchen.state.served==2 and kitchen.state.score==expected_score,"actual fish and shrimp with streak bonus")
		_sashimi_feedback(tr("Streak %d")%2)
	if burger:
		_check(kitchen.scene_file_path.ends_with("/burger_arena/kitchen.tscn") and kitchen.state.rules.ticket_lifetime==110 and not kitchen.state.rules.auto_plates,"actual eighth burger arena")
		await _burger_rest()
		expected_served=3
		expected_score=600
	if seafood:
		_check(kitchen.scene_file_path.ends_with("/seafood_arena/kitchen.tscn") and kitchen.state.rules.ticket_lifetime==90 and not kitchen.state.rules.auto_plates,"actual seventh seafood arena")
		await _sea_second()
		expected_served=2
		expected_score=280
	if bao:
		while kitchen.state.elapsed<30:await process_frame
		await _make_bao(true)
		expected_served=2
		expected_score=255
		_check(kitchen.state.served==2 and kitchen.state.score==expected_score,"actual mantou and pork bao")
	if fry:
		_check(kitchen.scene_file_path.ends_with("/fry_arena/kitchen.tscn") and kitchen.state.rules.ticket_lifetime==65 and kitchen.state.rules.auto_plates,"actual independent fry arena")
		while kitchen.state.elapsed < 18:await process_frame
		await _make_fry(1)
		_check(kitchen.state.served==2 and kitchen.state.score==235,"real nuggets served")
		while kitchen.state.elapsed < 36:await process_frame
		await _make_fry(2)
		expected_served=3
		expected_score=430
		_check(kitchen.state.served==3 and kitchen.state.score==expected_score,"real dual-fryer combo")
	if pizza:
		_check(kitchen.scene_file_path.ends_with("/pizza_arena/kitchen.tscn") and kitchen.state.rules.ticket_lifetime==110 and not kitchen.state.rules.auto_plates and kitchen.state.clean_plates==1,"actual independent pizza arena and first plate consumed")
		while kitchen.state.elapsed<32:await process_frame
		await _make_pizza(1)
		_check(kitchen.state.served==2 and kitchen.state.score==400 and kitchen.state.clean_plates==0 and kitchen.state.awaiting_pickup==2,"actual second pizza and both finite plates exhausted")
		_pizza_feedback(tr("Collect dirty plates at the return"))
		await _sushi_visit(&"returns")
		_pizza_feedback(tr("Bring dirty plates to the sink"))
		await _sushi_visit(&"sink")
		_pizza_feedback(tr("Wash a plate at the sink"))
		await _sushi_visit(&"sink",ceili(kitchen.state.rules.wash_time*2*60)+10)
		_check(kitchen.state.plates_washed==2 and kitchen.state.drained_plates==2,"two real dirty plates washed")
		_pizza_feedback(tr("Take a plate beside the sink"))
		while kitchen.state.elapsed<64:await process_frame
		await _make_pizza(2)
		expected_served=3
		expected_score=635
		_check(kitchen.state.served==3 and kitchen.state.score==635 and kitchen.state.plates_washed==2 and kitchen.state.clean_plates==1,"actual three pizzas, washed plate and real tray returns")
	if heat:
		_heat_ledger()
		_check(kitchen.scene_file_path.ends_with("/heat_arena/kitchen.tscn") and kitchen.state.rules.ticket_lifetime==48 and kitchen.state.clean_plates==1,"actual heat arena and finite plate ledger")
		# Second plate is a genuine fish/nori half dish. Prepare it while
		# the first rice is cooking, then save that very pot off heat on
		# the shorter north staging table and recover the same plate.
		await _sushi_visit(&"fish")
		await _sushi_visit(&"prep",ceili(kitchen.state.rules.chop_time*60)+6)
		await _use(&"prep",1,driver)
		await _sushi_visit(&"plates")
		await _sushi_visit(&"nori")
		_check(kitchen.state.held_item(1)==State.Item.FISH_NORI,"actual second half dish")
		await _sushi_visit(&"work_4")
		_check(kitchen.state.slots[&"work_4"].item==State.Item.FISH_NORI and kitchen.state.clean_plates==0,"actual second finite plate staged")
		while kitchen.state.slots[&"stove"].item==State.Item.POT_RAW:await process_frame
		_check(kitchen.state.slots[&"stove"].item==State.Item.POT_READY,"actual parallel rice still hot")
		await _sushi_visit(&"stove")
		_check(kitchen.state.held_item(1)==State.Item.POT_READY,"actual hot pot carried")
		_heat_ledger("Pour rice into staged plate")
		await _sushi_visit(&"work_2")
		var saved_timer:float=kitchen.state.slots[&"work_2"].timer
		_check(kitchen.state.slots[&"work_2"].item==State.Item.POT_READY and kitchen.state.slots[&"stove"].item==State.Item.EMPTY,"saved pot physically off stove")
		while kitchen.state.elapsed<14:await process_frame
		_heat_ledger("Take staged sushi base")
		await _sushi_visit(&"work_4")
		_check(kitchen.state.held_item(1)==State.Item.FISH_NORI and is_equal_approx(kitchen.state.slots[&"work_2"].timer,saved_timer),"same staged half dish and stable pot clock")
		_heat_ledger("Add rice from staged pot")
		await _sushi_visit(&"work_2")
		_check(kitchen.state.held_item(1)==State.Item.FISH_ROLL and kitchen.state.slots[&"work_2"].item==State.Item.POT,"exact saved rice completes sushi, empty pot preserved")
		await _sushi_visit(&"work_4")
		_heat_ledger(tr("Take staged %s")%tr("Fish sushi"))
		await _sushi_visit(&"work_4")
		_heat_ledger("Serve the finished dish")
		await _sushi_visit(&"hatch")
		_check(kitchen.state.served==2 and kitchen.state.score==255 and kitchen.state.held_item(1)==State.Item.EMPTY and kitchen.state.clean_plates==0,"real staged mixed menu consumes both plates")
		print("HEAT STAGING LAN ", "host" if host else "guest"," both dishes ",kitchen.state.score," elapsed ",kitchen.state.elapsed)
		_heat_ledger("Collect dirty plates at the return")
		await _sushi_visit(&"returns")
		_heat_ledger("Bring dirty plates to the sink")
		await _sushi_visit(&"sink")
		_heat_ledger("Wash a plate at the sink")
		await _sushi_visit(&"sink",ceili(kitchen.state.rules.wash_time*2*60)+10)
		_check(kitchen.state.plates_washed==2 and kitchen.state.drained_plates==2,"actual two dirty plates washed")
		_heat_ledger("Take a plate beside the sink")
		await _sushi_visit(&"work_2")
		_heat_ledger("Return the empty pot")
		await _sushi_visit(&"stove")
		_check(kitchen.state.slots[&"stove"].item==State.Item.POT and kitchen.state.slots[&"work_2"].item==State.Item.EMPTY,"real staged pot returns without duplication")
		while kitchen.state.elapsed<28:await process_frame
		# Stage one genuinely washed plate rather than taking another
		# from the rack. Both peers solve the recovery in opposite ways.
		await _sushi_visit(&"drain")
		await _sushi_visit(&"work_4")
		_check(kitchen.state.slots[&"work_4"].item==State.Item.PLATE and kitchen.state.drained_plates==1,"one real recycled blank staged")
		await _sushi_visit(&"fish")
		await _sushi_visit(&"prep",ceili(kitchen.state.rules.chop_time*60)+6)
		if host:
			_heat_ledger("Take staged clean plate")
			await _sushi_visit(&"work_4")
			_heat_ledger("Plate sliced fish")
			_check(kitchen.state.resolve_hand_plan(1,&"prep").y==State.FoodOp.COMBINE_HAND,"real recycled plate on fish board")
			await _sushi_visit(&"prep")
		else:
			await _use(&"prep",1,driver)
			_heat_ledger("Use staged clean plate")
			_check(kitchen.state.resolve_hand_plan(1,&"work_4").y==State.FoodOp.COMBINE_SURFACE,"real cut fish onto recycled plate")
			await _sushi_visit(&"work_4")
			_heat_ledger(tr("Take staged %s")%tr("Fish sashimi"))
			await _sushi_visit(&"work_4")
		_check(kitchen.state.held_item(1)==State.Item.FISH_PLATE and kitchen.state.clean_plates==1 and kitchen.state.plates_washed==2,"same actual washed blank used without duplication")
		_heat_ledger("Serve the finished dish")
		await _sushi_visit(&"hatch")
		expected_served=3
		expected_score=385
		_check(kitchen.state.served==3 and kitchen.state.score==expected_score,"recycled plate serves third actual recipe")
		print("HEAT STAGING LAN ", "host" if host else "guest"," third dish ",kitchen.state.score," elapsed ",kitchen.state.elapsed)

	while kitchen.state.elapsed < (150 if burger else 82 if seafood else 172 if pizza else 112 if bao else 80 if fry else 74 if heat else 44):
		await process_frame
	if pizza:
		while kitchen.state.elapsed<174 and (duel.opponent_score!=expected_score or duel.opponent_served!=expected_served or duel.score_bar.theirs.text!=str(expected_score)):
			await process_frame
		print("PIZZA PUBLIC VERIFIED ",kitchen.state.elapsed," data ",duel.opponent_score,"/",duel.opponent_served," hud ",duel.score_bar.theirs.text," missed ",kitchen.state.missed," washed ",kitchen.state.plates_washed)
		_check(kitchen.state.missed==0 and kitchen.state.food_burned==0 and kitchen.state.plates_washed==2,"actual three dishes and two washes before fourth expiry")
	if bao:
		while kitchen.state.elapsed<114 and (duel.opponent_score!=expected_score or duel.opponent_served!=expected_served or duel.score_bar.theirs.text!=str(expected_score)):
			await process_frame
		print("BAO PUBLIC VERIFIED ",kitchen.state.elapsed," data ",duel.opponent_score,"/",duel.opponent_served," hud ",duel.score_bar.theirs.text," missed ",kitchen.state.missed," plates ",kitchen.state.clean_plates)
		_check(kitchen.state.missed==0 and kitchen.state.food_burned==0 and kitchen.state.clean_plates==4,"actual two dishes and no loss before next ticket expiration")
	if fry:
		while kitchen.state.elapsed<82 and (duel.opponent_score!=expected_score or duel.opponent_served!=expected_served or duel.score_bar.theirs.text!=str(expected_score)):
			await process_frame
		print("FRY PUBLIC VERIFIED ",kitchen.state.elapsed," data ",duel.opponent_score,"/",duel.opponent_served," hud ",duel.score_bar.theirs.text," missed ",kitchen.state.missed," plates ",kitchen.state.clean_plates)
		_check(kitchen.state.missed==0 and kitchen.state.food_burned==0 and kitchen.state.clean_plates==2,"all real dishes no burn/expiry and both plates restored")
	if heat:
		# Existing progress heartbeats and rendered scoreboard can arrive
		# on separate frames. Verify before the fourth ticket can expire.
		while kitchen.state.elapsed<76 and (duel.opponent_score!=expected_score or duel.opponent_served!=expected_served or duel.score_bar.theirs.text!=str(expected_score)):
			await process_frame
		print("HEAT PUBLIC VERIFIED ",kitchen.state.elapsed," data ",duel.opponent_score,"/",duel.opponent_served," hud ",duel.score_bar.theirs.text," missed ",kitchen.state.missed," washed ",kitchen.state.plates_washed)
		_check(kitchen.state.missed==0 and kitchen.state.food_burned==0 and kitchen.state.plates_washed==2,"actual no expired ticket/burn, two washes before fourth deadline")
	if not (heat or fry or bao or pizza or seafood or burger):
		# The next ticket can expire at 16+32=48 seconds. Remote
		# counters and their HUD refresh arrive on separate frames,
		# so allow the existing progress heartbeats until 46s only.
		while kitchen.state.elapsed<46 and (duel.opponent_score!=expected_score or duel.opponent_served!=expected_served or duel.score_bar.theirs.text!=str(expected_score)):
			await process_frame
		print("SASHIMI PUBLIC VERIFIED ",kitchen.state.elapsed," data ",duel.opponent_score,"/",duel.opponent_served," hud ",duel.score_bar.theirs.text," missed ",kitchen.state.missed," penalty ",kitchen.state.late_deductions," streak ",kitchen.state.streak)
		_check(kitchen.state.missed==0 and kitchen.state.late_deductions==0 and kitchen.state.streak==2,"actual two on-time dishes and streak before next expiry")
	if burger:
		while kitchen.state.elapsed<152 and (duel.opponent_score!=expected_score or duel.opponent_served!=expected_served or duel.score_bar.theirs.text!=str(expected_score)):
			await process_frame
		print("BURGER PUBLIC VERIFIED ",kitchen.state.elapsed," data ",duel.opponent_score,"/",duel.opponent_served," hud ",duel.score_bar.theirs.text)
		_check(kitchen.state.missed==0 and kitchen.state.food_burned==0 and kitchen.state.plates_washed==2,"actual no expired ticket/burn and washed plates")
	if seafood:
		# The remote tally and local HUD refresh run on different frames.
		# Allow at most three existing 0.5s progress heartbeats, before
		# the first possible ticket expiry; assert the same exact display.
		while kitchen.state.elapsed < 83.5 and (duel.opponent_score != expected_score or duel.opponent_served != expected_served or duel.score_bar.theirs.text != str(expected_score)):
			print("SEAFOOD PUBLIC WAIT ",kitchen.state.elapsed," data ",duel.opponent_score,"/",duel.opponent_served," hud ",duel.score_bar.theirs.text)
			await process_frame
		print("SEAFOOD PUBLIC VERIFIED ",kitchen.state.elapsed," data ",duel.opponent_score,"/",duel.opponent_served," hud ",duel.score_bar.theirs.text)
	_check(duel.opponent_score == expected_score and duel.opponent_served == expected_served and duel.score_bar.theirs.text == str(expected_score), "rival score/progress only")
	_check(duel.score_bar.mine_orders.text == tr("Served %d") % expected_served and duel.score_bar.rival_orders.text == tr("Served %d") % expected_served, "actual public served counts")
	_check(duel.score_bar.gap.text == tr("Tied"), "actual simultaneous visible score gap")
	_check(not game.hud.bottom.get_node("ScoreBadge").visible, "no campaign goals")
	print("SCORE RACE ", "host" if host else "guest", " elapsed ", kitchen.state.elapsed, " static MiB ", Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576)
	if pizza_reject:
		_check(not verify_barrier.is_empty(),"actual Pizza tray test needs a fresh two-peer verification barrier")
		if failures!=0:quit(1);return
	if bao_reject:
		_check(not verify_barrier.is_empty(),"actual Bao rejection test needs a fresh two-peer verification barrier")
		if failures!=0:quit(1);return
	if burger_burnt:
		_check(not verify_barrier.is_empty(),"actual burger burnt recovery needs a fresh two-peer verification barrier")
		if failures!=0:quit(1);return
	if seafood_storage:
		_check(not verify_barrier.is_empty(),"actual Seafood storage test needs a fresh two-peer verification barrier")
		if failures!=0:quit(1);return
	if not verify_barrier.is_empty():
		# Test-only coordination between these two local processes. The
		# actual score/HUD assertions above must succeed on both peers
		# before either is allowed to jump its local test clock to the bell.
		_check(not full and (burger_burnt or pizza_reject or bao_reject or seafood_storage or heat or fry or not (heat or fry or bao or pizza or seafood or burger)) and verify_barrier.is_absolute_path() and DirAccess.dir_exists_absolute(verify_barrier),"valid Burger/Pizza/Bao/Seafood/Heat/Fry/sashimi test barrier")
		var marker_text:="600/3/0/2/1/tied" if burger_burnt else "635/3/0/2/1/tied" if pizza_reject else "255/2/0/4/tied" if bao_reject else "280/2/0/2/3/tied" if seafood_storage else "385/3/0/2/tied" if heat else "430/3/0/2/tied" if fry else "215/2"
		var stop_at:=153.5 if burger_burnt else 175.5 if pizza_reject else 115.5 if bao_reject else 85.0 if seafood_storage else 77.5 if heat else 83.5 if fry else 47.5
		if burger_burnt:
			_check(kitchen.state.elapsed>=150.0 and kitchen.state.elapsed<152.01 and kitchen.state.score==600 and kitchen.state.served==3 and kitchen.state.missed==0 and kitchen.state.food_burned==0 and kitchen.state.clean_plates==1 and kitchen.state.plates_washed==2 and duel.opponent_score==600 and duel.opponent_served==3 and duel.score_bar.theirs.text=="600" and duel.score_bar.gap.text==tr("Tied"),"actual exact burger scores before barrier")
		elif pizza_reject:
			_check(kitchen.state.elapsed>=172 and kitchen.state.elapsed<174.01 and kitchen.state.score==635 and kitchen.state.served==3 and kitchen.state.missed==0 and kitchen.state.food_burned==0 and kitchen.state.clean_plates==1 and kitchen.state.plates_washed==2 and duel.opponent_score==635 and duel.opponent_served==3 and duel.score_bar.theirs.text=="635" and duel.score_bar.gap.text==tr("Tied"),"real exact Pizza peers before barrier")
			print("PIZZA BARRIER LOCAL ", "host" if host else "guest"," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score," rival ",duel.opponent_score,"/",duel.opponent_served," gap ",duel.score_bar.gap.text," washed ",kitchen.state.plates_washed," missed ",kitchen.state.missed)
		elif bao_reject:
			_check(kitchen.state.elapsed>=112 and kitchen.state.elapsed<114.01 and kitchen.state.score==255 and kitchen.state.served==2 and kitchen.state.missed==0 and kitchen.state.clean_plates==4 and duel.opponent_score==255 and duel.opponent_served==2 and duel.score_bar.theirs.text=="255" and duel.score_bar.gap.text==tr("Tied"),"real exact Bao peers before barrier")
			print("BAO BARRIER LOCAL ", "host" if host else "guest"," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score," rival ",duel.opponent_score,"/",duel.opponent_served," gap ",duel.score_bar.gap.text," missed ",kitchen.state.missed," plates ",kitchen.state.clean_plates)
		elif seafood_storage:
			_check(kitchen.state.elapsed>=82.0 and kitchen.state.elapsed<83.51 and kitchen.state.score==280 and kitchen.state.served==2 and kitchen.state.missed==0 and kitchen.state.food_burned==0 and kitchen.state.food_discarded==0 and kitchen.state.clean_plates==3 and kitchen.state.plates_washed==2 and duel.opponent_score==280 and duel.opponent_served==2 and duel.score_bar.theirs.text=="280" and duel.score_bar.gap.text==tr("Tied"),"real exact Seafood peers before barrier")
			print("SEAFOOD BARRIER LOCAL ","host" if host else "guest"," elapsed ",kitchen.state.elapsed," score ",kitchen.state.score," rival ",duel.opponent_score,"/",duel.opponent_served," clean ",kitchen.state.clean_plates," washed ",kitchen.state.plates_washed," missed ",kitchen.state.missed)
		elif heat:
			_check(kitchen.state.elapsed>=74 and kitchen.state.elapsed<76.01 and kitchen.state.score==385 and kitchen.state.served==3 and kitchen.state.missed==0 and kitchen.state.food_burned==0 and kitchen.state.plates_washed==2 and duel.opponent_score==385 and duel.opponent_served==3 and duel.score_bar.theirs.text=="385" and duel.score_bar.gap.text==tr("Tied"),"actual exact heat peers before barrier")
		elif fry:
			_check(kitchen.state.elapsed>=80 and kitchen.state.elapsed<82.01 and kitchen.state.score==430 and kitchen.state.served==3 and kitchen.state.missed==0 and kitchen.state.food_burned==0 and kitchen.state.clean_plates==2 and duel.opponent_score==430 and duel.opponent_served==3 and duel.score_bar.theirs.text=="430" and duel.score_bar.gap.text==tr("Tied"),"actual exact fry peers before barrier")
		else:
			_check(kitchen.state.elapsed<46.01 and kitchen.state.score==215 and kitchen.state.served==2 and duel.opponent_score==215 and duel.opponent_served==2,"real exact peer scores before barrier")
		if failures!=0:quit(1);return
		var role:="host" if host else "guest"
		var marker:=verify_barrier.path_join(role+".ok")
		var peer:=verify_barrier.path_join(("guest" if host else "host")+".ok")
		if burger_burnt or bao_reject or pizza_reject or seafood_storage or heat or fry:
			_check(not FileAccess.file_exists(marker),"fresh per-role marker")
			if failures!=0:quit(1);return
		var file:=FileAccess.open(marker+".tmp",FileAccess.WRITE)
		_check(file!=null,"write local verified marker")
		if file==null:quit(1);return
		file.store_string(marker_text)
		file.close()
		_check(DirAccess.rename_absolute(marker+".tmp",marker)==OK,"atomic verified marker")
		var wall_deadline:=Time.get_ticks_msec()+2200
		while not FileAccess.file_exists(peer) and kitchen.state.elapsed<stop_at and Time.get_ticks_msec()<wall_deadline:
			await process_frame
		_check(kitchen.state.elapsed<stop_at and FileAccess.file_exists(peer) and FileAccess.get_file_as_string(peer)==marker_text,"both real verified scores before first possible expiry")
		if failures!=0:quit(1);return
		print("BURGER BARRIER VERIFIED " if burger_burnt else "PIZZA BARRIER VERIFIED " if pizza_reject else  "BAO BARRIER VERIFIED " if bao_reject else "SEAFOOD BARRIER VERIFIED " if seafood_storage else "HEAT BARRIER VERIFIED " if heat else "FRY BARRIER VERIFIED " if fry else "SASHIMI BARRIER VERIFIED ",role," elapsed ",kitchen.state.elapsed," peer ",FileAccess.get_file_as_string(peer))
	if not full:
		# Both processes advance toward the same selected deadline without
		# repeating the physics loop for 5/10/15 minutes.
		if bao_reject:print("BAO CLOCK BEFORE ",kitchen.state.elapsed," local ",kitchen.state.score," missed ",kitchen.state.missed," rival ",duel.opponent_score)
		# Verified scores do not order the test-only clock changes. The
		# guest FINAL must never reach the host before its own deadline.
		var clock_marker:=verify_barrier.path_join("host_clock.ok")
		if not verify_barrier.is_empty() and not host:
			var until_clock:=Time.get_ticks_msec()+3000
			while not FileAccess.file_exists(clock_marker) and Time.get_ticks_msec()<until_clock:await process_frame
			_check(FileAccess.file_exists(clock_marker),"host advances verified clock first")
			if failures!=0:quit(1);return
		duel.start_tick -= (seconds - (154 if burger else 86 if seafood_storage else 84 if seafood else 176 if pizza else 116 if bao else 82 if fry else 78 if heat else 48)) * Engine.physics_ticks_per_second
		if not verify_barrier.is_empty() and host:
			_check(not FileAccess.file_exists(clock_marker),"fresh host clock marker")
			var clock_file:=FileAccess.open(clock_marker+".tmp",FileAccess.WRITE)
			if clock_file==null:quit(1);return
			clock_file.store_string(str(duel.start_tick));clock_file.close()
			_check(DirAccess.rename_absolute(clock_marker+".tmp",clock_marker)==OK,"host advanced verified clock atomically")
			if failures!=0:quit(1);return
		if bao_reject:
			while kitchen.state.elapsed<float(seconds)-5.0:await process_frame
			print("BAO CLOCK AFTER ",kitchen.state.elapsed," local ",kitchen.state.score," served ",kitchen.state.served," missed ",kitchen.state.missed," penalty ",kitchen.state.late_deductions," rival ",duel.opponent_score)
	await game.lan.finished
	_check(is_equal_approx(kitchen.state.elapsed, float(seconds)) and duel.round_data.winner() == 0, "selected bell and common result")
	var totals: PackedInt32Array = duel.round_data.totals
	_check(totals.size() == 2 * Match.Stat.COUNT and totals[Match.Stat.SERVED] == expected_served and totals[Match.Stat.COUNT + Match.Stat.SERVED] == expected_served, "both final service tallies")
	_check(game.page is Duel.PanelPage and not FileAccess.file_exists(game.record_path), "no campaign record")
	if host:
		game.page.back_to_room.emit()
	game.page.ready_button.pressed.emit()
	await game.lan.started
	_check(kitchen.state.served == 0 and duel.opponent_score == 0 and duel.opponent_served == 0, "rematch")
	if heat:_heat_ledger()
	if fry:_fry_feedback("Empty fryer")
	if bao:_bao_feedback(tr("idle"))
	if pizza:_pizza_feedback(tr("idle"))
	if seafood:_sea_feedback(tr("idle"))
	if burger:_burger_feedback(tr("idle"))
	if heat_burnt:
		var dead:=&"stove" if host else &"stove_3"
		await _sushi_visit(&"rice");await _sushi_visit(dead)
		while kitchen.state.slots[dead].item in [State.Item.POT_RAW,State.Item.POT_READY]:await process_frame
		_check(kitchen.state.slots[dead].item==State.Item.POT_BURNT and kitchen.state.food_burned==1,"actual rematch burnt rice")
		await _sushi_visit(&"plates")
		_check(kitchen.state.resolve_hand(1,dead)==State.HandAction.REJECT and kitchen.state.resolve_hand(1,&"plates")==State.HandAction.RACK_TRANSFER,"actual plate return legal, burnt rice blocked")
		_heat_ledger("Return clean plate")
		await _sushi_visit(&"plates")
		_heat_ledger("Take the burnt rice pot")
		await _sushi_visit(dead);await _sushi_visit(&"waste");await _sushi_visit(dead)
		_check(kitchen.state.held_item(1)==State.Item.EMPTY and kitchen.state.clean_plates==2 and kitchen.state.slots[dead].item==State.Item.POT and kitchen.state.food_discarded==1,"actual pot and plate preserved after recovery")
		print("HEAT BURNT LAN VERIFIED ", "host" if host else "guest"," elapsed ",kitchen.state.elapsed," clean ",kitchen.state.clean_plates)
		while kitchen.state.elapsed<45:await process_frame
		if failures!=0:quit(1);return
	if burger_burnt:
		var dead:=&"pan" if host else &"pan_2"
		await _burger_load(dead)
		while kitchen.state.slots[dead].item in [State.Item.PAN_BEEF,State.Item.HOT_BEEF]:await process_frame
		_check(kitchen.state.slots[dead].item==State.Item.PAN_BURNT and kitchen.state.food_burned==1,"actual rematch burnt patty")
		await _sushi_visit(&"plates")
		_check(kitchen.state.resolve_hand(1,dead)==State.HandAction.REJECT and kitchen.state.resolve_hand(1,&"plates")==State.HandAction.RACK_TRANSFER,"actual rack return legal, burnt pan blocked")
		_burger_feedback(tr("Return clean plate"))
		await _sushi_visit(&"plates")
		_check(kitchen.state.held_item(1)==State.Item.EMPTY and kitchen.state.clean_plates==2 and kitchen.state.slots[dead].item==State.Item.PAN_BURNT,"actual legal rack return preserves plate and burnt skillet")
		_burger_feedback(tr("Clear the burnt pan"))
		print("BURGER BURNT LAN VERIFIED ", "host" if host else "guest"," elapsed ",kitchen.state.elapsed," clean ",kitchen.state.clean_plates)
		var live:=&"pan_2" if host else &"pan"
		await _burger_load(live)
		await _sushi_visit(&"beef");await _sushi_visit(&"prep",ceili(kitchen.state.rules.chop_time*60)+6);await _use(&"prep",1,driver)
		_check(kitchen.state.held_item(1)==State.Item.CUT_BEEF and not kitchen.state.can_use(1,dead) and not kitchen.state.can_use(1,live),"actual rematch blocked cut beef")
		_check(kitchen.state.resolve_hand(1,&"bench_4")==State.HandAction.SURFACE_PLACE,"real available staging")
		_burger_feedback(tr("Stage item · free hands"))
		await _sushi_visit(&"bench_4")
		_check(kitchen.state.held_item(1)==State.Item.EMPTY and kitchen.state.slots[&"bench_4"].item==State.Item.CUT_BEEF,"real staged cut beef conserved")
		await _sushi_visit(dead);await _sushi_visit(&"waste");await _sushi_visit(dead)
		_check(kitchen.state.slots[dead].item==State.Item.SKILLET and kitchen.state.food_discarded==1,"actual burnt skillet restored")
		await _sushi_visit(&"bench_4");_burger_feedback(tr("Cook the cut beef"));await _sushi_visit(dead)
		_check(kitchen.state.held_item(1)==State.Item.EMPTY and kitchen.state.slots[dead].item==State.Item.PAN_BEEF,"real saved patty cooks")
		print("BURGER BLOCKED LAN VERIFIED ",kitchen.state.elapsed," clean ",kitchen.state.clean_plates)
		if failures!=0:quit(1);return
		var recovery:=verify_barrier.path_join(("host" if host else "guest")+".burger.ok")
		var other:=verify_barrier.path_join(("guest" if host else "host")+".burger.ok")
		var f:=FileAccess.open(recovery+".tmp",FileAccess.WRITE)
		if f==null:quit(1);return
		f.store_32(2);f.close()
		_check(DirAccess.rename_absolute(recovery+".tmp",recovery)==OK,"atomic actual burger recovery marker")
		var timeout:=Time.get_ticks_msec()+15000
		while not FileAccess.file_exists(other) and Time.get_ticks_msec()<timeout:await process_frame
		var peer_file:=FileAccess.open(other,FileAccess.READ)
		_check(peer_file!=null and peer_file.get_length()==4 and peer_file.get_32()==2,"both actual blocked beef recovery verified")
		if failures!=0:quit(1);return
	if not (heat or fry or bao or pizza or seafood or burger):_sashimi_feedback(tr("Streak %d")%0)
	if seafood_storage:
		await _sea_storage_rematch(verify_barrier)
	if bao_reject:
		await _bao_reject_rematch()
		# The parallel scenario deliberately waits for the second ticket at
		# 30s and does extra pork preparation before the same rejection test.
		# Still require both recovery scores before the first order's deadline.
		var recovery_limit:=98.0 if "--bao-parallel-hint" in args else 82.0
		while kitchen.state.elapsed<recovery_limit and (duel.opponent_served!=1 or duel.opponent_score!=105):await process_frame
		_check(kitchen.state.elapsed<recovery_limit and duel.opponent_served==1 and duel.opponent_score==105,"both actual recovered mantou in rematch")
		if failures!=0:quit(1);return
	if fry_rescue:
		await _fry_burnt_rescue_rematch()
		while kitchen.state.elapsed<76:await process_frame
		_check(duel.opponent_served==1 and duel.opponent_score==110,"both actual rescued first rematch orders")
	if "--sashimi-covered" in args:
		await _sashimi_covered_rematch()
		while kitchen.state.elapsed<38 and duel.opponent_served<1:await process_frame
		_check(duel.opponent_served==1,"both peers finished actual covered rematch scenario")
	if "--sashimi-later-plate" in args:
		await _sushi_visit(&"shrimp")
		await _sushi_visit(&"prep_3",ceili(kitchen.state.rules.chop_time*60)+6)
		await _sushi_visit(&"plates")
		while kitchen.state.elapsed<8.01:await process_frame
		var state:=kitchen.state
		_check(state.orders[0].recipe.components==State.Recipe.FISH and state.matching_order(State.Item.SHRIMP_PLATE)==1 and state.held_item(1)==State.Item.PLATE and state.resolve_hand_plan(1,&"prep_3").y==State.FoodOp.COMBINE_HAND,"later live shrimp cut and legal held plate while fish still oldest")
		_sashimi_feedback(tr("Plate sliced shrimp"))
		await _sushi_visit(&"prep_3")
		_check(state.held_item(1)==State.Item.SHRIMP_PLATE,"actual later plate assembled")
		await _sushi_visit(&"hatch_2")
		_check(state.served==1 and state.score==100 and state.clean_plates==2 and state.food_discarded==0 and state.missed==0,"actual later shrimp served and auto-return conserved")
		while state.elapsed<23 and (duel.opponent_served!=1 or duel.opponent_score!=100 or duel.score_bar.theirs.text!="100"):await process_frame
		_check(duel.opponent_served==1 and duel.opponent_score==100 and duel.score_bar.theirs.text=="100" and duel.score_bar.gap.text==tr("Tied"),"both real later shrimp scores")
		print("SASHIMI LATER PLATE LAN ", "host" if host else "guest"," elapsed ",state.elapsed," score ",state.score," peer ",duel.opponent_score)
		if failures!=0:quit(1);return
	if not host:
		await create_timer(0.4).timeout
		duel.forfeit()
	await game.lan.finished
	_check(duel.round_data.winner() == 1 and duel.round_data.forfeited == 2, "guest forfeit")
	await create_timer(0.5).timeout
	game.page.ready_button.pressed.emit()
	await game.lan.started
	if host:
		await create_timer(0.4).timeout
		duel.forfeit()
	await game.lan.finished
	_check(duel.round_data.winner() == 2 and duel.round_data.forfeited == 1, "host forfeit")
	if host:
		_check(game.lan.switch_mode(&"arena"),"return from race to same district")
	while game.lan.mode_id != &"arena" or not game.page is Game.MapPage or game.page.district != &"arena" or game._flying or game._preparing:
		await process_frame
	if host:
		_check(game.page.selected==stop,"venue parking retained")
	await create_timer(.8).timeout
	if host:
		game._show_home()
	else:
		while game.lan.active:
			await process_frame
	await _frames(3)
	print("LAN tests: %d failures" % failures)
	quit(int(failures != 0))


# In the real rematch, one chef rescues a staged matching fries plate
# while the other rescues a hot fries batch; the dead fryer is still
# discarded manually afterwards. No slot, timer, stock or recipe injection.
func _fry_burnt_rescue_rematch()->void:
	var state:=kitchen.state
	var dead:=&"fryer_2" if host else &"fryer"
	var live:=&"fryer" if host else &"fryer_2"
	if host:
		await _load_fry(&"potato",&"prep",live)
		await _sushi_visit(&"plates")
		while state.slots[live].item==State.Item.CUT_POTATO:await process_frame
		await _sushi_visit(live)
		await _sushi_visit(&"lesson_bench")
		_check(state.slots[&"lesson_bench"].item==State.Item.FRIES_DISH,"real rematch matching staged fries")
	await _load_fry(&"chicken",&"prep_2",dead)
	while state.slots[dead].item in [State.Item.CUT_CHICKEN,State.Item.HOT_CHICKEN]:await process_frame
	_check(state.slots[dead].item==State.Item.BURNT and state.food_burned==1 and state.held_item(1)==State.Item.EMPTY,"real rematch naturally burnt exactly one fryer")
	if host:
		_fry_feedback(tr("Collect a staged meal"))
		_check(state.resolve_hand(1,&"lesson_bench")==State.HandAction.SURFACE_TAKE,"real rescue staged meal reachable")
		await _sushi_visit(&"lesson_bench")
	else:
		await _load_fry(&"potato",&"prep",live)
		while state.slots[live].item==State.Item.CUT_POTATO:await process_frame
		_check(state.slots[live].item==State.Item.HOT_POTATO and state.clean_plates==2 and state.can_use(1,&"plates"),"real rematch live fries and clean rack")
		_fry_feedback(tr("Take a plate · collect ready food"))
		await _sushi_visit(&"plates")
		await _sushi_visit(live)
	_check(state.held_item(1)==State.Item.FRIES_DISH and state.slots[dead].item==State.Item.BURNT,"actual rescued fries while original burnt still present")
	await _sushi_visit(&"hatch")
	_check(state.served==1 and state.score==110 and state.missed==0,"actual recovered first order")
	_fry_feedback(tr("Discard burnt food · try again"))
	await _sushi_visit(dead)
	await _sushi_visit(&"waste")
	_check(state.slots[dead].item==State.Item.EMPTY and state.food_discarded==1 and state.clean_plates==2,"actual original burnt batch discarded and two plates")
	print("FRY BURNT RESCUE LAN ", "host" if host else "guest"," score ",state.score," elapsed ",state.elapsed," burnt ",state.food_burned," discarded ",state.food_discarded," plates ",state.clean_plates)
	# Both restored fryers are actually available. Leave a cut chicken
	# on its board and begin potatoes, then inspect the live queue.
	await _sushi_visit(&"chicken");await _sushi_visit(&"prep_2",ceili(state.rules.chop_time*60)+6)
	await _load_fry(&"potato",&"prep",live)
	_check(state.slots[live].item==State.Item.CUT_POTATO and state.slots[dead].item==State.Item.EMPTY and state.slots[&"prep_2"].item==State.Item.CUT_CHICKEN and state.clean_plates==2,"actual complementary cut waiting while potatoes heat")
	_fry_feedback("Take chopped chicken")
	await _sushi_visit(&"prep_2");await _sushi_visit(dead)
	_check(state.slots[dead].item==State.Item.CUT_CHICKEN and state.clean_plates==2,"actual other fryer loads original queued chicken")
	print("FRY QUEUE LAN VERIFIED ", "host" if host else "guest"," elapsed ",state.elapsed," plates ",state.clean_plates)

# During the actual rematch, a live shrimp ticket already has a
# finished plate; a second cut shrimp should preserve the spare blank.
func _sashimi_covered_rematch()->void:
	await _sushi_visit(&"shrimp")
	await _sushi_visit(&"prep_3",ceili(kitchen.state.rules.chop_time*60)+6)
	await _use(&"prep_3",1,driver)
	await _sushi_visit(&"plates")
	_check(kitchen.state.held_item(1)==State.Item.SHRIMP_PLATE,"actual complete first shrimp")
	await _sushi_visit(&"work_11")
	await _sushi_visit(&"shrimp")
	await _sushi_visit(&"prep_3",ceili(kitchen.state.rules.chop_time*60)+6)
	await _use(&"prep_3",1,driver)
	_check(kitchen.state.orders.filter(func(t):return t.recipe.components==State.Recipe.SHRIMP).size()==1 and kitchen.state.slots[&"work_11"].item==State.Item.SHRIMP_PLATE and kitchen.state.held_item(1)==State.Item.CUT_SHRIMP and kitchen.state.clean_plates==1,"actual one covered shrimp ticket and extra cut")
	_sashimi_feedback(tr("Order covered · stage cut"))
	await _sushi_visit(&"work_7")
	_check(kitchen.state.slots[&"work_7"].item==State.Item.CUT_SHRIMP and kitchen.state.clean_plates==1,"actual excess cut preserved without plate")
	await _sushi_visit(&"plates")
	_check(kitchen.state.resolve_hand(1,&"work_11")==State.HandAction.PLATE_SWAP,"actual legal blank exchange for finished shrimp")
	await _sushi_visit(&"work_11")
	_sashimi_feedback(tr("Serve the finished dish"))
	await _sushi_visit(&"hatch_2")
	_check(kitchen.state.served==1 and kitchen.state.slots[&"work_7"].item==State.Item.CUT_SHRIMP and kitchen.state.slots[&"work_11"].item==State.Item.PLATE and kitchen.state.food_discarded==0,"actual original shrimp served, unused cut and exchanged blank retained")
	print("SASHIMI COVER LAN rematch ",kitchen.state.elapsed," score ",kitchen.state.score," missed ",kitchen.state.missed," plate rack ",kitchen.state.clean_plates)
	# Allow the slower independent chef to finish before either forfeits.
	while kitchen.state.elapsed<36:await process_frame


# Check the live heat hint inside the same real movement/interaction
# routine used to make the mixed menu on both independent LAN peers.
func _sushi_visit(id: StringName, frames := 1) -> void:
	await super._sushi_visit(id,frames)
	if game.lan.mode_id!=&"versus_heat":return
	if id==&"rice" and kitchen.state.held_item(1)==State.Item.RICE:
		_heat_ledger("Fill an empty rice pot")
	elif id==&"stove":
		if kitchen.state.slots[id].item==State.Item.POT_RAW:
			_heat_ledger()
		elif kitchen.state.held_item(1)==State.Item.FISH_ROLL:
			_heat_ledger("Serve the finished dish")


# Verify the actual focused button immediately before the same real
# keyboard/touch press that performs the canonical fry plate action.
func _use(station:StringName,frames:int=1,actor:int=1)->void:
	# The optional actual fry test drives synthetic Input.action_press.
	# Align its one original press with the physics tick that observes
	# just_pressed, rather than retrying or skipping a failed action.
	var trace_fry:=game.lan.mode_id==&"versus_fry" and "--fry-burnt-rescue" in OS.get_cmdline_user_args()
	var trace_plate:=false
	if trace_fry:
		await physics_frame
		var actual_plan:=kitchen.state.resolve_hand_plan(actor,station)
		trace_plate=actual_plan.x in [State.HandAction.MERGE_PLATES,State.HandAction.PLATE_SWAP]
		if trace_plate:
			var chef=kitchen.cooks[actor]
			_check(kitchen.target_for(chef)==station and kitchen.focused.get(actor)==station,"real physics-aligned plate focus")
			print("FRY INPUT ALIGNED ",station," pos ",chef.position," focus ",kitchen.focused.get(actor)," plan ",actual_plan," hand ",kitchen.state.held_item(actor)," physics ",Engine.get_physics_frames())
	if game.lan.mode_id==&"versus":
		var plan:=kitchen.state.resolve_hand_plan(actor,station)
		var title:=""
		if plan.x==State.HandAction.COMBINE and plan.z in [State.Item.FISH_PLATE,State.Item.SHRIMP_PLATE]:title="Plate"
		elif plan.x==State.HandAction.PLATE_SWAP and kitchen.state.slots[station].item in [State.Item.FISH_PLATE,State.Item.SHRIMP_PLATE]:title="Swap"
		if not title.is_empty():
			_check(kitchen.focused.get(actor)==station and kitchen.state.touch_action_label(actor,station)==title,"actual focused sashimi "+title)
			if is_instance_valid(game.touch):
				game.touch.update_actions(kitchen,actor)
				_check(game.touch.available and game.touch._button_title(&"use_station")==tr(title),"actual visible sashimi touch "+title)
			print("SASHIMI COVER ACTION ",title," elapsed ",kitchen.state.elapsed)
	elif game.lan.mode_id==&"versus_heat":
		var state:=kitchen.state
		var plan:=state.resolve_hand_plan(actor,station)
		var slot:State.Slot=state.slots[station]
		var held:=state.held_item(actor)
		var title:=""
		if slot.kind==State.Kind.RANGE and held==State.Item.RICE and slot.item==State.Item.POT and plan.x==State.HandAction.SURFACE_PLACE:title="Cook rice"
		elif slot.kind==State.Kind.RANGE and held==State.Item.POT and slot.item==State.Item.EMPTY and plan.x==State.HandAction.SURFACE_PLACE:title="Return pot"
		elif plan.x==State.HandAction.COMBINE and plan.z in [State.Item.FISH_NORI,State.Item.FISH_ROLL] and (held==State.Item.NORI or slot.stock==State.Item.NORI):title="Add nori"
		elif plan.x==State.HandAction.COMBINE and plan.z in [State.Item.FISH_RICE,State.Item.FISH_ROLL] and (held==State.Item.POT_READY or slot.item==State.Item.POT_READY):title="Pour rice" if plan.y==State.FoodOp.COMBINE_SURFACE else "Add rice"
		elif plan.x==State.HandAction.PLATE_SWAP and slot.item in [State.Item.FISH_NORI,State.Item.FISH_RICE,State.Item.FISH_ROLL]:title="Swap"
		if not title.is_empty():
			_check(kitchen.focused.get(actor)==station and state.touch_action_label(actor,station)==title,"actual focused rice/sushi "+title)
			if "--touch" in OS.get_cmdline_user_args() and is_instance_valid(game.touch):
				game.touch.update_actions(kitchen,actor)
				_check(game.touch.available and game.touch._button_title(&"use_station")==tr(title),"actual visible rice/sushi touch "+title)
			print("HEAT VERB LAN ",title," plan ",plan," elapsed ",state.elapsed)
	elif game.lan.mode_id==&"versus_fry":
		var plan:=kitchen.state.resolve_hand_plan(actor,station)
		if plan.x in [State.HandAction.MERGE_PLATES,State.HandAction.PLATE_SWAP]:
			var title:="Merge" if plan.x==State.HandAction.MERGE_PLATES else "Swap"
			_check(kitchen.focused.get(actor)==station and kitchen.state.touch_action_label(actor,station)==title,"actual focused fry "+title)
			if "--touch" in OS.get_cmdline_user_args() and is_instance_valid(game.touch):
				game.touch.update_actions(kitchen,actor)
				_check(game.touch.available and game.touch._button_title(&"use_station")==tr(title),"visible actual fry touch button "+title)
			print("FRY PLATE ACTION ",title," elapsed ",kitchen.state.elapsed)
	elif game.lan.mode_id==&"versus_burger" and station in [&"pan",&"pan_2"]:
		var held:=kitchen.state.held_item(actor)
		var title:="Plate" if held in State.PLATE_ITEMS else ("Take" if held==State.Item.EMPTY else "Cook")
		_check(kitchen.focused.get(actor)==station and kitchen.state.can_use(actor,station),"actual focused burger pan "+title)
		if is_instance_valid(game.touch):
			game.touch.update_actions(kitchen,actor)
			_check(game.touch.available and game.touch._button_title(&"use_station")==tr(title),"actual burger touch button "+title)
		print("BURGER PAN ACTION ",title," elapsed ",kitchen.state.elapsed)
	elif game.lan.mode_id==&"versus_pizza":
		if "--pizza-tray-reject" in OS.get_cmdline_user_args():
			await physics_frame
			_check(kitchen.target_for(kitchen.cooks[actor])==station and kitchen.focused.get(actor)==station,"actual physics-aligned pizza focus")
		var plan:=kitchen.state.resolve_hand_plan(actor,station)
		var title:=""
		if plan.y in [State.FoodOp.JOIN_SLOT,State.FoodOp.JOIN_HAND]:title="Add topping"
		elif plan.y==State.FoodOp.LOAD_APPLIANCE:title="Bake pizza"
		elif plan.y==State.FoodOp.PLATE_COOKED:title="Plate"
		elif plan.x==State.HandAction.PLATE_SWAP:title="Swap"
		if not title.is_empty():
			_check(kitchen.focused.get(actor)==station and kitchen.state.touch_action_label(actor,station)==title,"actual focused pizza "+title)
			if "--touch" in OS.get_cmdline_user_args() and is_instance_valid(game.touch):
				game.touch.update_actions(kitchen,actor)
				_check(game.touch.available and game.touch._button_title(&"use_station")==tr(title),"visible actual pizza touch button "+title)
			print("PIZZA TOUCH ACTION ",title," op ",plan.y," elapsed ",kitchen.state.elapsed)
	await super._use(station,frames,actor)
	if trace_plate:print("FRY INPUT APPLIED ",station," hand ",kitchen.state.held_item(actor)," physics ",Engine.get_physics_frames())


func _load_fry(source:StringName,board:StringName,fryer:StringName)->void:
	await _sushi_visit(source)
	await _sushi_visit(board,ceili(kitchen.state.rules.chop_time*60)+6)
	await _use(board,1,driver)
	await _sushi_visit(fryer)
	_fry_feedback("Potato cooking" if source==&"potato" else "Chicken cooking")

func _make_fry(recipe:int)->void:
	if recipe==2:
		# Both actual kitchens use both fryers, but opposite load order
		# proves the earliest hot timer determines the collection side.
		var first:=&"fryer" if host else &"fryer_2"
		var second:=&"fryer_2" if host else &"fryer"
		if host:
			await _load_fry(&"potato",&"prep",first)
			await _load_fry(&"chicken",&"prep_2",second)
		else:
			await _load_fry(&"chicken",&"prep_2",first)
			await _load_fry(&"potato",&"prep",second)
		await _sushi_visit(&"plates")
		while kitchen.state.slots[second].item in [State.Item.CUT_POTATO,State.Item.CUT_CHICKEN] and kitchen.state.phase==State.Phase.RUNNING:await process_frame
		_check(kitchen.state.slots[first].item in State.HOT and kitchen.state.slots[second].item in State.HOT and kitchen.state.can_use(1,first) and kitchen.state.can_use(1,second),"both actual hot fryers legally collectable")
		_fry_feedback("Collect north fryer first" if host else "Collect south fryer first")
		print("FRY CLOCK LAN ", "host" if host else "guest"," first ",first," left ",kitchen.state.heat_time(kitchen.state.slots[first])+kitchen.state.rules.burn_grace-kitchen.state.slots[first].timer)
		await _sushi_visit(first)
		var first_dish:=State.Item.FRIES_DISH if host else State.Item.NUGGETS_DISH
		var second_dish:=State.Item.NUGGETS_DISH if host else State.Item.FRIES_DISH
		_check(kitchen.state.held_item(1)==first_dish,"actual earlier hot batch collected")
		await _sushi_visit(&"lesson_bench")
		_check(kitchen.state.slots[&"lesson_bench"].item==first_dish and kitchen.state.held_item(1)==State.Item.EMPTY,"real LAN earlier side staged")
		await _sushi_visit(&"plates")
		await _sushi_visit(second)
		_check(kitchen.state.held_item(1)==second_dish and kitchen.state.can_use(1,&"lesson_bench"),"actual later batch and compatible staged counterpart")
		_fry_feedback("Merge the staged plate" if kitchen.state.matching_order(second_dish)<0 else "Earlier combo · merge staged plate")
		await _sushi_visit(&"lesson_bench")
		_check(kitchen.state.held_item(1)==State.Item.COMBO_DISH and kitchen.state.slots[&"lesson_bench"].item==State.Item.PLATE,"real canonical merge leaves empty plate")
		# Deliberately park the actual combo, retrieve the original blank,
		# and exchange for the same finished meal before serving.
		await _sushi_visit(&"lesson_bench3")
		await _sushi_visit(&"lesson_bench")
		_check(kitchen.state.resolve_hand_plan(1,&"lesson_bench3").x==State.HandAction.PLATE_SWAP,"actual same blank can exchange")
		await _sushi_visit(&"lesson_bench3")
		_check(kitchen.state.held_item(1)==State.Item.COMBO_DISH and kitchen.state.slots[&"lesson_bench3"].item==State.Item.PLATE,"actual swap retains blank")
	else:
		var fryer:=&"fryer" if recipe==0 else &"fryer_2"
		if recipe==0:
			await _sushi_visit(&"potato")
			await _sushi_visit(&"prep",ceili(kitchen.state.rules.chop_time*60)+6)
			await _use(&"prep",1,driver)
			await _sushi_visit(&"lesson_bench")
			_fry_feedback("Take chopped potato")
			await _sushi_visit(&"lesson_bench")
			_check(kitchen.state.held_item(1)==State.Item.CUT_POTATO,"same queued potato retrieved")
			_fry_feedback("Load an empty fryer")
			await _sushi_visit(fryer)
		else:await _load_fry(&"chicken",&"prep_2",fryer)
		await _sushi_visit(&"plates")
		while kitchen.state.slots[fryer].item in [State.Item.CUT_POTATO,State.Item.CUT_CHICKEN] and kitchen.state.phase==State.Phase.RUNNING:await process_frame
		await _sushi_visit(fryer)
	_fry_feedback("Serve the finished dish")
	await _sushi_visit(&"hatch")
	if recipe==2:
		await _sushi_visit(&"lesson_bench3")
		await _sushi_visit(&"plates")
		_check(kitchen.state.clean_plates==2,"real LAN restored both automatic plates")
	_fry_feedback("Empty fryer")


# Route via the actual connected centre lane of the L-shaped venue.
# All walks are keyboard inputs, including the dough wing's real seam;
# interactions use the same touch/keyboard path as the original LAN test.
func _bao_visit(id:StringName,hold:=0.0,rejected_hint:="")->void:
	var station=kitchen.stations[id]
	var signz:=1.0 if station.position.z<0 else -1.0
	var target:Vector3=station.position+Vector3(0,0,signz*(station.reach_size.y*.5+.42))
	var cook=kitchen.cooks[1]
	await _go(Vector2(cook.position.x,-.65),1)
	await _go(Vector2(target.x,-.65),1)
	await _go(Vector2(target.x,target.z),1)
	if kitchen.focused.get(1)!=id:
		await _press(&"move_forward" if signz>0 else &"move_back",4)
	if not rejected_hint.is_empty():
		while not kitchen.state.notice_for(1).is_empty():await process_frame
	# Physics-align the single existing real press only for this optional
	# regression; never repeat a press or bypass the production controller.
	if "--bao-reject-hint" in OS.get_cmdline_user_args():
		await physics_frame
		_check(kitchen.target_for(cook)==id,"bao actual physics-aligned focus "+str(id))
	_check(kitchen.focused.get(1)==id,"bao focus "+str(id))
	_check(not kitchen.fallen(1) and kitchen.motion.support(cook.position)!=null,"bao real supported walk")
	var slot=kitchen.state.slots[id]
	var hand:=kitchen.state.held_item(1)
	var item:int=slot.item
	var timer:float=slot.timer
	# Actual focused button immediately before the real hold/tap.
	var action:=kitchen.state.resolve_hand(1,id)
	if not rejected_hint.is_empty():
		var state:=kitchen.state
		_check(action==State.HandAction.REJECT and hand!=State.Item.EMPTY and state.action_hint(1,id)==rejected_hint,"actual rejected canonical bao hint "+str(id))
		game._refresh_hud()
		var label:Label=game.hud.players[0].get_node("InteractionHint")
		_check(label.tr(label.text)==tr(rejected_hint),"actual visible rejected bao hint")
		if is_instance_valid(game.touch):
			game.touch.update_actions(kitchen,1)
			_check(not game.touch.available,"actual rejected touch unavailable")
		var before_frame:=Engine.get_physics_frames()
		_press_station(true)
		await create_timer(.15).timeout
		_press_station(false)
		await create_timer(.10).timeout
		_check(state.held_item(1)==hand and slot.item==item and is_equal_approx(slot.timer,timer),"actual rejected press preserves food and timer")
		_check(state.notice_for(1)==rejected_hint,"actual rejected press notice")
		print("BAO REJECT LAN ",id," hand ",hand," item ",item," timer ",timer," physics ",before_frame,"->",Engine.get_physics_frames()," elapsed ",state.elapsed)
		return
	var title:=""
	var custom:=true
	if action==State.HandAction.HOLD and slot.kind in [State.Kind.BAO_MIX,State.Kind.BAO_ROLL,State.Kind.BAO_FORM]:
		title="Knead" if slot.kind==State.Kind.BAO_MIX else "Roll dough" if slot.kind==State.Kind.BAO_ROLL else "Shape"
	elif action==State.HandAction.BAO_TRANSFER and hand==State.Item.EMPTY and slot.kind in [State.Kind.BAO_MIX,State.Kind.BAO_ROLL,State.Kind.BAO_FORM]:
		title="Take";custom=false
	elif action==State.HandAction.SPECIAL and slot.kind==State.Kind.STEAM and slot.item in State.BAO_HOT:
		title="Plate"
	elif action==State.HandAction.PLATE_SWAP:
		title="Swap"
	if not title.is_empty():
		_check(kitchen.state.touch_action_label(1,id)==(title if custom else ""),"actual canonical bao label "+title)
		if "--touch" in OS.get_cmdline_user_args() and is_instance_valid(game.touch):
			game.touch.update_actions(kitchen,1)
			_check(game.touch.available and game.touch._button_title(&"use_station")==tr(title),"actual localized bao touch button "+title)
		print("BAO TOUCH ACTION ",title," item ",item," timer ",timer," elapsed ",kitchen.state.elapsed)
	_press_station(true)
	await create_timer(maxf(.12,hold+.12)).timeout
	_press_station(false)
	await create_timer(.10).timeout
	_check(kitchen.state.held_item(1)!=hand or slot.item!=item or slot.timer>timer+.01,"bao real action "+str(id))

# Real first rematch bun, with one wrong empty slot and two wrong
# occupied slots. Every attempt uses the actual route, input and state.
func _bao_reject_rematch()->void:
	var proof:=&"proof1" if host else &"proof2"
	var steam:=&"steam" if host else &"steam_2"
	var state:=kitchen.state
	await _bao_visit(&"plates")
	await _bao_visit(&"roll",0.0,"Bring the right ingredient")
	await _bao_visit(&"plates")
	if "--bao-parallel-hint" in OS.get_cmdline_user_args():
		# Two real live tickets and prepared pork; one dough is not enough.
		while state.elapsed<30.01:await process_frame
		await _bao_visit(&"pork")
		await _bao_visit(&"prep",state.rules.chop_time)
		await _bao_visit(&"prep")
		await _bao_visit(&"bench_3")
	await _bao_prepare_dough(proof)
	if "--bao-parallel-hint" in OS.get_cmdline_user_args():
		var other:=&"proof2" if host else &"proof1"
		_check(state.orders.size()==2 and state.slots[proof].item==State.Item.BAO_KNEADED and state.slots[other].item==State.Item.EMPTY and state.slots[&"bench_3"].item==State.Item.CUT_PORK,"actual LAN two tickets one dough, prepared pork")
		_bao_feedback(tr("Knead second dough"))
		print("BAO PARALLEL HINT LAN ", "host" if host else "guest"," elapsed ",state.elapsed)
	while state.slots[proof].item!=State.Item.BAO_PROOFED:await process_frame
	await _bao_visit(&"plates")
	await _bao_visit(proof,0.0,"Set down your held item first")
	await _bao_visit(&"plates")
	await _bao_visit(proof)
	await _bao_visit(&"form")
	await _bao_visit(&"plates")
	await _bao_visit(&"form",0.0,"Set down your held item first")
	await _bao_visit(&"plates")
	await _bao_visit(&"form",State.BAO_FORM_TIME)
	await _bao_visit(&"form")
	await _bao_visit(steam)
	await _bao_visit(&"plates")
	while state.slots[steam].item==State.Item.RAW_MANTOU:await process_frame
	await _bao_visit(steam)
	await _bao_visit(&"hatch")
	_check(state.served==1 and state.score==105 and state.clean_plates==4 and state.missed==0 and state.food_discarded==0,"actual mantou after blocked attempts and same plates")
	print("BAO REJECT RECOVERY LAN ", "host" if host else "guest"," score ",state.score," plates ",state.clean_plates," elapsed ",state.elapsed)


func _bao_prepare_dough(proof:StringName)->void:
	await _bao_visit(&"flour")
	_bao_feedback(tr("Load flour at mixer"))
	await _bao_visit(&"mix",kitchen.state.rules.mix_time)
	_bao_feedback(tr("Take dough to proof"))
	await _bao_visit(&"mix")
	_bao_feedback(tr("Add kneaded dough"))
	await _bao_visit(proof)
	_bao_feedback()


func _make_bao(pork:bool)->void:
	var steam:=&"steam_2" if pork else &"steam"
	if not pork:
		# Two genuinely independent dough pieces proof while the player
		# works; reserve the second for the next real ticket.
		await _bao_prepare_dough(&"proof1")
		await _bao_prepare_dough(&"proof2")
		_check(kitchen.state.slots[&"proof1"].item in [State.Item.BAO_KNEADED,State.Item.BAO_PROOFED] and kitchen.state.slots[&"proof2"].item in [State.Item.BAO_KNEADED,State.Item.BAO_PROOFED],"real two proof racks concurrently occupied")
		while kitchen.state.slots[&"proof1"].item!=State.Item.BAO_PROOFED:await process_frame
		_bao_feedback(tr("risen"))
		await _bao_visit(&"proof1")
		_bao_feedback(tr("Form mantou from dough"))
	else:
		_check(kitchen.state.slots[&"bench_2"].item==State.Item.BAO_PROOFED,"same staged risen dough retained")
		_bao_feedback(tr("Take staged risen dough"))
		await _bao_visit(&"bench_2")
		_bao_feedback(tr("Roll wrapper for pork"))
		await _bao_visit(&"roll",State.BAO_ROLL_TIME)
		await _bao_visit(&"roll")
		await _bao_visit(&"bench_2")
		_check(kitchen.state.slots[&"bench_2"].item==State.Item.BAO_WRAPPER,"actual wrapper staged")
		_bao_feedback(tr("Take staged wrapper"))
		await _bao_visit(&"bench_2")
	await _bao_visit(&"form")
	if pork:
		await _bao_visit(&"pork")
		await _bao_visit(&"prep",kitchen.state.rules.chop_time)
		await _bao_visit(&"prep")
		await _bao_visit(&"form")
		var form:State.Slot=kitchen.state.slots[&"form"]
		_check(form.item==State.Item.RAW_PORK_BAO and kitchen.state.resolve_hand(1,&"form")==State.HandAction.HOLD,"LAN raw pork ID not collectable before shaping")
		_bao_feedback(tr("Hold to form %ds")%ceili(State.BAO_FORM_TIME-form.timer))
		await _bao_visit(&"form",.8)
		_check(form.item==State.Item.RAW_PORK_BAO and form.timer>0 and form.timer<State.BAO_FORM_TIME and kitchen.state.resolve_hand(1,&"form")==State.HandAction.HOLD,"LAN same raw item still requires shaping")
		_bao_feedback(tr("Hold to form %ds")%ceili(State.BAO_FORM_TIME-form.timer))
		await _bao_visit(&"form",State.BAO_FORM_TIME-form.timer)
		_check(form.item==State.Item.RAW_PORK_BAO and kitchen.state.resolve_hand(1,&"form")==State.HandAction.BAO_TRANSFER,"LAN same raw item collect action after real shape timer")
	else:
		await _bao_visit(&"form",State.BAO_FORM_TIME)
	_bao_feedback(tr("Shaped bun ready · take it"))
	await _bao_visit(&"form")
	_check(kitchen.state.held_item(1)==(State.Item.RAW_PORK_BAO if pork else State.Item.RAW_MANTOU),"actual formed bun")
	_bao_feedback(tr("Load an empty steamer"))
	await _bao_visit(steam)
	_bao_feedback()
	if not pork:
		# First dish remains committed in the steamer, so the second
		# risen dough is for pork rather than duplicating that mantou.
		while kitchen.state.elapsed<30 or kitchen.state.slots[&"proof2"].item!=State.Item.BAO_PROOFED:await process_frame
		await _bao_visit(&"proof2")
		_check(kitchen.state.slots[&"steam"].item in [State.Item.RAW_MANTOU,State.Item.HOT_MANTOU] and kitchen.state.matching_order(State.Item.MANTOU_DISH)>=0,"first actual order still pending but its mantou is already committed")
		_bao_feedback(tr("Roll wrapper for pork"))
		await _bao_visit(&"bench_2")
		_check(kitchen.state.slots[&"bench_2"].item==State.Item.BAO_PROOFED,"actual second risen dough staged while first remains in steam")
	await _bao_visit(&"plates")
	while kitchen.state.slots[steam].item not in [State.Item.HOT_MANTOU,State.Item.HOT_PORK_BAO] and kitchen.state.phase==State.Phase.RUNNING:
		await process_frame
	_bao_feedback(tr("Plate the hot bun"))
	await _bao_visit(steam)
	_check(kitchen.state.held_item(1)==(State.Item.PORK_BAO_DISH if pork else State.Item.MANTOU_DISH),"actual plated bun")
	_bao_feedback(tr("Serve the finished dish"))
	if pork:
		# Recover the actual completed staged pork bao with a real clean
		# plate exchange, rather than taking a new plate or duplicating it.
		await _bao_visit(&"bench_2")
		await _bao_visit(&"plates")
		_check(kitchen.state.resolve_hand(1,&"bench_2")==State.HandAction.PLATE_SWAP,"actual bao exchange plan")
		await _bao_visit(&"bench_2")
		_check(kitchen.state.held_item(1)==State.Item.PORK_BAO_DISH and kitchen.state.slots[&"bench_2"].item==State.Item.PLATE,"same staged bao exchanged, blank remains")
	await _bao_visit(&"hatch")
	if pork:
		await _bao_visit(&"bench_2")
		await _bao_visit(&"plates")
	_check(kitchen.state.clean_plates==4,"real automatic plates return")
	print("BAO PIPELINE LAN ","host" if host else "guest"," served ",kitchen.state.served," score ",kitchen.state.score," elapsed ",kitchen.state.elapsed)
