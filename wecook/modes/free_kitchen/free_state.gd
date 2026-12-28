extends "res://kitchen/rules/kitchen_state.gd"
## Sandbox-only policy. Keep KitchenState's canonical station interactions, food transitions
## and dish matching; all valid recipes in the selected workbench remain available forever.

func start(actor_ids: Array[int], _practice_mode: bool = true) -> void:
	super.start(actor_ids, true)
	orders.clear()
	for recipe in rules.recipes:
		orders.append(Ticket.new(recipe, INF))


func _serve(actor_id: int, item: Item) -> void:
	var index := matching_order(item)
	if index < 0:
		return
	var recipe := orders[index].recipe
	super._serve(actor_id, item)
	# Practice normally ends upon serving. The sandbox intentionally never closes.
	phase = Phase.RUNNING
	orders.append(Ticket.new(recipe, INF))
	_announce(actor_id, tr("Dish complete") + " · " + tr(recipe.title))
