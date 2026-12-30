extends "res://kitchen/world/kitchen.gd"

# Advisory projection of shared state only; exact accepted food still comes
# from the canonical appliance map and authoritative hand plan.
const HOT_STATIONS := [&"steam",&"soup",&"grill",&"grill_2"]
const HOT_LABELS := ["Steam","Soup kettle","Grill 1","Grill 2"]
const WORK_TABLES := [&"bench",&"bench_2",&"bench_3",&"bench_4",&"bench_5",&"serve_bench_left",&"serve_bench_middle"]

func _has_stage(actor:int)->bool:
	for id in WORK_TABLES:
		if state.slots[id].item==State.Item.EMPTY and state.can_use(actor,id):return true
	return false

func _urgent_hot(actor:int,check_plate:bool)->int:
	var best:=-1;var remaining:=INF
	for index in HOT_STATIONS.size():
		var id:StringName=HOT_STATIONS[index];var slot:State.Slot=state.slots[id]
		if slot.item not in State.COOKED.values():continue
		if check_plate and not state.can_use(actor,id):continue
		var heat_left:float=state.heat_time(slot)+state.rules.burn_grace-slot.timer
		if heat_left<remaining:remaining=heat_left;best=index
	return best

func _hot_tip(actor:int)->String:
	var held:=state.held_item(actor)
	if state.matching_order(held)>=0:return tr("Serve the finished dish")
	if held==State.Item.BURNT:return tr("Discard burnt food · try again")
	if State.RINSE_MAP.has(held):
		if state.can_use(actor,&"rinse"):return tr("Rinse seafood at the blue basin")
		return tr("Rinse occupied · stage seafood" if _has_stage(actor) else "Wait for seafood rinse")
	if held==State.Item.SQUID_RAW:
		return tr("Chop squid before grilling" if state.can_use(actor,&"prep") else ("Stage item · free hands" if _has_stage(actor) else "Wait for a free board"))
	if held==State.Item.CUT_SQUID and cooks[actor].position.x < -2.36 and cooks[actor].position.z > .25:
		return tr("Carry squid by upper walkway · grill")
	if State.APPLIANCE.has(held):
		for index in HOT_STATIONS.size():
			var id:StringName=HOT_STATIONS[index]
			if state.slots[id].kind==State.APPLIANCE[held] and state.can_use(actor,id):
				return tr("Use %s for this seafood")%tr(HOT_LABELS[index])
		return tr("Stage seafood · cooker busy" if _has_stage(actor) else "Wait for the matching cooker")
	if held==State.Item.PLATE:
		var urgent:=_urgent_hot(actor,true)
		if urgent>=0:return tr("Plate %s first")%tr(HOT_LABELS[urgent])
		for id in HOT_STATIONS:
			if State.COOKED.has(state.slots[id].item):return tr("Seafood cooking · keep plate ready")
		return tr("Stage plate · free hands to cook" if _has_stage(actor) else "Wait for seafood to cook")
	if State.PLATE_MASK.has(held):
		return tr("Stage plate · free hands to cook" if _has_stage(actor) else "Wait for a matching ticket")
	if held==State.Item.EMPTY:
		var urgent:=_urgent_hot(actor,false)
		if urgent>=0 and state.clean_plates>0 and state.can_use(actor,&"plates"):return tr("Take plate for hot seafood")
		var rinse:State.Slot=state.slots[&"rinse"]
		if State.RINSE_MAP.has(rinse.item):return tr("Hold to rinse")
		if rinse.item in State.RINSE_MAP.values():return tr("Take clean seafood")
		for id in HOT_STATIONS:
			if state.slots[id].item==State.Item.BURNT and state.can_use(actor,id):
				return tr("Remove burnt seafood · use waste bin")
		for id in WORK_TABLES:
			if state.matching_order(state.slots[id].item)>=0 and state.can_use(actor,id):return tr("Take staged seafood")
	return ""

func phase_tip()->String:
	if state.phase!=State.Phase.RUNNING:return ""
	var actors:=[follow_actor] if networked else actor_ids
	# Existing per-player network views read only local authority projection.
	for actor in actors:
		if not cooks.has(actor) or fallen(actor):continue
		var tip:=_hot_tip(actor)
		if not tip.is_empty():return tip
	if state.elapsed<12.0 and state.rules.auto_plates:return tr("Rinse or cut · cook · plates return automatically")
	return ""
