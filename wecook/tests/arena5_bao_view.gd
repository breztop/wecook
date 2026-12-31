extends "res://tests/world01_pier_flow.gd"
const Arena := preload("res://modes/versus/arena_catalog.gd")
const Modes := preload("res://modes/mode_catalog.gd")
const Match := preload("res://modes/versus/versus_match.gd")
func snap(dir:String,name:String)->void:
	if dir.is_empty():return
	await process_frame;await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dir.path_join(name+".png"))==OK,"actual rendered frame")

func reachable(room:Kitchen,start:Vector3)->Dictionary:
	var origin:=Vector2i(roundi(start.x/.59),roundi(start.z/.59))
	var queue:Array[Vector2i]=[origin]
	var found:Dictionary={origin:true}
	var tested:Dictionary={origin:true}
	var q:=PhysicsShapeQueryParameters3D.new()
	var capsule:=CapsuleShape3D.new();capsule.radius=.29;capsule.height=1.13
	q.shape=capsule;q.collision_mask=1
	var i:=0
	while i<queue.size():
		var cell:=queue[i];i+=1
		for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var n:Vector2i=cell+d
			if tested.has(n):continue
			tested[n]=true
			var at:=Vector3(n.x*.59,.025,n.y*.59)
			if not room.motion.support(at):continue
			q.transform=Transform3D(Basis.IDENTITY,at+Vector3(0,.59,0))
			if room.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():found[n]=true;queue.append(n)
	return found

func status(local,side:int,token:String,urgent:=false)->void:
	local._update_hud()
	var panel:Control=local.huds[side].bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	check(panel.visible and label.text.contains(token),"actual bao feedback "+token+": "+label.text)
	check(not panel.get_global_rect().intersects(local.huds[side].players[0].get_global_rect()),"actual bao panel clear of hands")
	check(label.modulate.is_equal_approx(Color("#ffd785") if urgent else Color.WHITE),"only steam burn window and burnt food marked urgent")
	var lines:=label.text.split("\n")
	var font:=label.get_theme_font("font")
	var size:=label.get_theme_font_size("font_size")
	check(lines.size()>=2 and lines.size()<=3 and size>=16 and size<=28 and font.get_height(size)*lines.size()+label.get_theme_constant("line_spacing")*(lines.size()-1)<=label.size.y,"actual three-line bao feedback fits")
	if side<local.pads.size():
		var pad:Control=local.pads[side]
		var t:=pad.get_global_transform()
		var at:Vector2=t*pad.buttons[&"dash"]
		var radius:=Vector2(t.x.length(),t.y.length())*54.0
		var box:=panel.get_global_rect()
		var nearest:=at.clamp(box.position,box.end)
		check(((at-nearest)/radius).length_squared()>=1.0,"actual bao panel clear of circular dash")
	for line in lines:
		check(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=label.size.x,"actual bao feedback line fits "+line)
		for ch in line:check(font.has_char(ch.unicode_at(0)),"bao feedback glyph "+ch)

func dough(proof:StringName,local)->void:
	use_connected(&"flour",1)
	status(local,0,tr("Load flour at mixer"))
	use_connected(&"mix",1)
	status(local,0,tr("Hold to knead %ds")%ceili(kitchen.state.rules.mix_time))
	use_connected(&"mix",1,kitchen.state.rules.mix_time)
	status(local,0,tr("Take dough to proof"))
	use_connected(&"mix",1)
	check(kitchen.state.held_item(1)==Item.BAO_KNEADED,"actual kneaded dough")
	status(local,0,tr("Add kneaded dough"))
	use_connected(proof,1)

func form_bun(proof:StringName,pork:bool,local,dir:String,prepared_pork:=false)->void:
	if kitchen.state.slots[proof].item==Item.BAO_KNEADED:
		kitchen.advance_work(maxf(0,State.BAO_PROOF_TIME-kitchen.state.slots[proof].timer)+.01,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[proof].item==Item.BAO_PROOFED,"actual proof ready")
	use_connected(proof,1)
	status(local,0,tr("Roll wrapper for pork" if pork else "Form mantou from dough"))
	if pork:
		use_connected(&"roll",1)
		status(local,0,tr("Hold to roll %ds")%ceili(State.BAO_ROLL_TIME))
		use_connected(&"roll",1,State.BAO_ROLL_TIME)
		status(local,0,tr("Take wrapper to form"))
		use_connected(&"roll",1)
		status(local,0,tr("Add wrapper"))
		use_connected(&"form",1)
		if prepared_pork:
			status(local,0,tr("Take prepared pork"))
			use_connected(&"bench_2",1)
		else:
			status(local,0,tr("Chop pork for wrapper"))
			chop(&"pork",&"prep",1)
		status(local,0,tr("Fill wrapper with pork"))
		use_connected(&"form",1)
		var formed:State.Slot=kitchen.state.slots[&"form"]
		check(formed.item==Item.RAW_PORK_BAO and formed.timer==0 and kitchen.state.resolve_hand(1,&"form")==State.HandAction.HOLD,"raw pork bun ID alone does not allow picking up")
		status(local,0,tr("Hold to form %ds")%2)
		use_connected(&"form",1,1.0)
		check(formed.item==Item.RAW_PORK_BAO and formed.timer>0 and formed.timer<State.BAO_FORM_TIME and kitchen.state.resolve_hand(1,&"form")==State.HandAction.HOLD,"same raw pork bun item remains unfinished at half time")
		status(local,0,tr("Hold to form %ds")%1)
		await snap(dir,"pork_forming")
		use_connected(&"form",1,State.BAO_FORM_TIME-formed.timer)
		check(formed.item==Item.RAW_PORK_BAO and formed.timer>=State.BAO_FORM_TIME and kitchen.state.resolve_hand(1,&"form")==State.HandAction.BAO_TRANSFER,"same item really becomes collectable when shaping timer completes")
	else:
		use_connected(&"form",1)
		status(local,0,tr("Hold to form %ds")%2)
		use_connected(&"form",1,State.BAO_FORM_TIME)
	status(local,0,tr("Shaped bun ready · take it"))
	if pork:await snap(dir,"pork_ready")
	use_connected(&"form",1)
	check(kitchen.state.held_item(1)==(Item.RAW_PORK_BAO if pork else Item.RAW_MANTOU),"real formed bun")
	status(local,0,tr("Load an empty steamer"))

func bun(proof:StringName,steam:StringName,pork:bool,local,dir:String)->void:
	await form_bun(proof,pork,local,dir)
	use_connected(steam,1)
	local._update_hud()
	status(local,0,tr("steam %ds")%ceili(kitchen.state.rules.steam_time))
	await snap(dir,"steam_%s"%pork)
	kitchen.advance_work(kitchen.state.rules.steam_time+.01,{})
	kitchen.refresh_world()
	status(local,0,tr("Take plate for hot bun"))
	use_connected(&"plates",1)
	status(local,0,tr("Plate the hot bun"))
	use_connected(steam,1)
	check(kitchen.state.held_item(1)==(Item.PORK_BAO_DISH if pork else Item.MANTOU_DISH),"actual steamed plated bun")
	if pork:kitchen.advance_work(maxf(0,30.01-kitchen.state.elapsed),{})
	status(local,0,tr("Serve the finished dish"))
	use_connected(&"hatch",1)

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(arg):return not arg.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var source:State.Rules=load(Arena.SOURCES[4])
	check(source.validation_error().is_empty(),"actual preview source is valid")
	for seconds in Match.DURATIONS:
		var rules:=Match.rules_for(source,seconds)
		check(rules.order_schedule.size()==Match.ticket_count(seconds,30) and rules.ticket_lifetime==100 and rules.order_schedule[1].y==1,"authored equal bao schedule")
	check(Modes.create(&"versus_bao").kitchen_scene_path==Arena.SCENES[4] and Modes.create(&"versus_bao").version==3,"actual registered fifth mode and matching layout compatibility")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game._district=&"arena";game._show_map(false);await process_frame
	var route=game.page.route
	game.page.park(2)
	for i in 500:
		var delta:Vector3=route.stop(4)-route.target
		if delta.length()<.24:break
		route.drive(Vector2(delta.x,delta.z).limit_length(),1.0/60.0,15)
	check(route.target.distance_to(route.stop(4))<.35,"van really reaches new southwest stop")
	game.page.park(4);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[4],"real fifth preview")
	game.page.preview.render_now()
	check(game.page.preview.kitchen!=null,"actual preview loaded")
	await snap(dir,"map")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	var local=game.local_activity
	check(is_instance_valid(local) and local.kitchens.size()==2,"actual fifth local entry")
	if not is_instance_valid(local):quit(1);return
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	for i in 2:
		kitchen=local.kitchens[i];kitchen.set_physics_process(false)
		check(kitchen.scene_file_path==Arena.SCENES[4] and kitchen.stations.size()==16 and kitchen.state.rules.recipes.size()==2 and kitchen.state.rules.auto_plates,"identical real two-bun arena")
		regions[1]=reachable(kitchen,kitchen.spawns[1].position)
		collect_approaches(1)
		for id in kitchen.stations:check(not approaches[id].is_empty(),"reachable fixture "+str(id))
		check(kitchen.motion.decks.size()==2,"actual joined L shaped deck")
	check(local.pads.size()==(2 if "--touch" in args else 0),"actual touch layouts")
	local._update_hud();await process_frame;local._update_hud()
	for i in 2:
		var oy:float=local.huds[i].orders.get_global_transform_with_canvas().origin.y
		var ratio:float=local.panes[i].size.y/local.views[i].get_visible_rect().size.y
		check(oy*ratio>=local.get_node("MatchHeader").position.y+local.get_node("MatchHeader").size.y,"tickets below score header")
	status(local,0,tr("idle"));status(local,1,tr("idle"))
	await snap(dir,"ready")
	kitchen=local.kitchens[0];regions[1]=reachable(kitchen,kitchen.spawns[1].position)
	dough(&"proof1",local);dough(&"proof2",local)
	check(kitchen.state.slots[&"proof1"].item in [Item.BAO_KNEADED,Item.BAO_PROOFED] and kitchen.state.slots[&"proof2"].item in [Item.BAO_KNEADED,Item.BAO_PROOFED],"parallel actual proof slots")
	status(local,0,tr("proof %ds")%6)
	status(local,1,tr("idle"))
	await snap(dir,"proof")
	kitchen.advance_work(30.0,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[&"proof1"].item==Item.BAO_PROOFED and kitchen.state.slots[&"proof2"].item==Item.BAO_PROOFED and kitchen.state.food_burned==0,"both actual risen doughs safe after thirty seconds waiting")
	status(local,0,tr("risen"))
	TranslationServer.set_locale("en");status(local,0,"risen")
	TranslationServer.set_locale("zh_CN");local._update_hud()
	await snap(dir,"proof_wait")
	await bun(&"proof1",&"steam",false,local,dir)
	await bun(&"proof2",&"steam_2",true,local,dir)
	check(kitchen.state.served==2 and kitchen.state.score==255 and local.kitchens[1].state.served==0,"actual two dishes and independent score")
	local._update_hud();await snap(dir,"score")
	var empty:Dictionary[int,StringName]={}
	for room in local.kitchens:room.advance_work(300,empty)
	local._finish()
	check(local.phase==local.Phase.RESULTS and local.round_data.winner()==1,"actual bell and scoring")
	local.restart()
	check(local.kitchens[0].state.served==0 and local.kitchens[0].state.slots[&"proof1"].item==Item.EMPTY,"rematch reset")
	# A second actual production replay overlaps both hot windows. Pork
	# is prepared during automatic proof and staged near the relocated form.
	local.phase=local.Phase.PLAYING;local._set_blocked(false)
	kitchen=local.kitchens[0];kitchen.set_physics_process(false)
	kitchen.advance_work(30.01,{})
	dough(&"proof1",local);dough(&"proof2",local)
	status(local,0,tr("Proofing · chop pork"))
	chop(&"pork",&"prep",1)
	status(local,0,tr("Stage item · free hands"))
	use_connected(&"bench_2",1)
	check(kitchen.state.slots[&"bench_2"].item==Item.CUT_PORK,"actual cut filling staged beside form during proof")
	await form_bun(&"proof1",true,local,"",true)
	use_connected(&"steam",1)
	await form_bun(&"proof2",false,local,"")
	use_connected(&"steam_2",1)
	kitchen.advance_work(maxf(0,kitchen.state.rules.steam_time-kitchen.state.slots[&"steam_2"].timer)+.01,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[&"steam"].item==Item.HOT_PORK_BAO and kitchen.state.slots[&"steam_2"].item==Item.HOT_MANTOU,"actual overlapping hot windows")
	status(local,0,tr("ready %ds left")%24)
	status(local,1,tr("idle"))
	TranslationServer.set_locale("en");status(local,0,"ready 24s left")
	TranslationServer.set_locale("zh_CN");local._update_hud()
	await snap(dir,"dual_ready")
	kitchen.advance_work(maxf(0,kitchen.state.rules.steam_time+kitchen.state.rules.burn_grace-2.7-kitchen.state.slots[&"steam"].timer),{})
	kitchen.refresh_world()
	status(local,0,tr("ready %ds left")%3,true)
	await snap(dir,"warning")
	kitchen.advance_work(3.0,{})
	kitchen.refresh_world()
	check(kitchen.state.slots[&"steam"].item==Item.BAO_BURNT and kitchen.state.slots[&"steam_2"].item==Item.HOT_MANTOU,"one actual missed steam window while other bun remains hot")
	status(local,0,tr("burnt"),true)
	status(local,0,tr("Take plate for hot bun"),true)
	await snap(dir,"burnt")
	use_connected(&"plates",1);status(local,0,tr("Plate the hot bun"),true)
	use_connected(&"steam_2",1)
	status(local,0,tr("Serve the finished dish"),true)
	use_connected(&"hatch",1)
	status(local,0,tr("Discard burnt food · try again"),true)
	use_connected(&"plates",1)
	check(kitchen.state.held_item(1)==Item.PLATE and not kitchen.state.can_use(1,&"steam"),"plate cannot collect actual burnt bun")
	check(kitchen.state.resolve_hand(1,&"plates")==State.HandAction.RACK_TRANSFER,"actual clean plate return available")
	status(local,0,tr("Return clean plate"),true)
	await snap(dir,"burnt_return")
	use_connected(&"plates",1)
	check(kitchen.state.held_item(1)==Item.EMPTY and kitchen.state.clean_plates==4,"returned plate restores actual rack")
	status(local,0,tr("Discard burnt food · try again"),true)
	use_connected(&"steam",1);use_connected(&"waste",1)
	check(kitchen.state.food_burned==1 and kitchen.state.food_discarded==1 and kitchen.state.slots[&"steam"].item==Item.EMPTY and kitchen.state.clean_plates==4,"actual discard and automatic plate inventory restored")
	check(local.kitchens[1].state.served==0 and local.kitchens[1].state.slots[&"steam"].item==Item.EMPTY and local.kitchens[1].state.clean_plates==4,"rival venue entirely independent")
	local._update_hud();await snap(dir,"recovery")
	print("ARENA5 ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
