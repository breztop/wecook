extends "res://tests/arena5_pipeline_view.gd"
const Presenter:=preload("res://ui/kitchen_presenter.gd")
func geometry(side:int)->void:
	var hud=local.huds[side]
	var panel:Control=hud.bottom.get_node("Feedback")
	if panel.visible:check(not panel.get_global_rect().intersects(hud.players[0].get_global_rect()),"actual post-frame hand and feedback clear")
func picture(dir:String,name:String)->void:
	if dir.is_empty():return
	await frame(dir,name)
	if is_instance_valid(local) and local.phase==local.Phase.PLAYING:
		for side in 2:geometry(side)
	print("BAO TOUCH RENDER ",name," calls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func button(side:int,id:StringName,title:String,custom:=true)->void:
	check(kitchen.state.can_use(1,id),"real legal station plan "+str(id))
	check(kitchen.state.touch_action_label(1,id)==(title if custom else ""),"canonical work/plate button "+title)
	if local.pads.is_empty():return
	touch_usable(side,id)
	var pad:Control=local.pads[side]
	check(pad._button_title(&"use_station")==tr(title),"actual localized touch button "+title)
	check(pad.get_theme_default_font().get_string_size(tr(title),HORIZONTAL_ALIGNMENT_LEFT,-1,21).x<=108,"actual touch label fits")
	for c in tr(title):check(pad.get_theme_default_font().has_char(c.unicode_at(0)),"actual button glyph "+c)
func pickup_hint(side:int,id:StringName,raw:String,zh:String)->void:
	var station=kitchen.stations[id]
	var cook=kitchen.cooks[1]
	var focused:=false
	for cell in approaches[id]:
		cook.position=Vector3(cell.x*.59,.025,cell.y*.59)
		cook.face((station.position-cook.position).slide(Vector3.UP).normalized())
		if kitchen.target_for(cook)==id:
			kitchen.focused[1]=id;focused=true;break
	check(focused and kitchen.state.action_hint(1,id)==raw,"exact actual focused bao pickup phrase")
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		local._update_hud()
		var label:Label=local.huds[side].players[0].get_node("InteractionHint")
		var expected:=zh if locale=="zh_CN" else raw
		check(label.tr(label.text)==expected,"actual player hint localized "+expected)
		for c in expected:check(label.get_theme_font("font").has_char(c.unicode_at(0)),"actual pickup hint glyph "+c)
	TranslationServer.set_locale("zh_CN");local._update_hud()
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(a):return not a.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(4);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[4],"formal fifth arena flag")
	game.page.preview.render_now();await picture(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2,"actual independent kitchens")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	reset_room(local.kitchens[0])
	use_connected(&"flour",1);use_connected(&"mix",1)
	check(kitchen.state.resolve_hand(1,&"mix")==State.HandAction.HOLD,"actual mixer HOLD")
	button(0,&"mix","Knead");feedback(0,tr("Hold to knead %ds")%ceili(kitchen.state.rules.mix_time))
	await picture(dir,"knead")
	use_connected(&"mix",1,.8)
	check(kitchen.state.resolve_hand(1,&"mix")==State.HandAction.HOLD,"partial actual knead still hold")
	button(0,&"mix","Knead")
	use_connected(&"mix",1,kitchen.state.rules.mix_time-kitchen.state.slots[&"mix"].timer)
	check(kitchen.state.resolve_hand(1,&"mix")==State.HandAction.BAO_TRANSFER,"actual kneaded dough becomes transferable")
	button(0,&"mix","Take",false)
	use_connected(&"mix",1);use_connected(&"proof1",1);wait_proof(&"proof1")
	use_connected(&"proof1",1);use_connected(&"form",1)
	check(kitchen.state.resolve_hand(1,&"form")==State.HandAction.HOLD,"actual mantou initially hold")
	button(0,&"form","Shape");await picture(dir,"mantou_shape")
	use_connected(&"form",1,State.BAO_FORM_TIME);button(0,&"form","Take",false)
	use_connected(&"form",1);use_connected(&"steam",1);hot(&"steam")
	use_connected(&"plates",1)
	check(kitchen.state.resolve_hand_plan(1,&"steam").y==State.FoodOp.PLATE_COOKED,"actual plate cooked mantou plan")
	button(0,&"steam","Plate");await picture(dir,"plate")
	use_connected(&"steam",1);use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==105 and kitchen.state.clean_plates==4,"actual first mantou and auto plate")
	proof(&"proof2");wait_proof(&"proof2");use_connected(&"proof2",1);use_connected(&"roll",1)
	check(kitchen.state.resolve_hand(1,&"roll")==State.HandAction.HOLD,"actual unrolled dough requires hold")
	button(0,&"roll","Roll dough");feedback(0,tr("Hold to roll %ds")%ceili(State.BAO_ROLL_TIME))
	await picture(dir,"roll")
	TranslationServer.set_locale("en");button(0,&"roll","Roll dough");await picture(dir,"english");TranslationServer.set_locale("zh_CN")
	use_connected(&"roll",1,State.BAO_ROLL_TIME);button(0,&"roll","Take",false)
	use_connected(&"roll",1);use_connected(&"form",1)
	chop(&"pork",&"prep",1);use_connected(&"form",1)
	var form:State.Slot=kitchen.state.slots[&"form"]
	check(form.item==Item.RAW_PORK_BAO and form.timer==0 and kitchen.state.resolve_hand(1,&"form")==State.HandAction.HOLD,"same raw pork ID not collectable")
	button(0,&"form","Shape");feedback(0,tr("Hold to form %ds")%ceili(State.BAO_FORM_TIME))
	await picture(dir,"pork_hold")
	use_connected(&"form",1,.8)
	check(form.item==Item.RAW_PORK_BAO and form.timer>0 and form.timer<State.BAO_FORM_TIME and kitchen.state.resolve_hand(1,&"form")==State.HandAction.HOLD,"same item during real partial hold")
	button(0,&"form","Shape")
	use_connected(&"form",1,State.BAO_FORM_TIME-form.timer)
	check(form.item==Item.RAW_PORK_BAO and kitchen.state.resolve_hand(1,&"form")==State.HandAction.BAO_TRANSFER,"same item only now take")
	button(0,&"form","Take",false);feedback(0,tr("Shaped bun ready · take it"))
	await picture(dir,"pork_take")
	use_connected(&"form",1);use_connected(&"steam_2",1);hot(&"steam_2")
	use_connected(&"plates",1);button(0,&"steam_2","Plate")
	use_connected(&"steam_2",1);use_connected(&"bench_2",1)
	kitchen.advance_work(maxf(0,30.01-kitchen.state.elapsed),{})
	pickup_hint(0,&"bench_2","Pick up pork bao dish","拿取猪肉包")
	await picture(dir,"pork_pickup")
	use_connected(&"plates",1)
	check(kitchen.state.resolve_hand(1,&"bench_2")==State.HandAction.PLATE_SWAP,"actual staged dish exchange")
	button(0,&"bench_2","Swap");await picture(dir,"swap")
	use_connected(&"bench_2",1);use_connected(&"hatch",1)
	use_connected(&"bench_2",1);use_connected(&"plates",1)
	check(kitchen.state.served==2 and kitchen.state.score==255 and kitchen.state.clean_plates==4,"actual two buns plus same staged blank returned")
	check(local.kitchens[1].state.served==0 and local.kitchens[1].state.clean_plates==4,"rival independent")
	# Second side: one completed matching mantou staged safely, a
	# different unserved mantou actually burns while all steaming stops.
	reset_room(local.kitchens[1])
	proof(&"proof1");proof(&"proof2")
	wait_proof(&"proof1");use_connected(&"proof1",1);form_mantou();use_connected(&"steam",1);hot(&"steam")
	use_connected(&"plates",1);collect(&"steam",Item.MANTOU_DISH);use_connected(&"bench_2",1)
	wait_proof(&"proof2");use_connected(&"proof2",1);form_mantou();use_connected(&"steam_2",1)
	kitchen.advance_work(kitchen.state.rules.steam_time+kitchen.state.rules.burn_grace+.02,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[&"steam_2"].item in State.BURNT and kitchen.state.slots[&"steam"].item==Item.EMPTY and kitchen.state.matching_order(Item.MANTOU_DISH)>=0 and kitchen.state.slots[&"bench_2"].item==Item.MANTOU_DISH,"actual burnt steamer and matched safe meal")
	feedback(1,tr("Collect a staged meal"),true);touch_usable(1,&"bench_2")
	pickup_hint(1,&"bench_2","Pick up mantou dish","拿取馒头")
	await picture(dir,"burnt_order")
	var presenter:=Presenter.new();var start:=Time.get_ticks_usec()
	for i in 5000:presenter.race_bao_status(kitchen.state,1)
	print("BAO TOUCH HUD 5000 usec ",Time.get_ticks_usec()-start," static MiB ",Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0)
	use_connected(&"bench_2",1);use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==105 and kitchen.state.missed==0,"actual matched mantou first")
	feedback(1,tr("Discard burnt food · try again"),true)
	use_connected(&"steam_2",1);use_connected(&"waste",1)
	check(kitchen.state.food_burned==1 and kitchen.state.food_discarded==1 and kitchen.state.slots[&"steam_2"].item==Item.EMPTY,"actual burnt cleanup remains available")
	proof(&"proof1");wait_proof(&"proof1");use_connected(&"proof1",1);roll_wrapper();fill_pork();use_connected(&"steam",1);hot(&"steam")
	use_connected(&"plates",1);collect(&"steam",Item.PORK_BAO_DISH);use_connected(&"hatch",1)
	check(kitchen.state.served==2 and kitchen.state.score==255 and kitchen.state.clean_plates==4,"actual rival two dishes and four plates")
	await picture(dir,"score")
	var empty:Dictionary[int,StringName]={}
	for room in local.kitchens:room.advance_work(300,empty)
	local._finish();check(local.phase==local.Phase.RESULTS and local.round_data.winner()==0,"actual final draw")
	local.restart();check(local.kitchens[0].state.clean_plates==4 and local.kitchens[1].state.clean_plates==4,"actual rematch resets")
	print("BAO TOUCH ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
