extends "res://tests/restaurant/tutorial_course_flow.gd"
const Game = preload("res://modes/restaurant/game/game.tscn")
const Art = preload("res://modes/restaurant/world/station_art.gd")
var checks := 0
func check(ok:bool,why:String):
	checks+=1
	super.check(ok,why)
func bounds_xz(aabb: AABB) -> Rect2:
	return Rect2(Vector2(aabb.position.x,aabb.position.z),Vector2(aabb.size.x,aabb.size.z))
func run():
	if "--render" in OS.get_cmdline_user_args(): TranslationServer.set_locale("zh_CN")
	var art=Art.new()
	var meshes={}
	for theme in 8:
		for rot in 4:
			var table := Node3D.new()
			root.add_child(table)
			art.dining_table(table,theme,rot*PI/2.0)
			var setting=table.get_node("TableSetting")
			check(is_equal_approx(setting.rotation.y,rot*PI/2.0),"direction follows table")
			check(setting.find_children("*","CollisionObject3D",true,false).is_empty(),"decoration no collision")
			for part in setting.get_children():
				var b: AABB = table.global_transform.affine_inverse()*part.global_transform*(part.get_aabb() if part is MeshInstance3D else preload("res://kitchen/world/kitchen_item_view.gd").model_bounds(part))
				check(b.position.y>=.89-.005,"above table")
				check(b.end.y<=1.06,"does not obscure customer")
				check(b.size.length()>.001,"real mesh")
				var rect=bounds_xz(b)
				var nearest=Vector2(clampf(0,rect.position.x,rect.end.x),clampf(0,rect.position.y,rect.end.y))
				check(nearest.length()>=.295,"protect food centre "+str(part.name)+" "+str(nearest.length()))
				for corner in [rect.position,rect.end,Vector2(rect.position.x,rect.end.y),Vector2(rect.end.x,rect.position.y)]:
					check(corner.length()<=.49,"fits circular tabletop")
			for mesh in setting.find_children("*","MeshInstance3D",true,false):
				var path=str(setting.get_path_to(mesh))
				if meshes.has(path):check(mesh.mesh==meshes[path],"shared original resource")
				else:meshes[path]=mesh.mesh
			table.queue_free()
			await process_frame
	var game=Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.begin(2,{"mode":"quick","chapter":6})
	game.command("advance")
	var r=game.rules
	for i in 300:
		r.tick(.1)
		if not r.s.guests.is_empty() and r.s.guests[0].state=="order":break
	var guest=r.s.guests[0]
	check(r.use(0,guest.table)=="已点餐","actual guest orders")
	prepare(r,guest.dish)
	check(r.use(0,guest.table)=="上菜","actual pizza served")
	game.room.draw(r.s,1)
	var table=game.room.stations[guest.table]
	var setting=table.root.get_node("TableSetting")
	check(table.item._displayed==Menu.item_id(guest.dish),"canonical plated dish remains")
	var identity=setting.get_instance_id()
	r.tick(5.2)
	game.room.draw(r.s,.04)
	check(table.item._displayed==I.DIRTY_PLATES and setting.get_instance_id()==identity,"dirty plate replaces only food")
	if "--render" in OS.get_cmdline_user_args():
		# Re-run a real order for the close-up of served food.
		game.begin(2,{"mode":"quick","chapter":6})
		game.command("advance")
		r=game.rules
		for i in 300:
			r.tick(.1)
			if not r.s.guests.is_empty() and r.s.guests[0].state=="order":break
		guest=r.s.guests[0]
		r.use(0,guest.table)
		prepare(r,guest.dish)
		r.use(0,guest.table)
		game.room.draw(r.s,1)
		game.ui.update(r.s,game.contexts())
		await create_timer(.45).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/restaurant_table_overview_25.png")
		game.ui.root.hide()
		table=game.room.stations[guest.table]
		game.room.camera.position=table.root.global_position+Vector3(0,6,7)
		game.room.camera.rotation_degrees=Vector3(-41,0,0)
		game.room.camera.size=4.8
		await create_timer(.45).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/restaurant_table_detail_25.png")
	var mesh_count:=meshes.size()
	game.queue_free()
	await process_frame
	meshes.clear()
	art=null
	await process_frame
	print("Table settings: %d checks, %d failures; %d shared meshes"%[checks,errors,mesh_count])
	quit(int(errors>0))
