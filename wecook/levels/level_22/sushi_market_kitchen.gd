extends "res://kitchen/world/kitchen.gd"

const WORK_TABLES := [&"assembly",&"bench_3",&"outer_bench_6",&"prep_right_bench",&"bench"]
const RICE_POTS := [&"stove",&"stove_2"]

func _can_stage(actor:int)->bool:
	for id in WORK_TABLES:
		if state.slots[id].item==State.Item.EMPTY and state.can_use(actor,id):return true
	return false

# This is solely an advisory projection of the real visible tickets,
# plate masks and authoritative use checks, not a new sushi recipe.
func _plate_tip(actor:int,held:int)->String:
	var mask:int=State.PLATE_MASK[held]
	if mask>0 and state.matching_order(held)>=0:return tr("Serve the finished dish")
	var need:int=0
	for order in state.orders:
		if (order.recipe.components&mask)==mask:
			need=order.recipe.components&~mask
			if need>0:break
	if need==0:return tr("Stage plate · free hands to cook" if _can_stage(actor) and mask>0 else "Wait for a matching ticket")
	var food_bits:=need&(State.Recipe.FISH|State.Recipe.SHRIMP|State.Recipe.CUCUMBER)
	if food_bits!=0:
		for id in WORK_TABLES+[&"prep"]:
			var item:int=state.slots[id].item
			if item not in [State.Item.CUT_FISH,State.Item.CUT_SHRIMP,State.Item.CUT_CUCUMBER]:continue
			if state.can_use(actor,id):
				var ingredient_bit:int=State.Recipe.FISH if item==State.Item.CUT_FISH else (State.Recipe.SHRIMP if item==State.Item.CUT_SHRIMP else State.Recipe.CUCUMBER)
				if (food_bits&ingredient_bit)!=0:return tr("Combine the needed sliced food")
		if (food_bits&State.Recipe.CUCUMBER)!=0:return tr("Need sliced cucumber for this order")
		return tr("Collect the matching sliced seafood")
	if (need&State.Recipe.RICE)!=0:
		var cooking:=false
		for id in RICE_POTS:
			var slot:State.Slot=state.slots[id]
			if slot.item==State.Item.POT_READY and state.can_use(actor,id):return tr("Add rice to this plate")
			cooking=cooking or slot.item==State.Item.POT_RAW
		if (need&State.Recipe.NORI)!=0 and state.can_use(actor,&"nori"):return tr("Add nori for this order")
		if cooking:return tr("Rice cooking · keep plate ready")
		return tr("Stage plate · free hands to cook" if _can_stage(actor) else "Wait for a free pot")
	if (need&State.Recipe.NORI)!=0 and state.can_use(actor,&"nori"):return tr("Add nori for this order")
	return ""

func _sushi_tip(actor:int)->String:
	var held:=state.held_item(actor)
	if State.RINSE_MAP.has(held):
		if state.can_use(actor,&"rinse"):return tr("Rinse seafood at the blue basin")
		return tr("Rinse occupied · stage seafood" if _can_stage(actor) else "Wait for seafood rinse")
	if held in [State.Item.FISH,State.Item.SHRIMP,State.Item.CUCUMBER]:
		return tr("Chop the clean ingredient" if state.can_use(actor,&"prep") else ("Stage item · free hands" if _can_stage(actor) else "Wait for a free board"))
	if held in [State.Item.CUT_FISH,State.Item.CUT_SHRIMP,State.Item.CUT_CUCUMBER]:
		var at:Vector3=cooks[actor].position
		if at.x<-.59:
			var d:Vector3=stations[&"assembly"].position-at
			var heading:=Vector2(d.x,d.z).normalized()
			var parcel:=flight.aim_path(actor,heading)
			if parcel.valid and parcel.station==&"assembly":return tr("Aim at right counter · throw")
			return tr("Cross bridge to the handoff counter")
		return tr("Plate the needed chopped food")
	if State.PLATE_MASK.has(held):return _plate_tip(actor,held)
	if held==State.Item.RICE:
		for id in RICE_POTS:
			if state.can_use(actor,id):return tr("Fill an empty rice pot")
		return tr("Stage item · free hands" if _can_stage(actor) else "Wait for a free pot")
	if held==State.Item.EMPTY:
		var rinse:State.Slot=state.slots[&"rinse"]
		if State.RINSE_MAP.has(rinse.item):return tr("Hold to rinse")
		if rinse.item in State.RINSE_MAP.values():return tr("Take clean seafood")
	return ""

func phase_tip()->String:
	if state.phase!=State.Phase.RUNNING or state.orders.size()>2:return ""
	var actors:=[follow_actor] if networked else actor_ids
	for actor in actors:
		if not cooks.has(actor) or fallen(actor):continue
		var tip:=_sushi_tip(actor)
		if not tip.is_empty():return tip
	if state.elapsed<12.0 and state.rules.auto_plates:return tr("Seafood needs rinsing · plates return automatically")
	return ""
