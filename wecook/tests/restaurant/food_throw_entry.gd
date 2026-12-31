extends SceneTree
## Real restaurant game entry, keyboard/touch, shared movement/parcel state.
const Game=preload("res://modes/restaurant/game/game.tscn")
const Map=preload("res://modes/restaurant/levels/corner.gd")
var g
var s:Dictionary
var checks:=0
var errors:=0
var out:=""
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if not ok:
		errors+=1
		push_error(what)
func key(code:Key, down:bool):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=down
	root.push_input(e,true)
func touch(action:StringName,down:bool,cancel:=false):
	var e:=InputEventScreenTouch.new()
	e.index=6
	e.position=g.controls.touch.buttons[action]
	e.pressed=down
	e.canceled=cancel
	root.push_input(e,true)
func pose(p:int,at:Vector3,dir:Vector3):
	g.room.chefs[p].position=at
	g.room.chefs[p].face(dir)
func stock(p:int,key_name:String):
	g.rules.kitchen.set_hand(s,p,g.rules.Menu.item_id(key_name))
	g._refresh_touch()
func step(n:int=40):
	for i in n:g.flight.step(.02)
func capture(name:String):
	if out.is_empty():return
	g.flight.aim(0,g.aim_throw.has(0),Vector2.ZERO)
	g.flight.flight.render()
	g.room.draw(s,0)
	g.ui.update(s,g.contexts())
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join(name+".png"))==OK,"real rendered "+name)
func run():
	var args:=OS.get_cmdline_user_args()
	out=args[0] if not args.is_empty() else ""
	TranslationServer.set_locale("zh_CN")
	root.size=Vector2i(1280,720)
	g=Game.instantiate()
	root.add_child(g)
	await process_frame
	g.ui.touch_enabled=true
	g.begin(2,{"mode":"quick","chapter":1})
	g.set_physics_process(false)
	s=g.rules.s
	check(g.controls.touch.buttons.has(&"throw_food") and not g.controls.touch.can_throw,"empty prep has inactive throw")
	var decor:int=s.stations.find_custom(func(m):return m.kind=="decor")
	var loc:Vector3=Map.world(s.stations[decor].cell)
	pose(0,loc+Vector3.BACK*Map.PITCH,Vector3.FORWARD)
	g._refresh_touch()
	await capture("prep_empty")
	key(KEY_E,true);key(KEY_E,false)
	check(s.moving[0]==decor and g.controls.touch.buttons.has(&"rotate") and not g.controls.touch.buttons.has(&"throw_food"),"furniture replaces throw at same slot")
	await capture("prep_furniture")
	var old:int=s.stations[decor].rot
	key(KEY_Q,true);key(KEY_Q,false)
	check(s.stations[decor].rot!=old and g.flight.flight.food.parcels.is_empty(),"Q rotates furniture only")
	pose(0,loc+Vector3.BACK*Map.PITCH,Vector3.FORWARD)
	key(KEY_E,true);key(KEY_E,false)
	if s.moving[0]>=0:
		# Return the furnishing through the same game arrangement authority.
		g.act(0,"use","")
	check(s.moving[0]<0 and g.controls.touch.buttons.has(&"throw_food"),"put down restores throw")
	g.command("advance")
	check(s.phase=="open","open service")
	pose(0,Vector3(-3,0,0),Vector3.RIGHT)
	pose(1,Vector3(0,0,0),Vector3.LEFT)
	stock(0,"lettuce")
	check(g.controls.touch.can_throw,"raw ingredient enables throw")
	await capture("service_raw")
	touch(&"throw_food",true)
	check(g.aim_throw.has(0) and s.hands[0]=="lettuce","hold aims without inventory loss")
	await capture("service_aim")
	touch(&"throw_food",false,true)
	check(not g.aim_throw.has(0) and s.hands[0]=="lettuce","cancel does not launch")
	touch(&"throw_food",true);touch(&"throw_food",false)
	check(s.hands[0]=="" and g.flight.flight.food.parcels.size()==1,"real touch launches")
	check(g.flight.encode().size()==9,"canonical 9 field codec")
	if not out.is_empty():
		g.flight.step(.15)
		await capture("service_airborne")
	step()
	check(s.hands[1]=="lettuce" and g.flight.flight.food.parcels.is_empty(),"teammate catches only once")
	pose(0,Vector3(-3,0,0),Vector3.RIGHT)
	pose(1,Vector3(5,0,3),Vector3.LEFT)
	stock(0,"lettuce")
	key(KEY_Q,true);key(KEY_Q,false)
	check(s.hands[0]=="" and g.flight.flight.food.parcels.size()==1,"keyboard releases flight")
	step()
	check(g.flight.flight.food.parcels.size()==1,"floor food remains recoverable")
	if g.flight.flight.food.parcels.size():
		var parcel=g.flight.flight.food.parcels.values()[0]
		pose(0,parcel.target,Vector3.LEFT)
		g._refresh_touch()
		check(g.touch_context(0)[0]=="Take","loose floor food uses shared take")
		touch(&"use_station",true);touch(&"use_station",false)
		check(s.hands[0]=="lettuce" and g.flight.flight.food.parcels.is_empty(),"real touch retrieves floor food")
	# Same canonical board placement as a cooperative thrown ingredient.
	var board:int=s.stations.find_custom(func(m):return m.kind=="counter")
	var board_at:Vector3=Map.world(s.stations[board].cell)
	pose(0,board_at+Vector3.BACK*3.6,Vector3.FORWARD)
	pose(1,Vector3(5,0,3),Vector3.LEFT)
	stock(0,g.Menu.key(g.Menu.I.CUT_LETTUCE))
	check(g.controls.touch.can_throw,"cut ingredient enables throw")
	key(KEY_Q,true);key(KEY_Q,false)
	step()
	check(s.stations[board].item==g.Menu.key(g.Menu.I.CUT_LETTUCE) and g.flight.flight.food.parcels.is_empty(),"valid tabletop receives canonical cut ingredient")
	check(not g.flight.apply_packet(PackedInt32Array([1,2,3])),"reject truncated loose-food record")
	pose(0,Vector3(-3,0,0),Vector3.RIGHT)
	pose(1,Vector3(0,0,0),Vector3.LEFT)
	for forbidden in ["plate","dirty","burger"]:
		stock(0,forbidden)
		check(not g.controls.touch.can_throw,"forbidden "+forbidden)
		if forbidden=="plate": await capture("service_plate_disabled")
		key(KEY_Q,true);key(KEY_Q,false)
		check(s.hands[0]==forbidden and g.flight.flight.food.parcels.is_empty(),"cannot throw "+forbidden)
	print("RESTAURANT FLIGHT %d checks %d failures" % [checks,errors])
	g.queue_free()
	await process_frame
	quit(int(errors!=0))
