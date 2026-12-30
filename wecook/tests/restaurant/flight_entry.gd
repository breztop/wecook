extends SceneTree
## Actual map flight and restaurant page lifecycle, with a venue-entry
## command arriving at each end of the cosmetic animation.
func _initialize():run.call_deferred()
func run():
	var game=load("res://game/game.tscn").instantiate()
	root.add_child(game)
	game._show_map()
	for delay in [.2,1.75]:
		game._district=&"adventure"
		game._show_map()
		game._fly(&"restaurant")
		await create_timer(delay).timeout
		assert(game._flying)
		game._open_restaurant(0)
		var destination=game.page
		assert(destination.has_meta("restaurant") and game._district==&"restaurant" and not game._flying)
		await create_timer(3.1).timeout
		assert(is_instance_valid(destination) and game.page==destination and not game._flying)
		assert(is_instance_valid(game.page.get_child(0)) and game._flight==null)
	game.queue_free()
	await process_frame
	print("Restaurant early entry: 8 checks, 0 failures")
	quit()
