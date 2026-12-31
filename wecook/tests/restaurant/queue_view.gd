extends SceneTree
const Game = preload("res://modes/restaurant/game/game.tscn")
const CameraView = preload("res://modes/restaurant/world/dining_camera.gd")
const Service = preload("res://modes/restaurant/customers/service.gd")
const Room = preload("res://modes/restaurant/world/dining_room.gd")
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(why)

func fixture(game, total:int):
	var r:=Rules.new(2,"career",2,1,0,2)
	var s:=r.s
	s.day=4
	r.advance(Rules.Layout.SPAWNS.slice(0,2))
	for m in s.stations:
		if m.kind=="table" or m.get("pickup",false):
			m.item="dirty"
			m.units=1
	s.total=total
	while s.spawned<s.total:r.customers.arrive(s)
	r.customers.tick(s,.1)
	game.room.reset(s,false)
	game.room.view_camera.set_view(-1,3.0)
	game.room.draw(s,0)
	game.ui.update(s,[])
	return r

func run():
	var game=Game.instantiate()
	root.add_child(game)
	game.begin(2,{"mode":"career","family":2,"layout":1,"seed":2})
	game.command("advance")
	game.set_physics_process(false)
	var camera=game.room.camera
	for width in [960,1280,1560]:
		root.size=Vector2i(width,720)
		await process_frame
		for count in [2,6,12,20,32]:
			var r=fixture(game,count)
			var s=r.s
			await process_frame
			var rect:=root.get_visible_rect()
			var bottom:float=game.ui.gameplay.bottom.get_global_rect().position.y
			for g in s.guests:
				var at=Room.guest_world(g.pos)
				var feet=camera.unproject_position(at)
				var head=camera.unproject_position(at+Vector3.UP*1.56)
				check(feet.y<bottom-4 and rect.grow(-8).has_point(head),"visible entire queue %d %d"%[width,count])
			var top=camera.unproject_position(Vector3(0,1.8,-5.45))
			check(top.y>=rect.size.y*CameraView.HUD_TOP-1,"back kitchen below HUD")
			var old_size:float=camera.size
			var old_position:Vector3=camera.position
			s.guests[0].state="done"
			game.room.draw(s,.05)
			check(is_equal_approx(camera.size,old_size) and camera.position.is_equal_approx(old_position),"no zoom when queue changes")
	# Actual prep-to-service fit is stable because daily count is known up front.
	game.begin(2,{"mode":"quick","chapter":6})
	var s=game.rules.s
	game.room.draw(s,0)
	var prep:float=camera.size
	var pos:Vector3=camera.position
	game.command("advance")
	game.room.draw(s,0)
	check(is_equal_approx(prep,camera.size) and pos.is_equal_approx(camera.position),"same planned overview before and after opening")
	if "--render" in OS.get_cmdline_user_args():
		# Return to the actual mobile logical viewport for the deliverable.
		game.begin(2,{"mode":"career","family":2,"layout":1,"seed":2})
		game.command("advance")
		game.set_physics_process(false)
		root.size=Vector2i(844,390)
		await process_frame
		for count in [12,32]:
			fixture(game,count)
			game.ui.toast.text=""
			await create_timer(.4).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/restaurant_queue_%d_20.png"%count)
	game.queue_free()
	await process_frame
	print("Restaurant queue camera: %d checks, %d failures"%[checks,failures])
	quit(int(failures!=0))
