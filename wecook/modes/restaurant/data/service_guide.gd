extends RefCounted
## Shared display-only station/hand-plan helpers for recipe-specific lessons.
## Cooking.simulate evaluates the canonical interaction kernel, never an
## alternate recipe or actual mutation of the restaurant state.
const Menu:=preload("res://modes/restaurant/data/menu.gd")
const Cooking:=preload("res://modes/restaurant/rules/cooking.gd")
const I:=Menu.I
const Advice:=preload("res://kitchen/rules/kitchen_advice.gd")
const Demand:=preload("res://kitchen/rules/order_demand.gd")
static var _advice_cache:Dictionary={}

static func _guide(target:int,message:String)->Dictionary:
	return {"target":target,"message":message}

static func _find(s:Dictionary,kinds:Array,check:Callable)->int:
	for i in s.stations.size():
		var m:Dictionary=s.stations[i]
		if m.kind in kinds and check.call(m):return i
	return -1

static func _take(s:Dictionary,kinds:Array,item:String)->int:
	return _find(s,kinds,func(m):
		var plan:=Cooking.simulate(s,m,"")
		return not plan.is_empty() and plan.hand==item)

static func _place(s:Dictionary,kinds:Array,item:String)->int:
	return _find(s,kinds,func(m):
		var plan:=Cooking.simulate(s,m,item)
		return not plan.is_empty() and plan.hand=="" and plan.item==item)

static func _assemble(s:Dictionary,held:String,dish_id:int=I.SALAD_DISH)->int:
	return _matching_assembly(s,held,[Menu.key(dish_id)]).get("target",-1)

# The same queries serve every lesson and the general tutorial fallback.
static func _stage(s:Dictionary,item:String)->int:
	return _place(s,["counter"],item)

static func _place_on(s:Dictionary,kind:String,held:String)->int:
	return _find(s,[kind],func(m):
		var p:=Cooking.simulate(s,m,held)
		return not p.is_empty() and p.hand!=held)

static func _plate_source(s:Dictionary)->int:
	var stage:=_take(s,["counter","board"],Menu.key(I.PLATE))
	return stage if stage>=0 else _take(s,["rack"],Menu.key(I.PLATE))

static func _ordered(s:Dictionary)->Array:
	var waits:Array=s.guests.filter(func(g):return g.state=="wait")
	waits.sort_custom(func(a,b):return a.left<b.left)
	return waits

static func _uncovered_orders(s:Dictionary,hands:Array,waits:Array,classify:Callable,include_station:Callable)->Array:
	var reserved:Dictionary={}
	for held in hands:Demand.add(reserved,classify.call(held,""))
	for m in s.stations:
		if include_station.call(m):Demand.add(reserved,classify.call(m.item,m.kind))
	return Demand.uncovered(waits,reserved,func(g):return g.dish)

# Heat intervals are the same canonical clock used by campaign/race advice.
static func _heat_window(s:Dictionary,m:Dictionary)->float:
	return maxf(0.0,Menu.State.FoodRules.remaining_heat(Cooking.slot_for(s,m),Menu.rules(s.family),true))

static func _ready_appliances(s:Dictionary,waits:Array,window_for:Callable)->Array:
	var slots:Dictionary={}
	for i in s.stations.size():
		if window_for.call(s,s.stations[i])>=0.0:slots[i]=Cooking.slot_for(s,s.stations[i])
	return Advice.heat_candidates(slots,Menu.rules(s.family),_menu_orders(waits),func(id,_slot):
		var p:=Cooking.simulate(s,s.stations[id],Menu.key(I.PLATE))
		return {"item":Menu.item_id(p.get("hand","")),"legal":not p.is_empty() and p.hand!=""},Advice.HeatPriority.MATCH_THEN_BURN,true,true)


# Only translate the restaurant's real guest order and legal simulation.
# Advice.meal selects a single target/action for the same inventory as race.
static func _menu_orders(waits:Array)->Array:
	return waits.map(func(g):return {"item":Menu.item_id(g.dish),"due":float(g.get("left",INF)),"target":g.get("pickup",-1) if g.get("pickup",-1)>=0 else g.table})


static func _service(s:Dictionary,hands:Array,waits:Array,served:Callable,staged:Callable,swap:Callable=Callable(),hot:Dictionary={},plates:Array=[-1,-1],hot_messages:Array=[],urgent_window:=-1.0)->Dictionary:
	var choice:=Advice.meal(_menu_orders(waits),hands.map(Menu.item_id),func(item):
		var key:=Menu.key(item)
		if hands.has(""):
			var source:=_take(s,["counter","board"],key)
			if source>=0:return source
		elif swap.is_valid() and hands.has(Menu.key(I.PLATE)):
			var source:=_find(s,["counter"],func(m):
				if m.item!=key:return false
				var p:=Cooking.simulate(s,m,Menu.key(I.PLATE))
				return p.get("hand","")==key and p.get("item","")==Menu.key(I.PLATE))
			if source>=0:return source
		return null,hot,null,Advice.MealPriority.STAGED_FIRST,plates[0] if plates[0]>=0 else null,plates[1] if plates[1]>=0 else null,false,urgent_window)
	match choice.get("action",-1):
		Advice.Meal.SERVE:
			return _guide(choice.target,served.call(waits[choice.order]))
		Advice.Meal.STAGED:return _guide(choice.target,staged.call(waits[choice.order]))
		Advice.Meal.SWAP:return _guide(choice.target,swap.call(waits[choice.order]))
		Advice.Meal.HOT,Advice.Meal.STAGED_PLATE,Advice.Meal.RACK:
			var step:=_guide(choice.target,hot_messages[choice.action-Advice.Meal.HOT])
			if urgent_window>=0.0:step.urgent=hot.get("window",INF)<=urgent_window
			return step
	return {}


static func _hot_collection(s:Dictionary,hands:Array,ready:int,staged:int,rack:int,messages:Array)->Dictionary:
	var decision:=Advice.hot_collection(hands.map(Menu.item_id),ready if ready>=0 else null,staged if staged>=0 else null,rack if rack>=0 else null)
	return _guide(decision.target,messages[decision.action-Advice.Meal.HOT]) if not decision.is_empty() else {}


# Shared legal plated assembly plan, including the spare plate that
# the canonical merge operation returns. Restrict outputs to wanted dishes.
static func _matching_assembly(s:Dictionary,held:String,wanted:Array,kinds:Array=["counter","board"])->Dictionary:
	for i in s.stations.size():
		var m:Dictionary=s.stations[i]
		if m.kind not in kinds:continue
		var p:=Cooking.simulate(s,m,held)
		if p.is_empty():continue
		if (p.hand!=held and p.hand in wanted) or (p.item!=m.item and p.item in wanted):
			return {"target":i,"result":p,"spare":p.hand=="plate" or p.item=="plate"}
	return {}


# One real two-component assembly plan for all lessons. A held component
# can combine directly, be staged for a teammate, or be retrieved from an
# existing surface. The caller selects the stage of its real workflow;
# the actual simulated shared hand transition is the only legal criterion.
enum Assembly {HELD, HANDOFF, RETRIEVE}
static func _assembly_move(s:Dictionary,hands:Array,parts:Array,wanted:Array,move:Assembly,groups:Array=[["counter","board"]])->Dictionary:
	for part in parts:
		if move==Assembly.RETRIEVE:
			if not hands.has(""):return {}
			var source:=_take(s,["counter","board"],part)
			if source<0:continue
			for kinds in groups:
				var merge:=_matching_assembly(s,part,wanted,kinds)
				if not merge.is_empty() and merge.target!=source:return {"target":source,"part":part}
		elif hands.has(part):
			if move==Assembly.HELD:
				for group in groups.size():
					var merge:=_matching_assembly(s,part,wanted,groups[group])
					if not merge.is_empty():
						merge.part=part
						merge.group=group
						return merge
			else:
				var stage:=_stage(s,part)
				if stage<0:continue
				var prospective:Dictionary=s.stations[stage].duplicate()
				prospective.item=part
				for other in hands:
					if other in ["",part]:continue
					var p:=Cooking.simulate(s,prospective,other)
					if not p.is_empty() and (p.hand in wanted or p.item in wanted):return {"target":stage,"part":part,"other":other}
	return {}


static func _active_hands(s:Dictionary)->Array:
	var hands:Array=[]
	for i in s.players:
		if not i in s.offline:hands.append(s.hands[i])
	return hands

# The relevant state changes at real hand/guest milestones, not simply
# elapsed time. Shared by all restaurant lesson decision providers.
static func _state_key(s:Dictionary)->Array:
	var key:Array=[s.chapter,s.round,s.day,s.players,s.stock,s.spawned,s.total,s.hands.duplicate(),s.offline.duplicate()]
	for m in s.stations:key.append([m.kind,m.item,m.units,m.guest,m.get("fire",false)])
	for g in s.guests:key.append([g.state,g.dish,g.table])
	return key


static func _active_lesson(s:Dictionary,chapter:int)->bool:
	return s.mode=="quick" and s.chapter==chapter and s.phase=="open" and not s.paused

# Cache by chapter and structural state, with a lesson-supplied ordering/heat
# boundary when necessary. Keep the same result reference for HUD + marker.
static func _cached_step(s:Dictionary,choose:Callable,extra:Array=[])->Dictionary:
	var key:=_state_key(s)+extra
	var previous:Dictionary=_advice_cache.get(s.chapter,{})
	if previous.get("key",[])!=key:
		previous={"key":key,"result":choose.call()}
		_advice_cache[s.chapter]=previous
	return previous.result


# Same authoritative dirty-plate and two-cell sink state in both lessons.
# Distinguish collect, load and work instead of advising another pickup
# while the plate is already in the basin.
static func _plate_care(s:Dictionary,hands:Array,allow_collection:bool)->Dictionary:
	if hands.has("dirty"):
		var sink:=_find(s,["sink"],func(m):
			var plan:=Cooking.simulate(s,m,"dirty")
			return not plan.is_empty() and plan.hand=="")
		if sink>=0:return _guide(sink,"把手中脏盘放入水槽。")
	if not allow_collection or not hands.has(""):return {}
	var sink_work:=_find(s,["sink"],func(m):return m.item=="dirty" and Cooking.work(s,m))
	if sink_work>=0:return _guide(sink_work,"空手面对水槽，长按交互键清洗。")
	var dirty_table:=_find(s,["table"],func(m):return m.item=="dirty")
	if dirty_table>=0:return _guide(dirty_table,"餐桌有脏盘，按拿放收脏盘。")
	# Counters also accept actual dirty stacks for a partner to collect.
	# Keep sink work and freeing guest seats above this transfer; use the
	# canonical hand plan, including the real stack units, not a guess.
	var dirty_pass:=_find(s,["counter"],func(m):
		if m.item!="dirty":return false
		var plan:=Cooking.simulate(s,m,"")
		return not plan.is_empty() and plan.hand=="dirty" and plan.hand_units>0)
	if dirty_pass>=0:return _guide(dirty_pass,"交接桌上有脏盘，按拿放收盘再清洗。")
	return {}


# A clean plate can return only through the shared hand plan, including
# the increased finite rack stock. Every lesson uses the same decision.
static func _return_clean_plate(s:Dictionary)->int:
	return _find(s,["rack"],func(m):
		var plan:=Cooking.simulate(s,m,Menu.key(I.PLATE))
		return plan.get("hand","?")=="" and plan.get("stock",-1)==s.stock+1)


# Shared removable cookware recovery. The trash returns the real empty
# vessel; it must be reinstalled in its actual heat fixture, not discarded.
# Fixed steamers have no removable vessel; use an empty vessel key.
static func _cookware_recovery(s:Dictionary,hands:Array,station:int,burnt:String,vessel:String,messages:Array)->Dictionary:
	var appliance:Dictionary=s.stations[station]
	if hands.has(burnt):
		var bin:=_find(s,["trash"],func(m):
			var p:=Cooking.simulate(s,m,burnt)
			return not p.is_empty() and p.hand==vessel)
		if bin>=0:return _guide(bin,messages[0])
	if vessel!="" and hands.has(vessel):
		var plan:=Cooking.simulate(s,appliance,vessel)
		if not plan.is_empty() and plan.hand=="" and plan.item==vessel:return _guide(station,messages[1])
	if appliance.item==burnt:
		if hands.has(""):
			var plan:=Cooking.simulate(s,appliance,"")
			if not plan.is_empty() and plan.hand==burnt:return _guide(station,messages[2])
		for held in hands:
			if held=="":continue
			var stage:=_place(s,["counter"],held)
			if stage>=0:return _guide(stage,messages[3])
		if hands.has(Menu.key(I.PLATE)):
			var rack:=_return_clean_plate(s)
			if rack>=0:return _guide(rack,"空桌已满，把净盘放回盘架。")
	return {}
