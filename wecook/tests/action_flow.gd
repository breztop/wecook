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
	print("action checks: %d failures" % failures)
	quit(int(failures != 0))


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1
