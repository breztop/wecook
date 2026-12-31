extends SceneTree
const Rules := preload("res://modes/restaurant/rules/restaurant.gd")
const C := Rules.Cooking
const State := Rules.Menu.State
const Menu := Rules.Menu
const I := Menu.I
var checks := 0
var failures := 0
func _initialize(): run.call_deferred()
func check(ok: bool, why: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(why)
func put(s,kind: String,cell: Vector2i) -> int:
	s.stations.append(Rules.Layout.machine(kind,cell,1))
	return s.stations.size()-1
func run():
	var r := Rules.new(2,"practice",2)
	var s := r.s
	s.stations.clear()
	s.phase = "open"
	var src := put(s,"lettuce",Vector2i(-2,0))
	var board := put(s,"board",Vector2i(-1,0))
	var rack := put(s,"rack",Vector2i(0,0))
	var belt := put(s,"belt",Vector2i(1,0))
	var dst := put(s,"counter",Vector2i(2,0))
	var sink := put(s,"sink",Vector2i(3,0))
	# Deliberately corrupt a display projection: actual hand and inventory
	# must never import these values during tick/use.
	s.hands[0] = "plate"
	s.hand_heat[0] = 999.0
	s.hand_units[0] = 99
	r.cook_tick([-1,-1],.01)
	check(r.kitchen.held(0) == I.EMPTY and r.kitchen.state.pot_times[1] == 0.0 and r.kitchen.held_units(0) == 0,"frame tick never hydrates authoritative hand from display")
	r.use(0,src)
	check(s.hands[0] == "lettuce" and s.hand_heat[0] == 0.0 and s.hand_units[0] == 0,"actual use publishes canonical actor transaction")
	r.use(0,board)
	var initial_stock: int = r.kitchen.reserve.stack
	s.stock = 999
	r.use(1,rack)
	check(s.stock == initial_stock-1 and r.kitchen.reserve.stack == s.stock,"rack transaction ignores corrupt stock projection")
	var core = r.kitchen.state
	var live_board = core.slots[C.station_id(board)]
	var live_rack = core.slots[C.station_id(rack)]
	check(live_board != live_rack,"unique canonical slots")
	check(core.hands[1] == I.EMPTY and core.hands[2] == I.PLATE,"distinct canonical actors")
	r.workers[0] = board
	r.tick(.4)
	check(r.kitchen.state == core and core.slots[C.station_id(board)] == live_board and live_board.timer > 0,"persistent timed slot")
	var before: float = live_board.timer
	var projection: Dictionary = s.stations[board].duplicate(true)
	C.simulate(s,s.stations[board],"")
	C.simulate(s,s.stations[rack],"plate")
	check(live_board.timer == before and s.stations[board] == projection and core.hands[2] == I.PLATE,"hypothetical preview isolated")
	# No live pull from a stale station display. Progress resumes precisely.
	s.stations[board].item = ""
	s.stations[board].time = 999.0
	r.cook_tick(r.workers,.1)
	check(core.slots[C.station_id(board)] == live_board and is_equal_approx(live_board.timer,before+.1) and s.stations[board].item == "lettuce","cooking station mutation is canonical, display projection cannot reset heat/work")
	r.tick(Menu.rules(s.family).chop_time)
	r.workers[0] = -1
	r.use(1,board)
	check(s.hands[1] == Menu.key(I.SALAD_DISH) and core.hands[2] == I.SALAD_DISH,"runtime real actor plates canonical chopped item")
	r.use(1,belt)
	Rules.Automation.step(s,r.kitchen)
	check(core.slots[C.station_id(dst)].item == I.SALAD_DISH and s.stations[dst].item == Menu.key(I.SALAD_DISH),"automatic transfer commits persistent canonical slots")
	r.use(0,dst)
	check(s.hands[0] == Menu.key(I.SALAD_DISH),"second player picks automated dish")
	# Rejected logistics never consume a source or mutate canonical state.
	s.stations[belt].item = "lettuce"
	s.stations[dst].item = "plate"
	r.kitchen.rebuild_slots(s)
	check(not C.transfer(s,s.stations[belt],s.stations[dst],r.kitchen),"reject incomplete transfer")
	check(s.stations[belt].item == "lettuce" and core.slots[C.station_id(belt)].item == Menu.item_id("lettuce") and s.stations[dst].item == "plate","atomic rejected transfer restores authority")
	s.stations[belt].item = ""
	s.stations[dst].item = ""
	r.kitchen.rebuild_slots(s)
	var stock: int = s.stock
	check(C.transfer(s,s.stations[rack],s.stations[dst],r.kitchen) and stock == s.stock+1 and s.stations[dst].item == "plate","finite rack decreases once across transfer")
	stock = s.stock
	r.kitchen.set_hand(s,1,I.DIRTY_PLATES,0.0,2)
	r.use(1,sink)
	check(core.slots[C.station_id(sink)].stack == 2,"dirty stack imported from customer")
	r.workers[1] = sink
	r.tick(Menu.rules(s.family).wash_time*2+.01)
	check(s.stock == stock+2 and core.slots[C.station_id(sink)].stack == 0 and core.plates_washed == 2,"canonical wash returns both plates")
	var another := Rules.new(2,"practice",2)
	another.s.stations = s.stations.duplicate(true)
	another.s.phase = "open"
	another.use(0,rack)
	check(another.kitchen.state != core and another.kitchen.state.slots[C.station_id(rack)] != live_rack,"isolated restaurants even same family")
	# Explicit snapshot import, not a per-frame pull, is the only replacement.
	var snapshot := another.s.duplicate(true)
	snapshot.hands[0] = "dirty"
	snapshot.hand_units[0] = 2
	snapshot.stock = 3
	var previous = another.kitchen.state
	another.restore_snapshot(snapshot)
	check(another.kitchen.state == previous and another.kitchen.held(0) == I.DIRTY_PLATES and another.kitchen.held_units(0) == 2 and another.kitchen.reserve.stack == 3,"explicit snapshot restores canonical inventory, retaining State identity")
	# The network receiver uses canonical fields directly and keeps the
	# same live State/Slot across snapshots, including the actual work bit.
	r.kitchen.set_hand(s,0,I.EMPTY)
	r.use(0,src)
	r.use(0,board)
	r.cook_tick([board,-1],.3)
	live_board=r.kitchen.state.slots[C.station_id(board)]
	var wire:=r.kitchen.wire_state(s)
	var unchanged:=wire.duplicate(true)
	check(C.valid_wire(wire),"canonical wire validates without reconstructing")
	var peer:=C.new()
	var view:=peer.restore_wire(wire)
	var peer_core:=peer.state
	var peer_slot:=peer.state.slots[C.station_id(board)]
	check(peer_slot.working and peer_slot.item==live_board.item and absf(peer_slot.timer-live_board.timer)<.001,"actual work, item and timer reach canonical replica")
	check(view.hands==s.hands and view.stations[board].item==s.stations[board].item and wire==unchanged,"projection correct and checkpoint immutable")
	r.cook_tick([board,-1],.15)
	view=peer.restore_wire(r.kitchen.wire_state(s))
	check(peer.state==peer_core and peer.state.slots[C.station_id(board)]==peer_slot and absf(peer_slot.timer-live_board.timer)<.001,"next packet updates same canonical objects")
	var invalid:=wire.duplicate(true)
	invalid.kitchen_fields=invalid.kitchen_fields.slice(0,-1)
	check(not C.valid_wire(invalid),"reject truncated canonical packet before applying")
	print("Persistent kitchen: ",checks," checks, ",failures," failures")
	quit(int(failures>0))
