extends SceneTree
const Game = preload("res://modes/restaurant/game/game.tscn")
const Map = preload("res://modes/restaurant/levels/corner.gd")
var checks := 0
var failures := 0
func _initialize(): run.call_deferred()
func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func run():
	var game = Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.begin(2,{"mode":"quick","chapter":1})
	game.command("advance")
	var s = game.rules.s
	var room = game.room
	var a := Vector2i(-2,-3)
	var b := Vector2i(-1,-3)
	var board: int = s.stations.find_custom(func(m):return m.kind=="board")
	s.stations[board].item = "lettuce"
	game.rules.kitchen.rebuild_slots(s)
	s.spills = [a,b]
	room.draw(s,0)
	var retained = room.spill_nodes[b]
	check(room.spill_nodes.size()==2,"two actual decal nodes")
	check(room.spill_nodes[a].mesh==retained.mesh and room.spill_nodes[a].material_override==retained.material_override,"shared puddle resources")
	room.chefs[0].position = Map.world(a)
	room.chefs[0].face(Vector3.FORWARD)
	game.act(0,"use","")
	game.drive(0,Vector2.ZERO,true,.9)
	check(game.rules.workers[0]==-1 and room.chefs[0].work_time>.8,"spill work exclusive even facing loaded board")
	check("60%" in game.context(0).hint,"context shows floor progress")
	room.chefs[0].position = Map.world(b)
	game.drive(0,Vector2.ZERO,true,.7)
	check(s.spills.size()==2 and not game.clean_time.has(0),"crossing a spill cancels held target")
	game.drive(0,Vector2.ZERO,false,.01)
	check(not game.clean_time.has(0),"release resets progress")
	room.chefs[0].position = Map.world(a)
	game.rules.kitchen.set_hand(s,0,game.rules.Menu.I.PLATE)
	game.drive(0,Vector2.ZERO,true,1.6)
	check(s.spills.has(a),"holding food or plate cannot clean")
	game.rules.kitchen.set_hand(s,0,game.rules.Menu.I.EMPTY)
	game.drive(0,Vector2.ZERO,false,.01)
	# Two independent local chefs; each holds for the full interval.
	room.chefs[1].position=Map.world(b)
	game.act(0,"use","")
	game.act(1,"use","")
	game.drive(0,Vector2.ZERO,true,.8)
	game.drive(1,Vector2.ZERO,true,.5)
	game.drive(0,Vector2.ZERO,true,.71)
	check(not s.spills.has(a) and s.spills.has(b),"one player clears only own tile")
	room.draw(s,.04)
	check(room.spill_nodes.size()==1 and room.spill_nodes[b]==retained,"unaffected puddle not recreated")
	game.drive(1,Vector2.ZERO,true,1.01)
	check(s.spills.is_empty() and s.stations[board].item=="lettuce","second cleans own tile and board unchanged")
	room.draw(s,.04)
	check(room.spill_nodes.is_empty(),"removed decals")
	# Guest can animate, but cannot delete authoritative state.
	s.spills=[a]
	room.chefs[0].position=Map.world(a)
	game.link.active=true
	game.link.host=false
	game.drive(0,Vector2.ZERO,false,.01)
	game.act(0,"use","")
	game.drive(0,Vector2.ZERO,true,1.6)
	check(s.spills.has(a) and room.chefs[0].work_time==1.5,"guest preview reaches end without mutating replicated spills")
	game.link.active=false
	game.link.host=true
	game.drive(0,Vector2.ZERO,true,.01)
	check(s.spills.is_empty(),"authoritative owner commits")
	if "--render" in OS.get_cmdline_user_args():
		s.spills=[a,b]
		room.chefs[0].position=Map.world(a)
		game.act(0,"use","")
		game.drive(0,Vector2.ZERO,true,.75)
		room.draw(s,.04)
		game.ui.update(s,game.contexts())
		await create_timer(.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/restaurant_spills_22.png")
	print("Restaurant spill work: %d checks, %d failures"%[checks,failures])
	quit(int(failures>0))
