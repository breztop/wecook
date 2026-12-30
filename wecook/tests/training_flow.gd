extends SceneTree
const K=preload("res://kitchen/world/kitchen.gd")
const State=K.State
const Item=State.Item
const Order=preload("res://levels/world_order.gd")
const Game=preload("res://game/game.gd")
var room:K
var checks:=0
var failures:=0
var time_steps:=0
const DT:=1.0/60.0
const GRID:=.59
func _initialize():run.call_deferred()
func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:failures+=1;push_error(why)
	return ok

func step(actor:int,axis:Vector2,hold:StringName=&"")->void:
	room.drive_actor(actor,axis,DT)
	var holds:Dictionary[int,StringName]={}
	if hold!=&"":holds[actor]=hold
	room.advance_work(DT,holds)
	time_steps+=1

func _cell(at:Vector3)->Vector2i:
	return Vector2i(roundi(at.x/GRID),roundi(at.z/GRID))
func _at(cell:Vector2i)->Vector3:
	return Vector3(cell.x*GRID,.025,cell.y*GRID)
func safe(cell:Vector2i,actor:int)->bool:
	var p:=_at(cell)
	if absf(p.x)>room.bounds.x-.35 or absf(p.z)>room.bounds.y-.35 or not room.flight._clear(p):return false
	if room.co_op and p.distance_to(room.cooks[3-actor].position)<.72:return false
	return true

func find_route(actor:int,id:StringName)->Array[Vector2i]:
	var origin:=_cell(room.cooks[actor].position)
	var station=room.stations[id]
	var queue:Array[Vector2i]=[origin]
	var parent:Dictionary={origin:origin}
	var i:=0
	var end:=Vector2i(10000,10000)
	while i<queue.size():
		var here:=queue[i];i+=1
		var p:=_at(here)
		if safe(here,actor) and station.horizontal_offset(p).length()<=.60 and p.distance_to(station.position)>.82:
			end=here;break
		for direction in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var nxt:Vector2i=here+direction
			if parent.has(nxt) or not safe(nxt,actor):continue
			parent[nxt]=here;queue.append(nxt)
	if end.x==10000:return []
	var path:Array[Vector2i]=[end]
	while end!=origin:
		end=parent[end]
		path.push_front(end)
	return path

func walk(actor:int,target:Vector3)->bool:
	for i in 180:
		var difference:=target-room.cooks[actor].position
		var delta:=Vector2(difference.x,difference.z)
		if delta.length()<.105:
			return true
		if room.state.phase!=State.Phase.RUNNING:return false
		step(actor,(delta*3.8).limit_length())
	return false

func go(actor:int,id:StringName)->bool:
	var path:=find_route(actor,id)
	if path.is_empty():return check(false,"no physical path "+str(id))
	# Collapse collinear points; move with actual body collision and clock.
	var i:=1
	while i<path.size():
		var end:=i
		var direction:=path[i]-path[i-1]
		while end+1<path.size() and path[end+1]-path[end]==direction:end+=1
		if not walk(actor,_at(path[end])):return check(false,"walk blocked "+str(id)+" at "+str(room.cooks[actor].position))
		i=end+1
	var p:Vector3=_at(path[-1])
	if not walk(actor,p):return check(false,"arrival "+str(id))
	var cook=room.cooks[actor]
	cook.face((room.stations[id].position-cook.position).slide(Vector3.UP).normalized())
	return check(room.target_for(cook)==id,"actual face "+str(id)+" got "+str(room.target_for(cook)))

func use(actor:int,id:StringName)->bool:
	if not go(actor,id):return false
	var result:=room.try_interact_result(actor,id)
	return check(result in [K.UseResult.APPLIED,K.UseResult.HOLD,K.UseResult.UNCHANGED],"use %s P%d result %s"%[id,actor,str(result)])

func work(actor:int,id:StringName,seconds:float)->void:
	if not go(actor,id):return
	check(room.try_interact_result(actor,id)==K.UseResult.HOLD,"actual hold input "+str(id))
	for i in ceili((seconds+.03)/DT):
		if room.state.phase!=State.Phase.RUNNING:break
		step(actor,Vector2.ZERO,id)

func wait_seconds(duration:float)->void:
	for i in ceili(maxf(duration,0)/DT):
		if room.state.phase!=State.Phase.RUNNING:break
		step(1,Vector2.ZERO)

func chop(actor:int,source:StringName)->bool:
	if not use(actor,source) or not use(actor,&"prep"):return false
	work(actor,&"prep",room.state.rules.chop_time)
	return use(actor,&"prep")

func plate_lesson(duo:bool)->void:
	var second:=2 if duo else 1
	for count in 2:
		if not chop(1,&"shrimp") or not use(1,&"handoff"):return
		if duo:
			# Move P1 off the handover approach, no teleport.
			if not walk(1,Vector3(-2.36,.025,.59)):return
		if not use(second,&"drain" if count else &"plates") or not use(second,&"handoff") or not use(second,&"hatch"):return
		check(room.state.served==count+1,"shrimp order "+str(count+1))
		if count==0:
			if not use(second,&"returns") or not use(second,&"sink"):return
			work(second,&"sink",room.state.rules.wash_time)
			check(room.state.plates_washed==1,"actual washed plate")
		if duo and count==0:walk(second,Vector3(2.95,.025,.59))
		if count==0:wait_seconds(12.01-room.state.elapsed)

func pasta_lesson(duo:bool)->void:
	var second:=2 if duo else 1
	for count in 2:
		if not use(second,&"pasta") or not use(second,&"stove"):return
		if not chop(1,&"tomato") or not use(1,&"pan"):return
		wait_seconds(maxf(room.state.rules.cook_time-room.state.slots[&"pan"].timer,room.state.rules.boil_time-room.state.slots[&"stove"].timer)+.03)
		if not use(second,&"plates") or not use(second,&"stove"):return
		if duo:
			if not use(second,&"handoff"):return
			walk(second,Vector3(2.36,.025,.59))
			if not use(1,&"handoff"):return
		if not use(1,&"pan") or not use(1,&"hatch"):return
		check(room.state.served==count+1,"pasta order "+str(count+1))
		if count==0:wait_seconds(18.01-room.state.elapsed)

func fries_lesson(duo:bool)->void:
	var second:=2 if duo else 1
	for count in 2:
		if not chop(1,&"potato") or not use(1,&"handoff"):return
		if duo:
			walk(1,Vector3(-2.36,.025,.59))
		if not use(second,&"handoff") or not use(second,&"fryer"):return
		wait_seconds(room.state.rules.cook_time+.03)
		if not use(second,&"plates") or not use(second,&"fryer") or not use(second,&"hatch"):return
		check(room.state.served==count+1,"fries order "+str(count+1))
		if duo and count==0:walk(second,Vector3(2.36,.025,.59))
		if count==0:wait_seconds(18.01-room.state.elapsed)

func run():
	root.size=Vector2i(1280,720)
	check(Order.IDS.size()==47 and Order.TUTORIAL_IDS==[44,45,46],"stable world order")
	var game:Game=load("res://game/game.tscn").instantiate()
	game.campaign_path="";game.audio.silent=true
	root.add_child(game)
	await process_frame
	game._show_map(true)
	await process_frame
	var route=game.page.route
	check(route.flags.size()==47 and route.labels.size()==47,"all normal map flags")
	for id in Order.TUTORIAL_IDS:
		var stop:=Order.stop_for_id(id)
		check(route.vehicle.clear_at(route.stop(stop),15),"same approach collision")
		var flag=route.flags[stop].get_node("OverviewCloth")
		var standard=route.flags[0].get_node("OverviewCloth")
		check(flag.mesh.size.y<standard.mesh.size.y and is_equal_approx(flag.mesh.size.x,standard.mesh.size.x),"same flag shorter height")
	for id in Order.TUTORIAL_IDS:
		for duo in [false,true]:
			game._unload_kitchen();game._select_level(id);game._start_shift(duo)
			room=game.kitchen;room.set_physics_process(false)
			await physics_frame
			time_steps=0
			check(room.state.rules.duration==50 and room.state.rules.validation_error().is_empty() and room.state.rules.minimum_deliveries==1,"50s valid normal lesson")
			check(room.co_op==duo,"actual solo/duo entry")
			match id:
				44:plate_lesson(duo)
				45:pasta_lesson(duo)
				46:fries_lesson(duo)
			print("TRAINING WORLD ",Order.display_number(id)," duo=",duo," served=",room.state.served," washed=",room.state.plates_washed," elapsed=",room.state.elapsed," moving/work frames=",time_steps," stars=",room.state.stars())
			check(room.state.served==2 and room.state.elapsed<50 and room.state.stars()>0,"complete both orders on actual clock")
	game.queue_free();await process_frame
	print("TRAINING PHYSICAL: ",checks," checks, ",failures," failures")
	quit(int(failures>0))
