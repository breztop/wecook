extends SceneTree
const Guest = preload("res://assets/restaurant/guests/guest.tscn")
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")
var checks := 0
var failures := 0
func _initialize(): run.call_deferred()
func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
func run():
	var parent := Node3D.new()
	root.add_child(parent)
	var meshes := {}
	var materials := {}
	for i in 32:
		var guest = Guest.instantiate()
		parent.add_child(guest)
		guest.setup(i)
		check(guest.body.get_child_count() > 10,"individual clothing and face")
		for part in guest.find_children("*","MeshInstance3D",true,false):
			meshes[part.mesh.get_instance_id()] = true
			materials[part.material_override.get_instance_id()] = true
			check(part.material_override != null,"shared palette")
		guest.pose(false,false,.21,true)
		check(absf(guest.thighs[0].rotation.x-guest.thighs[1].rotation.x)>.01,"opposite footsteps")
		guest.pose(true,true,.5)
		check(is_equal_approx(guest.thighs[0].rotation.x,-PI*.48) and guest.shins[0].rotation.x>1,"folded seated limbs")
		check(guest.arms[1].rotation.x != guest.arms[0].rotation.x,"individual eating gesture")
		guest.pose(false,false,.1,false)
		check(is_zero_approx(guest.thighs[1].rotation.x) and is_zero_approx(guest.shins[1].rotation.x),"standing after meal")
	check(meshes.size()==2,"all 32 customers share two meshes")
	check(materials.size()<=24,"bounded palette shared")
	parent.queue_free()
	await process_frame
	var game=preload("res://modes/restaurant/game/game.tscn").instantiate()
	root.add_child(game)
	game.begin(2,{"mode":"career","family":2,"layout":1,"seed":2})
	game.command("advance")
	game.set_physics_process(false)
	var r:=Rules.new(2,"career",2,1,0,2)
	var s:=r.s
	s.day=4
	r.advance(Rules.Layout.SPAWNS.slice(0,2))
	s.total=12
	while s.spawned<s.total:r.customers.arrive(s)
	for i in 160:r.customers.tick(s,.05)
	game.room.reset(s,false)
	game.room.draw(s,1.0)
	game.ui.update(s,[])
	await process_frame
	check(game.room.customers.size()==12,"actual twelve guest scene")
	check(s.guests.any(func(g):return g.state=="order"),"actual seated customer")
	if "--render" in OS.get_cmdline_user_args():
		await create_timer(.55).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/restaurant_guests_18.png")
		var seated=s.guests.filter(func(g):return g.state=="order")[0]
		game.ui.root.hide()
		var center=game.room.guest_world(seated.pos)
		game.room.camera.position=center+Vector3(0,4.8,5.8)
		game.room.camera.rotation_degrees=Vector3(-39,0,0)
		game.room.camera.size=4.5
		await create_timer(.3).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/restaurant_guest_close_18.png")
	game.queue_free()
	await process_frame
	print("Restaurant guest art: %d checks, %d failures; %d mesh resources, %d materials"%[checks,failures,meshes.size(),materials.size()])
	quit(int(failures!=0))
