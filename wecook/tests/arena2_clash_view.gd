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
	root.size=Vector2i(844,390) if "--small" in args else Vector2i(1200,675)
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
		check(k.markers[i].text.begins_with("P%d"%[i+1]),"factory identifies team")
		check(not k.obstacles[i].visible,"inactive obstacle hidden")
	check(local.lead_label.text==tr("Tied"),"tie shown")
	k.advance_work(30.1,{})
	k.refresh_world()
	tactical(local,0,tr("Take crate"),tr("Carry and place obstacles"))
	tactical(local,1,tr("Take crate"),tr("Carry and place obstacles"))
	await snap(args[0].path_join("ready.png"))
	k.cooks[1].position=k.stations[&"a_factory"].position+Vector3(0,0,1.1)
	k.duel_state().interact(1,&"a_fish")
	k.focused[1]=&"a_factory"
	check(k.try_interact_result(1,&"a_factory")==Shared.UseResult.REJECTED,"occupied hand cannot take ready crate")
	check(k.duel_state().notice_for(1)=="Free your hands first","rejected factory explains actual needed action")
	tactical(local,0,tr("Crate ready"),tr("Free your hands first"))
	if local.pads.size()==2:check(not local.pads[0].available,"factory button disabled while carrying food")
	await snap(args[0].path_join("factory-blocked.png"))
	k.duel_state().interact(1,&"a_bin")
	check(k.try_interact_result(1,&"a_factory")==Shared.UseResult.APPLIED,"actual own factory use")
	# A rival may use the other factory; the targeted factory's readiness
	# is distinct from the own-factory inventory line on the tactical HUD.
	k.cooks[2].position=k.stations[&"a_factory"].position+Vector3(0,0,1.1)
	k.cooks[2].face(Vector3.FORWARD)
	k.cooks[1].position=Vector3(-8.26,0,1.18)
	await physics_frame
	k.focused[2]=k.target_for(k.cooks[2])
	check(k.focused[2]==&"a_factory","real rival factory target")
	check(k.duel_state().resolve_hand(2,&"a_factory")==Shared.State.HandAction.REJECT,"rival factory still producing")
	k.refresh_world()
	for i in 2:local._frame_side(i)
	tactical(local,1,"P2 · "+tr("Take crate"),"P1 · "+tr("Factory producing"))
	if local.pads.size()==2:check(not local.pads[1].available,"producing rival factory cannot take")
	await snap(args[0].path_join("rival-producing.png"))
	k.focused.erase(2)
	k.cooks[1].position=Vector3(8.26,0,1.18)
	k.cooks[1].face(Vector3.RIGHT)
	k.cooks[2].position=Vector3(12.98,0,2.36)
	await physics_frame
	k.focused[1]=k.target_for(k.cooks[1])
	k.refresh_world()
	for i in 2:local._frame_side(i)
	tactical(local,0,tr("Factory %ds")%30,tr("Place crate"),true)
	check(local.huds[0].players[0].get_node("HeldItem").text==tr("Crate") and not local.huds[0].players[0].get_node("FoodIcon").visible,"carried box uses non-food HUD")
	if local.pads.size()==2:check(local.pads[0].verb=="Place crate" and local.pads[0].available and not local.pads[0].can_throw,"shared middle Use places crate and throw disabled")
	await snap(args[0].path_join("carry.png"))
	check(k.try_interact_result(1,&"placement_1")==Shared.UseResult.APPLIED,"actual rival placement")
	k.cooks[2].position=k.obstacles[0].position+Vector3(0,0,1.1)
	k.cooks[2].face(Vector3.FORWARD)
	k.focused[2]=k.target_for(k.cooks[2])
	k.refresh_world()
	for i in 2:local._frame_side(i)
	check(k.obstacles[0].visible and k.hazard_markers[0].text=="30s","real barrier countdown")
	tactical(local,1,tr("Take crate"),tr("Hold to clear obstacle"))
	if local.pads.size()==2:check(local.pads[1].verb=="Clear" and local.pads[1].available,"shared middle Use clears crate")
	await snap(args[0].path_join("active.png"))
	k.duel_state().interact(2,&"b_fish")
	check(k.try_interact_result(2,&"barrier_0")==Shared.UseResult.REJECTED,"occupied hand cannot clear obstacle")
	tactical(local,1,tr("Crate ready"),tr("Free your hands first"))
	if local.pads.size()==2:check(not local.pads[1].available,"obstacle button disabled while carrying food")
	await snap(args[0].path_join("clear-blocked.png"))
	k.duel_state().interact(2,&"b_bin")
	check(k.try_interact_result(2,&"barrier_0")==Shared.UseResult.HOLD,"defender actual hold")
	var hold:Dictionary[int,StringName]={2:&"barrier_0"}
	k.advance_work(1.5,hold)
	k.refresh_world()
	local._update_hud()
	await snap(args[0].path_join("half-clear.png"))
	k.advance_work(1.6,hold)
	check(not k.obstacles[0].visible and k.obstacles[0].collision_layer==0,"after held clear actual collision removed")
	k.refresh_world()
	await snap(args[0].path_join("cleared.png"))
	local.queue_free()
	await process_frame
	print("ARENA2 CLASH VIEW ",checks," checks ",failures," failures")
	quit(int(failures>0))
