extends "res://tests/restaurant/tutorial_course_flow.gd"
## Presentation optimization must work through actual restaurant state and the
## original shared recipe actions. Layout, gameplay, and snapshots are read-only.
const Game := preload("res://modes/restaurant/game/game.tscn")
var game
var checks:=0
func check(ok:bool,why:String):
	checks+=1
	super.check(ok,why)

func run():
	game=Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.begin(2,{"mode":"quick","chapter":6})
	game.command("advance")
	var r=game.rules
	var s=r.s
	for i in 250:
		r.tick(.1)
		if s.guests.size()>0 and s.guests[0].state=="order":break
	game.room.draw(s,1.0)
	var first: Node3D=game.room.customers[0].body
	var before=s.duplicate(true)
	for i in 60:game.room.draw(s,1.0/60.0)
	check(game.room.last_station_updates <= 8,"idle frame only refreshes tables and pickup")
	check(s==before,"idle draw is read-only")
	var start:=Time.get_ticks_usec()
	for i in 600:game.room.draw(s,1.0/60.0)
	print("Idle presentation: ",game.room.last_station_updates,"/",s.stations.size()," station updates; ",Time.get_ticks_usec()-start,"us for 600 visual ticks")
	# Real work enters animation and stops after the snapshot hysteresis.
	var board:=find(r,"board")
	use(r,"dough")
	r.use(0,board)
	game.room.draw(s,.02)
	var view:Dictionary=game.room.stations[board]
	check(view.meter.visible,"loaded board progress visible")
	r.workers[0]=board
	r.tick(.31)
	game.room.draw(s,.02)
	check(view.meter.scale.x>.03,"work progress increases")
	check(is_instance_valid(view.fixture.knife) and absf(view.fixture.knife.rotation.z)>.01,"knife animates")
	r.workers[0]=-1
	game.room.draw(s,.25)
	check(is_zero_approx(view.fixture.knife.rotation.z),"idle chopping animation stops without new snapshot")
	s.paused=true
	game.room.draw(s,.01)
	check(is_zero_approx(view.fixture.knife.rotation.z),"paused work is inactive")
	s.paused=false
	# Complete the same first order: dough already on board, then tomato/cheese.
	r.workers[0]=board
	r.tick(Menu.rules(r.s.family).chop_time)
	r.workers[0]=-1
	r.use(0,board)
	use(r,"tray")
	for raw in ["redfruit","cheese"]:
		cut(r,raw)
		use(r,"board")
		use(r,"tray")
	use(r,"tray")
	use(r,"oven")
	game.room.draw(s,.02)
	var oven:=find(r,"oven")
	var oven_view: Dictionary=game.room.stations[oven]
	check(oven_view.meter.visible,"oven progress appears")
	process(r,"oven",Menu.rules(r.s.family).bake_time)
	game.room.draw(s,.02)
	var rack:=find(r,"rack")
	use(r,"rack")
	game.room.draw(s,.02)
	check(game.room.stations[rack].hint.contains(str(s.stock)),"shared plate count invalidates rack presentation")
	use(r,"oven")
	check(s.hands[0]==s.guests[0].dish,"original pizza kernel produces order")
	# Wait until another live guest exists; serving then retires only the
	# completed visual, leaving the next guest's identity and order intact.
	for i in 240:
		if s.guests.size()>=2:break
		r.tick(.1)
	game.room.draw(s,1.0)
	var second:Node3D=game.room.customers[1].body
	var g:Dictionary=s.guests[0]
	check(r.use(0,g.table)=="已点餐","real order")
	game.room.draw(s,.02)
	check(is_instance_valid(game.room.customers[0].ticket),"waiting ticket active")
	var old_snapshot:Dictionary=s.duplicate(true)
	var first_meshes:int=first.find_children("*","MeshInstance3D",true,false).size()
	check(r.use(0,g.table)=="上菜","serve actual guest")
	for i in 160:
		r.tick(.1)
		game.room.draw(s,.1)
		if g.state=="done":break
	check(g.state=="done","guest physically departed")
	check(game.room.customers[0].body==null and game.room.customers[0].ticket==null,"departed guest retired")
	check(not first.is_inside_tree(),"departed body detached immediately")
	check(game.room.customers[1].body==second,"other guest visual preserved")
	await process_frame
	check(not is_instance_valid(first),"completed guest nodes freed")
	# A corrected older snapshot may legitimately recreate the visual at the
	# same stable guest index. It must not restore the actual gameplay state.
	var current:Dictionary=s.duplicate(true)
	game.room.draw(old_snapshot,.1)
	check(is_instance_valid(game.room.customers[0].body) and is_instance_valid(game.room.customers[0].ticket),"older authoritative visual reactivates same index")
	check(s==current,"rendering independent snapshot does not mutate actual rules")
	game.room.draw(s,.1)
	check(game.room.customers[0].body==null,"applied current snapshot retires again")
	print("Retired guest freed ",first_meshes," mesh instances, remaining live=",game.room.customers.filter(func(c):return is_instance_valid(c.body)).size())
	game.queue_free()
	await process_frame
	print("Restaurant idle visual flow ",checks," checks ",errors," failures")
	quit(int(errors>0))
