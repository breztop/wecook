extends "res://kitchen/world/kitchen.gd"

# Only advisory state projection. Stock, washing, cut/heat, plate assignment,
# timers and served dishes remain the canonical shared kitchen.
const TABLES := [&"bench1",&"bench2",&"bench3",&"bench4",&"bench5",&"bench6"]
const HOT := [&"steam",&"grill"]
const FISH_MASK:=State.PLATE_MASK[State.Item.FISH_PLATE]
const STEAM_FISH_MASK:=State.PLATE_PARTS[State.Item.HOT_STEAMED_FISH]

func _stage(actor:int)->bool:
	for id in TABLES:
		if state.slots[id].item==State.Item.EMPTY and state.can_use(actor,id):return true
	return false

func _mask(item:int)->int:
	return int(State.PLATE_MASK.get(item,State.PLATE_PARTS.get(item,0) if item in State.COOKED.values() else 0))

func _uncovered_fish()->int:
	var committed:Dictionary={}
	for slot:State.Slot in state.slots.values():
		var m:=_mask(slot.item)
		if State.APPLIANCE.has(slot.item) and slot.kind==State.APPLIANCE[slot.item]:
			m=int(State.PLATE_PARTS.get(State.COOKED[slot.item],0))
		if m>0:committed[m]=committed.get(m,0)+1
	for actor in actor_ids:
		var m:=_mask(state.held_item(actor))
		if m>0:committed[m]=committed.get(m,0)+1
	for ticket in state.orders:
		var m:int=ticket.recipe.components
		var count:int=committed.get(m,0)
		if count>0:committed[m]=count-1;continue
		if m in [FISH_MASK,STEAM_FISH_MASK]:return m
	return 0

func _ready_appliance(actor:int,plate:bool)->StringName:
	var best:StringName=&"";var remain:=INF
	for id in HOT:
		var slot:State.Slot=state.slots[id]
		if slot.item not in State.COOKED.values():continue
		if plate and not state.can_use(actor,id):continue
		var gap:float=state.heat_time(slot)+state.rules.burn_grace-slot.timer
		if gap<remain:remain=gap;best=id
	return best

func _cove_tip(actor:int)->String:
	var held:=state.held_item(actor)
	if state.matching_order(held)>=0:return tr("Serve the finished dish")
	if held==State.Item.BURNT:return tr("Discard burnt food · try again")
	if held==State.Item.DIRTY_PLATES:return tr("Wash plates at the dish sink")
	if State.RINSE_MAP.has(held):
		if state.can_use(actor,&"rinse"):return tr("Rinse seafood at the blue basin")
		return tr("Rinse occupied · stage seafood" if _stage(actor) else "Wait for seafood rinse")
	if held in [State.Item.FISH,State.Item.CRAB]:
		for id in [&"prep",&"prep2"]:
			if state.can_use(actor,id):return tr("Chop the clean ingredient")
		return tr("Stage item · free hands" if _stage(actor) else "Wait for a free board")
	if held==State.Item.CUT_FISH:
		var wanted:=_uncovered_fish()
		if wanted==STEAM_FISH_MASK and state.can_use(actor,&"steam"):return tr("Steam fish for the next ticket")
		if wanted==FISH_MASK and (state.can_use(actor,&"platestock") or state.can_use(actor,&"drain")):return tr("Plate fish sashimi for the next ticket")
		if _stage(actor):return tr("Stage sliced fish for another chef")
		if wanted==FISH_MASK:return tr("Wait for a clean plate")
		if wanted==STEAM_FISH_MASK:return tr("Wait for the matching cooker")
		return tr("Wait for a matching ticket")
	if held in [State.Item.CUT_CRAB,State.Item.SCALLOP_RAW]:
		var id:=&"steam" if held==State.Item.CUT_CRAB else &"grill"
		if state.can_use(actor,id):return tr("Steam the prepared seafood" if id==&"steam" else "Grill the scallops")
		return tr("Stage seafood · cooker busy" if _stage(actor) else "Wait for the matching cooker")
	if held==State.Item.PLATE:
		var first:=_ready_appliance(actor,true)
		if first!=&"":return tr("Plate %s first")%tr("Steam" if first==&"steam" else "Seafood grill")
		for id in [&"prep",&"prep2"]+TABLES:
			if state.slots[id].item==State.Item.CUT_FISH and state.can_use(actor,id) and _uncovered_fish()==FISH_MASK:return tr("Plate sliced fish")
		if _stage(actor):return tr("Stage plate · free hands to cook")
	if State.PLATE_MASK.has(held):return tr("Stage plate · free hands to cook" if _stage(actor) else "Wait for a matching ticket")
	if held==State.Item.EMPTY:
		if _ready_appliance(actor,false)!=&"" and state.clean_plates>0:return tr("Take plate for hot seafood")
		if state.in_sink>0 and state.can_use(actor,&"sink"):return tr("Hold to wash plates")
		if state.awaiting_pickup>0 and state.clean_plates<=1:return tr("Collect dirty plates at the return")
		var rinse:State.Slot=state.slots[&"rinse"]
		if State.RINSE_MAP.has(rinse.item):return tr("Hold to rinse")
		if rinse.item in State.RINSE_MAP.values():return tr("Take clean seafood")
		for id in HOT:
			if state.slots[id].item==State.Item.BURNT and state.can_use(actor,id):return tr("Remove burnt seafood · use waste bin")
	return ""

func phase_tip()->String:
	if state.phase!=State.Phase.RUNNING:return ""
	var actors:=[follow_actor] if networked else actor_ids
	for actor in actors:
		if not cooks.has(actor) or fallen(actor):continue
		var tip:=_cove_tip(actor)
		if not tip.is_empty():return tip
	if state.elapsed<13.0:return tr("Catch · rinse · cut · steam or grill · wash")
	return ""
