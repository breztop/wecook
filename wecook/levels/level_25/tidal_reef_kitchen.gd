extends "res://kitchen/world/kitchen.gd"

# The three-island service distance is deliberate. This advisory only
# explains the actual finite plate route after the original rack empties.
# It never moves stations, modifies timers or changes accepted interactions.
const HOT_STATIONS := [&"steam1", &"steam2", &"soup1", &"grill1", &"grill2"]
const COUNTERS := [&"bencha", &"benchb", &"benchc", &"benchd", &"benche", &"benchsocket1", &"benchsocket2"]

func _reef_tip(actor:int)->String:
	var held:=state.held_item(actor)
	if state.matching_order(held)>=0:return tr("Serve the finished dish")
	if held==State.Item.DIRTY_PLATES:return tr("Wash plates at the dish sink")
	if State.RINSE_MAP.has(held) and not state.can_use(actor,&"rinse"):
		for id in COUNTERS:
			if state.slots[id].item==State.Item.EMPTY and state.can_use(actor,id):
				return tr("Rinse occupied · stage seafood")
		return tr("Wait for seafood rinse")
	# A finished wash replenishes the separate sink drain, NOT the
	# original stock counter. Guide the legal source, without shortcutting.
	if state.rack_count(state.slots[&"plates"])==0 and state.drained_plates>0 and state.can_use(actor,&"drain"):
		if held==State.Item.CUT_SHRIMP:return tr("Take a plate beside the sink")
		if held==State.Item.EMPTY:
			for id in HOT_STATIONS:
				if state.slots[id].item in State.COOKED.values():
					return tr("Take a plate beside the sink")
	return ""

func phase_tip()->String:
	if state.phase!=State.Phase.RUNNING:return ""
	var actors:=[follow_actor] if networked else actor_ids
	for actor in actors:
		if not cooks.has(actor) or fallen(actor):continue
		var tip:=_reef_tip(actor)
		if not tip.is_empty():return tip
	return ""
