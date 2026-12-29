extends RefCounted
## Bridge movable restaurant furniture to the campaign kitchen kernel.
## Only a single scratch slot is used; the restaurant dictionary stays the
## authoritative save/replication state. No activity scene or order timer here.
const Menu = preload("res://modes/restaurant/data/menu.gd")
const State := Menu.State
const Food := State.FoodRules
const I := State.Item
const K := State.Kind
const HEAT = ["oven","grill","stove","fryer","steam","griddle","soup","seafood_grill"]
static var _kernels := {}
static var _slot := State.Slot.new(K.COUNTER,I.EMPTY)
static var _drain := State.Slot.new(K.DRAIN,I.EMPTY)


static func kind_of(kind: String) -> int:
	if kind in Menu.sources:
		return K.CATCH if State.RINSE_MAP.has(Menu.item_id(kind)) else K.CRATE
	if kind in Menu.Book.AUTO: return K.COUNTER
	return Menu.Book.KINDS.get(kind,-1)


static func initial_item(kind: String) -> String:
	var code := kind_of(kind)
	if code < 0: return ""
	return Menu.key(State.Slot.new(code as State.Kind,Menu.item_id(kind)).item)


static func slot_for(s, m) -> State.Slot:
	var code := kind_of(m.kind)
	_slot.kind = code as State.Kind
	_slot.stock = Menu.item_id(m.kind) if code in [K.CRATE,K.CATCH] else I.EMPTY
	_slot.item = Menu.item_id(m.item)
	_slot.stack = s.stock if code == K.PLATES else (maxi(1,m.units) if m.item == "dirty" else 0)
	if code in [K.SINK,K.RETURNS] and m.item == "dirty":
		_slot.item = I.EMPTY
	_slot.timer = m.time
	_slot.working = false
	return _slot


static func kernel(s) -> State:
	if not _kernels.has(s.family):
		var core := State.new(Menu.rules(s.family))
		core.phase = State.Phase.RUNNING
		core.slots[&"surface"] = _slot
		core._drain = _drain
		_kernels[s.family] = core
	return _kernels[s.family]


static func simulate(s,m,hand: String,heat := 0.0,units := 1) -> Dictionary:
	if kind_of(m.kind) < 0 or m.get("fire",false) or m.get("pickup",false):
		return {}
	if m.kind == "washer" and hand == "dirty" and (m.item != "" or units > 1):
		return {}
	var core := kernel(s)
	var slot := slot_for(s,m)
	if m.kind == "washer" and slot.item == I.PLATE:
		slot.kind = K.COUNTER
	if slot.item == I.DIRTY_PLATES and hand == "dirty" and slot.kind != K.SINK and slot.kind != K.COUNTER:
		return {}
	core.hands[1] = Menu.item_id(hand)
	core.pot_times[1] = heat
	core.dirty_hands[1] = maxi(1,units) if hand == "dirty" else 0
	var plan := core.resolve_hand_plan(1,&"surface")
	if plan.x in [State.HandAction.REJECT,State.HandAction.HOLD,State.HandAction.CRIMP]:
		return {}
	if core.apply_hand(1,&"surface",plan.x as State.HandAction,Vector2i(plan.y,plan.z)) == State.HandAction.REJECT:
		return {}
	return {"hand":Menu.key(core.hands[1]),"heat":core.pot_times.get(1,0.0),
		"hand_units":core.dirty_hands.get(1,0),
		"item":("dirty" if slot.stack else "") if slot.kind in [K.SINK,K.RETURNS] else Menu.key(slot.item),
		"time":slot.timer,"units":slot.stack if slot.kind != K.PLATES else 0,
		"stock":slot.stack if slot.kind == K.PLATES else s.stock}


static func apply(s,m,result):
	m.item = result.item
	m.time = result.time
	m.units = result.units
	s.stock = result.stock


static func use(s,m,p: int) -> String:
	var result := simulate(s,m,s.hands[p],s.hand_heat[p],s.hand_units[p])
	if result.is_empty():
		return hint(s,m,s.hands[p])
	var had: String = s.hands[p]
	apply(s,m,result)
	s.hands[p] = result.hand
	s.hand_heat[p] = result.heat
	s.hand_units[p] = result.hand_units
	return "拿取" if had == "" else "放下"


static func hint(s,m,hand: String) -> String:
	if kind_of(m.kind) < 0: return ""
	var core := kernel(s)
	slot_for(s,m)
	core.hands[1] = Menu.item_id(hand)
	return core.action_hint(1,&"surface")


static func work(s,m) -> bool:
	if m.get("fire",false): return true
	if kind_of(m.kind) < 0: return false
	var core := kernel(s)
	slot_for(s,m)
	core.hands[1] = I.EMPTY
	return core.resolve_hand(1,&"surface") == State.HandAction.HOLD


# Automatic transfers perform the very same hand decisions, then commit only
# if the destination can consume the item. No separate combination table.
static func transfer_plan(s,src,dst) -> Array:
	if dst.get("pickup",false): return []
	var a := simulate(s,src,"")
	if a.is_empty() or a.hand == "": return []
	var source_slot := slot_for(s,src)
	if source_slot.kind in [K.PAN,K.RANGE] and source_slot.item in [I.SKILLET,I.POT]:
		return [] # keep installed cookware until it contains food
	if processing(s,src) > 0: return []
	if dst.get("filter","") != "" and dst.filter != a.hand: return []
	var b := simulate(s,dst,a.hand,a.heat,a.hand_units)
	if b.is_empty() or b.hand != "": return []
	return [a,b]


static func transfer(s,src,dst) -> bool:
	var plan := transfer_plan(s,src,dst)
	if plan.is_empty(): return false
	var before: int = s.stock
	apply(s,src,plan[0])
	var delta: int = plan[1].stock - before
	plan[1].stock = s.stock + delta
	apply(s,dst,plan[1])
	return true


static func processing(s,m) -> float:
	var slot := slot_for(s,m)
	var rules := Menu.rules(s.family)
	if slot.kind == K.SINK: return rules.wash_time if slot.stack else 0.0
	if slot.kind == K.PREP and slot.item in State.CHOPPABLE: return rules.chop_time
	if slot.kind == K.RINSE and slot.item in State.RINSE_MAP: return State.RINSE_TIME
	if slot.kind == K.MIXER and slot.item in State.MIX: return rules.mix_time
	if slot.kind == K.PAN and slot.item in State.FRYING or slot.kind == K.FRYER and slot.item in State.FRY_FOOD: return rules.cook_time
	if slot.kind == K.RANGE and slot.item in State.BOILING: return rules.boil_time
	if slot.item in State.COOKED and State.APPLIANCE.get(slot.item) == slot.kind: return Food.heat_time(slot,rules)
	if slot.kind == K.BAO_MIX and slot.item in State.BAO_MIX_OUTPUT: return rules.mix_time
	if slot.kind == K.BAO_PROOF and slot.item == I.BAO_KNEADED: return State.BAO_PROOF_TIME
	if slot.kind == K.BAO_ROLL and slot.item == I.BAO_PROOFED: return State.BAO_ROLL_TIME
	if slot.kind == K.BAO_FORM and slot.item in State.BAO_RAW + [I.BAO_PROOFED] and slot.timer < State.BAO_FORM_TIME: return State.BAO_FORM_TIME
	return 0.0


static func tick(s, workers, dt):
	var rules := Menu.rules(s.family)
	var factor := 1.25 if "oven" in s.events or s.get("daily","") == "day_fuel" else 1.0
	for i in s.stations.size():
		var m = s.stations[i]
		if m.kind == "cleaner" and s.spills:
			m.time += dt
			if m.time >= 3:
				s.spills.pop_front()
				m.time = 0.0
		if m.get("fire",false):
			if workers.has(i):
				m.time += dt
				if m.time >= 2:
					m.fire = false
					m.time = 0.0
			continue
		if kind_of(m.kind) in [-1,K.RETURNS]: continue
		var slot := slot_for(s,m)
		slot.working = workers.has(i) or m.kind == "washer"
		var step: float = dt * m.level * factor
		if slot.kind == K.SINK:
			if slot.stack > 0 and slot.working:
				var core := kernel(s)
				_drain.stack = 0
				core.dirty_plates = slot.stack
				core._advance_station(slot,step)
				if m.kind == "washer" and _drain.stack > 0:
					m.item = "plate"
					m.units = 0
				else:
					s.stock += _drain.stack
					m.item = "dirty" if slot.stack else ""
					m.units = slot.stack
				m.time = slot.timer
			continue
		if m.kind in HEAT and slot.item in State.BURNT:
			m.time += dt
			if s.mode != "quick" and m.time >= 10:
				m.fire = true
				m.time = 0.0
			continue
		# Actual campaign processor: same inputs, work requirement, output and burn.
		var burned := Food.advance_food(slot,step,rules)
		m.item = Menu.key(slot.item)
		m.time = 0.0 if burned else slot.timer
