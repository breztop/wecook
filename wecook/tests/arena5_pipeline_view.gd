extends "res://tests/arena5_bao_view.gd"
var local
func feedback(side:int,token:String,urgent:=false)->void:
	status(local,side,token,urgent)
	var panel:Control=local.huds[side].bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	check(panel.get_global_rect().grow(.1).encloses(label.get_global_rect()) and local.views[side].get_visible_rect().grow(.1).encloses(panel.get_global_rect()),"real shaped HUD inside panel and viewport")
	check(label.get_minimum_size().x<=label.size.x+.1 and label.get_minimum_size().y<=label.size.y+.1,"actual shaped bao text fits")
func frame(dir:String,name:String)->void:
	if dir.is_empty():return
	if is_instance_valid(local):
		for i in local.kitchens.size():local._frame_side(i)
		local._update_hud()
	await snap(dir,name)
func reset_room(room:Kitchen)->void:
	kitchen=room;kitchen.set_physics_process(false);kitchen.set_shift_paused(false)
	regions[1]=reachable(kitchen,kitchen.spawns[1].position);collect_approaches(1)
	for id in approaches:check(not approaches[id].is_empty(),"actual reachable "+String(id))
func route(ids:Array)->int:
	var current:Dictionary={}
	for c in approaches[ids[0]]:current[c]=0
	for id in ids.slice(1):
		var d:=distances(current,regions[1]);current={}
		for c in approaches[id]:
			if d.has(c):current[c]=d[c]
		if current.is_empty():return 100000
	return current.values().min()
func knead()->void:
	use_connected(&"flour",1);use_connected(&"mix",1,kitchen.state.rules.mix_time);use_connected(&"mix",1)
	check(kitchen.state.held_item(1)==Item.BAO_KNEADED,"actual kneaded dough")
func proof(id:StringName)->void:
	knead();use_connected(id,1)
	check(kitchen.state.slots[id].item==Item.BAO_KNEADED,"actual automatic proof starts")
func wait_proof(id:StringName)->void:
	if kitchen.state.slots[id].item==Item.BAO_KNEADED:
		kitchen.advance_work(maxf(0,State.BAO_PROOF_TIME-kitchen.state.slots[id].timer)+.01,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[id].item==Item.BAO_PROOFED,"actual risen dough")
func form_mantou()->void:
	use_connected(&"form",1);use_connected(&"form",1,State.BAO_FORM_TIME);use_connected(&"form",1)
	check(kitchen.state.held_item(1)==Item.RAW_MANTOU,"actual formed mantou")
func roll_wrapper()->void:
	use_connected(&"roll",1);use_connected(&"roll",1,State.BAO_ROLL_TIME);use_connected(&"roll",1)
	check(kitchen.state.held_item(1)==Item.BAO_WRAPPER,"actual rolled wrapper")
func fill_pork()->void:
	use_connected(&"form",1)
	chop(&"pork",&"prep",1);use_connected(&"form",1)
	var slot:State.Slot=kitchen.state.slots[&"form"]
	check(slot.item==Item.RAW_PORK_BAO and slot.timer==0 and kitchen.state.resolve_hand(1,&"form")==State.HandAction.HOLD,"real pork bun needs shaping despite raw item ID")
	use_connected(&"form",1,State.BAO_FORM_TIME);use_connected(&"form",1)
	check(kitchen.state.held_item(1)==Item.RAW_PORK_BAO,"actual fully shaped pork bun")
func hot(id:StringName)->void:
	var slot:State.Slot=kitchen.state.slots[id]
	if slot.item in State.BAO_RAW:kitchen.advance_work(maxf(0,kitchen.state.rules.steam_time-slot.timer)+.01,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[id].item in State.BAO_HOT,"actual steamed bun")
func collect(id:StringName,expected:Item)->void:
	use_connected(id,1);check(kitchen.state.held_item(1)==expected,"actual shared plated bun")
func touch_usable(side:int,id:StringName)->void:
	if local.pads.is_empty():return
	var station=kitchen.stations[id];var cook=kitchen.cooks[1]
	for cell in approaches[id]:
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
		cook.face((station.position-cook.position).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)==id:
			kitchen.focused[1]=id;local.pads[side].update_actions(kitchen,1)
			check(local.pads[side].available and kitchen.state.can_use(1,id),"actual touch ready for recommended station")
			return
	check(false,"actual recommended station focus")
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(844,390) if "--phone" in args else Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(4);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[4],"formal fifth arena entry preview")
	game.page.preview.render_now();await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2 and local.kitchens[0]!=local.kitchens[1],"actual independent two kitchens")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual touch/desktop input")
	var measures:Array=[]
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.stations.size()==16 and kitchen.state.clean_plates==4 and kitchen.state.rules.auto_plates and kitchen.state.rules.ticket_lifetime==100 and kitchen.state.rules.order_schedule.size()==10,"same real 16 stations and automatic four plates")
		measures.append([regions[1].size(),route([&"flour",&"mix",&"proof1",&"form",&"steam",&"plates",&"steam",&"hatch"]),route([&"flour",&"mix",&"proof2",&"roll",&"form",&"pork",&"prep",&"form",&"steam_2",&"plates",&"steam_2",&"hatch"]),route([&"form",&"pork",&"prep",&"form"])])
	check(measures[0]==measures[1] and measures[0]==[181,24,28,8],"actual unchanged fair paths")
	print("ARENA5 PIPELINE actual cells/routes ",measures)
	# First order is mantou; by the time second dough has risen both
	# different tickets exist, but a real mantou is already steaming.
	reset_room(local.kitchens[0])
	kitchen.advance_work(20,{})
	proof(&"proof1");proof(&"proof2")
	wait_proof(&"proof1");use_connected(&"proof1",1);form_mantou();use_connected(&"steam",1)
	wait_proof(&"proof2");use_connected(&"proof2",1)
	check(kitchen.state.orders.size()==2 and kitchen.state.slots[&"steam"].item==Item.RAW_MANTOU and kitchen.state.held_item(1)==Item.BAO_PROOFED,"actual two orders and first committed mantou")
	feedback(0,tr("Roll wrapper for pork"));await frame(dir,"choose_pork")
	use_connected(&"bench_2",1)
	feedback(0,tr("Take staged risen dough"));touch_usable(0,&"bench_2")
	await frame(dir,"risen_staged")
	use_connected(&"bench_2",1);roll_wrapper();use_connected(&"bench_2",1)
	feedback(0,tr("Take staged wrapper"));touch_usable(0,&"bench_2")
	await frame(dir,"wrapper")
	use_connected(&"bench_2",1);fill_pork();use_connected(&"steam_2",1)
	# Extra dough is not another needed bun while both live orders are
	# covered by actual hot/raw items, so keep it ready for release.
	proof(&"proof1");wait_proof(&"proof1");use_connected(&"proof1",1)
	check(kitchen.state.orders.size()==2 and kitchen.state.slots[&"steam"].item==Item.HOT_MANTOU and kitchen.state.slots[&"steam_2"].item==Item.HOT_PORK_BAO,"both actual ticket foods already underway")
	feedback(0,tr("Stage risen dough · wait"));await frame(dir,"covered")
	use_connected(&"bench_3",1)
	feedback(0,tr("Take plate for hot bun"))
	use_connected(&"plates",1);feedback(0,tr("Plate steamer 1 first"));touch_usable(0,&"steam")
	await frame(dir,"dual_hot")
	TranslationServer.set_locale("en");feedback(0,tr("Plate steamer 1 first"));await frame(dir,"english");TranslationServer.set_locale("zh_CN")
	collect(&"steam",Item.MANTOU_DISH);use_connected(&"hatch",1)
	use_connected(&"plates",1);feedback(0,tr("Plate the hot bun"))
	collect(&"steam_2",Item.PORK_BAO_DISH);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==255 and kitchen.state.clean_plates==4,"actual two different buns and four auto-return plates")
	check(local.kitchens[1].state.served==0 and local.kitchens[1].state.clean_plates==4 and local.kitchens[1].state.slots[&"steam"].item==Item.EMPTY,"rival independently unchanged")
	kitchen.advance_work(maxf(0,60.01-kitchen.state.elapsed),{})
	feedback(0,tr("Take staged risen dough"))
	use_connected(&"bench_3",1);feedback(0,tr("Form mantou from dough"))
	use_connected(&"bench_3",1)
	check(kitchen.state.slots[&"bench_3"].item==Item.BAO_PROOFED,"third dough does not disappear after staged recovery")
	# Second kitchen: a real staged matching mantou is safe but the
	# first ticket expires before the freshly steamed later pork.
	reset_room(local.kitchens[1])
	proof(&"proof1");proof(&"proof2");wait_proof(&"proof1")
	use_connected(&"proof1",1);form_mantou();use_connected(&"steam",1);hot(&"steam")
	use_connected(&"plates",1);collect(&"steam",Item.MANTOU_DISH);use_connected(&"bench_2",1)
	check(kitchen.state.clean_plates==3 and kitchen.state.slots[&"bench_2"].item==Item.MANTOU_DISH,"actual own dish safely staged")
	kitchen.advance_work(maxf(0,80.0-kitchen.state.elapsed),{});wait_proof(&"proof2")
	use_connected(&"proof2",1);feedback(1,tr("Roll wrapper for pork"))
	roll_wrapper();fill_pork();use_connected(&"steam_2",1);hot(&"steam_2")
	check(kitchen.state.orders[0].expires_at-kitchen.state.elapsed<24 and kitchen.state.slots[&"bench_2"].item==Item.MANTOU_DISH,"actual earlier staged deadline before hot pork burns")
	use_connected(&"plates",1);feedback(1,tr("Swap for a staged meal"));touch_usable(1,&"bench_2")
	await frame(dir,"earlier_order")
	check(kitchen.state.resolve_hand(1,&"bench_2")==State.HandAction.PLATE_SWAP,"actual staged meal exchange plan")
	collect(&"bench_2",Item.MANTOU_DISH);use_connected(&"hatch",1)
	check(kitchen.state.slots[&"bench_2"].item==Item.PLATE and kitchen.state.score==105 and kitchen.state.missed==0,"actual early ticket satisfied and exchanged plate retained")
	use_connected(&"bench_2",1);collect(&"steam_2",Item.PORK_BAO_DISH);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==255 and kitchen.state.clean_plates==4,"real later bun served and plate inventory restored")
	await frame(dir,"score")
	# A real almost-due mantou takes priority over tempting staged pork
	# filling; also exercise the overlooked kneaded dough on a counter.
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	knead();use_connected(&"bench",1)
	feedback(0,tr("Take staged dough to proof"));await frame(dir,"kneaded")
	use_connected(&"bench",1);use_connected(&"proof1",1)
	chop(&"pork",&"prep",1);use_connected(&"bench_2",1)
	kitchen.advance_work(maxf(0,82.5-kitchen.state.elapsed),{});wait_proof(&"proof1")
	check(kitchen.state.orders[0].expires_at-kitchen.state.elapsed<18 and kitchen.state.slots[&"bench_2"].item==Item.CUT_PORK,"actual older mantou urgent and pork filling ready")
	use_connected(&"proof1",1);feedback(0,tr("Form mantou from dough"))
	await frame(dir,"urgent_order")
	form_mantou();use_connected(&"steam",1);hot(&"steam");use_connected(&"plates",1);collect(&"steam",Item.MANTOU_DISH);use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==105 and kitchen.state.missed==0,"real older mantou saved")
	# Reverse steam order using two real mantou. Both can fulfil the
	# same live ticket; the earlier actual hot window must break the tie.
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	proof(&"proof1");proof(&"proof2");wait_proof(&"proof1")
	use_connected(&"proof1",1);form_mantou();use_connected(&"steam_2",1)
	wait_proof(&"proof2");use_connected(&"proof2",1);form_mantou();use_connected(&"steam",1)
	hot(&"steam")
	check(kitchen.state.slots[&"steam_2"].item==Item.HOT_MANTOU and kitchen.state.slots[&"steam"].item==Item.HOT_MANTOU and kitchen.state.slots[&"steam_2"].timer>kitchen.state.slots[&"steam"].timer,"same real hot bun in both steamers, steamer 2 earlier")
	use_connected(&"plates",1);feedback(0,tr("Plate steamer 2 first"));touch_usable(0,&"steam_2")
	await frame(dir,"reverse_hot")
	collect(&"steam_2",Item.MANTOU_DISH);use_connected(&"hatch",1)
	use_connected(&"plates",1);collect(&"steam",Item.MANTOU_DISH)
	feedback(0,tr("No matching order · stage it"))
	use_connected(&"bench_2",1)
	check(kitchen.state.served==1 and kitchen.state.score==105 and kitchen.state.slots[&"bench_2"].item==Item.MANTOU_DISH and kitchen.state.clean_plates==3,"later identical bun safely staged on real existing plate")
	# Two live uncovered orders, one proofing dough and prepared filling:
	# use the second real rack instead of advising passive waiting.
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	kitchen.advance_work(30.01,{})
	chop(&"pork",&"prep",1);use_connected(&"bench_2",1)
	proof(&"proof1")
	check(kitchen.state.orders.size()==2 and kitchen.state.slots[&"proof1"].item==Item.BAO_KNEADED and kitchen.state.slots[&"proof2"].item==Item.EMPTY,"actual two uncovered orders and one free rack")
	feedback(0,tr("Knead second dough"))
	await frame(dir,"parallel_proof")
	TranslationServer.set_locale("en");feedback(0,tr("Knead second dough"));await frame(dir,"parallel_english");TranslationServer.set_locale("zh_CN")
	proof(&"proof2")
	feedback(0,tr("Proofing is automatic"))
	check(kitchen.state.slots[&"proof1"].item in [Item.BAO_KNEADED,Item.BAO_PROOFED] and kitchen.state.slots[&"proof2"].item==Item.BAO_KNEADED,"actual parallel occupied racks")
	wait_proof(&"proof1");use_connected(&"proof1",1);roll_wrapper();use_connected(&"form",1);use_connected(&"bench_2",1);use_connected(&"form",1);use_connected(&"form",1,State.BAO_FORM_TIME);use_connected(&"form",1);use_connected(&"steam",1)
	wait_proof(&"proof2");use_connected(&"proof2",1);form_mantou();use_connected(&"steam_2",1)
	hot(&"steam_2");use_connected(&"plates",1);collect(&"steam",Item.PORK_BAO_DISH);use_connected(&"hatch",1)
	use_connected(&"plates",1);collect(&"steam_2",Item.MANTOU_DISH);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==255 and kitchen.state.clean_plates==4,"actual parallel proof completed both orders and returned plates")
	print("ARENA5 PIPELINE ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
