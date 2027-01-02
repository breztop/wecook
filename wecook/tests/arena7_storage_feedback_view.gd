extends "res://tests/arena7_seafood_view.gd"
## Fill real counters through ordinary catch/transfer actions; never inject
## slots, hands or order timers. A stage hint requires a real legal surface.
const Presenter := preload("res://ui/kitchen_presenter.gd")
const BENCHES := [&"bench",&"bench_2",&"bench_3"]

func catch_food(id:StringName)->void:
	var slot:State.Slot=kitchen.state.slots[id]
	if slot.item==Item.EMPTY:
		kitchen.advance_work(maxf(0.0,State.CATCH_RESPAWN-slot.timer)+0.01,{})
		kitchen.refresh_world()
	use_connected(id,1)

func rinse_held(crab:bool)->void:
	use_connected(&"rinse",1)
	use_connected(&"rinse",1,State.RINSE_TIME)
	use_connected(&"rinse",1)
	check(kitchen.state.held_item(1)==(Item.CRAB if crab else Item.LOBSTER_RAW),"actual same clean seafood")

func fill_bench(id:StringName,catch_id:StringName)->void:
	catch_food(catch_id);use_connected(id,1)
	check(kitchen.state.slots[id].item==kitchen.state.slots[catch_id].stock,"actual dirty seafood staged")

func focus(id:StringName)->bool:
	var station=kitchen.stations[id]
	var cook=kitchen.cooks[1]
	for cell in approaches[id]:
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
		cook.face((station.position-cook.position).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)==id:
			kitchen.focused[1]=id;return true
	return false

func blocked_surface(side:int,id:StringName)->void:
	var state:=kitchen.state
	var slot:State.Slot=state.slots[id]
	var hand:=state.held_item(1)
	var item:=slot.item
	var timer:=slot.timer
	check(focus(id) and state.resolve_hand(1,id)==State.HandAction.REJECT,"actual full surface reject "+str(id))
	if not local.pads.is_empty():
		local.pads[side].update_actions(kitchen,1)
		check(not local.pads[side].available,"real touch disabled "+str(id))
	check(kitchen.try_interact_result(1,id)==Kitchen.UseResult.REJECTED and state.held_item(1)==hand and slot.item==item and is_equal_approx(slot.timer,timer),"rejected pressure preserves hand/food/timer "+str(id))

func actual_action(side:int,expected:String,tag:String,dir:String)->void:
	var result:=Presenter.new().race_seafood_status(kitchen.state,1)
	var raw:String=result.text
	var target:=tr(expected)
	check(raw.get_slice("\n",2)==target,"canonical real action "+tag+" got "+raw.get_slice("\n",2))
	cue(side,target)
	print("SEAFOOD STORAGE ",tag," held ",kitchen.state.held_item(1)," coach ",raw.replace("\n"," | "))
	await frame(dir,tag)

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675)
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(6);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[6],"actual seventh flag")
	game.page.preview.render_now();await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame;local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2,"actual independent split")
	if not is_instance_valid(local):quit(1);return
	TranslationServer.set_locale("en" if "--english" in args else "zh_CN")
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual touch or keyboard")
	var measures:Array=[]
	for side in 2:
		reset_room(local.kitchens[side])
		var state:=kitchen.state
		var first:=&"steam" if side==0 else &"steam_2"
		var second:=&"steam_2" if side==0 else &"steam"
		var suffix:="_%d"%side
		check(kitchen.stations.size()==15 and state.clean_plates==3 and state.rules.ticket_lifetime==90 and not state.rules.auto_plates,"unchanged original stations, plates, orders")
		measures.append([regions[1].size(),route([&"catch_crab",&"rinse",&"prep",&"steam",&"plates",&"steam",&"hatch"]),route([&"catch_lobster",&"rinse",&"steam_2",&"plates",&"steam_2",&"hatch"]),route([&"hatch",&"returns",&"sink",&"drain",&"plates"])])
		# An actual dirty crab occupies the sole basin; a spare lobster
		# can be safely staged until that last counter becomes occupied.
		catch_food(&"catch_crab");use_connected(&"rinse",1)
		catch_food(&"catch_lobster")
		check(state.resolve_hand(1,&"rinse")==State.HandAction.REJECT and state.resolve_hand(1,&"bench")==State.HandAction.SURFACE_PLACE,"actual rinse blocked but staging legal")
		await actual_action(side,"Rinse occupied · stage seafood","rinse_spare"+suffix,dir)
		use_connected(&"bench",1)
		fill_bench(&"bench_2",&"catch_crab");fill_bench(&"bench_3",&"catch_lobster")
		catch_food(&"catch_lobster")
		check(state.held_item(1)==Item.DIRTY_LOBSTER and state.slots[&"rinse"].item==Item.DIRTY_CRAB and state.resolve_hand(1,&"waste")==State.HandAction.DISCARD,"actual new dirty lobster / occupied manual rinse / real waste exit")
		for id in BENCHES:blocked_surface(side,id)
		blocked_surface(side,&"rinse")
		await actual_action(side,"No storage · may discard","rinse_full"+suffix,dir)
		touch_usable(side,&"waste");use_connected(&"waste",1)
		check(state.held_item(1)==Item.EMPTY and state.food_discarded==1,"explicit discard alone releases hands")
		use_connected(&"rinse",1,State.RINSE_TIME);use_connected(&"rinse",1)
		use_connected(&"prep",1,state.rules.chop_time);use_connected(&"prep",1);use_connected(first,1)
		use_connected(&"bench",1);rinse_held(false);use_connected(second,1)
		# A real extra clean lobster has no legal surface and cannot
		# occupy the board. Both steamers still contain the first meals.
		catch_food(&"catch_lobster");rinse_held(false)
		check(state.resolve_hand(1,&"bench")==State.HandAction.SURFACE_PLACE and not state.can_use(1,first) and not state.can_use(1,second),"actual both steamers busy with spare counter")
		await actual_action(side,"Both steamers busy · stage seafood","steam_spare"+suffix,dir)
		use_connected(&"bench",1)
		catch_food(&"catch_lobster");rinse_held(false)
		check(state.held_item(1)==Item.LOBSTER_RAW and not state.can_use(1,&"prep") and state.resolve_hand(1,&"waste")==State.HandAction.DISCARD,"actual clean lobster has no board storage")
		for id in BENCHES:blocked_surface(side,id)
		blocked_surface(side,first);blocked_surface(side,second)
		await actual_action(side,"No storage · may discard","steam_full"+suffix,dir)
		touch_usable(side,&"waste");use_connected(&"waste",1)
		check(state.held_item(1)==Item.EMPTY and state.food_discarded==2,"only chosen extra discarded")
		# The same full counters do not imply a forced discard if the
		# canonical board can hold this actual chopped crab.
		catch_food(&"catch_crab");rinse_held(true)
		use_connected(&"prep",1,state.rules.chop_time);use_connected(&"prep",1)
		check(state.held_item(1)==Item.CUT_CRAB and state.resolve_hand(1,&"prep")==State.HandAction.PREP_TRANSFER and not state.can_use(1,first) and not state.can_use(1,second),"real board-only storage remains legal")
		await actual_action(side,"Both steamers busy · stage seafood","board_spare"+suffix,dir)
		use_connected(&"prep",1)
		check(state.slots[&"prep"].item==Item.CUT_CRAB and state.food_discarded==2,"board-only staged crab remains")
		# A newly rinsed crab cannot use either steamer directly, and the
		# board and every counter are already occupied. The advice must
		# offer the canonical legal discard, not just restate the blockage.
		catch_food(&"catch_crab");rinse_held(true)
		check(state.held_item(1)==Item.CRAB and state.slots[&"prep"].item==Item.CUT_CRAB and state.resolve_hand(1,&"waste")==State.HandAction.DISCARD,"actual fully blocked clean crab")
		for id in BENCHES:blocked_surface(side,id)
		blocked_surface(side,&"prep")
		await actual_action(side,"No storage · may discard","board_full"+suffix,dir)
		touch_usable(side,&"waste");use_connected(&"waste",1)
		check(state.held_item(1)==Item.EMPTY and state.food_discarded==3 and state.slots[&"prep"].item==Item.CUT_CRAB,"discard only this extra crab, preserve board seafood")
		# Recover both actual hot dishes rather than resetting. No rule,
		# plate supply or work clock was changed by the recovery.
		wait_hot(second)
		check(state.slots[first].item==Item.HOT_STEAMED_CRAB,"first real crab still safe")
		kitchen.advance_work(maxf(0.0,24.01-state.elapsed),{});kitchen.refresh_world()
		use_connected(&"plates",1);use_connected(first,1);use_connected(&"hatch",1)
		use_connected(&"plates",1);use_connected(second,1);use_connected(&"hatch",1)
		check(state.served==2 and state.score==280 and state.clean_plates==1 and state.food_burned==0 and state.awaiting_pickup==2,"two genuine meals rescued, same finite plates")
		use_connected(&"returns",1);use_connected(&"sink",1);use_connected(&"sink",1,state.rules.wash_time*2)
		use_connected(&"drain",1);use_connected(&"plates",1)
		check(state.plates_washed==2 and state.clean_plates==3 and state.held_item(1)==Item.EMPTY,"real two washes restore three clean plates")
		check(state.slots[&"bench"].item==Item.LOBSTER_RAW and state.slots[&"bench_2"].item==Item.DIRTY_CRAB and state.slots[&"bench_3"].item==Item.DIRTY_LOBSTER,"all actual other staged food preserved")
		await frame(dir,"rescued"+suffix)
		if side==0:check(local.kitchens[1].state.served==0 and local.kitchens[1].state.clean_plates==3,"other kitchen independent")
	check(measures[0]==measures[1] and measures[0]==[210,35,27,16],"exact original mirror routes")
	print("SEAFOOD STORAGE routes ",measures," checks ",checks," failures ",failures)
	game.queue_free()
	for i in 15:await process_frame
	quit(int(failures>0))
