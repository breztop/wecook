extends "res://tests/restaurant/mobile.gd"

func capture(path:String,name:String)->void:
	if path.is_empty():return
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(path.path_join(name+".png"))==OK,"actual render")

func tap(pad)->void:
	touch(4,pad.buttons[&"use_station"],true)
	touch(4,pad.buttons[&"use_station"],false)

func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	var output:=args[0] if args.size()>0 else ""
	var game=Game.instantiate()
	root.add_child(game)
	game.ui.touch_enabled=true
	TranslationServer.set_locale("zh_CN")
	game.begin(1,{"mode":"quick","chapter":1})
	game.set_physics_process(false)
	var s=game.rules.s
	var room=game.room
	var map=room.Map
	var decor:int=s.stations.find_custom(func(m):return m.kind=="decor")
	var chef=room.chefs[0]
	var origin:Vector2i=s.stations[decor].cell
	await process_frame
	await process_frame
	var pad=game.controls.touch
	room.draw(s,0)
	check(room.opening_decor_guide.visible,"initial flower")
	chef.position=map.world(origin+Vector2i.RIGHT)
	chef.face(Vector3.LEFT)
	check(room.aim(0,s).id==decor,"actual aim flower")
	tap(pad)
	check(s.moving[0]==decor,"touch picked actual flower")
	room.draw(s,0)
	check(room.opening_destination_guide.visible and not room.opening_decor_guide.visible,"recommendation replaces source marker")
	var marker:Node3D=room.opening_destination_guide
	var target:Vector2i=map.grid(marker.position)
	check(target!=origin and room.placement_state(0,s,target)==room.Placement.READY,"destination is a real legal placement")
	check(s.stations[decor].cell==origin,"no synthetic placement")
	for i in 25:room.draw(s,0)
	check(is_same(marker,room.opening_destination_guide),"guide reused")
	var old_position:Vector3=chef.position
	chef.position=map.world(target)
	room.draw(s,0)
	check(not marker.visible or map.grid(marker.position)!=target,"occupied candidate is not suggested")
	chef.position=old_position
	room.draw(s,0)
	check(marker.visible and map.grid(marker.position)==target,"valid suggestion restored")
	check(is_same(marker,room.opening_destination_guide),"same marker after candidate changes")
	game.ui.update(s,game.contexts())
	check(game.ui.gameplay.get_node("Layout/LessonCoach/Text").text.contains("标记"),"actual tip explains optional spot")
	await capture(output,"carry")
	# Move to a real empty adjacent tile and face suggested cell.
	var taken:Dictionary=map.occupied(s.stations)
	for d in map.DIRECTIONS:
		var at:Vector2i=target+d
		if map.BOUNDS.has_point(at) and not taken.has(at):
			chef.position=map.world(at)
			chef.face(Vector3(-d.x,0,-d.y))
			if room.aim(0,s).cell==target:break
	check(room.aim(0,s).cell==target,"actual aim destination")
	room.draw(s,0)
	game.ui.update(s,game.contexts())
	await capture(output,"place")
	tap(pad)
	check(s.moving[0]==-1 and s.stations[decor].cell==target and s.tutorial_placed,"touch completed flower")
	room.draw(s,0)
	check(not marker.visible and not room.opening_decor_guide.visible,"guides hidden after true placement")
	check(map.accessible(s.stations,room.player_cells(s)),"preserved route")
	game.ui.update(s,game.contexts())
	await capture(output,"ready")
	var open:Button=game.ui._hud_shop.find_children("*","Button",true,false)[0]
	open.pressed.emit()
	check(s.phase=="open" and s.total==2,"actual start button opens two-guest day")
	await process_frame
	check(not marker.visible and not game.controls.touch.buttons.has(&"rotate"),"service hides prep affordances")
	game.queue_free()
	await process_frame
	print("Opening touch: ",errors," failures")
	quit(int(errors>0))
