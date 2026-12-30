extends "res://kitchen/world/kitchen.gd"

# Advisory only: use the existing legal station/state checks. The long
# three-island handoff and the original four finite plates are intentional.
const COUNTERS := [&"bencha", &"benchb", &"socketa", &"socketb", &"socketc", &"socketd"]

func _shipyard_tip(actor:int)->String:
	var held:=state.held_item(actor)
	if state.matching_order(held)>=0:return tr("Serve the finished dish")
	if held==State.Item.DIRTY_PLATES:return tr("Wash plates at the dish sink")
	if State.RINSE_MAP.has(held) and not state.can_use(actor,&"rinse"):
		for id in COUNTERS:
			if state.slots[id].item==State.Item.EMPTY and state.can_use(actor,id):
				return tr("Rinse occupied · stage seafood")
		return tr("Wait for seafood rinse")
	# The shared wash rules put recycled plates at the drain, not the
	# starting stock rack. Do not claim a plate is there unless usable.
	if state.slots[&"plates"].stack==0 and state.drained_plates>0 and state.can_use(actor,&"drain"):
		if held==State.Item.CUT_SHRIMP:return tr("Take a plate beside the sink")
		if held==State.Item.EMPTY and state.slots[&"steam"].item==State.Item.HOT_STEAMED_LOBSTER:
			return tr("Take a plate beside the sink")
	return ""

func phase_tip()->String:
	if state.phase!=State.Phase.RUNNING:return ""
	var actors:=[follow_actor] if networked else actor_ids
	for actor in actors:
		if not cooks.has(actor) or fallen(actor):continue
		var tip:=_shipyard_tip(actor)
		if not tip.is_empty():return tip
	return ""
