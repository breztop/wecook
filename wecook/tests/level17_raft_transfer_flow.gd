extends SceneTree

const K := preload("res://kitchen/world/kitchen.gd")
const S := K.State
const Sync := preload("res://network/kitchen_sync.gd")
var checks := 0
var failures := 0
var room: K

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
	return ok

func _use(actor: int, id: StringName, deck: Node3D) -> bool:
	var station = room.stations[id]
	var cook = room.cooks[actor]
	for i in 16:
		var direction := Vector3(cos(i*TAU/16),0,sin(i*TAU/16))
		var p: Vector3 = station.position + direction * (1.669 if i%4==2 else 1.05)
		if room.motion.support(p) != deck or not room.flight._clear(p):
			continue
		cook.position = p
		cook.face(-direction)
		if room._can_reach(cook,id):
			return room.try_interact(actor,id)
	return false

func _transfer(actor: int, source: Node3D, dest: Node3D, item: int) -> bool:
	var cook = room.cooks[actor]
	var receiving = room.cooks[3-actor]
	receiving.position = dest.position
	for id: StringName in dest.riders:
		if room.state.slots[id].kind != S.Kind.COUNTER or room.state.slots[id].item != S.Item.EMPTY:
			continue
		var target: Vector3 = room.stations[id].position
		for z in [-1.77,-.59,.59,1.77]:
			for x in range(-8,9):
				var at: Vector3 = source.position + Vector3(.59*x,0,z)
				if room.motion.support(at) != source or not room.flight._clear(at):
					continue
				if at.distance_to(target) > 4.4:
					continue
				cook.position = at
				var direction := Vector2(target.x-at.x,target.z-at.z).normalized()
				var plan = room.flight.aim_path(actor,direction)
				if plan.station != id:
					continue
				if not room.flight.launch(actor,direction):
					continue
				room.flight.advance(.60,{})
				print("TRANSFER target ", id," item=",room.state.slots[id].item," receiving=",room.state.held_item(3-actor))
				if room.state.held_item(3-actor)==item:
					return true
				return room.state.slots[id].item == item and _use(3-actor,id,dest) and room.state.held_item(3-actor)==item
	return false

func _run() -> void:
	room = load("res://levels/level_17/kitchen.tscn").instantiate()
	root.add_child(room)
	room.start_shift(true)
	room.set_physics_process(false)
	var north = room.motion.get_node("Platform0")
	var south = room.motion.get_node("Platform1")
	check(room.motion.decks.size()==2, "two moving decks")
	check(room.motion.support(room.cooks[1].position)!=null and room.motion.support(room.cooks[2].position)!=null, "both players spawn on supported floor")
	for t in [0.0,4.0,8.0,12.0,16.0]:
		room.motion.seek(t)
		check(not north.area().intersects(south.area()), "raft footprints do not overlap")
		for deck in [north,south]:
			for id: StringName in deck.riders:
				var station = room.stations[id]
				var accessible := false
				for i in 16:
					var dir := Vector3(cos(i*TAU/16),0,sin(i*TAU/16))
					var p: Vector3 = station.position + dir*(1.669 if i%4==2 else 1.05)
					if room.motion.support(p)==deck and room.flight._clear(p):
						accessible = true
						break
				check(accessible, "reachable on moving raft: "+String(id))
	room.advance_work(4.0,{})
	check(_use(1,&"potato",north) and room.state.held_item(1)==S.Item.POTATO, "raw potato picked")
	check(_transfer(1,north,south,S.Item.POTATO), "raw potato thrown to second raft")
	check(_use(2,&"prep",south), "potato placed on board")
	room.advance_work(room.state.rules.chop_time+.05,{2:&"prep"})
	check(_use(2,&"prep",south) and room.state.held_item(2)==S.Item.CUT_POTATO,"potato chopped")
	check(_transfer(2,south,north,S.Item.CUT_POTATO), "chopped potato returned to first raft")
	check(_use(1,&"fryer",north), "fries started")
	room.advance_work(room.state.rules.cook_time+.05,{})
	check(_use(1,&"plates",north), "plate taken")
	check(_use(1,&"fryer",north) and room.state.held_item(1)==S.Item.FRIES_DISH, "fries plated")
	check(_use(1,&"hatch",north) and room.state.served==1, "one complete cooperative order")
	# Complete the actual dirty plate return and wash on the second raft.
	room.refresh_world()
	check(_use(2,&"returns",south),"take dirty plate after actual serving")
	check(room.state.held_item(2)==S.Item.DIRTY_PLATES,"dirty plate in hands")
	check(_use(2,&"sink",south),"put dirty plate into sink")
	room.advance_work(room.state.rules.wash_time+.01,{2:&"sink"})
	room.refresh_world()
	check(room.state.plates_washed==1 and room.state.slots[&"drain"].stack==1,"one cleaned plate at drain")
	# The unit is authored as a single 2-tile sink. Its reparented
	# drain, collider, focus and plate must travel with the sink.
	var gap:Vector3=Vector3(1.18,0,0)
	for t in [0.0,2.0,4.0,6.0,8.0,10.0,12.0,14.0,16.0,24.0]:
		room.motion.seek(t)
		var sink=room.stations[&"sink"]
		var drain=room.stations[&"drain"]
		check((drain.position-sink.position-gap).length()<.001,"drain follows basin at t="+str(t))
		check(room.motion.support(drain.position)==south,"drain supported at t="+str(t))
		check(drain.item_view.global_position.distance_to(drain.global_position+Vector3.UP*.898)<.001,"plate anchor travels with drain")
	room.motion.seek(8.0)
	room.refresh_world()
	if "--render" in OS.get_cmdline_user_args():
		var args=OS.get_cmdline_user_args()
		room.cooks[1].position=north.position+Vector3.UP*.025
		room.cooks[2].position=south.position+Vector3.UP*.025
		var center:Vector3=room.stations[&"sink"].global_position+Vector3(4.13,0,0)
		room.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		room.camera.position=center+Vector3(0,12,9)
		room.camera.look_at(center+Vector3.UP*.55)
		room.camera.size=17.0
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[args.find("--render")+1])
	check(_use(2,&"drain",south) and room.state.held_item(2)==S.Item.PLATE,"collect real washed plate from moving deck")
	print("LEVEL17_TRANSFER checks=",checks," failures=",failures)
	quit(int(failures>0))
