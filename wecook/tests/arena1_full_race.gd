extends "res://tests/world01_pier_flow.gd"
const Arena:=preload("res://modes/versus/arena_catalog.gd")
const Match:=preload("res://modes/versus/versus_match.gd")
const Presenter:=preload("res://ui/kitchen_presenter.gd")
var cursor:Vector2i
func snap(dir:String,name:String)->void:
	if dir.is_empty():return
	await process_frame;await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(dir.path_join(name+".png"))==OK,"actual screenshot")
	print("RACE_RENDER ",name," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"/",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func status(local,index:int,token:String,urgent:=false)->void:
	local._update_hud()
	var panel:Control=local.huds[index].bottom.get_node("Feedback")
	var label:Label=panel.get_node("Coach")
	check(panel.visible and label.text.contains(token),"actual arena advice "+label.text+" expected "+token)
	check(not panel.get_global_rect().intersects(local.huds[index].players[0].get_global_rect()),"feedback clear of held item")
	check(label.modulate.is_equal_approx(Color("#ffd785") if urgent else Color.WHITE),"actual urgency")
	var font:=label.get_theme_font("font");var size:=label.get_theme_font_size("font_size")
	var lines:=label.text.split("\n")
	print("FONT ",size," height ",font.get_height(size)," spacing ",label.get_theme_constant("line_spacing")," label ",label.size," lines ",lines.size())
	# A long English dish name needs size 21 in the real shaped
	# label; the old 24px floor let its minimum width escape the
	# compact panel. Verify actual readability AND containment.
	check(size>=20 and size<=28 and font.get_height(size)*lines.size()+label.get_theme_constant("line_spacing")*(lines.size()-1)<=label.size.y,"readable fitted sashimi text")
	check(label.get_minimum_size().x<=label.size.x+.1 and label.get_minimum_size().y<=label.size.y+.1 and panel.get_global_rect().grow(.1).encloses(label.get_global_rect()),"actual shaped sashimi text contained in panel")
	check(Array(lines).all(func(line):return font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=label.size.x),"actual text width fits")
	if index<local.pads.size():
		var pad:Control=local.pads[index]
		var t:=pad.get_global_transform()
		var at:Vector2=t*pad.buttons[&"dash"]
		var r:=Vector2(t.x.length(),t.y.length())*54.0
		var box:=panel.get_global_rect()
		var nearest:=at.clamp(box.position,box.end)
		check(((at-nearest)/r).length_squared()>=1.0,"actual sashimi feedback clear of circular dash button")
	for ch in label.text:
		if ch!="\n":check(label.get_theme_font("font").has_char(ch.unicode_at(0)),"glyph "+ch)
# All interactions use actual target & hand plans. The journey budget uses
# capsule-reachable .59m cells, walk speed 4.5m/s, plus reaction/turn .35s.
# This is a deterministic full five-minute rule replay, not human input.
func travel_use(id:StringName,work:=0.0)->bool:
	var cells:=distances({cursor:0},regions[1])
	var best:=100000;var dest:=cursor
	for cell in approaches[id]:
		if cells.get(cell,100000)<best:best=cells[cell];dest=cell
	check(best<100000,"real reachable approach "+str(id))
	if best==100000:return false
	kitchen.advance_work(.35+float(best)*.59/4.5,{})
	if kitchen.state.phase==State.Phase.FINISHED:return false
	cursor=dest
	var cook=kitchen.cooks[1];var station=kitchen.stations[id]
	cook.position=Vector3(dest.x*.59,.025,dest.y*.59)
	cook.face((station.position-cook.position).slide(Vector3.UP).normalized())
	check(kitchen.target_for(cook)==id,"actual facing "+str(id))
	if not kitchen.state.can_use(1,id) or not kitchen.try_interact(1,id):
		check(false,"real use "+str(id));return false
	if work>0.0:kitchen.advance_work(work+.001,{1:id})
	kitchen.refresh_world()
	return true
func reset_room(room:Kitchen)->void:
	kitchen=room;kitchen.set_physics_process(false);kitchen.set_shift_paused(false)
	regions[1]=reachable(kitchen,kitchen.spawns[1].position)
	cursor=Vector2i(roundi(kitchen.spawns[1].position.x/.59),roundi(kitchen.spawns[1].position.z/.59))
	collect_approaches(1)
	for id in approaches:check(not approaches[id].is_empty(),"30 reachable stations")
func _run()->void:
	var empty:Dictionary[int,StringName]={}
	var args:=OS.get_cmdline_user_args()
	var paths:=Array(args).filter(func(arg):return not arg.begins_with("--"))
	var dir:String=paths[0] if not paths.is_empty() else ""
	root.size=Vector2i(1200,675);TranslationServer.set_locale("zh_CN")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;root.add_child(game)
	game._district=&"arena";game._show_map(false);await process_frame
	game.page.park(0);game.page._update_parked_preview(game.page.PARK_SECONDS)
	check(game.page.preview._wanted==Arena.SCENES[0],"real preview")
	game.lan.local_room=true;game.lan.members={1:1,2:2};game.page.players=2;game.page.refresh_room();game._open_local_duel()
	await physics_frame
	var local=game.local_activity
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	for room in local.kitchens:
		reset_room(room)
		check(room.state.rules.order_schedule.size()==37,"actual original 37 order schedule")
		check(route_steps(&"fish")==12 and route_steps(&"shrimp")==10,"unchanged fair layout")
	check(local.pads.size()==(2 if "--touch" in args else 0),"local touch or desktop")
	status(local,0,"连击0");await snap(dir,"ready")
	reset_room(local.kitchens[0])
	var served:=0;var used:Dictionary={}
	while kitchen.state.elapsed<300 and kitchen.state.phase==State.Phase.RUNNING:
		if kitchen.state.orders.is_empty():
			kitchen.advance_work(.1,{});continue
		var recipe:int=kitchen.state.orders[0].recipe.components
		var stock:=&"fish" if recipe==State.Recipe.FISH else &"shrimp"
		var board:=&"prep" if recipe==State.Recipe.FISH else &"prep_3"
		var hatch:=&"hatch" if served%2==0 else &"hatch_2"
		used[stock]=true
		if not travel_use(stock) or not travel_use(board,kitchen.state.rules.chop_time) or not travel_use(board) or not travel_use(&"plates"):break
		if served==0:
			local.kitchens[1].advance_work(maxf(0,kitchen.state.elapsed-local.kitchens[1].state.elapsed),empty)
			status(local,0,"送");await snap(dir,"plate")
		if not travel_use(hatch):break
		served+=1
		if served==2:
			local.kitchens[1].advance_work(maxf(0,kitchen.state.elapsed-local.kitchens[1].state.elapsed),empty)
			status(local,0,"连击2");status(local,0,"下一单+130")
			await snap(dir,"combo")
		if served>=37:break
	kitchen.advance_work(maxf(0,300-kitchen.state.elapsed),{})
	check(kitchen.state.phase==State.Phase.FINISHED and kitchen.state.elapsed>=300,"real closing bell")
	check(used.size()==2 and kitchen.state.served>=30 and kitchen.state.served==served,"full five minute actual service")
	check(local.kitchens[1].state.served==0,"independent local rival")
	print("P1 full ",kitchen.state.served," missed ",kitchen.state.missed," unserved ",kitchen.state.unserved," score ",kitchen.state.score," streak ",kitchen.state.best_streak)
	var first_score:=kitchen.state.score
	local.kitchens[1].advance_work(maxf(0,300-local.kitchens[1].state.elapsed),empty)
	local._finish()
	check(local.round_data.winner()==1 and first_score>local.kitchens[1].state.score,"actual full result")
	local.restart()
	check(local.kitchens[0].state.served==0 and local.kitchens[1].state.streak==0,"actual rematch resets")
	local.set_physics_process(false);local.phase=local.Phase.PLAYING;local._set_blocked(false)
	# In a separate real rematch, the independent opponent deliberately leaves first ticket until expiry,
	# verifying the warning and real streak reset instead of a synthetic metric.
	reset_room(local.kitchens[1])
	chop(&"shrimp",&"prep_3",1);use_connected(&"plates",1)
	check(kitchen.state.matching_order(kitchen.state.held_item(1))<0,"actual unmatched dish")
	status(local,1,"没有对应订单")
	use_connected(&"work_24",1)
	cursor=Vector2i(roundi(kitchen.cooks[1].position.x/.59),roundi(kitchen.cooks[1].position.z/.59))
	travel_use(&"fish");travel_use(&"prep",kitchen.state.rules.chop_time);travel_use(&"prep");travel_use(&"plates");travel_use(&"hatch")
	check(kitchen.state.streak==1,"rival actual first service")
	var deadline:float=kitchen.state.orders[0].expires_at if not kitchen.state.orders.is_empty() else 8.0+kitchen.state.rules.ticket_lifetime
	kitchen.advance_work(maxf(0,deadline-kitchen.state.elapsed-7.5),{})
	local.kitchens[0].advance_work(maxf(0,kitchen.state.elapsed-local.kitchens[0].state.elapsed),empty)
	status(local,1,"连击1",true)
	await snap(dir,"urgent")
	kitchen.advance_work(8.0,{})
	check(kitchen.state.missed>=1 and kitchen.state.streak==0,"expired real ticket resets streak")
	status(local,1,"连击0",true if not kitchen.state.orders.is_empty() and kitchen.state.orders[0].expires_at-kitchen.state.elapsed<=8 else false)
	kitchen.advance_work(maxf(0,300-kitchen.state.elapsed),{})
	local.kitchens[0].advance_work(maxf(0,300-local.kitchens[0].state.elapsed),empty)
	local._finish()
	local.restart()
	check(local.kitchens[0].state.served==0 and local.kitchens[1].state.streak==0,"second rematch reset")
	print("ARENA1 FULL ",checks," checks ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
