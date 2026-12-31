extends SceneTree
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")
const Service = preload("res://modes/restaurant/customers/service.gd")
const Room = preload("res://modes/restaurant/world/dining_room.gd")
var checks:=0
var fails:=0
func _initialize():run.call_deferred()
func check(ok:bool,message:String):
	checks+=1
	if not ok:
		fails+=1
		if fails<=15:push_error(message)

func fill_restaurant():
	var r:=Rules.new(2,"career",2,1,0,2)
	var s:=r.s
	s.day=4
	r.advance(Rules.Layout.SPAWNS.slice(0,2))
	# Controlled front-house stress fixture: all seats and pickup occupied.
	# No food recipe is bypassed to score. Only arrival/route behavior tested.
	for m in s.stations:
		if m.kind=="table" or m.get("pickup",false):
			m.item="dirty"
			m.units=1
	s.total=12
	while s.spawned<s.total:r.customers.arrive(s)
	r.customers.tick(s,.1)
	return r

func run():
	for i in 32:
		var pos:=Service.queue_slot(i)
		check(pos.y>=5 and (pos.y>=6.5 or absf(pos.x)<.01),"outside terrace furniture")
		for j in i:
			check(pos.distance_to(Service.queue_slot(j))>=.85,"unique queue spot")
	check(is_equal_approx(Room.guest_world(Vector2(0,7)).y,-.373),"sidewalk floor height")
	check(is_equal_approx(Room.guest_world(Vector2(0,5.9)).y,-.11),"front step height")
	var r=fill_restaurant()
	var s=r.s
	var counts:=Service.queue_summary(s)
	check(counts.y==12 and counts.x>1,"all twelve waiting with party counts")
	var seen={}
	for g in s.guests:
		check(g.state=="queue" and not seen.has(g.pos),"distinct waiting positions")
		seen[g.pos]=true
	var before=s.guests.slice(0,s.guests[0].size).map(func(g):return g.pos)
	for m in s.stations:
		if m.kind=="table":
			m.item=""
			m.units=0
	r.customers.tick(s,.05)
	for i in before.size():
		check(s.guests[i].state=="enter" and s.guests[i].pos.distance_to(before[i])<=.14,"seat allocation preserves position")
	# All members must reach their assigned seat using the actual path.
	for i in 600:
		r.customers.tick(s,.05)
		if s.guests.slice(0,before.size()).all(func(g):return g.state=="order"):break
	var party=s.guests.slice(0,before.size())
	check(party.all(func(g):return g.state=="order"),"whole party seats")
	for g in party:
		check(s.stations[g.table].guest>=0,"assigned station reserved")
	check(r.use(0,party[0].table)=="已点餐","whole party can order")
	check(party.all(func(g):return g.state=="wait"),"party state consistent")
	# Force one common timeout via the real front-house miss handler and
	# verify they exit the building rather than disappear inside the doorway.
	r.customers.miss(s,party[0])
	var miss_before:int=s.missed
	check(party.all(func(g):return g.state=="leave"),"party departs together")
	for i in 600:
		r.customers.tick(s,.05)
		if party.all(func(g):return g.state=="done"):break
	check(party.all(func(g):return g.state=="done" and g.pos.y>=5.89),"walk to exterior exit")
	check(s.missed>=miss_before,"no counter reversal")
	var r2=fill_restaurant()
	var s2=r2.s
	for m in s2.stations:
		if m.kind=="table":
			m.item=""
			m.units=0
	r2.customers.tick(s2,.01)
	var incoming=s2.guests.slice(0,s2.guests[0].size)
	r2.customers.miss(s2,incoming[0])
	check(incoming.all(func(g):return g.state=="done"),"timeout during exterior approach safely clears party")
	for g in incoming:
		check(s2.stations[g.table].guest==-1,"released reserved seat")
	var game=preload("res://modes/restaurant/game/game.tscn").instantiate()
	root.add_child(game)
	game.begin(2,{"mode":"career","family":2,"layout":1,"seed":2})
	game.command("advance")
	game.set_physics_process(false)
	# Render the same crowded fixture through the real dining room and HUD.
	var crowded=fill_restaurant()
	game.room.reset(crowded.s,false)
	game.room.draw(crowded.s,1.0)
	game.ui.update(crowded.s,[])
	await process_frame
	check(game.room.customers.size()==12,"real queue model count")
	check(game.room.customers.all(func(c):return c.ticket==null),"no hidden dish meshes for twelve queued guests")
	check(game.room.customers.filter(func(c):return not c.label.text.is_empty()).size()==1,"one non-overlapping oldest countdown")
	check(game.ui.stats.text.contains("Closing") or game.ui.stats.text.contains("收尾"),"arrival sequence complete status")
	# Admission is demand-gated; a due stagger keeps running while guests queue.
	crowded.s.total+=1
	crowded.s.next=0.0
	crowded.customers.tick(crowded.s,.1)
	var due:bool=crowded.s.next<0 and crowded.s.spawned<crowded.s.total
	TranslationServer.set_locale("zh_CN")
	game.ui.update(crowded.s,[])
	check(due and game.ui.stats.text.contains("下批等候") and not game.ui.stats.text.contains("-"),"due blocked batch waits rather than showing negative seconds")
	TranslationServer.set_locale("en")
	game.ui.update(crowded.s,[])
	check(due and game.ui.stats.text.contains("Waiting"),"English due blocked batch also waits")
	game.queue_free()
	await process_frame
	print("Restaurant queue flow: %d checks, %d failures"%[checks,fails])
	quit(int(fails!=0))
