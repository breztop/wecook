extends SceneTree
const Game:=preload("res://game/game.gd")
const Order:=preload("res://levels/world_order.gd")
const Item:=Game.Kitchen.State.Item
var room:Game.Kitchen
var game:Game
var motion
var north:Node3D
var south:Node3D
var failures:=0
var actor:int
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	if not ok:failures+=1;push_error(label)
func stop_input():
	for key in ["move_left","move_right","move_forward","move_back"]:Input.action_release(key)
func steer(at:Vector3):
	var d:=at-room.cooks[actor].position
	stop_input()
	if d.x>.11:Input.action_press("move_right")
	elif d.x<-.11:Input.action_press("move_left")
	if d.z>.11:Input.action_press("move_back")
	elif d.z<-.11:Input.action_press("move_forward")
func move_rel(deck:Node3D,local:Vector3,limit:=4200)->bool:
	var deadline:=Time.get_ticks_msec()+limit
	while room.cooks[actor].position.distance_to(deck.position+local)>.22 and Time.get_ticks_msec()<deadline:
		steer(deck.position+local);await physics_frame
	stop_input()
	var ok:=room.cooks[actor].position.distance_to(deck.position+local)<.36
	if not ok:print("MOVE FAIL ",actor," target ",deck.position+local," actual ",room.cooks[actor].position," elapsed ",room.state.elapsed)
	return ok
func focus(deck:Node3D,id:StringName,local:Vector3)->bool:
	if not await move_rel(deck,local):return false
	var target:Vector3=room.stations[id].position
	steer(target);await create_timer(.055).timeout;stop_input()
	var deadline:=Time.get_ticks_msec()+1200
	while room.focused.get(actor,&"")!=id and Time.get_ticks_msec()<deadline:
		steer(room.stations[id].position);await physics_frame;stop_input();await physics_frame
	var ok:bool=room.focused.get(actor,&"")==id
	if not ok:print("FOCUS FAIL ",actor," expected ",id," actual ",room.focused," pos ",room.cooks[actor].position)
	return ok
func action(wait:=.12):
	Input.action_press("use_station")
	await create_timer(wait).timeout
	Input.action_release("use_station")
	await create_timer(.20).timeout
func until_done(done:Callable,limit:=5000)->bool:
	var deadline:=Time.get_ticks_msec()+limit
	while not done.call() and Time.get_ticks_msec()<deadline:await process_frame
	return done.call()
func crossing(src:Node3D,dst:Node3D)->bool:
	var dir:=1.0 if src==north else -1.0
	# Approach the unobstructed centre lane from the real deck interior.
	if not await move_rel(src,Vector3(0,.001,dir*(src.extent.y-1.35))):return false
	var now:float=motion.clock
	var stamp:=INF;var plan:Dictionary={}
	for i in 160:
		var t:=now+.70+i*.10
		var p:Dictionary=motion.plan_at(t)
		if p.safe and p.two:
			stamp=t;plan=p;break
	if is_inf(stamp):return false
	var x:float=plan.down if dir>0 else plan.up
	var deadline:=Time.get_ticks_msec()+19000
	while motion.clock<stamp and Time.get_ticks_msec()<deadline:
		# First track source centre, then enter the chosen clear world
		# lane near the real common authority phase.
		var target:=Vector3(src.position.x,.001,-dir*1.35) if motion.clock<stamp-.65 else Vector3(x,.001,-dir*.95)
		steer(target);await physics_frame
	var end:=Time.get_ticks_msec()+2600
	while Time.get_ticks_msec()<end:
		steer(Vector3(x,.001,dir*1.12));await physics_frame
		if motion.support(room.cooks[actor].position)==dst and room.cooks[actor].position.z*dir>.55:
			stop_input()
			print("RAFT LAN crossed actor ",actor," t ",room.state.elapsed," at ",room.cooks[actor].position)
			return true
	stop_input()
	print("RAFT LAN crossing fail ",actor," from ",src.name," t ",room.state.elapsed," actual ",room.cooks[actor].position," planned ",plan)
	return false
func actual_host_flow():
	check(await crossing(north,south),"host actual first north to south crossing")
	check(await focus(south,&"lettuce",Vector3(2.36,.001,.59)),"host actual lettuce approach")
	await action()
	check(await until_done(func():return room.state.held_item(actor)==Item.LETTUCE),"host actual lettuce pickup")
	check(await focus(south,&"prep_2",Vector3(3.54,.001,-.59)),"host actual board approach")
	await action(room.state.rules.chop_time+.22)
	check(await until_done(func():return room.state.slots[&"prep_2"].item==Item.CUT_LETTUCE),"host cut actual lettuce")
	await action()
	check(await until_done(func():return room.state.held_item(actor)==Item.CUT_LETTUCE),"host takes actual cut lettuce")
	check(await crossing(south,north),"host physically crosses carrying chopped ingredient")
	check(await focus(north,&"work_3",Vector3(-1.77,.001,-.59)),"host genuine handoff table approach")
	await action()
	check(await until_done(func():return room.state.slots[&"work_3"].item==Item.CUT_LETTUCE or room.state.held_item(2)==Item.SALAD_DISH),"actual shared cut lettuce staged")
	await move_rel(north,Vector3(-1.77,.001,.59))
func actual_guest_flow():
	check(await crossing(south,north),"guest actual first south to north crossing")
	check(await focus(north,&"plates",Vector3(1.77,.001,-.59)),"guest actual plate rack approach")
	await action()
	check(await until_done(func():return room.state.held_item(actor)==Item.PLATE),"guest acquired real finite plate")
	check(await until_done(func():return room.state.slots[&"work_3"].item==Item.CUT_LETTUCE,27000),"guest observes actual host staged lettuce")
	check(await focus(north,&"work_3",Vector3(-1.77,.001,-.59)),"guest physical approach to shared table")
	await action()
	check(await until_done(func():return room.state.held_item(actor)==Item.SALAD_DISH),"guest actual shared salad combination")
	check(await until_done(func():return room.state.matching_order(Item.SALAD_DISH)>=0,23000),"actual salad ticket released")
	check(await focus(north,&"hatch",Vector3(-.59,.001,-.59)),"guest physical service approach")
	await action()
	check(await until_done(func():return room.state.served==1),"guest serves actual salad")
	check(await crossing(north,south),"guest real crossing back to washing raft")
	check(await focus(south,&"returns",Vector3(-2.36,.001,.59)),"guest actual dirty plate approach")
	await action()
	check(await until_done(func():return room.state.held_item(actor)==Item.DIRTY_PLATES),"guest actual dirty plate retrieved")
	check(await focus(south,&"sink",Vector3(-1.18,.001,.59)),"guest actual sink approach")
	await action(room.state.rules.wash_time+.25)
	if room.state.plates_washed==0:await action(room.state.rules.wash_time+.25)
	check(await until_done(func():return room.state.plates_washed==1),"guest actual washed plate")
	print("RAFT LAN guest washed t ",room.state.elapsed," drain ",room.state.slots[&"drain"].stack)
func run():
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:
		game.campaign.all_levels=true;game.campaign.last=16;game.page.host.pressed.emit()
	else:
		game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	check(game.page.progress.stars.size()==47,"actual campaign sync")
	if host:
		game.page.park(Order.stop_for_id(16));await create_timer(.4).timeout
		game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual round starts");quit(1);return
	room=game.kitchen;motion=room.motion;north=motion.north;south=motion.south
	check(game._level_index==16 and room.networked and room.state.rules.duration==359 and room.stations.size()==32,"actual display20 and 32 stations")
	check(room.follow_actor==actor and motion.seam.has("safe"),"independent camera and seam")
	if host:await actual_host_flow()
	else:await actual_guest_flow()
	check(await until_done(func():return room.state.plates_washed>=1,65000),"both peers see actual washed plate")
	check(room.state.served==1 and room.state.slots[&"drain"].stack==1,"served + moving drain authoritative")
	# Check the moving pair across actual network movement, not a frozen
	# sink snapshot: the plate anchor remains attached on both peers.
	var before:Vector3=room.stations[&"sink"].position
	# Washing can finish during the original multi-second end dwell.
	# Observe the next real movement, checking the pair on every frame.
	var until:=Time.get_ticks_msec()+6500
	var all_attached:=true;var samples:=0
	while room.stations[&"sink"].position.distance_to(before)<.25 and Time.get_ticks_msec()<until:
		all_attached=all_attached and room.state.slots[&"drain"].stack==1 and (room.stations[&"drain"].position-room.stations[&"sink"].position-Vector3(1.18,0,0)).length()<.003
		samples+=1;await physics_frame
	check(room.stations[&"sink"].position.distance_to(before)>=.25 and samples>0 and all_attached,"actual sink moves with attached clean plate during dwell and motion")
	check((room.stations[&"drain"].position-room.stations[&"sink"].position-Vector3(1.18,0,0)).length()<.003,"actual paired drain follows basin")
	check(room.stations[&"drain"].item_view.global_position.distance_to(room.stations[&"drain"].global_position+Vector3.UP*.898)<.003,"actual clean plate anchor on moving drain")
	game._refresh_hud()
	var tip:String=room.phase_tip()
	check(game.hud.get_node("Layout/LessonCoach").visible==not tip.is_empty(),"actual phase hint and ticket priority")
	print("RAFT LAN ",args[0]," served ",room.state.served," washed ",room.state.plates_washed," t ",room.state.elapsed)
	if host:
		await create_timer(1.0).timeout;game._return_to_map()
	else:await game.lan.map_entered
	await process_frame
	check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(16),"actual return to display20")
	print("RAFT LAN ",args[0],": ",failures," failures")
	await create_timer(.8).timeout
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame;await process_frame;await create_timer(1.0).timeout
	quit(int(failures>0))
