extends RefCounted
## Shared KitchenState runtime for the restaurant authority. Station records
## are imported only at validated snapshot, layout and day boundaries.
## Tutorial/automation previews use isolated copies, never authoritative slots.
const Menu = preload("res://modes/restaurant/data/menu.gd")
const State := Menu.State
const Fields := preload("res://network/kitchen_fields.gd")
const Food := State.FoodRules
const I := State.Item
const K := State.Kind
const FIRE_IGNITION_TIME := 10.0
const FIRE_WORK_TIME := 2.0
const CLEAN_TIME := 3.0
const HEAT = ["oven","grill","stove","fryer","steam","griddle","soup","seafood_grill"]
var state: State
var family := -1
var drain := State.Slot.new(K.DRAIN,I.EMPTY)
# One finite restaurant rack pool, even when several rack fixtures exist.
var reserve := State.Slot.new(K.PLATES,I.EMPTY)
const PREVIEW_ID := &"surface"
const AUTOMATION_ACTOR := 0
var layout_records: Array = []
var layout_revision := -1
var layout_round := -1
var layout_size := -1


# Only validated snapshot loading/new-game entry imports hand and stock data.
func _prepare_state(next_family:int) -> void:
	if state == null or family != next_family:
		family = next_family
		state = State.new(Menu.rules(family))
		state.phase = State.Phase.RUNNING
		state._drain = drain
		state._racks.append(reserve)


func restore(s) -> void:
	_prepare_state(s.family)
	state.hands.clear()
	state.pot_times.clear()
	state.dirty_hands.clear()
	reserve.stack = s.stock
	for p in s.players:
		load_hand(state,p+1,s.hands[p],s.hand_heat[p],s.hand_units[p])
	rebuild_slots(s)


# The restaurant's business dictionary is the mode envelope. Canonical hands,
# shared slots and stock travel as the same fields as campaign snapshots.
# Furniture/customer-only records retain their own state in the envelope.
func wire_state(s: Dictionary) -> Dictionary:
	sync_layout(s)
	var wire := s.duplicate()
	wire.stations = []
	var data := PackedInt32Array([reserve.stack])
	for p in s.players:
		data.append_array(Fields.hand_fields(state,p+1))
	for i in s.stations.size():
		var record: Dictionary = s.stations[i].duplicate()
		wire.stations.append(record)
		var slot := bind(s,i)
		if slot == null: continue
		data.append_array(Fields.slot_fields(slot))
		for key in ["item","time","units"]: record.erase(key)
	for key in ["hands","hand_heat","hand_units","stock"]: wire.erase(key)
	wire.kitchen_fields = data
	return wire


# Validate the complete packet before committing it. No temporary State or
# reconstructed string-valued station fields are needed at this boundary.
static func valid_wire(wire: Dictionary) -> bool:
	if not wire.get("kitchen_fields") is PackedInt32Array or not wire.get("players") is int \
			or wire.players < 1 or wire.players > 4 or not wire.get("plates") is int \
			or wire.plates < 0 or not wire.get("stations") is Array or not wire.get("family") is int \
			or wire.family < 0 or wire.family >= Menu.Book.FAMILIES.size():
		return false
	var data: PackedInt32Array = wire.kitchen_fields
	if data.is_empty() or data[0] < 0 or data[0] > wire.plates:return false
	var cursor := 1
	for p in wire.players:
		if not Fields.valid_hand(data,cursor,wire.plates):return false
		cursor += Fields.HAND_FIELDS
	for m in wire.stations:
		if not m is Dictionary or not m.get("kind") is String:return false
		if kind_of(m.kind)<0 or m.get("pickup",false):continue
		if not Fields.valid_slot(data,cursor,wire.plates):return false
		cursor += Fields.SLOT_FIELDS
	return cursor == data.size()


# NetworkSession has already validated the entire frame. Decode directly
# into the persistent canonical objects, then publish the business/UI view
# once. The reliable checkpoint remains immutable.
func restore_wire(wire:Dictionary) -> Dictionary:
	_prepare_state(wire.family)
	var s := wire.duplicate(true)
	var data:PackedInt32Array = s.kitchen_fields
	s.erase("kitchen_fields")
	reserve.stack=data[0]
	s.stock=reserve.stack
	s.hands=[];s.hand_heat=[];s.hand_units=[]
	s.hands.resize(s.players);s.hand_heat.resize(s.players);s.hand_units.resize(s.players)
	state.hands.clear();state.pot_times.clear();state.dirty_hands.clear()
	state.elapsed=s.elapsed
	var cursor:=1
	for p in s.players:
		Fields.apply_hand(state,p+1,data,cursor)
		publish_hand(s,p)
		cursor+=Fields.HAND_FIELDS
	var next: Dictionary[StringName, State.Slot] = {}
	for i in s.stations.size():
		var m:Dictionary=s.stations[i]
		var code:=kind_of(m.kind)
		if code<0 or m.get("pickup",false):continue
		var id:=station_id(i)
		var stock:=Menu.item_id(m.kind) if code in [K.CRATE,K.CATCH] else I.EMPTY
		var slot:State.Slot=state.slots.get(id)
		if slot==null:slot=State.Slot.new(code as State.Kind,stock)
		slot.kind=code as State.Kind
		slot.stock=stock
		Fields.apply_slot(slot,data,cursor)
		if m.kind=="washer" and slot.item==I.PLATE:slot.kind=K.COUNTER
		publish_station(m,slot)
		next[id]=slot
		cursor+=Fields.SLOT_FIELDS
	state.slots=next
	layout_records=s.stations
	layout_revision=s.revision
	layout_round=s.round
	layout_size=s.stations.size()
	return s


func ensure(s) -> State:
	if state == null or family != s.family:
		restore(s)
	return state


func set_hand(s,p: int,item: State.Item,heat := 0.0,units := 0) -> void:
	var core := ensure(s)
	core.set_actor_inventory(p+1,item,heat,units)
	publish_hand(s,p)


func publish_hand(s,p: int) -> void:
	s.hands[p] = Menu.key(state.held_item(p+1))
	s.hand_heat[p] = state.pot_times.get(p+1,0.0)
	s.hand_units[p] = state.dirty_hands.get(p+1,0)


func set_stock(s,count: int) -> void:
	ensure(s)
	reserve.stack = count
	s.stock = reserve.stack


func held(p: int) -> State.Item:
	return state.held_item(p+1)


func held_units(p: int) -> int:
	return state.dirty_hands.get(p+1,0)


func add_stock(s,delta: int) -> void:
	ensure(s)
	set_stock(s,reserve.stack+delta)


func reset_inventory(s) -> void:
	ensure(s)
	for p in s.players:
		set_hand(s,p,I.EMPTY)
	set_stock(s,s.plates)


static func station_id(index: int) -> StringName:
	return StringName(str(index))


# Trusted snapshot/layout/day boundaries are the only bulk import. During
# live service, slots persist and the dictionary is a publication only.
func rebuild_slots(s) -> void:
	state.slots.clear()
	layout_records = s.stations
	layout_revision = s.revision
	layout_round = s.round
	layout_size = s.stations.size()
	for index in layout_size:
		var m: Dictionary = s.stations[index]
		if kind_of(m.kind) < 0 or m.get("pickup",false): continue
		state.slots[station_id(index)] = slot_for(s,m)


func sync_layout(s) -> void:
	ensure(s)
	if not is_same(layout_records,s.stations) or layout_revision != s.revision or layout_round != s.round or layout_size != s.stations.size():
		rebuild_slots(s)


func bind(s,index: int) -> State.Slot:
	sync_layout(s)
	var slot: State.Slot = state.slots.get(station_id(index))
	if slot != null and slot.kind == K.PLATES: slot.stack = reserve.stack
	return slot


# Actual inventory fields have exactly one projection after shared mutation.
# The washer's clean output is represented as a counter until collected.
static func publish_station(m,slot: State.Slot) -> void:
	m.item = ("dirty" if slot.stack else "") if slot.kind in [K.SINK,K.RETURNS] else Menu.key(slot.item)
	m.time = slot.timer
	m.units = slot.stack if slot.kind != K.PLATES else 0


static func finish_station(m,slot: State.Slot) -> void:
	publish_station(m,slot)
	if m.kind == "washer" and slot.item == I.EMPTY and slot.stack == 0:
		slot.kind = K.SINK


static func load_hand(core: State, actor: int, hand: String, heat: float, units: int) -> void:
	core.set_actor_inventory(actor,Menu.item_id(hand),heat,units)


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
	var slot := State.Slot.new(code as State.Kind,Menu.item_id(m.kind) if code in [K.CRATE,K.CATCH] else I.EMPTY)
	slot.item = Menu.item_id(m.item)
	slot.stack = s.stock if code == K.PLATES else (maxi(1,m.units) if m.item == "dirty" else 0)
	if code in [K.SINK,K.RETURNS] and m.item == "dirty":
		slot.item = I.EMPTY
	# Washer output is a counter pickup, not a second dirty input.
	if m.kind == "washer" and slot.item == I.PLATE:
		slot.kind = K.COUNTER
	slot.timer = m.time
	slot.working = false
	return slot


static func preview(s,m) -> State:
	var core := State.new(Menu.rules(s.family))
	core.phase = State.Phase.RUNNING
	core.slots[PREVIEW_ID] = slot_for(s,m)
	return core


static func permitted(m,slot: State.Slot,hand: String,units: int) -> bool:
	if kind_of(m.kind) < 0 or m.get("fire",false) or m.get("pickup",false):
		return false
	if m.kind == "washer" and not ((slot.item == I.EMPTY and slot.stack == 0 and hand == "dirty" and units == 1) or (slot.item == I.PLATE and hand == "")):
		return false
	return not (slot.item == I.DIRTY_PLATES and hand == "dirty" and slot.kind not in [K.SINK,K.COUNTER])


static func allowed_plan(core: State,id: StringName,actor: int,m) -> Vector3i:
	var slot: State.Slot = core.slots.get(id)
	if slot == null or not permitted(m,slot,Menu.key(core.held_item(actor)),core.dirty_hands.get(actor,0)):
		return Vector3i(State.HandAction.REJECT,0,0)
	return core.resolve_hand_plan(actor,id)


func live_work(s,index: int,p: int) -> bool:
	if index < 0 or index >= s.stations.size() or held(p) != I.EMPTY: return false
	var m: Dictionary = s.stations[index]
	if m.get("fire",false): return true
	if m.kind == "washer" or bind(s,index) == null: return false
	return allowed_plan(state,station_id(index),p+1,m).x == State.HandAction.HOLD


func live_can_use(s,index: int,p: int) -> bool:
	if index < 0 or index >= s.stations.size() or bind(s,index) == null: return false
	return allowed_plan(state,station_id(index),p+1,s.stations[index]).x not in [State.HandAction.REJECT,State.HandAction.HOLD,State.HandAction.CRIMP]


# Both real interactions and tutorial simulation execute the same canonical
# hand transition. Only previews need a projected result dictionary.
static func apply(core: State,id: StringName,actor: int,m) -> bool:
	var plan := allowed_plan(core,id,actor,m)
	return plan.x not in [State.HandAction.REJECT,State.HandAction.HOLD,State.HandAction.CRIMP] and core.apply_hand(actor,id,plan.x as State.HandAction,Vector2i(plan.y,plan.z)) != State.HandAction.REJECT


static func simulate(s,m,hand: String,heat := 0.0,units := 1) -> Dictionary:
	var core := preview(s,m)
	load_hand(core,AUTOMATION_ACTOR,hand,heat,units)
	if not apply(core,PREVIEW_ID,AUTOMATION_ACTOR,m): return {}
	var slot := core.slots[PREVIEW_ID]
	var result := {"hand":Menu.key(core.held_item(AUTOMATION_ACTOR)),"heat":core.pot_times.get(AUTOMATION_ACTOR,0.0),
		"hand_units":core.dirty_hands.get(AUTOMATION_ACTOR,0),"stock":slot.stack if slot.kind==K.PLATES else s.stock}
	publish_station(result,slot)
	return result


static func use(s,m,p: int,runtime) -> String:
	var index: int = s.stations.find(m)
	var core: State = runtime.ensure(s)
	var slot: State.Slot = runtime.bind(s,index)
	if slot == null: return ""
	var actor := p+1
	var had := core.held_item(actor)
	if not apply(core,station_id(index),actor,m):
		return runtime.hint(s,index,p)
	finish_station(m,slot)
	if slot.kind==K.PLATES:runtime.set_stock(s,slot.stack)
	runtime.publish_hand(s,p)
	return "拿取" if had == I.EMPTY else "放下"


func hint(s,index:int,p:int)->String:
	var m:Dictionary=s.stations[index]
	if m.kind=="cleaner":return cleaner_status(s,m)
	var slot:=bind(s,index)
	if slot==null:return ""
	var hand:=held(p)
	if m.kind=="washer":
		if slot.item==I.PLATE:return "取走净盘" if hand==I.EMPTY else "请空手取走净盘"
		if slot.stack>0:return "自动清洗中"
		return "洗碗机一次只洗一个脏盘" if hand==I.DIRTY_PLATES and held_units(p)>1 else "放入一个脏盘"
	return state.action_hint(p+1,station_id(index))


static func work(s,m) -> bool:
	if m.get("fire",false): return true
	if m.kind == "washer" or kind_of(m.kind) < 0: return false
	var core := preview(s,m)
	core.set_actor_inventory(1,I.EMPTY)
	return core.resolve_hand(1,&"surface") == State.HandAction.HOLD


# Automatic transfers perform the very same hand decisions, then commit only
# if the destination can consume the item. No separate combination table.
static func can_discard(s) -> bool:
	return s.mode == "quick" or s.bin < 5


static func record_discard(s) -> void:
	if s.mode != "quick": s.bin += 1


# Same two-stage hand transaction on snapshot slots or live authority slots.
# Project only after both transitions succeed; a rejected destination leaves
# the source, shared stock, and player hands untouched.
# Two canonical actions plus one stock value. Failure leaves rollback to
# the live transaction; the guide's isolated preview can be discarded.
static func transfer_slots(core: State,src_id: StringName,dst_id: StringName,s,src,dst,stock: int) -> int:
	if dst.get("pickup",false) or (dst.kind == "trash" and not can_discard(s)): return -1
	var source_slot := core.slots[src_id]
	if source_slot.kind in [K.PAN,K.RANGE] and source_slot.item in [I.SKILLET,I.POT]:
		return -1
	if (src.kind == "cleaner" and src.time > 0.0 and not s.spills.is_empty()) or Food.processing_duration(source_slot,core.rules) > 0:return -1
	core.set_actor_inventory(AUTOMATION_ACTOR,I.EMPTY,0.0,0)
	if not apply(core,src_id,AUTOMATION_ACTOR,src) or core.held_item(AUTOMATION_ACTOR)==I.EMPTY:return -1
	if dst.get("filter","") != "" and dst.filter != Menu.key(core.held_item(AUTOMATION_ACTOR)):return -1
	if source_slot.kind==K.PLATES:stock=source_slot.stack
	var dst_slot := core.slots[dst_id]
	if dst_slot.kind == K.PLATES: dst_slot.stack = stock
	if not apply(core,dst_id,AUTOMATION_ACTOR,dst) or core.held_item(AUTOMATION_ACTOR)!=I.EMPTY:return -1
	return dst_slot.stack if dst_slot.kind==K.PLATES else stock


static func can_transfer(s,src,dst) -> bool:
	if kind_of(src.kind)<0 or kind_of(dst.kind)<0:return false
	var core := preview(s,src)
	core.slots[&"destination"] = slot_for(s,dst)
	return transfer_slots(core,PREVIEW_ID,&"destination",s,src,dst,s.stock)>=0


static func transfer(s,src,dst,runtime) -> bool:
	var src_index: int = s.stations.find(src)
	var dst_index: int = s.stations.find(dst)
	if src_index < 0 or dst_index < 0 or src_index == dst_index: return false
	var core: State = runtime.ensure(s)
	var src_slot: State.Slot = runtime.bind(s,src_index)
	var dst_slot: State.Slot = runtime.bind(s,dst_index)
	if src_slot == null or dst_slot == null: return false
	var src_before := [src_slot.item,src_slot.timer,src_slot.stack]
	var dst_before := [dst_slot.item,dst_slot.timer,dst_slot.stack]
	var discarded := core.food_discarded
	var stock := transfer_slots(core,station_id(src_index),station_id(dst_index),s,src,dst,runtime.reserve.stack)
	if stock<0:
		core.food_discarded = discarded
		core.notices.erase(AUTOMATION_ACTOR)
		core._notice_deadlines.erase(AUTOMATION_ACTOR)
		src_slot.item = src_before[0]
		src_slot.timer = src_before[1]
		src_slot.stack = src_before[2]
		dst_slot.item = dst_before[0]
		dst_slot.timer = dst_before[1]
		dst_slot.stack = dst_before[2]
		load_hand(core,AUTOMATION_ACTOR,"",0.0,0)
		return false
	finish_station(src,src_slot)
	finish_station(dst,dst_slot)
	runtime.set_stock(s,stock)
	if dst.kind == "trash": record_discard(s)
	return true


static func cleaner_status(s,m) -> String:
	if s.spills.is_empty():return "地面干净"
	if m.time>0.0:return "自动清扫中"
	return "等待清扫"

static func processing(s,m) -> float:
	if m.kind=="cleaner":return CLEAN_TIME if m.time>0.0 and not s.spills.is_empty() else 0.0
	return Food.processing_duration(slot_for(s,m),Menu.rules(s.family))

# A cleaner performs one complete three-second cycle on one real puddle.
# The host keeps the assigned cells privately; clients already receive
# station.time and spills, so the wire format remains exactly the same.
static func clean_spills(s,dt:float,targets:Dictionary)->void:
	if s.spills.is_empty() and targets.is_empty():return
	var cleaners:Array[int]=[]
	var claimed:Dictionary={}
	for i in s.stations.size():
		var m:Dictionary=s.stations[i]
		if m.kind!="cleaner":continue
		cleaners.append(i)
		var cell=targets.get(i,null)
		if cell==null or not s.spills.has(cell) or claimed.has(cell):
			targets.erase(i)
			m.time=0.0
		else:claimed[cell]=i
	for i in cleaners:
		var m:Dictionary=s.stations[i]
		if not targets.has(i):
			for cell in s.spills:
				if claimed.has(cell):continue
				targets[i]=cell
				claimed[cell]=i
				break
		if not targets.has(i):continue
		m.time+=dt
		if m.time>=CLEAN_TIME:
			s.spills.erase(targets[i])
			targets.erase(i)
			m.time=0.0


static func tick(s, workers, dt, cleaner_targets,runtime):
	var core: State = runtime.ensure(s)
	runtime.sync_layout(s)
	clean_spills(s,dt,cleaner_targets)
	var factor := 1.25 if "oven" in s.events or s.get("daily","") == "day_fuel" else 1.0
	for i in s.stations.size():
		var m = s.stations[i]
		var slot: State.Slot = core.slots.get(station_id(i))
		if slot == null: continue
		if m.get("fire",false):
			if workers.has(i):
				slot.timer += dt
				if slot.timer >= FIRE_WORK_TIME:
					m.fire = false
					slot.timer = 0.0
				publish_station(m,slot)
			continue
		if slot.kind == K.RETURNS: continue
		if slot.kind == K.PLATES: slot.stack = runtime.reserve.stack
		slot.working = workers.has(i) or m.kind == "washer"
		var step: float = dt * m.level * factor
		if slot.kind == K.SINK:
			if slot.stack > 0 and slot.working:
				runtime.drain.stack = 0
				core.dirty_plates = slot.stack
				core._advance_station(slot,step)
				if m.kind == "washer" and runtime.drain.stack > 0:
					slot.kind = K.COUNTER
					slot.item = I.PLATE
					slot.stack = 0
				else:
					runtime.add_stock(s,runtime.drain.stack)
				runtime.drain.stack = 0
				publish_station(m,slot)
			continue
		if m.kind in HEAT and slot.item in State.BURNT:
			slot.timer += dt
			if s.mode != "quick" and slot.timer >= FIRE_IGNITION_TIME:
				m.fire = true
				slot.timer = 0.0
			publish_station(m,slot)
			continue
		# Actual campaign processor: same inputs, work requirement, output and burn.
		var burned_before := core.food_burned
		core._advance_station(slot,step)
		var burned := core.food_burned > burned_before
		if burned: slot.timer = 0.0
		publish_station(m,slot)
