extends SceneTree

const Game := preload("res://game/game.gd")
const Catalog := preload("res://levels/catalog.gd")
const State := Game.Kitchen.State
const Ingredients := preload("res://ui/ingredient_icons.gd")

var checked := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game: Game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	game.audio.silent = true
	root.add_child(game)
	await process_frame
	game._show_map(true)
	await process_frame
	var start := 0
	var single := "--single" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--from="):
			start = clampi(arg.trim_prefix("--from=").to_int()-1,0,Catalog.NAMES.size()-1)
	for index in range(start, start+1 if single else Catalog.NAMES.size()):
		game._unload_kitchen()
		game._select_level(index)
		game._start_shift(true)
		game.kitchen.set_physics_process(false)
		await process_frame
		var room := game.kitchen
		var ok := room.co_op and room.actor_ids.size()==2 and room.cooks[2].visible
		ok = ok and room.scene_file_path==Catalog.folder(index)+"kitchen.tscn"
		if index + 1 in range(37, 43):
			for span in ["LanternsWest", "LanternsEast"]:
				ok = ok and room.has_node("World/Motion/BakeryStreet/" + span)
		ok = ok and room.state.rules.validation_error().is_empty() and room.state.phase==State.Phase.RUNNING
		ok = ok and room.stations.size()>0 and room.state.slots.size()==room.stations.size()
		for slot in room.state.slots.values():
			if slot.kind in [State.Kind.CRATE, State.Kind.CATCH]:
				ok = ok and Ingredients.for_item(slot.stock)!=null
		for recipe in room.state.rules.recipes:
			var matching := 0
			for mask in Ingredients.PARTS:
				matching |= int(mask) & recipe.components
			ok = ok and matching == recipe.components
		if not ok:
			failures += 1
			push_error("formal entry failed at level "+str(index+1))
		else:
			checked += 1
			print("CAMPAIGN_ENTRY ",index+1)
	print("CAMPAIGN: ",checked," entries, ",failures," failures")
	game.queue_free()
	await process_frame
	quit(int(failures>0))
