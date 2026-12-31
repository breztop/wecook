extends RefCounted
## Shared display-only station/hand-plan helpers for recipe-specific lessons.
## Cooking.simulate evaluates the canonical interaction kernel, never an
## alternate recipe or actual mutation of the restaurant state.
const Menu:=preload("res://modes/restaurant/data/menu.gd")
const Cooking:=preload("res://modes/restaurant/rules/cooking.gd")
const I:=Menu.I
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
	var dish:=Menu.key(dish_id)
	return _find(s,["counter","board"],func(m):
		var plan:=Cooking.simulate(s,m,held)
		return not plan.is_empty() and (plan.hand==dish or plan.item==dish))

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
	var result:Array=[]
	for i in s.stations.size():
		var window:float=window_for.call(s,s.stations[i])
		if window<0.0:continue
		var p:=Cooking.simulate(s,s.stations[i],Menu.key(I.PLATE))
		if p.is_empty() or p.hand=="":continue
		var due:=INF
		for g in waits:
			if g.dish==p.hand:due=minf(due,g.left)
		result.append({"id":i,"window":window,"due":due})
	result.sort_custom(func(a,b):
		if is_inf(a.due)!=is_inf(b.due):return not is_inf(a.due)
		return a.due<b.due if is_equal_approx(a.window,b.window) else a.window<b.window)
	return result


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


# Shared removable cookware recovery. The trash returns the real empty
# vessel; it must be reinstalled in its actual heat fixture, not discarded.
static func _cookware_recovery(s:Dictionary,hands:Array,station:int,burnt:String,vessel:String,messages:Array)->Dictionary:
	var appliance:Dictionary=s.stations[station]
	if hands.has(burnt):
		var bin:=_find(s,["trash"],func(m):
			var p:=Cooking.simulate(s,m,burnt)
			return not p.is_empty() and p.hand==vessel)
		if bin>=0:return _guide(bin,messages[0])
	if hands.has(vessel):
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
	return {}
