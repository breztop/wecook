extends "res://tests/world46_divider_lan.gd"

const LEVEL := 43
const OUTPUTS := [&"bench_17", &"bench_23", &"bench_26"]
const GUEST_PARK := Vector2i(10, 4)
const HOST_PARK := Vector2i(-10, -2)

func output_with_fish() -> StringName:
	for id in OUTPUTS:
		if room.state.slots[id].item == Item.FISH:
			return id
	return &""

func host_flow() -> void:
	if not require(await auto_take(&"fish", Item.FISH) and await auto_target(&"bench_3"), "north aisle fish and conveyor inlet"): return
	await action()
	if not require(await until_done(func(): return room.state.held_item(actor) == Item.EMPTY), "raw fish enters actual conveyor"): return
	if not require(await go(HOST_PARK), "host clears shared conveyor path"): return
	if not require(await until_done(func(): return room.state.served == 1 and room.cooks[2].position.distance_to(at(GUEST_PARK)) < .4, 100000), "guest completes actual conveyor meal and clears path"): return
	if not require(await auto_take(&"returns", Item.DIRTY_PLATES) and await auto_target(&"sink"), "host retrieves and returns real dirty plate"): return
	await action()
	if not require(await until_done(func(): return room.state.in_sink == 1), "real basin loaded"): return
	await action(room.state.rules.wash_time + .45)
	if not require(await until_done(func(): return room.state.plates_washed == 1), "actual finite dish washed"): return

func guest_flow() -> void:
	if not require(await until_done(func(): return not output_with_fish().is_empty(), 35000), "replica sees fish on one of three real output branches"): return
	var output := output_with_fish()
	if not require(await auto_take(output, Item.FISH), "guest retrieves actual conveyor fish from " + output): return
	print("WORLD47 actual output ", output)
	if not require(await auto_target(&"prep"), "south prep reachable"): return
	await action(room.state.rules.chop_time + .4)
	if not require(await until_done(func(): return room.state.slots[&"prep"].item == Item.CUT_FISH), "actual fish chopped"): return
	if not require(await auto_take(&"prep", Item.CUT_FISH) and await put(&"steam", Item.CUT_FISH), "actual south steamer loaded"): return
	if not require(await auto_take(&"plates", Item.PLATE), "actual finite plate"): return
	if not require(await until_done(func(): return room.state.slots[&"steam"].item == Item.HOT_STEAMED_FISH, 20000), "actual steam completes"): return
	if not require(await auto_take(&"steam", Item.STEAMED_FISH_DISH) and await auto_target(&"hatch"), "actual plated fish reaches north hatch"): return
	await action()
	if not require(await until_done(func(): return room.state.served == 1), "actual fish served"): return
	if not require(await go(GUEST_PARK), "guest clears return route"): return

func run() -> void:
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	if not await start_lan_level(LEVEL, 15000, true, 150., "world47 watchdog"): return
	build_safe()
	if not require(game._level_index == LEVEL and Order.display_number(LEVEL) == 47 and room.scene_file_path == "res://levels/level_44/kitchen.tscn" and room.networked and room.state.rules.plate_stock == 4 and motion.belt_out[&"bench_20"].size() == 3, "formal display47 actual level44 and split belt"): return
	if actor == 1: await host_flow()
	else: await guest_flow()
	if failures > 0: return
	if not require(await until_done(func(): return room.state.served == 1 and room.state.plates_washed == 1 and room.state.clean_plates == 4, 60000), "both peers agree served fish and all four clean plates"): return
	print("WORLD47 LAN ", args[0], " served ", room.state.served, " washed ", room.state.plates_washed, " clean ", room.state.clean_plates, " elapsed ", room.state.elapsed, " failures ", failures)
	await return_lan_map(LEVEL, 1.)
	await close_lan_game(0., 1, .25)
