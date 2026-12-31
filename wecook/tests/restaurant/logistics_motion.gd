extends SceneTree
const Game=preload("res://modes/restaurant/game/game.tscn")
const Rules=preload("res://modes/restaurant/rules/restaurant.gd")
const A=Rules.Automation
const Map=Rules.Map
var checks:=0
var fails:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:
		fails+=1
		push_error(why)
func put(s,kind:String,cell:Vector2i,rot:=1):
	var m=Rules.Layout.machine(kind,cell,rot)
	s.stations.append(m)
	return m
func step(s,room,runtime):
	var before=A.visual_sample(s)
	A.step(s,runtime)
	s.elapsed+=.2
	var arrivals=A.confirmed_visual_transfers(s,before)
	var snapshot=s.duplicate(true)
	room.draw(s,.04)
	check(s==snapshot,"motion has no rules side effects")
	return arrivals
func run():
	var game=Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.begin(2,{"mode":"practice","family":2})
	game.command("advance")
	var s=game.rules.s
	var room=game.room
	# Four adjacent real fixtures, original crate/transport models.
	s.stations.clear()
	var source=put(s,"lettuce",Vector2i(-2,-1))
	var grab=put(s,"grab",Vector2i(-1,-1))
	var belt=put(s,"belt",Vector2i(0,-1))
	var counter=put(s,"counter",Vector2i(1,-1))
	s.revision+=1
	room.draw(s,0)
	var anchor:Vector3=room.stations[1].item.position
	var arrivals=step(s,room,game.rules.kitchen)
	check(arrivals=={1:0} and grab.item=="lettuce","confirmed infinite crate pull")
	var view=room.stations[1].item
	check(view.position==anchor and view.get_child_count()>0,"logical anchor unchanged")
	var child=view.get_child(0)
	check(child.position.x<-.5,"existing model starts from actual source")
	await create_timer(.18).timeout
	check(absf(child.position.x)<.1,"model returns to its destination")
	# Get a real push from grabber to belt using actual cooldown ticks.
	for i in 2:step(s,room,game.rules.kitchen)
	arrivals=step(s,room,game.rules.kitchen)
	check(arrivals=={2:1} and belt.item=="lettuce","confirmed grabber output")
	check(room.stations[2].item.get_child(0).position.x<-.5,"belt portion visibly glides from grabber")
	if "--render" in OS.get_cmdline_user_args():
		game.ui.root.hide()
		room.chefs[0].position=Map.world(Vector2i(-1,0))
		room.chefs[0].face(Vector3.FORWARD)
		room.chefs[1].position=Map.world(Vector2i(1,0))
		room.chefs[1].face(Vector3.FORWARD)
		room.camera.position=Vector3(-.6,6,5.8)
		room.camera.rotation_degrees=Vector3(-41,0,0)
		room.camera.size=4.6
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/restaurant_logistics_motion_27.png")
		game.ui.root.show()
	await create_timer(.18).timeout
	# Output moves onward only once per actual logistics tick.
	arrivals=step(s,room,game.rules.kitchen)
	check(arrivals.has(3) and arrivals[3]==2 and counter.item=="lettuce","confirmed belt output to counter")
	check(room.stations[3].item.get_child(0).position.x<-.5,"counter arrival uses real source")
	await create_timer(.18).timeout
	# Manually move matching items with no new cooldown: no animation event.
	var previous=A.visual_sample(s)
	belt.item="lettuce"
	counter.item=""
	game.rules.kitchen.rebuild_slots(s)
	check(A.confirmed_visual_transfers(s,previous).is_empty(),"manual state change is not inferred transport")
	# Rebuild and round change intentionally drop stale visual history.
	s.revision+=1
	room.draw(s,.04)
	check(room._flow_before==A.visual_sample(s),"new layout samples current state")
	room._flow_before=previous
	room._flow_clock=s.elapsed-.5
	check(room._flow_arrivals(s).is_empty(),"coalesced snapshots never infer a transfer")
	s.paused=true
	check(room._flow_arrivals(s).is_empty() and room._flow_before.is_empty(),"pause clears presentation history")
	s.paused=false
	# No event can be inferred for a level-3 linear conveyor lacking a
	# cooldown transition. The actual authoritative item still arrives.
	s.stations.clear()
	var fast=put(s,"grab",Vector2i(0,0))
	fast.level=3
	fast.item="lettuce"
	game.rules.kitchen.rebuild_slots(s)
	var dest=put(s,"counter",Vector2i(1,0))
	previous=A.visual_sample(s)
	A.step(s,game.rules.kitchen)
	check(dest.item=="lettuce" and A.confirmed_visual_transfers(s,previous).is_empty(),"skip unconfirmed fast transfer, preserve actual food")
	# Splitter port proof uses the actual selected outlet including fallback.
	s.stations.clear()
	var feeder=put(s,"belt",Vector2i(1,1),3)
	var split=put(s,"split",Vector2i(0,0),1)
	var south=put(s,"counter",Vector2i(0,1))
	var north=put(s,"counter",Vector2i(0,-1))
	feeder.item="redfruit"
	split.item="lettuce"
	game.rules.kitchen.rebuild_slots(s)
	previous=A.visual_sample(s)
	A.step(s,game.rules.kitchen)
	check(A.confirmed_visual_transfers(s,previous)=={2:0,3:1},"actual fallback splitter outlet")
	# A source/target transformed item must never be glided as a false match.
	s.stations.clear()
	var transfer=put(s,"belt",Vector2i(0,0))
	transfer.item="cut_potato"
	game.rules.kitchen.rebuild_slots(s)
	put(s,"fryer",Vector2i(1,0))
	previous=A.visual_sample(s)
	# Even an apparently confirmed change to a different food cannot glide.
	transfer.item=""
	transfer.cooldown=2
	s.stations[1].item="hot_potato"
	game.rules.kitchen.rebuild_slots(s)
	check(A.confirmed_visual_transfers(s,previous).is_empty(),"no guessed transformed object")
	# The original cooperation plate exchange keeps the same .62m/.16s
	# interpolation defaults through the exact shared helper.
	var shared=preload("res://kitchen/world/kitchen_item_view.gd").new()
	root.add_child(shared)
	shared.show_item(Rules.Menu.I.PLATE)
	var plate=shared.get_child(0)
	var rest:Vector3=plate.position
	shared.glide_from(shared.global_position+Vector3.RIGHT*1.5)
	check(is_equal_approx(plate.position.x-rest.x,.62),"unchanged cooperative clamp")
	await create_timer(.2).timeout
	check(plate.position.distance_to(rest)<.005,"cooperative plate settles at original anchor")
	shared.queue_free()
	game.queue_free()
	game=null
	room=null
	view=null
	child=null
	s={}
	await process_frame
	print("Restaurant logistics motion: %d checks, %d failures"%[checks,fails])
	quit.call_deferred(int(fails>0))
