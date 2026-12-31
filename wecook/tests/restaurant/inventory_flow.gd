extends "res://tests/restaurant/shared_cooking.gd"
## Real restaurant inputs against the common KitchenState; inventory must
## balance at every transition, not merely after resetting the day.
const Cook := Rules.Cooking
const View := preload("res://kitchen/world/kitchen_item_view.gd")
var checks := 0

func check(ok: bool, why: String):
	checks += 1
	super.check(ok,why)

func plates(s: Dictionary) -> int:
	var total: int = s.stock
	for p in s.players:
		var item: int = Menu.item_id(s.hands[p])
		total += s.hand_units[p] if item == I.DIRTY_PLATES else int(State.PLATE_MASK.has(item))
	for m in s.stations:
		var item: int = Menu.item_id(m.item)
		total += maxi(1,m.units) if item == I.DIRTY_PLATES else int(State.PLATE_MASK.has(item))
	return total

func balanced(s: Dictionary, step: String):
	check(plates(s)==s.plates,"plate conservation: %s (%d of %d)"%[step,plates(s),s.plates])

func act(r,p: int,id: int):
	r.use(p,id)
	balanced(r.s,"use %s P%d"%[r.s.stations[id].kind,p+1])

func kitchen():
	var r := Rules.new(2,"practice",2)
	r.s.phase="open"
	r.s.stations.clear()
	var kinds := ["rack","counter","counter","lettuce","redfruit","board","trash","return","washer","sink"]
	for i in kinds.size():
		r.s.stations.append(r.machine(kinds[i],Vector2i(i,0)))
	var s := r.s
	balanced(s,"opening")
	act(r,0,0)
	act(r,0,1)
	act(r,0,3)
	act(r,0,5)
	process(r,"board",Menu.rules(2).chop_time)
	act(r,0,5)
	act(r,0,1)
	act(r,0,1)
	check(s.hands[0]==Menu.key(I.SALAD_DISH),"lettuce plate")
	act(r,1,0)
	act(r,1,2)
	act(r,1,4)
	act(r,1,5)
	process(r,"board",Menu.rules(2).chop_time)
	act(r,1,5)
	act(r,1,2)
	act(r,0,2)
	check(s.hands[0]==Menu.key(I.TOMATO_SALAD_DISH) and s.stations[2].item=="plate","merge leaves second plate")
	act(r,0,6)
	check(s.hands[0]=="plate","discard retains plate")
	act(r,0,7)
	check(s.hands[0]=="plate" and s.stations[7].item=="","dirty return rejects clean plates")
	act(r,0,0)
	act(r,1,2)
	act(r,1,0)
	check(s.stock==s.plates,"rack restored after merge and discard")
	# Clean rack displays an unexpected loaded serving too, not just its stock.
	var view := View.new()
	root.add_child(view)
	view.show_item(I.SALAD_DISH,4)
	check(view._displayed == I.SALAD_DISH and view._count==4,"rack loaded plate above stack")
	view.show_item(I.DIRTY_PLATES,3)
	check(view._displayed==I.DIRTY_PLATES and view._count==3 and view.get_child_count()==3,"shared dirty stack models")
	view.show_item(I.DIRTY_PLATES,1)
	check(view.get_child_count()==1,"stack updates when count changes")
	view.queue_free()

func full_service():
	var r := Rules.new(2,"quick")
	var s := r.s
	# Add two reusable service fixtures to safe cells before opening.
	for kind in ["return","washer"]:
		var placed := false
		for x in range(-6,7):
			for z in range(1,5):
				var m: Dictionary = r.machine(kind,Vector2i(x,z))
				if Rules.Map.fits(s.stations,m) and Rules.Map.accessible(s.stations+[m],Rules.Layout.SPAWNS):
					s.stations.append(m)
					placed=true
					break
			if placed: break
		check(placed,"place "+kind)
	if r.advance(Rules.Layout.SPAWNS.slice(0,2))!="开始营业":
		check(false,"open restaurant")
		return
	var ready := 0
	for _step in 500:
		r.tick(.1)
		for g in s.guests:
			if g.state != "order":continue
			var p := ready%2
			check(r.use(p,g.table)=="已点餐","guest ordering")
			salad(r,p)
			balanced(s,"cooked salad")
			check(r.use(p,g.table)=="上菜","serve salad")
			balanced(s,"served salad")
			ready += 1
		if ready==2 and s.guests.all(func(g):return g.state in ["leave","done"]):break
	check(ready==2,"two actual customers")
	balanced(s,"dirty table inventory")
	var ret := find(r,"return")
	var sink := find(r,"sink")
	var washer := find(r,"washer")
	var p := 0
	for i in s.stations.size():
		if s.stations[i].kind=="table" and s.stations[i].item=="dirty":
			act(r,p,i)
			act(r,p,ret)
			p+=1
	check(p==2 and s.stations[ret].units==2,"two dirty plates at canonical return")
	r.cook_tick([],0.2)
	check(s.stations[ret].item=="dirty" and s.stations[ret].units==2,"return tick preserves stack")
	act(r,1,ret)
	check(s.hands[1]=="dirty" and s.hand_units[1]==2,"pick up dirty stack")
	act(r,1,washer)
	check(s.hand_units[1]==2 and s.stations[washer].item=="","single-load automatic washer rejects stack safely")
	act(r,1,sink)
	check(s.stations[sink].units==2,"sink accepts stack")
	r.workers[1]=sink
	r.cook_tick(r.workers,Menu.rules(2).wash_time+.01)
	balanced(s,"one washed")
	check(s.stations[sink].units==1 and s.stock==3,"first clean plate")
	r.cook_tick(r.workers,Menu.rules(2).wash_time+.01)
	balanced(s,"all washed")
	check(s.stations[sink].item=="" and s.stock==s.plates,"all plates restored")

func cookware():
	var r := Rules.new(1,"practice",5)
	r.s.phase="open"
	var s := r.s
	use(r,"rice")
	use(r,"stove")
	process(r,"stove",Menu.rules(5).boil_time)
	use(r,"rack")
	use(r,"stove")
	balanced(s,"rice transferred to plate")
	check(s.stations[find(r,"stove")].item=="pot","boiling keeps reusable pot")
	# A blocked transport cannot consume either side or duplicate a plate.
	var src: Dictionary = r.machine("counter",Vector2i.ZERO)
	var dst: Dictionary = r.machine("counter",Vector2i.RIGHT)
	src.item="plate"
	dst.item="plate"
	s.stations.append(src)
	s.stations.append(dst)
	r.kitchen.rebuild_slots(s)
	var snapshot := [src.duplicate(),dst.duplicate(),s.stock]
	check(not Cook.transfer(s,src,dst,r.kitchen) and snapshot==[src,dst,s.stock],"blocked logistics unchanged")

func washer_cycle():
	var r := Rules.new(2,"practice",2)
	var s := r.s
	s.phase = "open"
	s.stations.clear()
	for kind in ["return","washer","lettuce","board","rack","counter"]:
		s.stations.append(r.machine(kind,Vector2i(s.stations.size(),0)))
	var washer: Dictionary = s.stations[1]
	# One dirty plate from a previous service: all remaining stock is clean.
	s.stations[0].item = "dirty"
	s.stations[0].units = 1
	r.kitchen.rebuild_slots(s)
	r.kitchen.add_stock(s,-1)
	act(r,0,0)
	act(r,0,1)
	check(washer.item=="dirty" and s.hands[0]=="","single dirty plate inserted")
	check(not Cook.work(s,washer),"automatic washer needs no work input")
	r.cook_tick([],Menu.rules(2).wash_time+.01)
	check(washer.item=="plate","automatic wash completes")
	balanced(s,"washer ready")
	# A finished washer is a collection point, never a preparation counter.
	act(r,1,2)
	act(r,1,3)
	process(r,"board",Menu.rules(2).chop_time)
	act(r,1,3)
	var before := s.duplicate(true)
	check(Cook.simulate(s,washer,s.hands[1]).is_empty(),"cannot assemble a dish on finished washer")
	act(r,1,1)
	check(s==before,"invalid hand leaves washer and food untouched")
	check(r.kitchen.hint(s,1,1)=="请空手取走净盘","accurate occupied-hand prompt")
	act(r,0,1)
	check(s.hands[0]=="plate" and washer.item=="","empty hand retrieves clean output")
	act(r,0,4)
	check(s.stock==s.plates,"automatic wash returns to rack")
	r.kitchen.set_hand(s,0,I.DIRTY_PLATES,0.0,1)
	check(r.kitchen.hint(s,1,0)=="放入一个脏盘","empty washer prompt")
	r.kitchen.set_hand(s,0,I.DIRTY_PLATES,0.0,2)
	check(r.kitchen.hint(s,1,0)=="洗碗机一次只洗一个脏盘","multi-plate rejection explains limit")
	r.kitchen.set_hand(s,0,I.EMPTY)
	# The completed output is also eligible for existing automation transfer.
	washer.item="plate"
	r.kitchen.rebuild_slots(s)
	r.kitchen.add_stock(s,-1)
	check(Cook.transfer(s,washer,s.stations[4],r.kitchen),"grabber uses canonical clean output transfer")
	balanced(s,"automated washer output")
	check(s.stock==s.plates and washer.item=="","one output consumed once")

func overnight():
	var r := Rules.new(2,"career",2,0,0,913)
	var s := r.s
	s.phase = "open"
	s.stations.clear()
	for kind in ["rack","redfruit","board","cold","cold","cold","stove","sink","trash"]:
		s.stations.append(r.machine(kind,Vector2i(s.stations.size(),0)))
	# Actual shared tomato portion (not a listed restaurant dish) into a plate.
	act(r,0,1)
	act(r,0,2)
	process(r,"board",Menu.rules(2).chop_time)
	act(r,0,0)
	act(r,0,2)
	check(s.hands[0]==Menu.key(I.TOMATO_DISH) and not Menu.PRICES.has(s.hands[0]),"actual intermediate plated tomato")
	act(r,0,3)
	# The cold cabinet keeps loose food; it must not keep a second pot
	# when the stove restores its original pot tomorrow.
	act(r,1,1)
	act(r,1,4)
	act(r,1,6)
	check(s.hands[1]=="pot","actual pot removed from stove")
	act(r,1,5)
	check(s.stations[5].item=="pot" and s.stations[6].item=="","pot in freezer")
	s.phase = "summary"
	Rules.Day.next_day(s,r.kitchen)
	check(s.stations[3].item=="" and s.stations[5].item=="","clear plated and vessel items overnight")
	check(s.stations[4].item==Menu.key(I.TOMATO) and s.stations[6].item=="pot","loose food survives and stove restores pot")
	balanced(s,"next day no refrigerated extra plate")
	for id in State.PLATE_MASK:
		check(not Rules.Day.keeps_overnight(Menu.key(id)),"canonical plate is returned: "+Menu.key(id))
	for id in State.POTS + State.SKILLETS + State.TRAYS.keys() + State.CONTENTS.keys() + State.MIX.values() + [I.HOT_PIZZA,I.HOT_SALAMI_PIZZA,I.BURNT_TRAY,I.DIRTY_PLATES]:
		check(not Rules.Day.keeps_overnight(Menu.key(id)),"canonical vessel is returned: "+Menu.key(id))
	for id in [I.TOMATO,I.CUT_TOMATO,I.LETTUCE,I.CUCUMBER,I.CUT_FISH,I.BEEF,I.RAW_PORK_BAO]:
		check(Rules.Day.keeps_overnight(Menu.key(id)),"loose food remains: "+Menu.key(id))
	# Refrigerated ingredients do not retain stale fire/processing metadata.
	s.stations[4].time = 9.0
	s.stations[4].units = 3
	r.kitchen.rebuild_slots(s)
	s.stations[4].guest = 4
	s.stations[4].fire = true
	s.stations[4].cooldown = .3
	Rules.Day.next_day(s,r.kitchen)
	var cold: Dictionary = s.stations[4]
	check(cold.item==Menu.key(I.TOMATO) and cold.time==0.0 and cold.units==0 and cold.guest==-1 and not cold.has("fire") and not cold.has("cooldown"),"only refrigerated food state is preserved")
	balanced(s,"second day no accumulated vessels")

func run():
	kitchen()
	full_service()
	cookware()
	washer_cycle()
	overnight()
	print("Restaurant inventory: %d checks, %d failures"%[checks,errors])
	quit(int(errors!=0))
