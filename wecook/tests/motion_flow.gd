extends SceneTree

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Catalog := preload("res://levels/catalog.gd")
const Sync := preload("res://network/kitchen_sync.gd")
const Pass := preload("res://kitchen/rules/food_pass.gd")
const Item := Kitchen.State.Item

var failures := 0
var room: Kitchen


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_pizza_handoff()
	_pizza_islands()
	for i in range(3,10):
		room = load(Catalog.folder(i) + "kitchen.tscn").instantiate()
		root.add_child(room)
		room.start_shift(true)
		await _frames(4)
		var cook := room.cooks[1]
		var before := cook.position
		var decks := room.motion.decks
		var station := room.stations[&"prep"]
		var start := station.position
		_check(room.motion.support(before)!=null,"supported spawn")
		match i+1:
			4:
				for side in [-1,1]:
					var center := Vector3(side*2.95,0,0)
					var rim := 0
					for fixture in room.stations.values():
						var d: Vector3 = (fixture.position-center).abs()
						if is_equal_approx(maxf(d.x,d.z),1.77):
							rim+=1
					_check(rim==12 and not room.flight._clear(center), "four-tile rim and blocked hearth")
				_check(room.flight._clear(Vector3.ZERO),"central aisle")
				cook.position = Vector3(-1,0,-2.95)
				var food := _loose(Vector3(1,0,2.95))
				await _frames(40)
				_check(cook.position.x > -1.65 and food.target.x < 0.1, "opposing belts carry body and food")
			5,7:
				if i==4:
					for deck_index in 2:
						var width := 9 if deck_index==0 else 5
						var deck := decks[deck_index]
						_check(deck.extent.is_equal_approx(Vector2.ONE*width*0.59),"basket footprint")
						_check(deck.get_node("Surface").get_child_count()==width*width*2,"tile seams")
						_check(deck.has_node("Rigging") and deck.has_node("Trim"), "rigging and trim")
				var food := _loose(before+Vector3.RIGHT*0.85)
				var at := food.target
				var worst := 0.0
				for frame in 340:
					await physics_frame
					var relative := station.position - start
					worst = maxf(worst, (food.target - at - relative).length())
					worst = maxf(worst, (cook.position - before - relative).slide(Vector3.UP).length())
				_check(worst < 0.01, "frame-by-frame relative stability")
				var shift := station.position-start
				_check(shift.length()>0.5,"moving prep table")
				_check((cook.position-before-shift).slide(Vector3.UP).length()<0.05,"chef stays on raft")
				_check((food.target-at).is_equal_approx(shift) or (food.target-at-shift).length()<0.01,"floor stock follows raft")
				if i==6:
					await _river_shift()
			6:
				await _storm_shift()
			8:
				await _airlift()
			9,10:
				var tray := room.stations[&"shuttle"]
				var parcel := Item.BEEF_PASTA_DISH if i==8 else Item.BEEF_WRAP_DISH
				if i == 8:
					# The terrace docks along the south edge of each balloon.
					var dock := tray.position + Vector3.FORWARD * 1.18
					cook.position = dock + decks[2].travel
					room.cooks[2].position = dock
				else:
					cook.position = Vector3(-1.68,0,tray.position.z)
					room.cooks[2].position = Vector3(1.68,0,tray.position.z)
				room.state.hands[2] = parcel
				_check(room.try_interact(2,&"shuttle"),"load dinner at right dock")
				_check(not room.try_interact(1,&"shuttle"),"out of reach across gap")
				await _frames(370 if i == 8 else 218)
				_check(room.try_interact(1,&"shuttle") and room.state.held_item(1)==parcel,"collect at left dock")
				_check(room.state.held_item(2)==Item.EMPTY and room.state.slots[&"shuttle"].item==Item.EMPTY,"unique transfer")
				if i == 8:
					cook.position = decks[0].position + Vector3.RIGHT * 2.36
				Input.action_press("move_right")
				await _frames(35)
				Input.action_release("move_right")
				_check(cook.position.x < -1.15,"cannot walk over void")
		if i in [4, 6]:
			var loose := _loose(station.position + Vector3.BACK * 1.18)
			var origin := loose.target - station.position
			var drift := 0.0
			for tick in 1600:
				await physics_frame
				drift = maxf(drift, (loose.target - station.position - origin).length())
			_check(drift < 0.01, "food drift over multiple reversals")
		var now := room.motion.clock
		var frozen := station.position
		room.set_shift_paused(true)
		await _frames(12)
		_check(room.motion.clock==now and station.position==frozen,"pause freezes mechanisms")
		var sync := Sync.new(room)
		var packet := sync.snapshot(1,1)
		room.start_shift(true)
		_check(station.position.is_equal_approx(start) and room.motion.clock==0,"reset deck and stations")
		_check(packet.size()<=1200 and sync.apply(packet,1,0)==1,"motion snapshot round trip")
		_check(absf(room.motion.clock-now)<0.002 and station.position.distance_to(frozen)<0.01,"client restored phase")
		room.start_shift(false,true)
		if i in [6,8,9]:
			_check(room.motion.support(decks.back().position)==decks.back(),"solo bridge enabled")
			cook.position=Vector3(0,0,-1.75) if i==6 else Vector3(-1.75,0,0)
			if i == 8:
				cook.position = decks.back().position + Vector3.LEFT * 1.77
			var cross := "move_back" if i==6 else "move_right"
			Input.action_press(cross)
			await _frames(50)
			Input.action_release(cross)
			_check((cook.position.z if i==6 else cook.position.x)>1.3,"solo crosses the gap")
		room.free()
	print("motion checks: %d failures"%failures)
	quit(int(failures!=0))


func _airlift() -> void:
	var decks := room.motion.decks
	var ferry := decks[1]
	var cook := room.cooks[1]
	var state := room.state
	_check(decks[0].extent.is_equal_approx(Vector2.ONE * 2.95) and ferry.extent.is_equal_approx(Vector2(2.36, 2.95))
		and decks[2].extent.is_equal_approx(Vector2.ONE * 5.31), "three basket footprints")
	_check(state.rules.auto_plates and state.rules.plate_stock == 0, "unlimited plates")
	for id in [&"returns", &"drain", &"sink"]:
		_check(not room.stations.has(id), "no washing stations on airlift")
	var fixtures := {}
	for id in ferry.riders:
		fixtures[id] = room.stations[id].position - ferry.position
	_check(fixtures.size() == 8, "two full rows of prep stations")
	cook.position = decks[0].position + Vector3.RIGHT * 1.18
	Input.action_press("move_right")
	await _frames(49)
	Input.action_release("move_right")
	await _frames(4)
	_check(room.motion.support(cook.position) == ferry, "walk from service basket to cutting boards")
	var offset := cook.position - ferry.position
	var parcel := _loose(ferry.position + Vector3.BACK * 1.18)
	var drift := 0.0
	for frame in 260:
		await physics_frame
		drift = maxf(drift, absf(ferry.position.x - ferry.home.x))
		drift = maxf(drift, (cook.position - ferry.position - offset).length())
		drift = maxf(drift, (parcel.target - ferry.position - Vector3.BACK * 1.18).length())
		for id in fixtures:
			drift = maxf(drift, (room.stations[id].position - ferry.position - fixtures[id]).length())
	_check(drift < 0.01 and is_equal_approx(ferry.position.z, -2.36), "cook, food and counters travel vertically together")
	_check(decks[0].position == decks[0].home and decks[2].position == decks[2].home, "outer decks stay fixed")
	_check(not room.motion.support(decks[0].position + Vector3.RIGHT * 3.54), "open sky when basket departs")
	Input.action_press("move_right")
	await _frames(47)
	Input.action_release("move_right")
	await _frames(4)
	_check(room.motion.support(cook.position) == decks[2] and not room.fallen(1), "step off upper stop into cookhouse")
	await _frames(310)
	_check(ferry.position.is_equal_approx(ferry.home), "return to service basket")


func _river_shift() -> void:
	var decks := room.motion.decks
	var state := room.state
	_check(not decks.back().visible, "no shortcut in duo")
	for deck in [decks[0], decks[1]]:
		_check(deck.extent.is_equal_approx(Vector2(5.31, 2.36)) and deck.riders.size() == 15, "9 by 4 raft with U-shaped counters")
	for id in [&"returns", &"sink", &"drain"]:
		_check(not room.stations.has(id), "no washing station on the river")
	for counter in [&"work_12", &"work_15", &"fry_west2", &"fry_west3"]:
		state.interact(2, &"plates")
		_check(state.held_item(2) == Item.PLATE, "unlimited clean plates")
		state.interact(2, counter)
	state.hands[2] = Item.FRIES_DISH
	state.interact(2, &"hatch")
	_check(state.served == 1 and state.dirty_plates == 0 and state.clean_plates > 0, "serve without washing")

	# Even standing on the two facing lips cannot bridge the widest gap.
	room.advance_work(8.0 - state.elapsed, {})
	for actor in [1, 2]:
		var deck := decks[actor - 1]
		room.cooks[actor].position = Vector3(0, 0, deck.position.z - signf(deck.position.z) * (deck.extent.y - 0.08))
	for actor in [1, 2]:
		state.hands[actor] = Item.CUT_POTATO if actor == 1 else Item.CHICKEN
		_check(room.flight.launch(actor, Vector2.DOWN if actor == 1 else Vector2.UP), "launch over open water")
		await _frames(10)
		_check(room.flight.food.parcels.size() == 1, "food flies before splash")
		await _frames(24)
		_check(room.flight.food.parcels.is_empty() and state.held_item(3 - actor) == Item.EMPTY, "short throw lost in water")

	# The same endpoint changes support during the 0.45 s flight.
	for launch_time in [3.5, 12.1]:
		room.start_shift(true)
		room.advance_work(launch_time, {})
		room.cooks[1].position = Vector3(0, 0, -2.4)
		room.cooks[2].position = decks[1].position
		state.hands[1] = Item.CUT_POTATO
		var arriving: bool = launch_time > 8.0
		var endpoint := room.cooks[1].position + Vector3.BACK * Pass.RANGE
		_check((room.motion.support(endpoint) == null) == arriving, "initial support at throw endpoint")
		_check(room.flight.launch(1, Vector2.DOWN), "throw while rafts drift")
		await _frames(30)
		_check(room.flight.food.parcels.size() == int(arriving), "judge support on impact")

	room.start_shift(true)
	room.cooks[1].position = Vector3(0, 0, -2.22)
	room.cooks[2].position = Vector3(0, 0, 2.22)
	state.hands[2] = Item.POTATO
	_check(room.flight.launch(2, Vector2.UP), "send raw food to chopping raft")
	await _frames(34)
	_check(state.held_item(1) == Item.POTATO, "raw potato caught")
	state.hands[1] = Item.CUT_POTATO
	_check(room.flight.launch(1, Vector2.DOWN), "return chopped food to frying raft")
	await _frames(34)
	_check(state.held_item(2) == Item.CUT_POTATO, "cut potato caught")


func _check_landing_snapshot() -> void:
	var guest: Kitchen = load(Catalog.folder(5) + "kitchen.tscn").instantiate()
	root.add_child(guest)
	guest.start_shift(true)
	var host_sync := Sync.new(room)
	var guest_sync := Sync.new(guest)
	var packet := host_sync.snapshot(1, 1)
	_check(guest_sync.apply(packet, 1, 0) == 1, "guest receives landing snapshot")
	_check(guest.stations[&"rice"].visible and guest.state.orders.size() == 2, "guest opens street with both tickets")
	var hud := preload("res://ui/gameplay_hud.tscn").instantiate()
	root.add_child(hud)
	var presenter := preload("res://ui/kitchen_presenter.gd").new()
	for actor in [1, 2]:
		var view := presenter.hud_view(room.state if actor == 1 else guest.state, {}, false, true, actor)
		hud.display(view, 5)
		for frame in 15:
			view.elapsed += 1.0 / 60
			hud.display(view, 5)
			_check(not hud.cards[0].get_rect().intersects(hud.cards[1].get_rect()), "simultaneous sushi tickets stay separate")
	hud.free()

	const Storm := preload("res://levels/level_06/storm_state.gd")
	var state := room.state
	for station in guest.stations.values():
		_check(not station.visible or station.kind != Kitchen.State.Kind.CRATE, "no street supply crates")
	_check(state.can_use(1, &"belt_3") and state.accepts(&"belt_3", Item.FISH), "open belt accepts plates and throws")
	var stale := guest_sync.use_payload(1, 1, true, &"belt_17")
	var take := guest_sync.use_payload(1, 2, true, &"belt_4")
	room.cooks[2].position = room.stations[&"belt_4"].position + Vector3.BACK * 1.18
	_check(host_sync.apply_use(2, take) == &"" and state.held_item(2) == Item.RICE, "guest takes incoming rice")
	_check(state.slots[&"belt_4"].item == Item.EMPTY, "pickup consumes one portion")
	_check(state.slots[&"belt_17"].item == Item.FISH, "fish at exit")
	room.advance_work(Storm.STEP, {})
	_check(state.slots[&"belt_3"].item == Item.EMPTY and state.slots[&"belt_17"].item == Item.EMPTY, "gap travels and unclaimed fish exits")
	_check(host_sync.apply_use(2, stale) == &"station_changed", "reject pickup after belt advances")
	room.advance_work(Storm.STEP, {})
	_check(state.slots[&"belt_4"].item == Item.FISH, "new supply arrives")
	_check(guest_sync.apply(host_sync.snapshot(1, 2), 1, 1) == 2, "sync moving belt")
	for track in Storm.TRACKS:
		for cell in track:
			_check(guest.state.slots[cell].item == state.slots[cell].item, "same food on both peers")
	guest.free()


func _storm_shift() -> void:
	var cook := room.cooks[1]
	var motion := room.motion
	var state := room.state
	var rice := room.stations[&"rice"]
	var prep := room.stations[&"prep"]
	var hatch := room.stations[&"hatch"]
	var sky_prep := prep.position
	_check(state.rules.duration == 250 and motion.decks[0].extent.is_equal_approx(Vector2.ONE * 5.31), "4:10 balloon shift")
	_check(not rice.visible and rice.collision_layer == 0 and hatch.position.z < 0, "only the salad cabin is open")
	await _frames(110)
	cook.position = motion.get_node("Spark0").position + Vector3.RIGHT * 0.15
	var before := cook.position.x
	await _frames(16)
	_check(cook.position.x > before + 0.35, "fire pushes out of danger")
	room.advance_work(119.9 - state.elapsed, {})
	_check(not state.orders.is_empty() and not rice.visible, "last airborne orders")
	for ticket in state.orders:
		_check(ticket.recipe.components & Kitchen.State.Recipe.LETTUCE != 0, "only salads before descent")
	room.advance_work(0.1, {})
	var missed := state.missed
	var start_fov := room.camera.fov
	_check(state.orders.is_empty() and not motion.get_node("Spark0").visible, "stop service at 2:10 remaining")
	room.advance_work(5.0, {})
	_check(room.camera.fov > start_fov and not rice.visible, "camera pulls out before impact")
	_check(not motion.support(Vector3(9,0,0)), "street is not walkable in midair")
	room.start_shift(true)
	_check(room.camera.fov == start_fov and not rice.visible, "restart mid-descent restores the balloon")
	room.advance_work(129.99, {})
	_check(state.missed == missed and state.orders.is_empty(), "no penalties or orders during descent")
	cook.position = Vector3(-1.18,0,-1.18)
	state.interact(1, &"plates")
	room.advance_work(0.01, {})
	_check(state.held_item(1) == Item.PLATE and room.flight._clear(cook.position), "landing preserves food and clears debris")
	_check(rice.visible and rice.collision_layer != 0 and prep.position != sky_prep, "street fixtures replace cabin layout")
	_check(motion.support(Vector3(9,0,0)) != null and not motion.decks[0].visible, "street opens at 2:00 remaining")
	_check(state.orders.size() == 2 and state.orders[0].recipe.components & Kitchen.State.Recipe.RICE != 0, "sushi starts on landing")
	_check_landing_snapshot()
	state.interact(1, &"plates")
	var initial_stock := state.clean_plates
	for pair in [[&"sink", &"drain"], [&"street_sink", &"street_drain"]]:
		state.interact(1, &"plates")
		state.hands[1] = Item.EMPTY
		state._return_plate()
		state.interact(1, &"returns")
		state.interact(1, pair[0])
		state.advance(state.rules.wash_time, {1:pair[0]})
		_check(state.slots[pair[1]].stack == 1 and state.clean_plates == initial_stock, "both sinks route plates to the adjacent tray")
	room.advance_work(249.9 - state.elapsed, {})
	_check(state.phase == Kitchen.State.Phase.RUNNING, "last tenth of the shift")
	room.advance_work(0.1, {})
	_check(state.phase == Kitchen.State.Phase.FINISHED, "shift ends at 250 seconds")
	room.start_shift(true)
	_check(room.stations[&"cucumber"].visible and state.slots[&"belt_4"].item == Item.EMPTY, "restart restores crate and clears belt")
	_check_belt_returns()
	room.start_shift(true)
	room.advance_work(140.0, {})


func _check_belt_returns() -> void:
	const Storm := preload("res://levels/level_06/storm_state.gd")
	var state := room.state
	room.advance_work(Storm.LANDED, {})
	var stock := state.clean_plates
	state.interact(1, &"plates")
	state.interact(1, &"belt_27")
	state.interact(2, &"belt_4")
	state.interact(2, &"stove")
	room.advance_work(0.4, {})
	state.interact(2, &"stove")
	state.interact(2, &"belt_16")
	room.refresh_world()
	_check(state.slots[&"belt_27"].item == Item.PLATE and state.slots[&"belt_16"].item == Item.POT_RAW, "place plate and pot on moving belt")
	room.advance_work(Storm.STEP - 0.4, {})
	room.refresh_world()
	_check(state.awaiting_pickup == 1 and state.dirty_plates == 1 and state.clean_plates == stock - 1, "lost plate returns dirty")
	_check(state.slots[&"belt_17"].item == Item.POT_RAW, "pot follows belt")
	state.interact(1, &"returns")
	state.interact(1, &"belt_26")
	var food := room.flight.food
	for i in Pass.LIMIT:
		var loose := Pass.Parcel.new()
		loose.owner = 2
		loose.age = Pass.TIME
		loose.target = Vector3(4 + i % 4, 0, floori(i / 4.0)) * 1.18
		state.hands[2] = Item.FISH
		_check(food.launch(state, loose), "fill loose food capacity")
	room.advance_work(Storm.STEP * 2, {})
	room.refresh_world()
	_check(state.awaiting_pickup == 1 and state.dirty_plates == 1, "dirty stack returns without double counting")
	_check(food.parcels.size() == Pass.LIMIT + 1, "pot drops even at food capacity")
	var id := food.serial
	var pot := food.parcels[id]
	_check(pot.item == Item.POT_RAW and room.flight._clear(pot.target, pot), "pot lands on free floor")
	var guest: Kitchen = load(Catalog.folder(5) + "kitchen.tscn").instantiate()
	root.add_child(guest)
	guest.start_shift(true)
	var packet := Sync.new(room).snapshot(1, 1)
	_check(Sync.new(guest).apply(packet, 1, 0) == 1, "guest accepts dropped pot")
	var replica := guest.flight.food.parcels.get(id) as Pass.Parcel
	_check(replica != null and replica.target.is_equal_approx(pot.target) and replica.item == pot.item, "guest sees same dropped pot")
	guest.free()
	room.cooks[2].position = pot.target
	_check(room.flight.pick(2, id) and state.held_item(2) == Item.POT_RAW, "recover dropped pot")
	state.interact(2, &"stove")
	_check(is_equal_approx(state.slots[&"stove"].timer, 0.4), "recover rice and cooking progress")


func _loose(at:Vector3) -> Pass.Parcel:
	var parcel := Pass.Parcel.new()
	parcel.target=at
	parcel.item=Item.BEEF
	parcel.owner=1
	parcel.age=Pass.TIME
	room.flight.food.parcels[1]=parcel
	return parcel


func _frames(count:int) -> void:
	for frame in count:
		await physics_frame


func _check(ok:bool,message:String) -> void:
	if not ok:
		failures+=1
		push_error(str(room.name)+" "+message+" "+str(room.cooks[1].position) if is_instance_valid(room) else message)


func _pizza_handoff() -> void:
	var scene := preload("res://levels/level_13/kitchen.tscn")
	var host: Kitchen = scene.instantiate()
	var guest: Kitchen = scene.instantiate()
	for world in [host, guest]:
		root.add_child(world)
		world.start_shift(true)
	var sender := Sync.new(host)
	var receiver := Sync.new(guest)
	var tray := sender.stations.find(&"tray")
	var at := host.stations[&"tray"].position
	host.cooks[1].position = at + Vector3.LEFT * 1.1
	host.cooks[2].position = at + Vector3.RIGHT * 1.1
	host.state.hands[1] = Item.CUT_DOUGH
	host.state.hands[2] = Item.CUT_TOMATO
	_check(sender.use(1, tray, 0) == &"", "left cook places dough")
	_check(sender.use(2, tray, 0) == &"station_changed", "reject stale tray action")
	_check(sender.use(2, tray, 1) == &"", "right cook adds tomato")
	_check(receiver.apply(sender.snapshot(1,1),1,0) == 1, "sync pizza")
	_check(guest.state.slots[&"tray"].item == Item.BASE_3, "same toppings on both peers")
	_check(sender.use(1, tray, 2) == &"", "take partial pizza")
	_check(sender.use(2, tray, 2) == &"station_changed", "no simultaneous second pickup")
	_check(receiver.apply(sender.snapshot(1,2),1,1) == 2, "sync pickup")
	_check(guest.state.held_item(1) == Item.BASE_3 and guest.state.slots[&"tray"].item == Item.EMPTY, "tray moves without replacement")
	host.free()
	guest.free()


func _pizza_islands() -> void:
	var world: Kitchen = preload("res://levels/level_13/kitchen.tscn").instantiate()
	root.add_child(world)
	world.start_shift()
	var motion := world.motion
	var cook := world.cooks[1]
	var ferry := motion.get_node("Ferry") as Kitchen.Motion.Deck
	_check(world.state.clean_plates == 3 and ferry.tiles == Vector2i(2,3), "three plates and ferry")
	var counts := {}
	for station in world.stations.values():
		var kind: int = station.kind
		counts[kind] = counts.get(kind,0)+1
		var x: float = station.position.x
		match kind:
			Kitchen.State.Kind.CRATE:
				_check(absf(x) > 7, "stock only on outer islands")
			Kitchen.State.Kind.PREP, Kitchen.State.Kind.PIZZA_TRAY:
				_check(absf(x) < 6, "prep and trays on middle island")
			Kitchen.State.Kind.OVEN:
				_check(x > 7, "ovens on right island")
	for kind in [Kitchen.State.Kind.PREP, Kitchen.State.Kind.PIZZA_TRAY, Kitchen.State.Kind.OVEN]:
		_check(counts.get(kind,0) == 2, "two of each pizza station")
	for id in [&"ferry_north", &"ferry_south"]:
		var table := world.stations[id]
		var offset := table.position-ferry.position
		_check(world.state.slots[id].item == Item.EMPTY and table.kind == Kitchen.State.Kind.COUNTER, "empty ferry counter")
		cook.position = table.position
		cook.position.z = ferry.position.z
		world.state.hands[1] = Item.CHEESE
		_check(world.try_interact(1,id), "load ferry counter")
		motion.seek(4)
		_check((table.position-ferry.position).is_equal_approx(offset), "table follows ferry")
		cook.position.x = table.position.x
		_check(world.try_interact(1,id) and world.state.held_item(1)==Item.CHEESE, "unload ferry counter")
		motion.seek(0)
	var a := motion.portals[0]
	var c := motion.portals[1]
	_check(is_equal_approx(motion.height(a),1.8) and motion.height(a) > motion.height(Vector3(0,0,-3)) and motion.height(Vector3(0,0,-3)) > motion.height(c), "terraced kitchen")
	var interval: float = motion.get_script().get_script_constant_map()["PORTAL_INTERVAL"]
	_check(is_equal_approx(interval,9.2), "current 9.2s portal interval")
	for second in [interval-.01,interval,interval*2-.01,interval*2]:
		motion.seek(second)
		cook.position = a
		motion.carry(cook,a+Vector3.LEFT,0)
		_check(cook.position.is_equal_approx(c) == (second < interval or second >= interval*2), "portal cycle")
	motion.seek(interval)
	cook.position = c
	motion.carry(cook,c,0)
	_check(cook.position.distance_to(c) < 0.01, "no bounce")
	motion.carry(cook,c+Vector3.RIGHT,0)
	_check(cook.position.is_equal_approx(a), "return to service")
	var flight := world.flight
	for from in [a, c, Vector3(1.18,0,1.18), Vector3(8.26,0,1.18)]:
		motion.seek(0 if from.x < 7 else 4)
		cook.position = from
		world.state.hands[1] = Item.TOMATO
		_check(flight.launch(1, Vector2.RIGHT if from == a or is_equal_approx(from.x,1.18) else Vector2.LEFT), "island throw")
		flight.advance(Pass.TIME,{})
		_check(flight.food.parcels.size() == int(from == a), "only downhill throw reaches land")
		flight.reset()
	motion.seek(4)
	cook.position = Vector3(1.18,0,1.18)
	world.state.hands[1] = Item.CHEESE
	flight.launch(1,Vector2.RIGHT)
	flight.advance(Pass.TIME,{})
	_check(flight.food.parcels.size()==1, "food reaches ferry")
	if flight.food.parcels.size():
		var parcel := flight.food.parcels.values()[0] as Pass.Parcel
		var local := parcel.target - ferry.position
		motion.advance(flight.food,8,flight._clear)
		_check((parcel.target-ferry.position).is_equal_approx(local), "ferry carries food")
	world.free()
