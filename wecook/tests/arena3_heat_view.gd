extends "res://tests/world01_pier_flow.gd"
const Arena := preload("res://modes/versus/arena_catalog.gd")
const Modes := preload("res://modes/mode_catalog.gd")
const Match := preload("res://modes/versus/versus_match.gd")
func snap(dir:String,name:String)->void:
	if dir.is_empty():return
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dir.path_join(name+".png"))==OK,"actual rendered frame")
func plate_text(local,side:int)->String:
	return local.huds[side].bottom.get_node("Feedback/Coach").text

func check_plate_panel(local,side:int,token:String)->void:
	var panel:Control=local.huds[side].bottom.get_node("Feedback")
	var player:Control=local.huds[side].players[0]
	check(panel.visible and plate_text(local,side).contains(token),"live plate ledger "+token)
	check(not panel.get_global_rect().intersects(player.get_global_rect()),"plate ledger clear of held item")
	var label:Label=panel.get_node("Coach")
	var size:=label.get_theme_font_size("font_size")
	var font:=label.get_theme_font("font")
	var lines:=label.text.split("\n")
	check(lines.count(lines[0])==1,"plate ledger not duplicated")
	check(lines.size()>=2 and lines.size()<=3 and size>=16 and size<=28 and font.get_height(size)*lines.size()+label.get_theme_constant("line_spacing")*(lines.size()-1)<=label.size.y,"three-line heat feedback actually fits")
	if side<local.pads.size():
		var pad:Control=local.pads[side]
		var t:=pad.get_global_transform()
		var at:Vector2=t*pad.buttons[&"dash"]
		var radius:=Vector2(t.x.length(),t.y.length())*54.0
		var box:=panel.get_global_rect()
		var nearest:=at.clamp(box.position,box.end)
		check(((at-nearest)/radius).length_squared()>=1.0,"heat panel clear of circular dash button")
	for line in lines:
		check(label.get_theme_font("font").get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x<=label.size.x,"line fits actual plate panel")
	for ch in label.text:
		if ch=="\n":continue
		check(label.get_theme_font("font").has_char(ch.unicode_at(0)),"plate ledger glyph "+ch)

func sashimi(actor:int)->void:
	chop(&"fish",&"prep",actor)
	use_connected(&"drain" if kitchen.state.drained_plates else &"plates",actor)
	use_connected(&"hatch",actor)

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(arg):return not arg.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	if not dir.is_empty():root.size=Vector2i(1200,675)
	TranslationServer.set_locale("zh_CN")
	for index in Arena.NAMES.size():
		var mode:=Modes.create(Arena.MODES[index])
		check(mode!=null and ResourceLoader.exists(Arena.SCENES[index]) and ResourceLoader.exists(Arena.LOCAL_SCENES[index]) and ResourceLoader.exists(Arena.SOURCES[index]),"registered complete arena %d"%index)
	var source:State.Rules=load(Arena.SOURCES[2])
	for seconds in Match.DURATIONS:
		var rules:=Match.rules_for(source,seconds)
		check(rules.order_schedule.size()==Match.ticket_count(seconds,14) and rules.ticket_lifetime==48 and rules.order_schedule[1].y==1,"heat arena identical timetable and menu %d"%seconds)
	var heat:=Modes.create(&"versus_heat")
	check(heat.independent_local and heat.kitchen_scene_path==Arena.SCENES[2] and heat.kitchen_rules_override!=null and heat.version==3,"heat arena uses own scene/rules and matching layout version")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game)
	game._district=&"arena"
	game._show_map(false)
	await process_frame
	game.page.park(2)
	game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[2],"actual map preview")
	game.page.preview.render_now()
	check(game.page.preview.kitchen!=null and game.page.preview.texture!=null,"actual preview loaded")
	await snap(dir,"map")
	# Same local room state and map entry the user uses.
	game.lan.local_room=true
	game.lan.members={1:1,2:2}
	game.page.players=2
	game.page.refresh_room()
	game._open_local_duel()
	await physics_frame
	var local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2,"actual local arena entry")
	if not is_instance_valid(local):
		quit(1);return
	local.set_physics_process(false)
	local.phase=local.Phase.PLAYING
	local._set_blocked(false)
	for i in 2:
		kitchen=local.kitchens[i]
		kitchen.set_physics_process(false)
		check(kitchen.scene_file_path==Arena.SCENES[2] and kitchen.level_rules.recipes.size()==2 and kitchen.state.clean_plates==2 and kitchen.state.rules.ticket_lifetime==48 and kitchen.state.rules.order_schedule.size()==21,"new scene with two dishes and finite plates")
		check(kitchen.stations.has(&"sink") and kitchen.stations.has(&"returns") and kitchen.stations.has(&"drain"),"actual washable plate fixtures")
		regions[1]=reachable(kitchen,kitchen.spawns[1].position)
		collect_approaches(1)
		for id in kitchen.stations:check(not approaches[id].is_empty(),"reachable arena station %s"%id)
	local._update_hud()
	await process_frame
	local._update_hud()
	for i in 2:
		var order_y:float=local.huds[i].orders.get_global_transform_with_canvas().origin.y
		var ratio:float=local.panes[i].size.y/local.views[i].get_visible_rect().size.y
		check(order_y*ratio>=local.get_node("MatchHeader").position.y+local.get_node("MatchHeader").size.y,"third arena orders clear of score header")
	check_plate_panel(local,0,"2/2")
	check_plate_panel(local,1,"2/2")
	await snap(dir,"ready")
	# Only first participant serves; second world must not change.
	kitchen=local.kitchens[0]
	sashimi(1)
	check(kitchen.state.served==1 and kitchen.state.clean_plates==1,"real first sashimi")
	local._update_hud();check_plate_panel(local,0,"1/2");check_plate_panel(local,1,"2/2")
	kitchen.advance_work(maxf(0,14.01-kitchen.state.elapsed),{})
	use_connected(&"rice",1)
	use_connected(&"stove",1)
	chop(&"fish",&"prep",1)
	use_connected(&"plates",1)
	use_connected(&"nori",1)
	kitchen.advance_work(maxf(0,kitchen.state.rules.boil_time-kitchen.state.slots[&"stove"].timer)+.01,{})
	kitchen.refresh_world()
	use_connected(&"stove",1)
	check(kitchen.state.held_item(1)==Item.FISH_ROLL,"real boiled rice and sushi")
	local._update_hud()
	check_plate_panel(local,0,"0/2")
	await snap(dir,"sushi")
	use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.clean_plates==0 and kitchen.state.awaiting_pickup==2,"both plates exhausted")
	local._update_hud();check_plate_panel(local,0,"0/2")
	check(plate_text(local,0).contains("2"),"return stack visible")
	await snap(dir,"empty")
	TranslationServer.set_locale("en");local._update_hud();check_plate_panel(local,0,"0/2")
	check(plate_text(local,0).contains("Collect dirty plates"),"English ledger correct and fits")
	TranslationServer.set_locale("zh_CN");local._update_hud()
	use_connected(&"returns",1)
	local._update_hud();check(plate_text(local,0).contains(tr("Bring dirty plates to the sink")),"carrying dirt directs to wash")
	use_connected(&"sink",1)
	local._update_hud();check(plate_text(local,0).contains(tr("Wash a plate at the sink")),"empty rack directs washing")
	use_connected(&"sink",1,kitchen.state.rules.wash_time)
	check(kitchen.state.plates_washed>=1 and kitchen.state.drained_plates>=1,"physical wash and drain replenish")
	local._update_hud()
	check_plate_panel(local,0,"1/2")
	check(plate_text(local,0).contains(tr("Take a plate beside the sink")),"actual drained plate directs pickup")
	await snap(dir,"wash")
	kitchen.advance_work(maxf(0,28.01-kitchen.state.elapsed),{})
	sashimi(1)
	check(kitchen.state.served==3,"recycled plate serves third order")
	check(local.kitchens[1].state.served==0 and local.kitchens[1].state.clean_plates==2,"rival independent world/plates")
	local._update_hud()
	await snap(dir,"score")
	var empty_work:Dictionary[int,StringName]={}
	for room in local.kitchens:room.advance_work(300,empty_work)
	local._finish()
	check(local.phase==local.Phase.RESULTS and local.round_data.winner()==1,"actual result with winning cook")
	local.restart()
	check(local.kitchens[0].state.served==0 and local.kitchens[0].state.clean_plates==2,"rematch resets inventory")
	local._update_hud();check_plate_panel(local,0,"2/2")
	# Separate actual staged meal and three-pot heat replay after the room's
	# real rematch. No direct assignment of slot contents, food or timer.
	local.phase=local.Phase.PLAYING
	local._set_blocked(false)
	kitchen=local.kitchens[0]
	kitchen.set_physics_process(false)
	regions[1]=reachable(kitchen,kitchen.spawns[1].position)
	collect_approaches(1)
	chop(&"fish",&"prep",1)
	use_connected(&"work_4",1)
	check(kitchen.state.slots[&"work_4"].item==Item.CUT_FISH and kitchen.state.held_item(1)==Item.EMPTY,"new central table stages cut fish beside prep")
	await snap(dir,"staged")
	for id in [&"stove",&"stove_2",&"stove_3"]:
		use_connected(&"rice",1)
		local._update_hud()
		check(plate_text(local,0).contains(tr("Fill an empty rice pot")),"real empty pot loading action")
		use_connected(id,1)
		check(kitchen.state.slots[id].item==Item.POT_RAW,"actual loaded pot "+str(id))
		kitchen.advance_work(2.0,{})
		kitchen.refresh_world()
	local._update_hud()
	for id in [&"stove",&"stove_2",&"stove_3"]:
		check(plate_text(local,0).contains(tr("cook %ds")%ceili(kitchen.state.rules.boil_time-kitchen.state.slots[id].timer)),"independent real cook countdown "+str(id))
	check_plate_panel(local,0,tr("cook %ds")%5)
	check_plate_panel(local,1,tr("idle"))
	await snap(dir,"heating")
	TranslationServer.set_locale("en")
	local._update_hud()
	check_plate_panel(local,0,"cook 5s")
	TranslationServer.set_locale("zh_CN")
	kitchen.advance_work(maxf(0,kitchen.state.rules.boil_time-kitchen.state.slots[&"stove"].timer)+.01,{})
	kitchen.refresh_world()
	use_connected(&"plates",1)
	local._update_hud()
	check(plate_text(local,0).contains(tr("Add rice to this plate")),"collect rice uses actual legal plate plan")
	use_connected(&"stove",1)
	check(kitchen.state.held_item(1)==Item.RICE_PLATE,"legally rice first")
	use_connected(&"nori",1)
	use_connected(&"work_4",1)
	check(kitchen.state.held_item(1)==Item.FISH_ROLL and kitchen.state.slots[&"work_4"].item==Item.EMPTY,"new table supplies actual finished staged sushi")
	kitchen.advance_work(maxf(0,14.01-kitchen.state.elapsed),{})
	use_connected(&"hatch",1)
	check(kitchen.state.served==1,"actual rice-first alternate sushi served")
	kitchen.advance_work(maxf(0,kitchen.state.rules.boil_time+kitchen.state.rules.burn_grace-2.7-kitchen.state.slots[&"stove_2"].timer),{})
	kitchen.refresh_world()
	local._update_hud()
	check_plate_panel(local,0,tr("hot %ds")%3)
	check(plate_text(local,0).contains(tr("Lift hot rice off heat")),"urgent real rice advice")
	check(local.huds[0].bottom.get_node("Feedback/Coach").modulate.is_equal_approx(Color("#ffd785")),"actual heat urgency color without empty plate rack")
	await snap(dir,"urgent")
	use_connected(&"stove_2",1)
	check(kitchen.state.held_item(1)==Item.POT_READY,"real hot pot removed from heat")
	local._update_hud()
	check(plate_text(local,0).contains(tr("Stage rice pot off heat")),"valid available counter staging advice")
	use_connected(&"work_4",1)
	var timer_saved:float=kitchen.state.slots[&"work_4"].timer
	kitchen.advance_work(maxf(0,kitchen.state.rules.boil_time+kitchen.state.rules.burn_grace-kitchen.state.slots[&"stove_3"].timer)+.01,{})
	kitchen.refresh_world()
	local._update_hud()
	check(kitchen.state.slots[&"stove_3"].item==Item.POT_BURNT and kitchen.state.slots[&"work_4"].item==Item.POT_READY and is_equal_approx(kitchen.state.slots[&"work_4"].timer,timer_saved),"real staged pot remains safe while another burns")
	check_plate_panel(local,0,tr("burnt"))
	check(plate_text(local,0).contains(tr("Take the burnt rice pot")),"actual recovery prompt")
	await snap(dir,"burnt")
	use_connected(&"stove_3",1)
	local._update_hud()
	check(plate_text(local,0).contains(tr("Empty burnt pot at waste")),"actual carried burnt rice prompts discard")
	use_connected(&"waste",1)
	check(kitchen.state.held_item(1)==Item.POT,"discard preserves the pot")
	local._update_hud()
	check(plate_text(local,0).contains(tr("Return the empty pot")),"real empty cookware needs replacement")
	use_connected(&"stove_3",1)
	check(kitchen.state.slots[&"stove_3"].item==Item.POT,"restored original cookware")
	use_connected(&"plates",1)
	use_connected(&"work_4",1)
	check(kitchen.state.slots[&"work_4"].item==Item.POT,"empty pot stays on the staging table")
	use_connected(&"nori",1)
	use_connected(&"work_3",1)
	use_connected(&"work_4",1)
	use_connected(&"stove_2",1)
	check(kitchen.state.slots[&"stove_2"].item==Item.POT,"second empty pot returned from staging counter")
	use_connected(&"work_3",1)
	use_connected(&"work_4",1)
	chop(&"fish",&"prep",1)
	use_connected(&"work_4",1)
	use_connected(&"work_4",1)
	check(kitchen.state.held_item(1)==Item.FISH_ROLL,"saved hot rice finishes second real meal")
	local._update_hud()
	check(plate_text(local,0).contains(tr("No matching order · stage it")),"do not suggest serving absent sushi ticket")
	use_connected(&"work_4",1)
	kitchen.advance_work(maxf(0,42.01-kitchen.state.elapsed),{})
	use_connected(&"work_4",1)
	local._update_hud()
	check(plate_text(local,0).contains(tr("Serve the finished dish")),"staged dish matches the next actual ticket")
	use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.food_burned==1 and kitchen.state.food_discarded==1,"both real sushi dishes and counted burn recovery")
	check(local.kitchens[1].state.served==0 and local.kitchens[1].state.clean_plates==2 and local.kitchens[1].state.slots[&"stove_3"].item==Item.POT,"rival independent heat and ledger")
	await snap(dir,"recovery")
	print("ARENA3 ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;await process_frame;quit(int(failures>0))
