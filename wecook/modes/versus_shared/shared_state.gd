extends "res://kitchen/rules/kitchen_state.gd"

## Two order ledgers, one physical inventory. Actor identity never changes
## when visiting the rival kitchen; the serving hatch selects the score ledger.
const OrderLedger := preload("res://kitchen/rules/kitchen_order_state.gd")
const PRODUCTION := 30.0
const LIFETIME := 30.0
const CLEAR_TIME := 3.0
const FACTORIES: Array[StringName] = [&"a_factory", &"b_factory"]
const BARRIERS: Array[StringName] = [&"barrier_0",&"barrier_1",&"barrier_2",&"barrier_3"]
const PLACEMENTS: Array[StringName] = [&"placement_1",&"placement_2"]
const SNAPSHOT_INTS := 2 + 4*3
var carried := 0
var positions: Array[Vector2i] = [Vector2i.ZERO,Vector2i.ZERO,Vector2i.ZERO,Vector2i.ZERO]
var lifetimes := PackedFloat32Array([0,0,0,0])
var placement: Callable
const LEDGER_FIELDS := ["score", "served", "last_dish", "missed", "unserved",
	"streak", "best_streak", "late_deductions", "served_by_recipe", "orders", "_next_order"]
var view_team := 1
var accounts: Array[OrderLedger] = []
func _init(level_rules: Rules) -> void:
	super(level_rules)
	_fresh_accounts()


func _fresh_accounts() -> void:
	accounts = [OrderLedger.new(), OrderLedger.new()]
	_load_account(view_team)


func _save_account() -> void:
	var ledger := accounts[view_team - 1]
	for field in LEDGER_FIELDS:
		ledger.set(field, get(field))
	ledger.rules = rules
	ledger.elapsed = elapsed


func _load_account(team: int) -> void:
	view_team = team
	var ledger := accounts[team - 1]
	for field in LEDGER_FIELDS:
		set(field, ledger.get(field))
	ledger.rules = rules
	ledger.elapsed = elapsed


func select_team(team: int) -> void:
	if team not in [1,2] or team == view_team:
		return
	_save_account()
	_load_account(team)


func reset(actor_ids: Array[int]) -> void:
	super.reset(actor_ids)
	_fresh_accounts()
	carried = 0
	lifetimes.fill(0.0)
	for id in FACTORIES:
		if slots.has(id): slots[id].timer = PRODUCTION


func _update_orders(previous := 0.0) -> void:
	_save_account()
	for ledger in accounts:
		ledger.rules = rules
		ledger.elapsed = elapsed
		ledger._update_orders(previous)
	_load_account(view_team)


func _finish_shift() -> void:
	_save_account()
	for ledger in accounts:
		ledger._finish_shift()
	_load_account(view_team)
	phase = Phase.FINISHED
	carried=0
	lifetimes.fill(0.0)
	for id in BARRIERS:
		if slots.has(id):
			slots[id].timer=0.0
			slots[id].working=false


func team_stats(team: int) -> PackedInt32Array:
	_save_account()
	var ledger := accounts[team - 1]
	return PackedInt32Array([ledger.score, ledger.served, ledger.missed,
		ledger.best_streak, ledger.late_deductions])


static func team_of(id: StringName) -> int:
	return 1 if String(id).begins_with("a_") else 2 if String(id).begins_with("b_") else 0


func carrying(actor: int) -> bool:
	return (carried & actor) != 0


func touch_action_label(actor:int,id:StringName)->String:
	if id in FACTORIES: return "Take crate"
	if id in BARRIERS: return "Clear"
	if id in PLACEMENTS: return "Place crate"
	return super.touch_action_label(actor,id)


func _team_order(team: int, item: Item) -> int:
	return matching_order(item) if team == view_team else accounts[team - 1].matching_order(item)


func resolve_hand_plan(actor: int, id: StringName) -> Vector3i:
	if not slots.has(id) or actor not in [1,2]:
		return _decision(HandAction.REJECT)
	if id in PLACEMENTS:
		return _decision(HandAction.SURFACE_PLACE if id==PLACEMENTS[actor-1] and carrying(actor) and placement.is_valid() and placement.call(actor)!=null and lifetimes.has(0.0) else HandAction.REJECT)
	if carrying(actor): return _decision(HandAction.REJECT)
	if id in BARRIERS:
		return _decision(HandAction.HOLD if lifetimes[BARRIERS.find(id)]>0 and held_item(actor)==Item.EMPTY else HandAction.REJECT)
	if id in FACTORIES:
		return _decision(HandAction.SURFACE_TAKE if slots[id].timer<=0.001 and held_item(actor)==Item.EMPTY else HandAction.REJECT)
	if slots[id].kind == Kind.HATCH:
		return _decision(HandAction.SERVE if _team_order(team_of(id), held_item(actor)) >= 0 else HandAction.REJECT)
	return super.resolve_hand_plan(actor,id)


func action_hint(actor_id: int, station_id: StringName, resolved := -1) -> String:
	if not slots.has(station_id):
		return ""
	if station_id in PLACEMENTS:
		return "Place crate" if resolve_hand(actor_id,station_id)!=HandAction.REJECT else "Choose a free floor tile"
	if station_id in BARRIERS:
		return "Hold to clear obstacle" if held_item(actor_id)==Item.EMPTY else "Free your hands first"
	if station_id in FACTORIES:
		if carrying(actor_id):return "Place crate first"
		if slots[station_id].timer>0.001:return "Factory producing"
		return "Take crate" if held_item(actor_id)==Item.EMPTY else "Free your hands first"
	if carrying(actor_id):return "Place crate first"
	if slots[station_id].kind == Kind.HATCH:
		return tr("Serve P%d order") % team_of(station_id) if _team_order(team_of(station_id), held_item(actor_id)) >= 0 else tr("No active order at P%d hatch") % team_of(station_id)
	return super.action_hint(actor_id,station_id,resolved)


func accepts(id: StringName, item: Item) -> bool:
	return id not in FACTORIES and id not in BARRIERS and id not in PLACEMENTS and super.accepts(id,item)


func apply_hand(actor_id: int, station_id: StringName, action: HandAction, food := Vector2i.ZERO) -> HandAction:
	if station_id in FACTORIES or station_id in BARRIERS or station_id in PLACEMENTS:
		if resolve_hand(actor_id,station_id)!=action or action==HandAction.REJECT:
			return HandAction.REJECT
		if station_id in FACTORIES:
			carried |= actor_id
			slots[station_id].timer = PRODUCTION
		elif station_id in PLACEMENTS:
			var cell: Variant = placement.call(actor_id)
			var index := lifetimes.find(0.0)
			if index < 0 or cell==null:return HandAction.REJECT
			positions[index]=cell
			lifetimes[index]=LIFETIME
			slots[BARRIERS[index]].timer=0.0
			carried &= ~actor_id
			_announce(actor_id,"Obstacle placed")
		return action
	if carrying(actor_id):return HandAction.REJECT
	if action != HandAction.SERVE:
		return super.apply_hand(actor_id,station_id,action,food)
	if resolve_hand(actor_id,station_id)!=HandAction.SERVE:return HandAction.REJECT
	var original := view_team
	select_team(team_of(station_id))
	var before := score
	var result := super.apply_hand(actor_id,station_id,action,food)
	if result==HandAction.SERVE and score>before:_announce(actor_id,"P%d +%d"%[view_team,score-before])
	select_team(original)
	return result


func advance(delta: float, held_work: Dictionary[int, StringName]) -> void:
	if phase != Phase.RUNNING or delta <= 0.0:
		return
	var step := minf(delta,maxf(0.0,rules.duration-elapsed))
	super.advance(delta, held_work)
	for id in FACTORIES:
		if slots.has(id):slots[id].timer=maxf(0.0,slots[id].timer-step)
	for i in BARRIERS.size():
		if lifetimes[i]<=0:continue
		var slot := slots[BARRIERS[i]]
		lifetimes[i]=maxf(0.0,lifetimes[i]-step)
		if slot.working:slot.timer+=step
		if slot.timer>=CLEAR_TIME or lifetimes[i]<=0:
			lifetimes[i]=0.0
			slot.timer=0.0
			slot.working=false


func barrier_snapshot() -> PackedInt32Array:
	var result := PackedInt32Array([carried,0])
	for i in BARRIERS.size():
		result.append_array(PackedInt32Array([positions[i].x,positions[i].y,roundi(lifetimes[i]*1000)]))
	return result


func valid_barrier_snapshot(data: PackedInt32Array) -> bool:
	if data.size()!=SNAPSHOT_INTS or data[0]<0 or data[0]>3 or data[1]!=0:return false
	var seen: Dictionary={}
	for i in BARRIERS.size():
		var at:=2+i*3
		if abs(data[at])>11 or abs(data[at+1])>4 or data[at+2]<0 or data[at+2]>30000:return false
		if data[at+2]>0:
			var cell:=Vector2i(data[at],data[at+1])
			if abs(cell.x)<3 or seen.has(cell):return false
			seen[cell]=true
	return true


func apply_barrier_snapshot(data: PackedInt32Array) -> void:
	carried=data[0]
	for i in BARRIERS.size():
		var at:=2+i*3
		positions[i]=Vector2i(data[at],data[at+1])
		lifetimes[i]=data[at+2]/1000.0
