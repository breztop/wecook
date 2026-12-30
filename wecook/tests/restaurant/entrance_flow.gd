extends "res://tests/restaurant/queue_flow.gd"
const Map = preload("res://modes/restaurant/levels/corner.gd")

func crowded(layout:int,seed:int,day:int):
	var r=Rules.new(2,"career",0,layout,0,seed)
	r.s.day=day
	r.advance(Rules.Layout.SPAWNS.slice(0,2))
	var s=r.s
	for m in s.stations:
		if m.kind=="table" or m.get("pickup",false):m.item="dirty";m.units=1
	s.total=12
	while s.spawned<s.total:r.customers.arrive(s)
	r.customers.tick(s,.1)
	for m in s.stations:
		if m.kind=="table" or m.get("pickup",false):m.item="";m.units=0
	return r

func closest(guests:Array,state:="enter")->float:
	var min_dist:=100.0
	for i in guests.size():
		if guests[i].state!=state:continue
		for j in i:
			if guests[j].state!=state:continue
			min_dist=minf(min_dist,guests[i].pos.distance_to(guests[j].pos))
	return min_dist

func capture(game,r,path:String,frames:int):
	for frame in frames:r.customers.tick(r.s,.05)
	game.room.draw(r.s,1.0)
	game.ui.root.hide()
	var center:=Vector3(0,0,7.7)
	game.room.camera.position=center+Vector3(0,7,5.2)
	game.room.camera.look_at(center)
	game.room.camera.size=8.4
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func run():
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and args[0]=="--render":
		var r=crowded(0,1,1)
		var game=preload("res://modes/restaurant/game/game.tscn").instantiate()
		root.add_child(game)
		game.begin(2,{"mode":"career","family":0,"layout":0,"seed":1})
		game.set_physics_process(false)
		game.room.reset(r.s,false)
		await capture(game,r,args[1],7)
		print("ENTRANCE RENDER minimum ",closest(r.s.guests)," positions ",r.s.guests.filter(func(g):return g.state=="enter").map(func(g):return g.pos))
		if args.size()>2:await capture(game,r,args[2],38)
		game.queue_free();await process_frame;quit();return
	var smallest:=100.0
	var scenarios:=0
	for layout in 6:
		for seed in [1,2,3,5,8]:
			for day in [1,2,3,4]:
				var r=crowded(layout,seed,day)
				var s=r.s
				check(s.phase=="open","real venue opens")
				scenarios+=1
				var path_count:int=r.customers.seat_paths.size()
				check(path_count==r.customers.seats.size(),"one route per usable seat")
				for id in r.customers.seats:
					var g={"table":id,"pickup":-1}
					var saved:Array=r.customers._route(g)
					check(saved==Map.path(r.customers.routes,r.customers.seats[id]),"same canonical route")
					check(is_same(saved,r.customers._route(g)),"route array reused")
				var minimum:=100.0
				var queue_min:=100.0
				for frame in 300:
					r.customers.tick(s,.05)
					minimum=minf(minimum,closest(s.guests))
					queue_min=minf(queue_min,closest(s.guests,"queue"))
				smallest=minf(smallest,minimum)
				check(minimum>=Service.ENTRY_SPACING-.001,"no merging entrants layout %d seed %d day %d min %.3f"%[layout,seed,day,minimum])
				check(queue_min>=Service.ENTRY_SPACING-.001,"waiting queue spacing")
				check(not s.guests.any(func(g):return g.state=="enter"),"all allocated customers reach seats or pickup within 15s")
				var claims:Dictionary=r.customers.queue_claims(s)
				check(claims.size()==s.guests.filter(func(g):return g.state=="queue").size(),"one claim per waiting guest")
				for slot in claims:
					var g:Dictionary=s.guests[claims[slot]]
					check(g.pos.distance_to(Service.queue_slot(slot))<.03,"queue finishes real adjacent movement")
					check(Service.earlier_queue_slots(slot).all(func(candidate):return claims.has(candidate)),"no vacant nearer neighbouring slot")
	# A new arrival while other models occupy reserved outdoor spots must not
	# reuse an occupied physical spawn slot; reservations do not change.
	var r=crowded(0,1,1)
	r.customers.tick(r.s,.05)
	r.s.total=16
	var prior:Array=r.s.guests.filter(func(g):return g.state=="queue" or (g.state=="enter" and g.step<0)).map(func(g):return g.pos)
	var at:int=r.s.guests.size()
	r.customers.arrive(r.s)
	for i in range(at,r.s.guests.size()):
		for pos in prior:check(r.s.guests[i].pos.distance_to(pos)>=.8,"new arrival uses vacant exterior slot")
	# Maximum-day arrivals remain on the original pedestrian plaza, even when
	# some seats have just been allocated and the remaining line is moving.
	var full:=Rules.new(4,"career",0,0,0,7)
	full.s.day=20
	full.advance(Rules.Layout.SPAWNS)
	full.s.total=32
	for m in full.s.stations:
		if m.kind=="table" or m.get("pickup",false):m.item="dirty";m.units=1
	while full.s.spawned<28:full.customers.arrive(full.s)
	for m in full.s.stations:
		if m.kind=="table" or m.get("pickup",false):m.item="";m.units=0
	full.customers.tick(full.s,.05)
	while full.s.spawned<32:full.customers.arrive(full.s)
	check(full.s.guests.size()==32,"full original guest limit")
	for frame in 300:
		full.customers.tick(full.s,.05)
		for g in full.s.guests:
			if g.state=="queue" or (g.state=="enter" and g.step<0):
				check(absf(g.pos.x)<=3.61 and g.pos.y<=9.61,"full line stays inside pedestrian apron")
	check(closest(full.s.guests,"queue")>=Service.ENTRY_SPACING-.001,"full line separation")
	print("ENTRANCE: ",scenarios," scenarios, min separation ",smallest,", ",checks," checks ",fails," failures")
	quit(int(fails>0))
