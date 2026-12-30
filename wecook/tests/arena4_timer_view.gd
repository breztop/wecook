extends "res://tests/arena4_fry_view.gd"
var local
func status(local_view,side:int,token:String)->void:
	super.status(local_view,side,token)
	var panel:Control=local_view.huds[side].bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	var panel_rect:=panel.get_global_rect()
	var label_rect:=label.get_global_rect()
	check(panel_rect.grow(.1).encloses(label_rect),"actual shaped label rectangle inside feedback panel")
	check(local_view.views[side].get_visible_rect().grow(.1).encloses(panel_rect),"actual feedback panel inside viewport")
	check(label.get_minimum_size().y<=label.size.y+.1 and label.get_minimum_size().x<=label.size.x+.1,"actual shaped minimum fits")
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
func clock_text(id:StringName)->String:
	var slot:State.Slot=kitchen.state.slots[id]
	var title:=tr("N fryer") if id==&"fryer" else tr("S fryer")
	match slot.item:
		Item.EMPTY:return title+" "+tr("Empty fryer")
		Item.CUT_POTATO,Item.CUT_CHICKEN:
			var cooking:=tr("Potato cooking") if slot.item==Item.CUT_POTATO else tr("Chicken cooking")
			return title+" "+cooking+" "+(tr("%ds")%maxi(0,ceili(kitchen.state.heat_time(slot)-slot.timer)))
		Item.HOT_POTATO,Item.HOT_CHICKEN:
			var ready:=tr("Fries ready") if slot.item==Item.HOT_POTATO else tr("Nuggets ready")
			return title+" "+ready+" "+(tr("%ds left")%maxi(0,ceili(kitchen.state.heat_time(slot)+kitchen.state.rules.burn_grace-slot.timer)))
		_:return title+" "+tr("Burnt food")
func clocks(side:int)->void:
	for id in [&"fryer",&"fryer_2"]:status(local,side,clock_text(id))
func ready_both()->void:
	# The later north load reaches the actual completion time; south
	# therefore has less hot lifetime remaining, despite its larger age.
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(kitchen.state.slots[&"fryer"])-kitchen.state.slots[&"fryer"].timer)+.03,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[&"fryer"].item in State.HOT and kitchen.state.slots[&"fryer_2"].item in State.HOT,"both actual hot batches")
func touch_usable(side:int,id:StringName)->void:
	if local.pads.is_empty():return
	var station=kitchen.stations[id];var cook=kitchen.cooks[1]
	for cell in approaches[id]:
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
		cook.face((station.position-cook.position).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)==id:
			kitchen.focused[1]=id;local.pads[side].update_actions(kitchen,1)
			check(local.pads[side].available and kitchen.state.can_use(1,id),"actual touch available for recommended fryer")
			return
	check(false,"actual recommended fryer focus")
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(arg):return not arg.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(844,390) if "--phone" in args else Vector2i(1024,768) if "--tall" in args else Vector2i(1200,675)
	TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(3);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[3],"actual fourth arena map preview")
	game.page.preview.render_now();await frame(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2 and local.kitchens[0]!=local.kitchens[1],"actual independent two-fryer race")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual input mode")
	var measures:Array=[]
	for room in local.kitchens:
		reset_room(room)
		check(kitchen.stations.size()==25 and kitchen.state.clean_plates==2 and kitchen.state.rules.auto_plates and kitchen.state.rules.ticket_lifetime==65 and kitchen.state.rules.order_schedule.size()==17,"original 25-station/2-plate race")
		check(kitchen.stations[&"fryer"].position.z<kitchen.stations[&"fryer_2"].position.z,"named north/south correspond to actual fixtures")
		measures.append([regions[1].size(),route([&"potato",&"prep",&"fryer",&"plates",&"fryer",&"hatch"]),route([&"chicken",&"prep_2",&"fryer_2",&"plates",&"fryer_2",&"hatch"]),route([&"potato",&"prep",&"fryer",&"chicken",&"prep_2",&"fryer_2",&"plates",&"fryer",&"fryer_2",&"hatch"]),route([&"fryer",&"waste",&"fryer"]),route([&"fryer_2",&"waste",&"fryer_2"])])
	check(measures[0]==measures[1] and measures[0]==[179,8,10,16,8,0],"actual unchanged equal routes")
	print("ARENA4 CLOCK actual cells/routes ",measures)
	reset_room(local.kitchens[0])
	# Different ingredients, deliberately load south first.
	load_batch(&"chicken",&"prep_2",&"fryer_2")
	load_batch(&"potato",&"prep",&"fryer")
	check(kitchen.state.slots[&"fryer"].item==Item.CUT_POTATO and kitchen.state.slots[&"fryer_2"].item==Item.CUT_CHICKEN,"two real raw batches concurrently cooking")
	clocks(0)
	await frame(dir,"parallel")
	var previous:float=kitchen.state.slots[&"fryer"].timer
	kitchen.advance_work(1.0,{});kitchen.refresh_world()
	check(is_equal_approx(kitchen.state.slots[&"fryer"].timer-previous,1.0),"real timer advances independently")
	clocks(0)
	ready_both();clocks(0)
	use_connected(&"plates",1)
	status(local,0,tr("Collect south fryer first"))
	touch_usable(0,&"fryer_2")
	await frame(dir,"south_first")
	TranslationServer.set_locale("en");clocks(0);status(local,0,tr("Collect south fryer first"));await frame(dir,"english");TranslationServer.set_locale("zh_CN")
	use_connected(&"fryer_2",1)
	check(kitchen.state.held_item(1)==Item.NUGGETS_DISH and kitchen.state.matching_order(Item.NUGGETS_DISH)<0,"actual earlier hot nuggets on plate before their ticket")
	use_connected(&"lesson_bench",1)
	use_connected(&"plates",1);use_connected(&"fryer",1);use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==110 and kitchen.state.slots[&"lesson_bench"].item==Item.NUGGETS_DISH,"first actual fries and staged nuggets remain")
	kitchen.advance_work(maxf(0,18.01-kitchen.state.elapsed),{})
	status(local,0,tr("Collect a staged meal"))
	use_connected(&"lesson_bench",1);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==235 and kitchen.state.clean_plates==2,"actual two dishes and both auto plates returned")
	check(local.kitchens[1].state.served==0 and local.kitchens[1].state.slots[&"fryer_2"].item==Item.EMPTY,"actual rival remains untouched")
	# Same food on both fryers: the actual timer, not ingredient or
	# station ID, identifies the older batch.
	reset_room(local.kitchens[1])
	load_batch(&"potato",&"prep",&"fryer_2")
	load_batch(&"potato",&"prep",&"fryer")
	ready_both();use_connected(&"plates",1)
	status(local,1,tr("Collect south fryer first"));clocks(1)
	await frame(dir,"same_food")
	use_connected(&"fryer_2",1)
	use_connected(&"lesson_bench",1)
	# One staged matching plate remains safe. The other batch is about
	# to burn; while holding the last actual clean plate collect it
	# before exchanging for the safe staged meal.
	use_connected(&"plates",1)
	var north:State.Slot=kitchen.state.slots[&"fryer"]
	kitchen.advance_work(maxf(0,kitchen.state.heat_time(north)+kitchen.state.rules.burn_grace-2.7-north.timer),{})
	kitchen.refresh_world()
	check(kitchen.state.matching_order(Item.FRIES_DISH)>=0 and kitchen.state.slots[&"lesson_bench"].item==Item.FRIES_DISH and kitchen.state.clean_plates==0,"actual both plates occupied, one matching staged meal")
	status(local,1,tr("Collect north fryer first"));clocks(1);touch_usable(1,&"fryer")
	check(local.huds[1].bottom.get_node("Feedback/Coach").modulate==Color("#ffd785"),"actual imminent burn amber")
	await frame(dir,"urgent")
	use_connected(&"fryer",1)
	check(kitchen.state.held_item(1)==Item.FRIES_DISH and kitchen.state.food_burned==0,"actual urgent batch saved; no fake reset")
	use_connected(&"hatch",1)
	check(kitchen.state.slots[&"lesson_bench"].item==Item.FRIES_DISH,"other plate remains staged")
	kitchen.advance_work(maxf(0,54.01-kitchen.state.elapsed),{})
	status(local,1,tr("Collect a staged meal"))
	use_connected(&"lesson_bench",1);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==235 and kitchen.state.clean_plates==2,"actual staged duplicate delivered when new order arrives")
	await frame(dir,"score")
	# A real earlier order can expire *before* the hot batch. The old
	# staged swap priority must prevail in that case.
	local.restart();local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	load_batch(&"potato",&"prep",&"fryer")
	cook_and_plate(&"fryer");use_connected(&"lesson_bench",1)
	var desired_load:=65.2-kitchen.state.rules.cook_time-kitchen.state.rules.burn_grace
	kitchen.advance_work(maxf(0,desired_load-kitchen.state.rules.chop_time-kitchen.state.elapsed),{})
	load_batch(&"chicken",&"prep_2",&"fryer_2")
	kitchen.advance_work(maxf(0,62.5-kitchen.state.elapsed),{})
	kitchen.refresh_world();use_connected(&"plates",1)
	var south:State.Slot=kitchen.state.slots[&"fryer_2"]
	var burn_left:=kitchen.state.heat_time(south)+kitchen.state.rules.burn_grace-south.timer
	check(south.item==Item.HOT_CHICKEN and burn_left<=3.0 and kitchen.state.orders[0].expires_at-kitchen.state.elapsed<burn_left,"actual earliest order before actual burn deadline")
	status(local,0,tr("Swap for a staged meal"));clocks(0)
	await frame(dir,"deadline")
	use_connected(&"lesson_bench",1);use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.missed==0 and kitchen.state.slots[&"lesson_bench"].item==Item.PLATE,"earlier order honoured and exchanged plate remains")
	use_connected(&"lesson_bench",1);use_connected(&"fryer_2",1);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==235 and kitchen.state.food_burned==0,"actual both early order and threatened dish saved")
	# Also confirm a real expired batch shows burnt rather than a
	# fabricated negative timer and can be cleared without rule edits.
	load_batch(&"potato",&"prep",&"fryer")
	kitchen.advance_work(kitchen.state.rules.cook_time+kitchen.state.rules.burn_grace+.02,{})
	kitchen.refresh_world();clocks(0)
	status(local,0,tr("Discard burnt food · try again"))
	await frame(dir,"burnt")
	use_connected(&"fryer",1);use_connected(&"waste",1)
	check(kitchen.state.food_burned==1 and kitchen.state.food_discarded==1 and kitchen.state.slots[&"fryer"].item==Item.EMPTY,"real burnout and physical discard")
	clocks(0)
	print("ARENA4 CLOCK ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
