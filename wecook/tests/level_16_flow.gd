extends SceneTree

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Sync := preload("res://network/kitchen_sync.gd")
const Item := Kitchen.State.Item
const Piece := preload("res://kitchen/world/motion_piece.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(title)

func _run() -> void:
	var room: Kitchen = load("res://levels/level_16/kitchen.tscn").instantiate()
	root.add_child(room)
	room.start_shift(true,false)
	room.set_physics_process(false)
	await physics_frame
	var carts: Array = room.motion.carts
	check(carts.size()==3 and room.motion.tracks.is_empty(),"three carts, no conveyor")
	var ids := {}
	for cart in carts:
		check(cart.riders.size()==4,"four interactive worktops per cart")
		check(cart.points[0].distance_to(cart.points[-1])<.001 and cart.total>20,"closed orbit")
		var flat := true
		for point in cart.points:
			flat = flat and absf(point.y)<.001
		check(flat,"flat continuous path")
		for id in cart.riders:
			check(not ids.has(id) and room.stations.has(id),"unique actual cart station "+id)
			ids[id]=true
	check(ids.size()==12,"all twelve moving worktops")
	# Sample the full orbit. All three share the same route at distinct phases.
	var separated := true
	for i in 240:
		var t: float = carts[0].total*float(i)/240.0
		for a in carts.size():
			for b in range(a+1,carts.size()):
				var pa: Vector3 = carts[a].sample(t).position
				var pb: Vector3 = carts[b].sample(t).position
				var ea: Vector2 = carts[a].extent
				var eb: Vector2 = carts[b].extent
				separated = separated and (absf(pa.x-pb.x)>=ea.x+eb.x or absf(pa.z-pb.z)>=ea.y+eb.y)
	check(separated,"three cars do not overlap across orbit")
	# Stage actual handoffs on moving worktops, not decorative tables.
	room.state.elapsed=12.0
	room.motion.seek(12.0)
	var foods := [Item.CUT_BEEF,Item.CUT_LETTUCE,Item.BUN]
	var offsets := []
	for i in carts.size():
		var cart = carts[i]
		var key: StringName = cart.riders[0]
		offsets.append(room.stations[key].position-cart.position)
		room.cooks[1].position=cart.position.slide(Vector3.UP)
		room.cooks[1].velocity=Vector3.ZERO
		room.state.hands[1]=foods[i]
		check(room.try_interact(1,key) and room.state.slots[key].item==foods[i],"player 1 loads cart "+str(i+1))
	room.state.elapsed=17.0
	room.motion.seek(17.0)
	for i in carts.size():
		var key: StringName = carts[i].riders[0]
		check((room.stations[key].position-carts[i].position).is_equal_approx(offsets[i]),"loaded worktop follows cart")
		check(room.state.slots[key].item==foods[i],"cargo survives moving cart")
	var replica: Kitchen = load("res://levels/level_16/kitchen.tscn").instantiate()
	root.add_child(replica)
	replica.start_shift(true,false);replica.set_physics_process(false)
	await physics_frame
	var packet:=Sync.new(room).snapshot(1,1)
	check(packet.size()<=1200 and Sync.new(replica).apply(packet,1,0)==1,"existing snapshot format")
	for i in carts.size():
		var key: StringName = carts[i].riders[0]
		check(replica.motion.carts[i].position.distance_to(carts[i].position)<.002 and replica.state.slots[key].item==foods[i],"replica restores cart and cargo")
	replica.free()
	for i in carts.size():
		var key: StringName = carts[i].riders[0]
		room.cooks[2].position=carts[i].position.slide(Vector3.UP)
		room.cooks[2].velocity=Vector3.ZERO
		room.state.hands[2]=Item.EMPTY
		check(room.try_interact(2,key) and room.state.held_item(2)==foods[i],"player 2 retrieves carried food")
	print("LEVEL16_CARTS: ",checks," checks, ",failures," failures")
	room.free()
	quit(int(failures>0))
