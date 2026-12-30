extends "res://tests/shared_duel_flow.gd"
## Real shared arena render, with both interference states exercised.
var checks:=0
func check(ok:bool,description:String)->void:
	checks+=1;super.check(ok,description)
func snap(path:String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(path)==OK,"actual frame saved")

func tactical(local,index:int,own:String,rival:String,urgent:=false)->void:
	local._update_hud()
	var panel:Control=local.huds[index].bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	var lines:=label.text.split("\n")
	check(panel.visible and lines.size()==2 and lines[0].contains(own) and lines[1].contains(rival),"actual tactical HUD "+label.text)
	check(not panel.get_global_rect().intersects(local.huds[index].players[index].get_global_rect()),"own held panel separate")
	check(not local.huds[index].players[1-index].visible,"only local held panel")
	check(label.modulate== (Color("#ffd785") if urgent else Color.WHITE),"defender tactical urgency")
	var font:=label.get_theme_font("font")
	for line in lines:
		check(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x<=label.size.x,"text fits")
		for ch in line:check(font.has_char(ch.unicode_at(0)),"glyph "+ch)
	if index<local.pads.size():
		var pad:Control=local.pads[index]
		var t:=pad.get_global_transform()
		var at:Vector2=t*pad.buttons[&"dash"]
		var radius:=Vector2(t.x.length(),t.y.length())*54.0
		var box:=panel.get_global_rect()
		var nearest:=at.clamp(box.position,box.end)
		check(((at-nearest)/radius).length_squared()>=1.0,"tactical panel clear of circular dash")

func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	root.size=Vector2i(1200,675)
	TranslationServer.set_locale("zh_CN")
	var local:=Local.instantiate()
	local.duration_seconds=300
	root.add_child(local)
	await physics_frame
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual controls for both seats")
	var k:Shared=local.shared_world
	local.set_physics_process(false)
	local.phase=local.Phase.PLAYING
	local._set_blocked(false)
	k.set_physics_process(false)
	k.start_shift(true)
	k.set_physics_process(false)
	local._update_hud()
	for i in 2:
		var order_y:float=local.huds[i].orders.get_global_transform_with_canvas().origin.y
		var ratio:float=local.panes[i].size.y/local.views[i].get_visible_rect().size.y
		check(order_y*ratio>=local.get_node("MatchHeader").position.y+local.get_node("MatchHeader").size.y,"ticket rail below real score header")
		check(k.markers[i].text=="P%d · %s"%[i+1,tr("Ready")],"switch ready identifies team")
		check(not k.hazard_markers[i].visible,"inactive hazard label hidden")
	check(local.lead_label.text==tr("Tied"),"tie shown")
	tactical(local,0,"准备","开关可用");tactical(local,1,"准备","开关可用")
	await snap(args[0].path_join("ready.png"))
	k.cooks[1].position=k.stations[&"b_switch"].position+Vector3(0,0,1.1)
	k.cooks[2].position=k.obstacles[1].position
	k.refresh_world()
	local._update_hud()
	check(k.markers[1].text.ends_with(tr("Area busy")) and not k.hazard_markers[1].visible,"occupied ready pad displays actual busy")
	check(k.try_interact_result(1,&"b_switch")==Shared.UseResult.REJECTED,"busy pad cannot spawn")
	tactical(local,0,"准备","区域占用");tactical(local,1,"区域占用","开关可用")
	await snap(args[0].path_join("busy.png"))
	k.cooks[2].position=k.spawns[2].position
	k.refresh_world()
	check(k.markers[1].text.ends_with(tr("Ready")),"free pad becomes ready")
	check(k.try_interact_result(1,&"b_switch")==Shared.UseResult.APPLIED,"real rival switch")
	k.refresh_world()
	local._update_hud()
	check(k.markers[1].text.ends_with(tr("Crate")) and k.hazard_markers[1].visible and k.hazard_markers[1].text=="4s","neutral shared crate sign and actual obstacle countdown")
	check(not k.hazard_markers[0].visible and k.markers[0].text.ends_with(tr("Ready")),"other side unaffected")
	check(k.hazard_materials[1].emission_enabled and not k.hazard_materials[0].emission_enabled,"only active pad is lit")
	var pulse:float=k.hazard_materials[1].emission_energy_multiplier
	k.advance_work(.19,{})
	k.refresh_world()
	check(not is_equal_approx(pulse,k.hazard_materials[1].emission_energy_multiplier),"active pad stripe pulses with real round timer")
	tactical(local,0,"准备","箱子");tactical(local,1,"箱子","开关可用",true)
	await snap(args[0].path_join("active.png"))
	# A real ingredient in the defender's hand must not claim an
	# immediately available clear. Put it on an actual nearby counter.
	k.cooks[2].position=k.stations[&"b_fish"].position+Vector3(0,0,1.1)
	check(k.try_interact_result(2,&"b_fish")==Shared.UseResult.APPLIED,"actual defender ingredient")
	tactical(local,1,"空手清除","先放下物品",true)
	k.cooks[2].position=k.stations[&"b_work_1"].position+Vector3(0,0,1.1)
	check(k.try_interact_result(2,&"b_work_1")==Shared.UseResult.APPLIED,"actually stages ingredient")
	k.cooks[2].position=k.stations[&"b_switch"].position+Vector3(0,0,-1.1)
	k.cooks[2].face(Vector3.BACK)
	k.focused[2]=k.target_for(k.cooks[2])
	tactical(local,1,"清除箱子","开关可用",true)
	check(k.try_interact_result(2,&"b_switch")==Shared.UseResult.APPLIED,"real defender clear")
	k.refresh_world()
	local._update_hud()
	check(not k.hazard_markers[1].visible and k.markers[1].text.ends_with(tr("Recharge %ds")%11),"clear leaves visible recharge")
	check(not k.hazard_materials[1].emission_enabled and k.hazard_materials[1].albedo_color==k.hazard_idle_colors[1],"pad restores idle after clear")
	tactical(local,0,"准备","冷却");tactical(local,1,"冷却","开关可用")
	await snap(args[0].path_join("cooldown.png"))
	k.advance_work(11.1,{})
	k.refresh_world()
	check(k.markers[1].text.ends_with(tr("Ready")),"cooldown restores visible ready")
	local._update_hud()
	check(local.served_labels[0].text==tr("Served %d")%0 and local.served_labels[1].text==tr("Served %d")%0,"public served tallies")
	# Use the actual shared recipe/ledger, then refresh both visible scores.
	var state := k.duel_state()
	state.interact(1,&"a_fish")
	state.interact(1,&"a_prep")
	var work:Dictionary[int,StringName]={1:&"a_prep"}
	state.advance(state.rules.chop_time+.01,work)
	state.interact(1,&"a_plates")
	state.interact(1,&"a_prep")
	state.interact(1,&"a_hatch")
	local._update_hud()
	check(state.team_stats(1)[0]==100 and state.team_stats(2)[0]==0,"one actual dish scores for one ledger")
	check(local.served_labels[0].text==tr("Served %d")%1 and local.served_labels[1].text==tr("Served %d")%0,"public independent served counters")
	check(local.lead_label.text=="P1  +100","real lead gap")
	await snap(args[0].path_join("score.png"))
	# Same game settles the shared round and retains distinct ledgers.
	k.advance_work(300,{})
	local._finish()
	check(local.phase==local.Phase.RESULTS,"actual shared result entry")
	local.restart()
	check(local.phase==local.Phase.COUNTDOWN and local.lead_label.text==tr("Tied"),"restart clears score presentation")
	state=null
	local.queue_free()
	await process_frame
	await process_frame
	print("ARENA2 visualization ",checks," checks ",failures," failures")
	quit(int(failures>0))
