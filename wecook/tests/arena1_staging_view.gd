extends "res://tests/arena1_full_race.gd"
## Real staged items on actual counters, actual hand resolver and HUD.
func reach_id(id:StringName)->bool:
	var station=kitchen.stations[id]
	var cook=kitchen.cooks[1]
	for cell in approaches[id]:
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
		cook.face((station.position-cook.position).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)==id:return true
	return false

func plate(stock:StringName,board:StringName)->void:
	chop(stock,board,1);use_connected(&"plates",1)

func stage(id:StringName,item:Item)->void:
	check(kitchen.state.held_item(1)==item,"actual finished item before staging")
	use_connected(id,1)
	check(kitchen.state.slots[id].item==item and kitchen.state.held_item(1)==Item.EMPTY,"one actual staged plate")

func take(id:StringName,item:Item)->void:
	use_connected(id,1)
	check(kitchen.state.held_item(1)==item,"actual staged plate recovered")

func staged_text(local,side:int,title:String)->void:
	status(local,side,tr("Take staged %s")%tr(title))

func stage_steps(from:StringName,to:StringName)->int:
	var first:Dictionary={}
	for cell in approaches[from]:first[cell]=0
	var d:=distances(first,regions[1])
	var best:=100000
	for cell in approaches[to]:best=mini(best,d.get(cell,100000))
	return best

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(arg):return not arg.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675)
	TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(0);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[0],"real first arena map preview")
	game.page.preview.render_now()
	await snap(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	var local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2,"formal independent two-kitchen entry")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual requested input mode")
	var measures:Array=[]
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.stations.size()==30 and kitchen.state.rules.auto_plates and kitchen.state.rules.ticket_lifetime==32 and kitchen.state.rules.order_schedule.size()==37,"original venue and rule schedule")
		check(kitchen.get_node("World/Stations/Work8/StagingBand") is MeshInstance3D and kitchen.get_node("World/Stations/Work11/StagingBand") is MeshInstance3D,"visible service-side staging bands")
		var west:=stage_steps(&"work_8",&"hatch")
		var east:=stage_steps(&"work_11",&"hatch_2")
		var old:=stage_steps(&"work_24",&"hatch")
		check(west<old and east<old,"both marked counters shorten actual staging recovery path")
		measures.append([regions[1].size(),route_steps(&"fish"),route_steps(&"shrimp"),west,east,old])
	check(measures[0]==measures[1] and measures[0][1]==12 and measures[0][2]==10,"equal original physical routes")
	print("STAGING actual capsule cells/routes ",measures)
	reset_room(local.kitchens[0])
	plate(&"shrimp",&"prep_3")
	check(kitchen.state.orders.size()==1 and kitchen.state.matching_order(Item.SHRIMP_PLATE)<0,"actual shrimp prepared before its order")
	status(local,0,tr("No matching order · stage it"))
	check(reach_id(&"hatch"),"real reachable hatch for wrong order")
	var before:=[kitchen.state.score,kitchen.state.streak,kitchen.state.served,kitchen.state.orders.size()]
	check(kitchen.try_interact_result(1,&"hatch")==Kitchen.UseResult.REJECTED,"actual mistaken pass refused")
	check(before==[kitchen.state.score,kitchen.state.streak,kitchen.state.served,kitchen.state.orders.size()] and kitchen.state.held_item(1)==Item.SHRIMP_PLATE,"no score/streak/food lost on wrong dish")
	stage(&"work_8",Item.SHRIMP_PLATE)
	status(local,0,tr("Fish sashimi"))
	await snap(dir,"waiting")
	kitchen.advance_work(maxf(0,8.01-kitchen.state.elapsed),{})
	check(kitchen.state.matching_order(Item.SHRIMP_PLATE)==1,"actual subsequent shrimp ticket releases")
	staged_text(local,0,"Shrimp sashimi")
	await snap(dir,"retrieve")
	TranslationServer.set_locale("en")
	staged_text(local,0,"Shrimp sashimi")
	await snap(dir,"english")
	TranslationServer.set_locale("zh_CN")
	# Another real finished dish occupies the other staging counter. The
	# oldest matching ticket, not the slot dictionary order, takes priority.
	plate(&"fish",&"prep")
	stage(&"work_11",Item.FISH_PLATE)
	staged_text(local,0,"Fish sashimi")
	await snap(dir,"priority")
	take(&"work_11",Item.FISH_PLATE)
	status(local,0,tr("Serve the finished dish"))
	use_connected(&"hatch",1)
	staged_text(local,0,"Shrimp sashimi")
	# A clean empty plate can swap with a prepared plate via canonical
	# PLATE_SWAP while retaining both items and without re-cooking.
	use_connected(&"plates",1)
	staged_text(local,0,"Shrimp sashimi")
	check(kitchen.state.resolve_hand(1,&"work_8")==State.HandAction.PLATE_SWAP,"actual prepared dish plate swap")
	take(&"work_8",Item.SHRIMP_PLATE)
	check(kitchen.state.slots[&"work_8"].item==Item.PLATE,"other empty plate retained")
	use_connected(&"hatch_2",1)
	check(kitchen.state.served==2 and kitchen.state.score==215 and kitchen.state.streak==2,"two actual alternating dishes with preserved score")
	check(local.kitchens[1].state.served==0,"rival independent")
	status(local,0,tr("Waiting for orders"))
	await snap(dir,"score")
	# Use the independent second kitchen for an actual three-plate prep
	# before third ticket releases, then stage a dish with no live order.
	reset_room(local.kitchens[1])
	plate(&"fish",&"prep");stage(&"work_8",Item.FISH_PLATE)
	plate(&"fish",&"prep_2");stage(&"work_7",Item.FISH_PLATE)
	check(kitchen.state.clean_plates==0 and not kitchen.state.can_use(1,&"plates"),"both real auto-return plates remain occupied while staged")
	take(&"work_8",Item.FISH_PLATE);use_connected(&"hatch",1)
	check(kitchen.state.clean_plates==1,"actual served plate returns immediately")
	plate(&"shrimp",&"prep_3");stage(&"work_11",Item.SHRIMP_PLATE)
	check(kitchen.state.orders.size()==1 and kitchen.state.elapsed<16,"real third prepared dish ahead of third order")
	take(&"work_11",Item.SHRIMP_PLATE);use_connected(&"hatch_2",1)
	take(&"work_7",Item.FISH_PLATE)
	check(kitchen.state.orders.is_empty(),"no open order while prepared fish held")
	status(local,1,tr("No matching order · stage it"))
	await snap(dir,"no_order")
	stage(&"work_8",Item.FISH_PLATE)
	kitchen.advance_work(maxf(0,16.01-kitchen.state.elapsed),{})
	staged_text(local,1,"Fish sashimi")
	take(&"work_8",Item.FISH_PLATE);use_connected(&"hatch",1)
	check(kitchen.state.score==345 and kitchen.state.streak==3,"third actual dish recovered after real release")
	await snap(dir,"recover")
	# Genuine next-order alert on a raw/cut staged item must never call it
	# a ready plate. Near expiry keep the older urgent order visible even
	# if a later matching ready shrimp sits on another counter.
	local.restart();local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	chop(&"fish",&"prep",1);use_connected(&"work_7",1)
	status(local,0,tr("Take sliced fish"))
	check(not Presenter.new().race_sashimi_status(kitchen.state,1).text.contains(tr("Take staged %s")%tr("Fish sashimi")),"cut fish is not a finished staged plate")
	plate(&"shrimp",&"prep_3");stage(&"work_8",Item.SHRIMP_PLATE)
	kitchen.advance_work(maxf(0,24.5-kitchen.state.elapsed),{})
	status(local,0,tr("Take sliced fish"),true)
	check(not Presenter.new().race_sashimi_status(kitchen.state,1).text.contains(tr("Take staged %s")%tr("Shrimp sashimi")),"later ready plate cannot hide older imminent order")
	await snap(dir,"urgent")
	plate(&"shrimp",&"prep_4");stage(&"work_11",Item.SHRIMP_PLATE)
	check(kitchen.state.clean_plates==0 and kitchen.state.orders[0].expires_at-kitchen.state.elapsed>0,"both plates occupied and oldest still live")
	status(local,0,tr("Take staged %s")%tr("Shrimp sashimi"),true)
	take(&"work_8",Item.SHRIMP_PLATE);use_connected(&"hatch",1)
	check(kitchen.state.clean_plates==1,"serve later staged dish to actually free a plate")
	status(local,0,tr("Take sliced fish"),true)
	take(&"work_7",Item.CUT_FISH);use_connected(&"plates",1);use_connected(&"hatch_2",1)
	check(kitchen.state.served==2 and kitchen.state.streak==2 and kitchen.state.score==215,"old urgent fish saved with actual freed plate")
	await snap(dir,"rescue")
	# Two unmatched finished fish plates fill the rack before the next
	# fish ticket. A shrimp order cannot be completed without freeing one.
	local.restart();local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	plate(&"fish",&"prep");stage(&"work_8",Item.FISH_PLATE)
	plate(&"fish",&"prep_2");stage(&"work_11",Item.FISH_PLATE)
	take(&"work_8",Item.FISH_PLATE);use_connected(&"hatch",1)
	plate(&"fish",&"prep");stage(&"work_8",Item.FISH_PLATE)
	check(kitchen.state.clean_plates==0 and kitchen.state.matching_order(Item.FISH_PLATE)<0,"actual two unmatched occupied plates")
	status(local,0,tr("No clean plate · free one"))
	await snap(dir,"occupied")
	TranslationServer.set_locale("en")
	status(local,0,tr("No clean plate · free one"))
	TranslationServer.set_locale("zh_CN")
	take(&"work_8",Item.FISH_PLATE);use_connected(&"waste",1)
	check(kitchen.state.held_item(1)==Item.PLATE and kitchen.state.slots[&"work_11"].item==Item.FISH_PLATE,"real discard frees one plate, other dish preserved")
	use_connected(&"plates",1)
	check(kitchen.state.clean_plates==1,"real plate on rack again")
	status(local,0,tr("Shrimp sashimi"))
	print("ARENA1 STAGING ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
