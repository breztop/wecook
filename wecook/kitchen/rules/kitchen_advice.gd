extends RefCounted
## Read-only meal/heat candidates from the canonical kitchen state.
## This is one decision path for race tickets and restaurant guests. A mode
## supplies its real orders/targets and the appropriate priority, never food.
const State := preload("res://kitchen/rules/kitchen_state.gd")
const I := State.Item
const K := State.Kind
const A := State.HandAction
const Food := State.FoodRules
const Demand := preload("res://kitchen/rules/order_demand.gd")

var state:State
var actor:int
var plans:Dictionary={}
var by_kind:Dictionary={}

func _init(core:State,p:int):
	state=core
	actor=p
	for id in state.slots:
		var kind:int=state.slots[id].kind
		if not by_kind.has(kind):by_kind[kind]=[]
		by_kind[kind].append(id)

func plan(id:StringName)->Vector3i:
	if not plans.has(id):plans[id]=state.resolve_hand_plan(actor,id)
	return plans[id]

# Every candidate is an actual slot. Item lists describe the desired
# ingredient, not a duplicate interaction rule; plans are queried on demand.
func sources(kinds:Array,items:Array,actions:Array=[],op:=-1,legal:=true,limit:=0)->Array:
	var result:Array=[]
	for kind in kinds:
		for id in by_kind.get(kind,[]):
			if state.slots[id].item not in items:continue
			if legal:
				var action:=plan(id)
				if action.x==A.REJECT or (not actions.is_empty() and action.x not in actions) or (op>=0 and action.y!=op):continue
			result.append(id)
			if limit>0 and result.size()>=limit:return result
	return result

func has(kinds:Array,items:Array,actions:Array=[],op:=-1)->bool:
	return not sources(kinds,items,actions,op,true,1).is_empty()

func raw(kinds:Array,items:Array)->Array:
	return sources(kinds,items,[],-1,false)

enum HeatPhase {IDLE, HEATING, READY, BURNT, OTHER}
enum HeatPriority {BURN, ORDER_OR_BURN, MATCH_THEN_BURN}

static func heat_phase(slot:State.Slot,rules:State.Rules)->HeatPhase:
	if slot.item in [I.EMPTY,I.POT,I.SKILLET,I.TRAY_0]:return HeatPhase.IDLE
	if slot.item in State.BURNT or slot.item==I.BURNT_TRAY:return HeatPhase.BURNT
	if Food.processing_duration(slot,rules)>0.0:return HeatPhase.HEATING
	if slot.item in State.COOKED.values() or slot.item in State.FRYING.values() or slot.item in State.FRY_FOOD.values() or slot.item in State.BOILING.values() or slot.item in State.BAO_HOT:
		return HeatPhase.READY
	return HeatPhase.OTHER

static func components(item:int)->int:
	return int(State.PLATE_MASK.get(item,State.PLATE_PARTS.get(State.COOKED.get(item,item),0)))

static func dish_for(item:int)->int:
	var dish=State.PLATE_MASK.find_key(components(item))
	return int(dish) if dish!=null else I.EMPTY

static func race_orders(core:State)->Array:
	var orders:Array=[]
	for ticket in core.orders:
		var item=State.PLATE_MASK.find_key(ticket.recipe.components)
		orders.append({"item":int(item) if item!=null else I.EMPTY,"due":ticket.expires_at-core.elapsed})
	return orders

# Both modes rank exactly the same measured hot-ready candidates. The
# supplied plate plan determines the actual output and legality. Customer
# patience and race ticket timers are expressed as seconds remaining.
static func heat_candidates(slots:Dictionary,rules:State.Rules,orders:Array,plate_for:Callable,priority:HeatPriority,legal_only:=false,clamp_window:=false)->Array:
	var ready:Array=[]
	for id in slots:
		var slot:State.Slot=slots[id]
		if heat_phase(slot,rules)!=HeatPhase.READY:continue
		var plate:Dictionary=plate_for.call(id,slot)
		if legal_only and not plate.legal:continue
		var burn:=Food.remaining_heat(slot,rules,true)
		if clamp_window:burn=maxf(0.0,burn)
		var due:=INF
		for order in orders:
			if order.item==plate.item:due=minf(due,float(order.due))
		ready.append({"id":id,"window":burn,"due":due,"deadline":minf(burn,due) if priority==HeatPriority.ORDER_OR_BURN else burn,"legal":plate.legal})
	ready.sort_custom(func(a,b):
		if priority==HeatPriority.MATCH_THEN_BURN:
			if is_inf(a.due)!=is_inf(b.due):return not is_inf(a.due)
			return a.due<b.due if is_equal_approx(a.window,b.window) else a.window<b.window
		return a.window<b.window if is_equal_approx(a.deadline,b.deadline) else a.deadline<b.deadline)
	return ready

# A race additionally shows each real appliance status, using the same
# candidate ordering. It has no customer or table-specific presentation.
func heat(ids:Array,kind:int,priority:HeatPriority,legal_actions:Array,legal_only:=false)->Dictionary:
	var report:={"valid":true,"heating":false,"burnt":false,"urgent":false,"hot_urgent":false,"raw_urgent":false,
		"phase":{},"left":{},"ready":[],"legal":[],"first":{},"first_legal":{},"idle":[]}
	var slots:Dictionary={}
	for id in ids:
		var slot:State.Slot=state.slots.get(id)
		if slot==null or slot.kind!=kind:
			report.valid=false
			return report
		slots[id]=slot
		var phase:=heat_phase(slot,state.rules)
		report.phase[id]=phase
		match phase:
			HeatPhase.IDLE:report.idle.append(id)
			HeatPhase.HEATING:
				report.heating=true
				report.left[id]=maxi(0,ceili(state.remaining_heat(slot)))
			HeatPhase.READY:
				var left:=maxf(0.0,state.remaining_heat(slot,true))
				report.left[id]=left
				report.hot_urgent=report.hot_urgent or ceili(left)<=3
				report.raw_urgent=report.raw_urgent or left<=3.0
				report.ready.append(id)
			HeatPhase.BURNT:report.burnt=true
	if report.ready.is_empty():
		report.urgent=report.burnt
		return report
	var candidates:=heat_candidates(slots,state.rules,race_orders(state),func(id,slot):
		var action:=plan(id)
		return {"item":action.z if action.z in State.PLATE_MASK else dish_for(slot.item),"legal":action.x!=A.REJECT if legal_actions.is_empty() else action.x in legal_actions},priority,legal_only)
	for row in candidates:
		if row.legal:
			report.legal.append(row.id)
			if report.first_legal.is_empty():report.first_legal=row
	report.first={} if candidates.is_empty() else candidates[0]
	report.urgent=report.burnt or report.hot_urgent
	return report

# An action plan includes the real guest/ticket or source, not a message.
# Mode policies cover only genuinely different priorities: service-first
# restaurant, score race earliest deadline, or independent burger plate order.
enum Meal {SERVE, STAGE, STAGED, SWAP, HOT, STAGED_PLATE, RACK}
enum MealPriority {STAGED_FIRST, EARLIEST, LEGAL_HOT_FIRST, EMPTY_OR_COLD, EARLIEST_FALLBACK}

static func staged_order(orders:Array,take:Callable)->Dictionary:
	for i in orders.size():
		var source=take.call(orders[i].item)
		if source!=null:return {"order":i,"target":source}
	return {}

static func hot_collection(hands:Array,ready_id,staged_id,rack_id,prefer_rack:=false)->Dictionary:
	if ready_id==null:return {}
	if I.PLATE in hands:return {"action":Meal.HOT,"target":ready_id}
	if I.EMPTY not in hands:return {}
	if staged_id!=null and (not prefer_rack or rack_id==null):return {"action":Meal.STAGED_PLATE,"target":staged_id}
	if rack_id!=null:return {"action":Meal.RACK,"target":rack_id}
	return {}

# The caller supplies only present/legally actionable sources. Plan once,
# then the HUD or guest marker renders the chosen action with its wording.
static func meal(orders:Array,hands:Array,take:Callable,hot:Dictionary={},stage_id=null,priority:MealPriority=MealPriority.STAGED_FIRST,board_plate=null,rack=null,prefer_rack:=false,urgent_window:=-1.0)->Dictionary:
	if urgent_window>=0.0 and not hot.is_empty() and I.PLATE in hands and float(hot.get("window",INF))<=urgent_window:
		return {"action":Meal.HOT,"target":hot.id}
	for i in orders.size():
		if orders[i].item!=I.EMPTY and orders[i].item in hands:return {"action":Meal.SERVE,"order":i,"target":orders[i].get("target")}
	if stage_id!=null:return {"action":Meal.STAGE,"target":stage_id}
	var staged:=staged_order(orders,take)
	var pickup:=hot_collection(hands,hot.get("id"),board_plate,rack,prefer_rack)
	if not staged.is_empty():
		staged.action=Meal.STAGED if I.EMPTY in hands else Meal.SWAP
		var earlier:bool=orders[staged.order].due<float(hot.get("deadline",INF))
		var first:bool=priority==MealPriority.STAGED_FIRST or (priority==MealPriority.EMPTY_OR_COLD and (I.EMPTY in hands or hot.is_empty())) or (priority==MealPriority.LEGAL_HOT_FIRST and (not hot.get("legal",false) or earlier)) or (priority==MealPriority.EARLIEST and (pickup.is_empty() or earlier)) or (priority==MealPriority.EARLIEST_FALLBACK and earlier)
		if first:return staged
	if not pickup.is_empty():return pickup
	return staged if priority==MealPriority.EARLIEST_FALLBACK else {}

func race_staged(dishes:Array,item:int):
	if state.held_item(actor) not in [I.EMPTY,I.PLATE] or item not in dishes:return null
	var ids:=sources([K.COUNTER],[item],[A.SURFACE_TAKE,A.PLATE_SWAP])
	return ids[0] if not ids.is_empty() else null

func race_stage_order(dishes:Array)->int:
	return staged_order(race_orders(state),func(item):return race_staged(dishes,item)).get("order",-1)

func race_meal(dishes:Array,heat_state:Dictionary,priority:MealPriority,stage_wrong:=true,prefer_rack:=false)->Dictionary:
	var held:=state.held_item(actor)
	var hot:Dictionary=heat_state.first.duplicate()
	# A real held plate must be able to collect a live candidate.
	if not hot.is_empty() and held==I.PLATE:
		if heat_state.legal.is_empty():hot.erase("id")
		else:hot=heat_state.first_legal.duplicate()
	# Existence and urgency are separate: empty hands may fetch a real plate.
	if held==I.EMPTY and heat_state.ready.is_empty():hot.erase("id")
	var counter:=sources([K.COUNTER],[I.EMPTY],[A.SURFACE_PLACE]) if stage_wrong and held in dishes else []
	var wants_plate:=held==I.EMPTY and hot.has("id")
	var plates:=sources([K.COUNTER],[I.PLATE],[A.SURFACE_TAKE],-1,true,1) if wants_plate else []
	var racks:=sources([K.PLATES,K.DRAIN],[I.EMPTY,I.PLATE],[A.RACK_TRANSFER],-1,true,1) if wants_plate and state.clean_plates>0 else []
	var result:=meal(race_orders(state),[held],func(item):return race_staged(dishes,item),hot,
		counter[0] if not counter.is_empty() else null,priority,plates[0] if not plates.is_empty() else null,
		racks[0] if not racks.is_empty() else null,prefer_rack)
	if result.get("action")==Meal.SERVE:
		var hatches:=sources([K.HATCH],[I.EMPTY],[A.SERVE])
		result.target=hatches[0] if not hatches.is_empty() else null
	return result

# Prepared food reserves only its eventual canonical dish; no order or
# inventory is mutated. Rinsing/chopping and baking share the catalog.
static func committed_seafood(item:int)->int:
	var rinsed:int=State.RINSE_MAP.get(item,item)
	return components(I.CUT_CRAB if rinsed==I.CRAB else rinsed)

static func reserved(slots:Dictionary,classify:Callable,eligible:Callable)->Dictionary:
	var counts:Dictionary={}
	for slot in slots.values():
		if not eligible.call(slot):continue
		var key:int=classify.call(slot.item)
		if key>0:counts[key]=int(counts.get(key,0))+1
	return counts
