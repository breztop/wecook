extends SceneTree

const Game := preload("res://game/game.gd")
const State := Game.Kitchen.State
const Item := State.Item
const Pass := preload("res://kitchen/rules/food_pass.gd")
const Sync := preload("res://network/kitchen_sync.gd")
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)


func _run() -> void:
	var caps := [1880, 2025, 2165, 2385, 2815, 2620, 2915, 3240, 3360, 3600]
	for i in 10:
		var rules = Game.Catalog.rules(i)
		var duo = rules.resolved(2)
		check(duo.validation_error().is_empty() and duo.star_scores.z == caps[i], "duo %d" % i)
		check(duo.expiry_penalty == 30 and rules.expiry_penalty == 15, "solo unchanged")
	var game: Game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	root.add_child(game)
	game._select_level(6)
	game._start_shift(true)
	var room := game.kitchen
	var state := room.state
	var cook := room.cooks[1]
	await process_frame
	check(not game.hud.bubble.visible, "collapsed HUD")
	var badge := game.hud.bottom.get_node("ScoreBadge")
	badge.get_node("Hit").pressed.emit()
	check(game.hud.bubble.visible and not room.shift_paused, "score reveals goals")
	var goals: Label = game.hud.bubble.get_node("Text")
	check(goals.text.contains(str(state.rules.star_scores.x)), "duo target")
	var score := state.score
	var served := state.served
	state.score = state.rules.star_scores.x
	state.served = state.rules.minimum_deliveries
	game._refresh_hud()
	check(goals.text == tr("Goal reached"), "both goals achieved")
	state.score = score
	state.served = served
	game._refresh_hud()
	badge.get_node("Hit").pressed.emit()
	check(not game.hud.bubble.visible, "score toggles goals")
	game.face_button.pressed.emit()
	room.effects.sample()
	check(cook.laughing > 0 and not game._eligible(1), "laugh and cooldown")
	game.cooldown_until[1] = 0
	state.hands[1] = Item.FRIES_DISH
	check(not room.laugh(1), "full hands")
	state.slots[&"work"].item = Item.NUGGETS_DISH
	state.interact(1, &"work")
	check(state.held_item(1) == Item.COMBO_DISH and state.slots[&"work"].item == Item.PLATE, "plate merge")
	check(state.merge_plates(Item.FRIES_DISH, Item.FRIES_DISH) == Item.EMPTY, "duplicate")
	cook.position = (room.stations[&"plates"].position + room.stations[&"potato"].position) / 2 + Vector3.FORWARD * 0.95
	check(room.target_for(cook) == &"", "seam")
	cook.position.x += 0.23
	check(room.target_for(cook) != &"", "off seam")
	cook.position = Vector3(0, 0, room.motion.decks[0].area().end.y - 0.01)
	room.drive_actor(1, Vector2.DOWN, 0.05)
	check(room.fallen(1) and state.held_item(1) == Item.PLATE, "fall with plate")
	var sync := Sync.new(room)
	var snapshot := sync.snapshot(1, 1)
	room.start_shift(true)
	check(sync.apply(snapshot, 1, 0) == 1 and room.fallen(1), "recovery snapshot")
	room.set_shift_paused(true)
	await physics_frame
	await physics_frame
	check(room.recovery[1] == 5.0, "pause recovery")
	room.set_shift_paused(false)
	for i in 299:
		room.advance_work(1.0/60, {})
	check(room.fallen(1), "before respawn")
	room.advance_work(1.0/60, {})
	check(not room.fallen(1) and room.motion.support(cook.position) == room.motion.decks[0], "respawn on deck")
	var parcel := Pass.Parcel.new()
	parcel.age = Pass.TIME
	parcel.item = Item.BEEF
	parcel.target = cook.position
	room.flight.food.parcels[1] = parcel
	room.flight.advance(299.9, {})
	check(room.flight.food.parcels.size() == 1, "before timeout")
	room.flight.advance(0.11, {})
	check(room.flight.food.parcels.is_empty(), "timeout")
	game._pause()
	var volume: HSlider = game.page.get_node("Dialog/Volume")
	volume.value = 35
	check(is_equal_approx(game.audio.volume, 0.35), "pause volume")
	var mute: Button = game.page.get_node("Dialog/Mute")
	mute.button_pressed = not mute.button_pressed
	check(mute.button_pressed == game.audio.muted, "pause mute")
	game.page.get_node("Dialog/Map").pressed.emit()
	for child in game.page.get_children():
		if child is ConfirmationDialog:
			child.confirmed.emit()
	check(game.page is Game.MapPage and game.kitchen == null, "return to map")
	print("overhaul checks: %d failures" % failures)
	quit(int(failures > 0))
