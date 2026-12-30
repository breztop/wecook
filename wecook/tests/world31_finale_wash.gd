extends "res://tests/world31_finale_flow.gd"
const Footprint:=preload("res://tests/support/fixture_footprint.gd")
var baseline:=false
var output:=""
func capture(label:String)->void:
	if output.is_empty():return
	kitchen.set_view(1);kitchen.set_zoom(0.0)
	kitchen.camera.position=kitchen._camera_target()
	await process_frame;await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(label+".png"))==OK,"actual paired sink image")
func sashimi(source:StringName,actor:int)->void:
	use_connected(source,actor)
	use_connected(&"rinse1",actor);use_connected(&"rinse1",actor,State.RINSE_TIME);use_connected(&"rinse1",actor)
	use_connected(&"cut1",actor,kitchen.state.rules.chop_time);use_connected(&"cut1",actor)
	use_connected(&"plates1",actor)
	use_connected(&"serve1",actor)
func _run()->void:
	var args:=OS.get_cmdline_user_args();baseline="--baseline" in args
	if not args.is_empty() and not args[0].begins_with("--"):output=args[0]
	var game:=load("res://game/game.tscn").instantiate() as Game
	game.campaign_path="";game.audio.silent=true;root.add_child(game);await process_frame
	game._show_map(true);await process_frame;game.page.park(preload("res://levels/world_order.gd").stop_for_id(27));game._select_level(27);game._start_shift(true)
	kitchen=game.kitchen;kitchen.set_physics_process(false);await physics_frame
	for actor in [1,2]:regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
	var boxes:Array=[]
	for id in [&"wash1",&"drain",&"wash2",&"drain_second"]:
		var result:=Footprint.scan(kitchen.stations[id])
		check(result.complete and result.boxes.size()==1,"actual sink/drain collider "+id)
		boxes.append_array(result.boxes)
	check(Footprint.overlaps(boxes).solid.is_empty(),"four actual solid assemblies do not overlap")
	for pair in [[&"wash1",&"drain"],[&"wash2",&"drain_second"]]:
		var a:Vector3=kitchen.stations[pair[0]].position;var b:Vector3=kitchen.stations[pair[1]].position
		check(absf(a.z-b.z)<.001 and absf(absf(a.x-b.x)-1.18)<.001,"actual paired attachment aligned one tile")
	# Actually serve two different scheduled meals, then put one dirty plate
	# in each independent sink. Do not synthesize inventory or wash timers.
	sashimi(&"beachfishc",1)
	use_connected(&"returns",1);use_connected(&"wash1",1)
	check(kitchen.state.slots[&"wash1"].stack==1 and kitchen.state.in_sink==(0 if baseline else 1),"only first sink loaded, aggregate must include it")
	kitchen.advance_work(10.1,{})
	sashimi(&"beachshrimpb",2)
	use_connected(&"returns",2);use_connected(&"wash2",2)
	check(kitchen.state.served==2 and kitchen.state.slots[&"wash2"].stack==1 and kitchen.state.in_sink==(1 if baseline else 2),"two separate sinks physically loaded")
	use_connected(&"wash1",1);use_connected(&"wash2",2)
	kitchen.advance_work(kitchen.state.rules.wash_time+.01,{1:&"wash1",2:&"wash2"});kitchen.refresh_world()
	var first_slot=kitchen.state.slots[&"drain"];var second_slot=kitchen.state.slots[&"drain_second"]
	print("FINALE WASH first ",first_slot.stack," second ",second_slot.stack," aggregate ",kitchen.state.clean_plates," washed ",kitchen.state.plates_washed)
	check(first_slot.stack==(0 if baseline else 1) and second_slot.stack==(2 if baseline else 1),"both actual washes route to their physical partner")
	check(kitchen.state.clean_plates==6 and kitchen.state.plates_washed==2 and kitchen.state.in_sink==0,"aggregate clean total conserved")
	game._refresh_hud();await capture("paired_drains")
	if not baseline:
		var replica:Kitchen=load("res://levels/level_28/kitchen.tscn").instantiate();root.add_child(replica)
		replica.start_shift(true);replica.set_physics_process(false)
		var Sync=preload("res://network/kitchen_sync.gd")
		check(Sync.new(replica).apply(Sync.new(kitchen).snapshot(1,1),1,0)==1,"ordinary unchanged snapshot")
		check(replica.state.slots[&"drain"].stack==1 and replica.state.slots[&"drain_second"].stack==1 and replica.state.clean_plates==6,"guest actual pair state and aggregate agree")
		replica.free()
		use_connected(&"drain",1);use_connected(&"drain_second",2)
		check(kitchen.state.held_item(1)==Item.PLATE and kitchen.state.held_item(2)==Item.PLATE,"both actual neighboring drains provide plates once")
		use_connected(&"drain",1);use_connected(&"drain_second",2)
		check(first_slot.stack==1 and second_slot.stack==1 and kitchen.state.clean_plates==6,"deposit existing plates to both drains counts")
	game.queue_free();await process_frame
	print("FINALE WASH ",checks," checks ",failures," failures")
	quit(int(failures>0))
