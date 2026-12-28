extends SceneTree
const Game := preload("res://modes/restaurant/game/game.tscn")
var failures := 0
func _initialize() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func _run() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.begin(1, {"mode":"practice"})
	await process_frame
	var room = game.room
	var state = game.rules.s
	var retained := {}
	for i in state.stations.size():
		var kind: String = state.stations[i].kind
		if kind in ["board","counter","rack","sink","stove","fryer"]:
			var visual = room.stations[i]
			check(visual.root.has_node("CoopVisual"), "shared visual "+kind)
			check(visual.root.get_node("CoopVisual").find_children("*","CollisionObject3D",true,false).is_empty(),"shared art no collision "+kind)
			if kind == "board":
				check(visual.item.position.y > .85, "board item on shared worktop")
	for visual in room.stations:
		retained[visual.visual_key] = visual.root.get_instance_id()
	var timings := []
	var reused := 0
	# Same station constructor is used for initial build and incremental ones.
	for step in 8:
		state.money = 10000
		var result: String = game.rules.buy("counter", room.occupied_by_chefs(state))
		check(result == "已购买", "actual purchase")
		var before := Time.get_ticks_usec()
		room.draw(state,0.0)
		timings.append(Time.get_ticks_usec()-before)
		for visual in room.stations:
			if retained.has(visual.visual_key):
				check(retained[visual.visual_key] == visual.root.get_instance_id(),"unchanged visual identity")
				reused += 1
			retained[visual.visual_key] = visual.root.get_instance_id()
		check(room.zone.get_child_count() == state.stations.size(), "one root per station")
		await process_frame
	# Simulate the old complete visual rebuild with same current state. No
	# rules are modified; compare mesh/collision counts with incremental scene.
	var static_before = room.zone.find_children("*","CollisionShape3D",true,false).size()
	var meshes_before = room.zone.find_children("*","MeshInstance3D",true,false).size()
	var fresh := []
	for step in 5:
		for visual in room.stations:
			room.zone.remove_child(visual.root)
			visual.root.queue_free()
		room.stations.clear()
		var before := Time.get_ticks_usec()
		room.rebuild(state)
		room.draw(state,0.0)
		fresh.append(Time.get_ticks_usec()-before)
		await process_frame
	check(room.zone.find_children("*","CollisionShape3D",true,false).size() == static_before,"collision count unchanged")
	check(room.zone.find_children("*","MeshInstance3D",true,false).size() == meshes_before,"visible mesh count unchanged")
	timings.sort()
	fresh.sort()
	print("Station views reused=",reused," incremental_us=",timings," forced_full_us=",fresh)
	print("Station visuals: %d failures"%failures)
	quit(int(failures > 0))
