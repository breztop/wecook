extends SceneTree
const Game = preload("res://modes/restaurant/game/game.tscn")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const State = preload("res://kitchen/rules/kitchen_state.gd")
const View = preload("res://kitchen/world/kitchen_item_view.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
var failures := 0
var checks := 0
func _initialize() -> void:
	_run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func _run() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	var room = game.room
	for family in Menu.Book.FAMILIES.size():
		game.begin(2,{"mode":"practice","family":family,"seed":1})
		await process_frame
		var s = game.rules.s
		var found := 0
		for i in s.stations.size():
			var m = s.stations[i]
			var v = room.stations[i]
			if Menu.MACHINES[m.kind][1] == "CATCH":
				check(v.root.has_node("Visual"),"shared live capture fixture")
				check(v.item.get_child_count() > 0,"live catch model")
				check(v.fixture.kind==State.Kind.CATCH,"no duplicate crate")
			elif m.kind in ["mixer","oven","griddle"]:
				check(v.root.has_node("Visual"),"shared appliance "+m.kind)
			elif Menu.MACHINES[m.kind][1] == "CRATE":
				found += 1
				check(v.root.has_node("Visual"), "shared stock shell "+m.kind)
				check(v.fixture.trim!=null and v.fixture.kind==State.Kind.CRATE, "shared stock trim "+m.kind)
				var lid = v.root.find_child("K_INGREDIENT_CRATE_lid",true,false)
				check(lid != null and not lid.visible,"open crate "+m.kind)
				check(v.item.get_child_count() > 0, "stock food "+m.kind)
				check(not v.has("label"), "no floating station text "+m.kind)
				var item := Menu.item_id(m.kind)
				if item != State.Item.EMPTY:
					check(v.root.find_child("IngredientBadge",true,false) != null,"shared food icon "+m.kind)
				if found == 1:
					var station_center: Vector3 = Map.world(m.cell)
					room.chefs[0].position = station_center + Vector3.BACK * 1.2
					room.chefs[0].face(Vector3.FORWARD)
					room.draw(s,0.0)
					var data: Dictionary = game.context(0)
					check(room.aim(0,s).id == i,"actual focus "+m.kind)
					check(data.hint.contains(game.tr(Menu.MACHINES[m.kind][0])), "target name "+m.kind)
					game.ui.update(s, game.contexts())
					check(game.ui.gameplay.players[0].get_node("InteractionHint").text == data.hint,"actual bottom hint")
					check(game.ui.gameplay.players.size() == 2, "both players use shared card")
		check(found > 0,"family has sources %d"%family)
	# Direct stock fallback for restaurant-only ingredients, even if absent from default layout.
	for key in Menu.sources:
		if Menu.MACHINES[key][1] != "CRATE":
			continue
		var fixture=room.station_art.create_station(key,"CRATE",0,Menu.item_id(key),false)
		room.add_child(fixture)
		var slot:=State.Slot.new(State.Kind.CRATE,Menu.item_id(key))
		fixture.render_content(slot,Menu.rules(0),0.0,false)
		check(fixture.item_view.get_child_count() > 0,"all source keys "+key)
		fixture.queue_free()
	for dish in Menu.PRICES:
		var view = View.new()
		room.add_child(view)
		view.show_item(Menu.item_id(dish))
		check(view.get_child_count() > 0, "dish visual "+dish)
		view.queue_free()
	await process_frame
	print("Restaurant shared art: %d checks, %d failures" % [checks,failures])
	quit(int(failures > 0))
