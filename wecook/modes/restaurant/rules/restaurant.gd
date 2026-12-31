extends RefCounted
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
var s: Dictionary
# Explicit receiver for validated snapshots; the dictionary stays UI/wire only.
func restore_snapshot(snapshot: Dictionary) -> void:
	s = snapshot
	kitchen.restore(s)

func restore_network(wire:Dictionary)->void:
	s=kitchen.restore_wire(wire)

const Layout = preload("res://modes/restaurant/building/layout.gd")
const Service = preload("res://modes/restaurant/customers/service.gd")
const Cooking = preload("cooking.gd")
const Automation = preload("res://modes/restaurant/automation/automation_system.gd")
const Day = preload("day.gd")
const Economy = preload("economy.gd")
const History := preload("res://kitchen/layout/edit_history.gd")
var edits := History.new()
var edit_revision := -1
var edit_round := -1
var edit_before: Dictionary = {}
var kitchen = Cooking.new()
var customers = Service.new()
var workers = []
var cleaner_targets := {}


func _init(players := 1, mode := "quick", family := 0, layout := 0, theme := 0, seed_value := 1, variant := "standard", days := 12, chapter := 1):
	s = {
		"phase": "prep",
		"day": 1,
		"players": players,
		"money": 0,
		"rep": 3,
		"served": 0,
		"missed": 0,
		"income": 0,
		"hands": ["", ""],
		"hand_heat": [0.0,0.0],
		"hand_units": [0,0],
		"moving": [-1, -1],
		"stations": [],
		"guests": [],
		"spawned": 0,
		"next": 0.0,
		"stock": 4,
		"plates": 4,
		"paused": false,
		"revision": 0,
		"total": 0,
		"round": 0
	}
	for row in Map.INITIAL:
		s.stations.append(
			machine(row[0], Vector2i(row[1], row[2]), row[3] if row.size() > 3 else 0)
		)

	resize_slots()
	Day.start(s, mode, family, layout, theme, seed_value, variant, days, chapter)
	kitchen.restore(s)
	kitchen.reset_inventory(s)


func resize_slots():
	workers.resize(s.players)
	workers.fill(-1)
	s.hands.resize(s.players)
	s.hands.fill("")
	s.hand_heat.resize(s.players)
	s.hand_heat.fill(0.0)
	s.hand_units.resize(s.players)
	s.hand_units.fill(0)
	s.moving.resize(s.players)
	s.moving.fill(-1)


func machine(kind: String, cell: Vector2i, rot := 0):
	return Layout.machine(kind, cell, rot)


func advance(players: Array) -> String:
	if s.paused:
		return ""
	if s.phase == "summary":
		if s.pending:
			return "先选择一项经营方向"
		Day.next_day(s,kitchen)
		cleaner_targets.clear()
		workers.fill(-1)
		return "准备开店"
	if s.phase != "prep":
		return ""
	if s.moving.any(func(i): return i >= 0):
		return "请先放好家具"
	if not Map.accessible(s.stations, players):
		return "请留出通往桌椅、设备和入口的通道"
	# Ensure a pickup window only when the current layout has a safe spot.
	if (s.mode != "quick" or Day.finale(s)) and Layout.ensure_pickup(s.stations, players):
		s.revision += 1
	customers.prepare(s)
	if customers.seats.is_empty():
		return "需要至少一把面朝餐桌的椅子"
	s.total = Day.count(s)
	s.phase = "open"
	cleaner_targets.clear()
	s.round += 1
	return "开始营业"


func choose(key, players):
	if s.phase != "summary" or not s.pending.has(key):
		return false
	if s.get("variant", "standard") == "timed" and Day.DAILY.has(key):
		if s.money < Day.daily_fee(key):
			return false
		s.daily = key
		s.pending.clear()
		return true
	if key == "credit":
		s.money += 65
	if key == "grant":
		s.money += 50
	elif key == "spares":
		s.plates += 2
		kitchen.add_stock(s,2)
	elif key == "stars":
		s.rep += 1
	else:
		s.events.append(key)
	s.pending.clear()
	return true


func buy(kind: String, players: Array) -> String:
	return Economy.buy(s, kind, players,kitchen)


func arrange(p: int, id: int, cell: Vector2i, rotate: bool, players: Array) -> String:
	if s.paused or s.phase != "prep":
		return ""
	var held = s.moving[p]
	if held < 0 and id >= 0 and s.stations[id].get("pickup", false):
		return "固定外带窗口"
	if held < 0 and id >= 0 and s.stations[id].kind in ["wall", "window"]:
		return "固定墙体"
	if held < 0 and (id < 0 or s.moving.has(id)):
		return "请面向空闲设备"
	var plan := Map.edit_plan(s.stations, held, id, cell, rotate, players)
	if plan.action == Map.Core.Edit.SELECT:
		_check_edit_history()
		if s.moving.all(func(x):return x<0): edit_before = _edit_snapshot()
		s.moving[p] = Map.Core.commit_plan(s.stations,plan)
		return "面向空格放置，原位确认可取消"
	if plan.action == Map.Core.Edit.REJECT:
		return "请先让开位置" if plan.status == Map.Core.Placement.PEOPLE else "这里无法摆放"
	var i: int = plan.id
	var m: Dictionary = plan.record
	var previous_cell: Vector2i = s.stations[i].cell
	_check_edit_history()
	s.moving[p] = Map.Core.commit_plan(s.stations,plan)
	if plan.action == Map.Core.Edit.MOVE:
		if s.mode == "quick":
			# Picking up a table or cancelling in place is not the opening
			# lesson's flower placement. Later lessons keep existing behavior.
			if s.chapter != 1 or (m.kind == "decor" and m.cell != previous_cell):
				s.tutorial_placed = true
	s.revision += 1
	edit_revision = s.revision
	edit_round = s.round
	if s.moving.all(func(x):return x<0) and not edit_before.is_empty():
		if edit_before.layout != _edit_snapshot().layout: edits.remember(edit_before)
		edit_before = {}
	return "已旋转" if rotate else "已放置"


func _edit_snapshot() -> Dictionary:
	return {"layout":s.stations.map(func(m):return {"cell":m.cell,"rot":m.rot})}


func _check_edit_history() -> void:
	# A purchase, sale, upgrade, new day or other authoritative mutation is
	# not a furniture edit. Never undo through it or refund unrelated money.
	if edit_revision != s.revision or edit_round != s.round:
		edits.clear()
		edit_before = {}
		edit_revision = s.revision
		edit_round = s.round


func restore_edit(redo: bool, people: Array) -> String:
	if s.phase != "prep" or s.paused or s.mode == "quick" or s.moving.any(func(i):return i>=0): return "请先放好家具"
	_check_edit_history()
	var next := edits.step(_edit_snapshot(),redo,func(snapshot):
		var layout: Array = snapshot.layout
		if layout.size() != s.stations.size(): return false
		var proposed: Array = s.stations.duplicate(true)
		for i in layout.size():
			proposed[i].cell = layout[i].cell
			proposed[i].rot = layout[i].rot
		for i in layout.size():
			if layout[i] != {"cell":s.stations[i].cell,"rot":s.stations[i].rot} and Map.placement(proposed,proposed[i],i,people) != Map.Core.Placement.CLEAR: return false
		return true)
	if next.is_empty(): return "没有可恢复的布置"
	for i in next.layout.size():
		s.stations[i].cell = next.layout[i].cell
		s.stations[i].rot = next.layout[i].rot
	s.revision += 1
	edit_revision = s.revision
	return "已重做布置" if redo else "已撤销布置"


func use(p: int, id: int) -> String:
	if s.paused or s.phase != "open" or id < 0 or id >= s.stations.size():
		return ""
	var m = s.stations[id]
	var hand := Menu.key(kitchen.held(p))
	if m.kind == "table" or m.get("pickup", false):
		return customers.order(s, m, p,kitchen)
	if m.kind == "trash":
		if hand == "":
			s.bin = 0
			return "垃圾已清空"
		if not Cooking.can_discard(s):
			return "请空手清空垃圾桶"
		var result := Cooking.use(s,m,p,kitchen)
		if Menu.key(kitchen.held(p)) != hand:
			Cooking.record_discard(s)
		return result
	if m.get("fire", false):
		return "按住工作键灭火"
	return Cooking.use(s,m,p,kitchen)


func cook_tick(work,dt:float):
	Cooking.tick(s,work,dt,cleaner_targets,kitchen)


func tick(dt: float):
	if s.phase != "open" or s.paused:
		return
	cook_tick(workers,dt)
	if s.mode != "quick":
		Automation.tick(s, dt,kitchen)
	# Let a player complete a wash already in progress when the last diner
	# leaves. Releasing work or completing a wash cycle closes normally;
	# unattended dirty plates never prevent day completion.
	var finishing_wash:=false
	for id in workers:
		if id<0 or id>=s.stations.size():continue
		var m:Dictionary=s.stations[id]
		if m.kind=="sink" and m.item=="dirty" and m.time>0.0:
			finishing_wash=true
			break
	customers.tick(s, dt, finishing_wash)
