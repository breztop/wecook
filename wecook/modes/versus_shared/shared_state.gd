extends "res://kitchen/rules/kitchen_state.gd"

## Two order ledgers, one physical inventory. Actor identity never changes
## when visiting the rival kitchen. Only its marked interference switch
## is usable across team lines.
const OrderLedger := preload("res://kitchen/rules/kitchen_order_state.gd")
const COOLDOWN := 15.0
const ACTIVE_FOR := 4.0
const SWITCHES: Array[StringName] = [&"a_switch", &"b_switch"]
const LEDGER_FIELDS := ["score", "served", "last_dish", "missed", "unserved",
	"streak", "best_streak", "late_deductions", "served_by_recipe", "orders", "_next_order"]
var view_team := 1
var accounts: Array[OrderLedger] = []
# Bound by each actual shared world, on host and replica alike. It is
# local geometry-derived availability, not another synchronized field.
var switch_occupancy: Callable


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


func team_stats(team: int) -> PackedInt32Array:
	_save_account()
	var ledger := accounts[team - 1]
	return PackedInt32Array([ledger.score, ledger.served, ledger.missed,
		ledger.best_streak, ledger.late_deductions])


static func team_of(id: StringName) -> int:
	return 1 if String(id).begins_with("a_") else 2 if String(id).begins_with("b_") else 0


func blocked(team: int) -> bool:
	return slots[SWITCHES[team - 1]].timer > COOLDOWN - ACTIVE_FOR + 0.0001 if slots.has(SWITCHES[team - 1]) else false


func _blocked_by(team:int)->int:
	return int(switch_occupancy.call(team)) if switch_occupancy.is_valid() else 0


func _switch_allowed(actor: int, id: StringName) -> bool:
	if phase != Phase.RUNNING or not hands.has(actor) or held_item(actor) != Item.EMPTY:
		return false
	var team := team_of(id)
	if actor == team:return blocked(team)
	return slots[id].timer <= 0.001 and _blocked_by(team)==0


func touch_action_label(actor:int,id:StringName)->String:
	if id in SWITCHES:return "Clear" if team_of(id)==actor else "Block"
	# Use the canonical kitchen labels for owned equipment only. The
	# overridden resolver still rejects every rival hand operation.
	if actor in [1,2] and team_of(id)==actor:return super.touch_action_label(actor,id)
	return ""


func _team_order(actor: int, item: Item) -> int:
	return matching_order(item) if actor == view_team else accounts[actor - 1].matching_order(item)


func resolve_hand_plan(actor: int, id: StringName) -> Vector3i:
	if not slots.has(id) or actor not in [1,2]:
		return _decision(HandAction.REJECT)
	if id in SWITCHES:
		return _decision(HandAction.SURFACE_TAKE if _switch_allowed(actor,id) else HandAction.REJECT)
	if team_of(id) != actor:
		return _decision(HandAction.REJECT)
	if slots[id].kind == Kind.HATCH:
		return _decision(HandAction.SERVE if _team_order(actor, held_item(actor)) >= 0 else HandAction.REJECT)
	return super.resolve_hand_plan(actor,id)


func action_hint(actor_id: int, station_id: StringName, resolved := -1) -> String:
	if not slots.has(station_id):
		return ""
	if station_id in SWITCHES:
		var team := team_of(station_id)
		if held_item(actor_id) != Item.EMPTY:
			return "Free your hands first"
		if team == actor_id:
			return "Clear obstacle" if blocked(team) else "Your interference switch"
		if slots[station_id].timer>0.001:return "Switch recharging"
		var occupied:=_blocked_by(team)
		if occupied!=0:return "A player is in the obstacle area" if occupied==1 else "Clear the obstacle area first"
		return "Drop temporary obstacle"
	if team_of(station_id) != actor_id:
		return "Rival equipment"
	if slots[station_id].kind == Kind.HATCH:
		return "Serve active dish" if _team_order(actor_id, held_item(actor_id)) >= 0 else "Bring a plated dish with an active order"
	return super.action_hint(actor_id,station_id,resolved)


func accepts(id: StringName, item: Item) -> bool:
	return id not in SWITCHES and super.accepts(id,item)


func apply_hand(actor_id: int, station_id: StringName, action: HandAction, food := Vector2i.ZERO) -> HandAction:
	if station_id in SWITCHES:
		if action != HandAction.SURFACE_TAKE or not _switch_allowed(actor_id,station_id):
			return HandAction.REJECT
		var team := team_of(station_id)
		if actor_id == team:
			slots[station_id].timer = COOLDOWN - ACTIVE_FOR
			_announce(actor_id,"Obstacle cleared")
		else:
			slots[station_id].timer = COOLDOWN
			_announce(actor_id,"Obstacle placed")
			_announce(team,"Rival interference! Clear switch or take another aisle")
		return HandAction.SURFACE_TAKE
	if team_of(station_id) != actor_id:
		return HandAction.REJECT
	return super.apply_hand(actor_id,station_id,action,food)


func _serve(actor_id: int, item: Item) -> void:
	var original := view_team
	select_team(actor_id)
	super._serve(actor_id,item)
	select_team(original)


func advance(delta: float, held_work: Dictionary[int, StringName]) -> void:
	if phase != Phase.RUNNING or delta <= 0.0:
		return
	var step := minf(delta,maxf(0.0,rules.duration-elapsed))
	super.advance(delta, held_work)
	for id in SWITCHES:
		if slots.has(id):
			slots[id].timer = maxf(0.0,slots[id].timer-step)
