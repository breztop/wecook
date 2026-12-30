extends "res://kitchen/world/kitchen.gd"

# The lesson is a view of the existing hands, slots and legal interactions.
# No ingredients, processing clocks, recipe branches or network fields.
func _can_stage_seafood(actor:int)->bool:
	for id in [&"bench",&"bench_2",&"bench_4",&"waste_right_bench"]:
		if state.slots[id].item==State.Item.EMPTY and state.can_use(actor,id):return true
	return false

func _seafood_tip(actor:int)->String:
	var held:=state.held_item(actor)
	if state.matching_order(held)>=0:return tr("Serve the finished dish")
	if held==State.Item.DIRTY_PLATES:return tr("Wash plates at the dish sink")
	if State.RINSE_MAP.has(held):
		if state.can_use(actor,&"rinse"):return tr("Rinse seafood at the blue basin")
		return tr("Rinse occupied · stage seafood" if _can_stage_seafood(actor) else "Wait for seafood rinse")
	if held==State.Item.CRAB:return tr("Chop the clean crab")
	if held in [State.Item.CUT_CRAB,State.Item.LOBSTER_RAW]:
		for id in [&"steam",&"steam_2"]:
			if state.can_use(actor,id):return tr("Steam the prepared seafood")
		return tr("Both steamers busy · stage seafood" if _can_stage_seafood(actor) else "Wait for a free steamer")
	if held==State.Item.PLATE:
		var first:StringName=&"";var burn:=INF
		for id in [&"steam",&"steam_2"]:
			var slot:State.Slot=state.slots[id]
			if slot.item not in [State.Item.HOT_STEAMED_CRAB,State.Item.HOT_STEAMED_LOBSTER] or not state.can_use(actor,id):continue
			var remains:=state.heat_time(slot)+state.rules.burn_grace-slot.timer
			if remains<burn:burn=remains;first=id
		if first!=&"":return tr("Plate steamer 1 first" if first==&"steam" else "Plate steamer 2 first")
		if state.slots[&"rinse"].item in State.RINSE_MAP:return tr("Keep the plate · seafood needs rinsing")
	if held==State.Item.EMPTY:
		var rinse:State.Slot=state.slots[&"rinse"]
		if State.RINSE_MAP.has(rinse.item):return tr("Hold to rinse")
		if rinse.item in State.RINSE_MAP.values():return tr("Take clean seafood")
		for id in [&"steam",&"steam_2"]:
			var slot:State.Slot=state.slots[id]
			if slot.item==State.Item.BURNT:return tr("Clear burnt seafood · reuse steamer")
	return ""

func phase_tip()->String:
	if state.phase!=State.Phase.RUNNING or state.orders.size()>2:return ""
	var actors:=[follow_actor] if networked else actor_ids
	for actor in actors:
		if not cooks.has(actor) or fallen(actor):continue
		var tip:=_seafood_tip(actor)
		if not tip.is_empty():return tip
	if state.elapsed<12.0:return tr("Catch crab · rinse · chop · steam")
	return ""
