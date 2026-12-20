extends SceneTree

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := Kitchen.State
const Item := State.Item
var failures := 0
var kitchen: Kitchen


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	kitchen = load("res://levels/level_01/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	kitchen.start_shift(true)
	var cook := kitchen.cooks[1]
	await create_timer(0.2).timeout
	var controls := kitchen.controls
	_check_buffer(controls)
	await physics_frame
	await physics_frame
	var start := cook.position
	cook.face(Vector3.RIGHT)
	Input.action_press("dash")
	await create_timer(0.22).timeout
	Input.action_release("dash")
	check(absf(cook.position.x - start.x - 1.6) < 0.05, "dash distance")
	check(not kitchen.try_dash(1, Vector2.RIGHT), "cooldown")
	kitchen.start_shift(true)
	cook.position = Vector3(-2.92, 0, -1.0)
	kitchen.state.hands[1] = Item.PLATE
	check(kitchen.try_dash(1, Vector2.UP), "carrying dash")
	await create_timer(0.23).timeout
	check(cook.impact == 1 and cook.position.z > -1.5, "counter blocks dash")
	check(kitchen.state.held_item(1) == Item.PLATE, "retain item")
	check(not kitchen.flight.launch(1, Vector2.RIGHT), "no flying plates")
	kitchen.start_shift(true)
	var peer := kitchen.cooks[2]
	cook.position = Vector3(-3, 0, 0)
	peer.position = Vector3(-0.2, 0, 0)
	kitchen.state.hands[1] = Item.PEPPER
	cook.face(Vector3.RIGHT)
	Input.action_press("throw_food")
	await process_frame
	await process_frame
	check(kitchen.flight.dots.has(1), "aim preview")
	Input.action_release("throw_food")
	await create_timer(0.12).timeout
	kitchen.set_shift_paused(true)
	await create_timer(0.55).timeout
	check(kitchen.flight.food.parcels.size() == 1, "frozen flight")
	kitchen.set_shift_paused(false)
	await create_timer(0.4).timeout
	check(kitchen.state.held_item(2) == Item.PEPPER and kitchen.flight.food.parcels.is_empty(), "catch")
	check(kitchen.flight.launch(2, Vector2.RIGHT), "return throw")
	await create_timer(0.5).timeout
	cook.position = Vector3(4.35, 0, 0)
	var id := kitchen.flight.nearby(1)
	check(id > 0 and kitchen.flight.pick(1, id) and not kitchen.flight.pick(2, id), "unique pickup")
	cook.position = Vector3(-2.92, 0, 0)
	check(kitchen.flight.launch(1, Vector2.UP), "aim at prep")
	await create_timer(0.5).timeout
	check(kitchen.state.slots[&"prep"].item == Item.PEPPER, "land on prep")
	kitchen.start_shift(false)
	check(kitchen.flight.food.parcels.is_empty(), "clear throws")
	print("action checks: %d failures" % failures)
	quit(int(failures != 0))


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func _check_buffer(controls) -> void:
	# Seed a tap explicitly because this test runs between physics frames.
	controls.buffer[1] = 0.1
	check(not controls.consume_use(1, false, 1.0 / 60), "early tap buffered")
	check(controls.consume_use(1, true, 1.0 / 60), "accepted in range")
	check(not controls.buffer.has(1), "tap consumed once")
