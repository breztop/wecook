extends "res://tests/level17_raft_transfer_flow.gd"
var north:Node3D
var south:Node3D
func cross(actor:int,item:int)->bool:
	# Wait for the actual meeting window on the host clock.
	for i in 90:
		if absf(north.position.x-south.position.x)<=1.7:
			var src:=north if actor==1 else south
			var dst:=south if actor==1 else north
			if _transfer(actor,src,dst,item):return true
			if room.state.held_item(actor)!=item:break
		room.advance_work(.16,{})
	return check(false,"real raft handoff "+str(item))

func cut_north(stock:StringName,raw:int,cut:int)->bool:
	if not check(_use(1,stock,north),"take "+str(stock)):return false
	if not cross(1,raw):return false
	if not check(_use(2,&"prep",south),"place prep"):return false
	room.advance_work(room.state.rules.chop_time+.05,{2:&"prep"})
	if not check(_use(2,&"prep",south),"collect cut") or not cross(2,cut):return false
	return true

func cut_south(stock:StringName,cut:int)->bool:
	if not check(_use(2,stock,south),"take "+str(stock)):return false
	if not check(_use(2,&"prep_2",south),"place prep2"):return false
	room.advance_work(room.state.rules.chop_time+.05,{2:&"prep_2"})
	if not check(_use(2,&"prep_2",south),"collect cut") or not cross(2,cut):return false
	return true

func walk_plate_across(actor:int,from:Node3D,to:Node3D)->bool:
	var dir:float=-1.0 if to==north else 1.0
	for i in 180:
		# The real opening has to exist on both raft rims at this clock.
		if absf(north.position.x-south.position.x)<3.0:
			for step in range(-35,36):
				var x:float=step*.20
				var a:=Vector3(x,.025,-dir*.82)
				var b:=Vector3(x,.025,dir*.82)
				if room.motion.support(a)!=from or room.motion.support(b)!=to:continue
				var clear:=true
				for z in [-.82,-.55,-.25,0.0,.25,.55,.82]:
					if not room.flight._clear(Vector3(x,0,z)):clear=false
				if not clear:continue
				room.cooks[actor].position=a
				room.cooks[actor].velocity=Vector3.ZERO
				room.cooks[3-actor].position=north.position+Vector3(0,.025,-1.0) if actor==2 else south.position+Vector3(0,.025,1.0)
				await physics_frame
				for frame in 90:
					var target:=Vector2(x,dir*.95)
					var pos:=Vector2(room.cooks[actor].position.x,room.cooks[actor].position.z)
					room.drive_actor(actor,((target-pos)*2.8).limit_length(),1.0/60.0)
					room.advance_work(1.0/60.0,{})
					if room.motion.support(room.cooks[actor].position)==to and room.cooks[actor].position.z*dir>.55:return true
				return check(false,"physical plate crossing stalled")
		room.advance_work(.12,{})
	return check(false,"no real docking opening")

func clean_plate()->bool:
	if room.state.slots[&"plates"].stack>0:return check(_use(1,&"plates",north),"collect original plate")
	if room.state.slots[&"drain"].stack==0:
		if not check(_use(2,&"returns",south),"collect real dirty plates") or not check(_use(2,&"sink",south),"place dirty plates"):return false
		room.advance_work(room.state.rules.wash_time*room.state.slots[&"sink"].stack+.05,{2:&"sink"})
	if not check(_use(2,&"drain",south),"take cleaned plate on raft"):return false
	if not await walk_plate_across(2,south,north):return false
	if not check(_use(2,&"work",north),"put washed plate on north bench"):return false
	if not check(_use(1,&"work",north),"take transported clean plate"):return false
	check(await walk_plate_across(2,north,south),"second cook crosses back")
	return room.state.held_item(1)==S.Item.PLATE

func fry(chicken:bool,id:StringName)->bool:
	if chicken:
		if not cut_north(&"chicken",S.Item.CHICKEN,S.Item.CUT_CHICKEN):return false
	else:
		if not cut_north(&"potato",S.Item.POTATO,S.Item.CUT_POTATO):return false
	return check(_use(1,id,north),"place cut item in fryer")

func fried(id:int)->bool:
	if not fry(id==1,&"fryer"):return false
	if id==2:
		# First batch can wait within original burn grace, preserve shared heat rules.
		if not fry(true,&"fryer_2"):return false
	room.advance_work(maxf(0,room.state.rules.cook_time-room.state.slots[&"fryer_2" if id==2 else &"fryer"].timer)+.05,{})
	if not await clean_plate():return false
	if not check(_use(1,&"fryer",north),"plate fried dish"):return false
	if id==2 and not check(_use(1,&"fryer_2",north),"combine chicken and fries"):return false
	return check(_use(1,&"hatch",north),"serve fryer menu")

func salad(id:int)->bool:
	if not cut_south(&"lettuce",S.Item.CUT_LETTUCE):return false
	var bench:=&"work_3"
	if not check(_use(1,bench,north),"put lettuce on counter") or not await clean_plate():return false
	if not check(_use(1,bench,north),"plate lettuce"):return false
	if id>=4:
		if not check(_use(1,bench,north),"park salad plate"):return false
		if not cut_north(&"tomato",S.Item.TOMATO,S.Item.CUT_TOMATO):return false
		if not check(_use(1,bench,north),"combine tomato"):return false
		if room.state.held_item(1)==S.Item.EMPTY and not check(_use(1,bench,north),"collect tomato salad"):return false
	if id==5:
		if not check(_use(1,bench,north),"park tomato salad"):return false
		if not cut_south(&"cucumber",S.Item.CUT_CUCUMBER):return false
		if not check(_use(1,bench,north),"combine cucumber"):return false
		if room.state.held_item(1)==S.Item.EMPTY and not check(_use(1,bench,north),"collect garden salad"):return false
	var wanted:int=[S.Item.SALAD_DISH,S.Item.TOMATO_SALAD_DISH,S.Item.GARDEN_SALAD_DISH][id-3]
	check(room.state.held_item(1)==wanted,"canonical salad")
	return check(_use(1,&"hatch",north),"serve salad menu")

func _run()->void:
	room=load("res://levels/level_17/kitchen.tscn").instantiate()
	root.add_child(room);room.start_shift(true);room.set_physics_process(false)
	await physics_frame
	north=room.motion.get_node("Platform0");south=room.motion.get_node("Platform1")
	check(room.state.rules.recipes.size()==6 and room.state.rules.minimum_deliveries==9 and room.state.rules.duration==359,"six dishes, harder 9-order goal")
	var center_time:=4.0
	var speed:float=north.offset(center_time+.05).distance_to(north.offset(center_time-.05))/.1
	var old_speed:float=7.08*1.5/(16.0*.24)
	check(speed<old_speed*.55,"slower near meeting centre %.3f vs %.3f"%[speed,old_speed])
	for deck in [north,south]:
		check(deck.decor_riders.size()==2,"two exterior decorations per raft")
		for path in deck.decor_riders:
			var prop=deck.get_node(path)
			var relative:Vector3=prop.position-deck.position
			check(prop.is_in_group("food_blocker") and not prop is K.Station and not prop.has_node("ItemAnchor"),"non-interactive occupied table")
			for t in [0.0,4.0,8.0,12.0,16.0]:
				room.motion.seek(t)
				check((prop.position-deck.position-relative).length()<.001 and not room.flight._clear(prop.position),"decoration and collision travel together")
			room.motion.seek(0)
	room.start_shift(true);room.set_physics_process(false)
	for index in 9:
		var ticket=room.state.rules.order_schedule[index]
		room.advance_work(maxf(0,float(ticket.x)+.02-room.state.elapsed),{})
		var ok:=await fried(ticket.y) if ticket.y<3 else await salad(ticket.y)
		if not ok:break
		check(room.state.served==index+1,"scheduled order %d served"%index)
		print("WORLD20 order=",index+1," recipe=",ticket.y," t=",room.state.elapsed," washed=",room.state.plates_washed)
	check(room.state.served>=room.state.rules.minimum_deliveries and room.state.elapsed<359,"nine actual dishes before timer")
	print("WORLD20 MENU ",checks," checks ",failures," failures t=",room.state.elapsed," served=",room.state.served)
	room.free();quit(int(failures>0))
