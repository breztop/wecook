extends SceneTree
const Game=preload("res://modes/restaurant/game/game.tscn")
const Map=preload("res://modes/restaurant/levels/corner.gd")
var checks:=0
var fails:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:
		fails+=1
		push_error(why)
func run():
	var game=Game.instantiate()
	root.add_child(game)
	game.begin(2,{"mode":"quick","chapter":1})
	game.command("advance")
	game.set_physics_process(false)
	var s=game.rules.s
	var leaf:int=s.stations.find_custom(func(m):return m.kind=="lettuce")
	var board:int=s.stations.find_custom(func(m):return m.kind=="board")
	var rack:int=s.stations.find_custom(func(m):return m.kind=="rack")
	var chef=game.room.chefs[1]
	game.link.sender_slot=1
	chef.position=Map.world(Vector2(-2.35,-3))
	chef.face(Vector3.FORWARD)
	check(game.room.aim(1,s).id==board,"host ranks neighbouring board first")
	check(game.room.can_reach(1,leaf,s),"selected ingredient still in physical reach")
	game.remote_action("use","",s.round,leaf,s.revision)
	check(s.hands[1]=="lettuce","host uses exact client-selected ingredient")
	game.remote_action("use","",s.round,rack,s.revision)
	check(s.hands[1]=="lettuce","distant station rejected")
	chef.face(Vector3.BACK)
	game.remote_action("use","",s.round,board,s.revision)
	check(s.hands[1]=="lettuce","behind player rejected")
	chef.face(Vector3.FORWARD)
	game.remote_action("use","",s.round,board,s.revision-1)
	check(s.hands[1]=="lettuce","stale revision rejected")
	game.remote_action("use","",s.round,board,s.revision)
	check(s.hands[1]=="" and s.stations[board].item=="lettuce","legal target works")
	# A remote work hold follows the explicitly loaded nearby appliance,
	# not the slightly different best-ranked fixture on the host.
	chef.position=Map.world(Vector2(-2.65,-3))
	chef.face(Vector3.FORWARD)
	check(game.room.aim(1,s).id==leaf,"host ranks ingredient neighbour after placement")
	game.link.active=true
	game.link.host=true
	game.drive(1,Vector2.ZERO,true,.016)
	check(game.rules.workers[1]==board,"work follows last valid remote target")
	check(game.room.aim(1,s).id==leaf and game.room.display_aim(1,s).id==board,"HUD displays locked work rather than new facing target")
	game.drive(1,Vector2.ZERO,true,.016)
	check(game.rules.workers[1]==board,"held work remains on same appliance")
	chef.position=Map.world(Vector2(0,-1))
	game.drive(1,Vector2.ZERO,true,.016)
	check(game.rules.workers[1]<0,"out of reach cancels held work")
	chef.position=Map.world(Vector2(-2.35,-3))
	game.drive(1,Vector2.ZERO,true,.016)
	check(game.rules.workers[1]<0,"returning while held cannot restart")
	game.drive(1,Vector2.ZERO,false,.016)
	check(not game.hold_targets.has(1),"release clears hold")
	game.drive(1,Vector2.ZERO,true,.016)
	check(game.rules.workers[1]<0,"held frame without valid press cannot start")
	game.remote_action("use","",s.round,board,s.revision)
	game.drive(1,Vector2.ZERO,true,.016)
	check(game.rules.workers[1]==board,"fresh explicit press reacquires")
	game.act(1,"dash","")
	game.drive(1,Vector2.ZERO,true,.016)
	check(game.rules.workers[1]<0 and not game.hold_targets.has(1),"dash cancels locked work")
	game.link.active=false
	print("Restaurant remote reach: %d checks, %d failures"%[checks,fails])
	quit(int(fails!=0))
