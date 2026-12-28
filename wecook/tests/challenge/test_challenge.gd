extends "res://tests/level_01_flow.gd"
## Real keyboard movement and original Kitchen/State processing, not mock recipes.

const Mode := preload("res://modes/challenge/challenge.gd")
var mode: Mode
var completed: Array[Dictionary] = []

func _run() -> void:
	mode = preload("res://modes/challenge/challenge.tscn").instantiate()
	root.add_child(mode)
	mode.finished.connect(func(outcome): completed.append(outcome))
	await _frames(3)
	_check(mode.specs.size() == 3 and mode.kitchen != null, "three available challenges")
	for char in "承担浪源艺费资部":
		_check(mode._body_font.has_char(char.unicode_at(0)), "Shared font covers former challenge supplement: " + char)
	_check(not mode.configure(&"invalid"), "reject unknown challenge")
	var original = load("res://levels/level_01/level_01.tres")
	var original_orders: int = original.order_schedule.size()
	_check(mode.start(&"last_sashimi"), "start leftovers challenge")
	kitchen = mode.kitchen
	await _frames(3)
	var state := kitchen.state
	_check(state.orders.size() == 3 and state.rules.duration == 100, "fixed three tickets")
	_check(state.slots[&"fish"].kind == State.Kind.COUNTER and state.slots[&"shrimp"].kind == State.Kind.COUNTER, "no reusable stock crates")
	_check(state.slots[&"work_21"].item == State.Item.CUT_FISH and state.slots[&"shrimp"].item == State.Item.CUT_SHRIMP, "finite initial food")
	_check(original.order_schedule.size() == original_orders and original.duration == 135, "base resource untouched")
	_check(not kitchen.try_interact(1,&"hatch"), "not in service reach")
	await _sushi_visit(&"fish")
	_check(state.held_item(1) == State.Item.FISH and state.slots[&"fish"].item == State.Item.EMPTY, "take finite raw fish")
	await _sushi_visit(&"prep", ceili(state.rules.chop_time * 60) + 6)
	await _use(&"prep")
	_check(state.held_item(1) == State.Item.CUT_FISH, "actual held chop")
	await _sushi_visit(&"plates")
	await _sushi_visit(&"hatch")
	_check(state.served == 1, "first actual delivery")
	await _sushi_visit(&"shrimp")
	await _sushi_visit(&"plates")
	await _sushi_visit(&"hatch")
	_check(state.served == 2, "second actual delivery")
	await _sushi_visit(&"work_21")
	await _sushi_visit(&"plates")
	await _sushi_visit(&"hatch")
	_check(state.served == 3 and completed.size() == 1 and completed[0].success, "challenge success emitted once")
	_check(state.slots[&"fish"].item == State.Item.EMPTY and state.slots[&"shrimp"].item == State.Item.EMPTY and state.slots[&"work_21"].item == State.Item.EMPTY, "all finite food consumed")
	_check(mode.start(&"last_sashimi"), "retry")
	kitchen = mode.kitchen
	await _frames(3)
	_check(kitchen.state.served == 0 and kitchen.state.slots[&"fish"].item == State.Item.FISH, "retry restores seed")
	mode._pause()
	var paused_at := kitchen.state.elapsed
	await _frames(10)
	_check(kitchen.state.elapsed == paused_at, "pause stops time")
	mode._resume()
	await _sushi_visit(&"fish")
	await _sushi_visit(&"waste")
	await _frames(4)
	_check(completed.size() == 2 and not completed[1].success and completed[1].reason == "waste", "waste failure on actual discard")
	_check(mode.start(&"single_stove"), "single stove scene")
	kitchen = mode.kitchen
	await _frames(3)
	_check(kitchen.state.slots[&"stove"].kind == State.Kind.RANGE and kitchen.state.slots[&"stove_2"].kind == State.Kind.COUNTER and kitchen.state.slots[&"stove_3"].kind == State.Kind.COUNTER, "only one actual range")
	await _make_sushi(0)
	_check(kitchen.state.served == 1 and kitchen.state.food_burned == 0, "sushi delivered through canonical rice & fish chain")
	_check(mode.start(&"harbor_service"), "harbor scene")
	kitchen = mode.kitchen
	await _frames(3)
	_check(kitchen.state.slots[&"steam"].kind == State.Kind.STEAM and kitchen.state.slots[&"steam_2"].kind == State.Kind.COUNTER, "only one actual steamer")
	_check(kitchen.state.orders.size() == 3 and kitchen.state.slots[&"catch_lobster"].kind == State.Kind.CATCH, "actual seafood tickets and catch")
	# Expiry is checked before canonical refill can satisfy a lost ticket.
	kitchen.advance_work(176.0, {})
	await _frames(4)
	_check(completed.size() == 3 and not completed[2].success, "deadline failure result")
	var back := [0]
	mode.back_requested.connect(func(): back[0] += 1)
	mode._back()
	_check(back[0] == 1, "back signal")
	root.remove_child(mode)
	mode.queue_free()
	await _frames(3)
	_check(not InputMap.has_action(&"move_left"), "standalone input cleanup")
	print("Independent challenge result: %d failures; %d terminal callbacks" % [failures, completed.size()])
	quit(int(failures != 0))

func _use(station: StringName, frames: int = 1, actor: int = 1) -> void:
	# The final navigation turn can face a perpendicular step at a corner.
	# Face the requested real station, then let ordinary focus/keyboard use run.
	var cook := kitchen.cooks[actor]
	cook.face(kitchen.stations[station].horizontal_offset(cook.global_position))
	await _frames(2)
	await super._use(station, frames, actor)
