extends SceneTree
## Deterministic camera trace through real campaign and restaurant scenes. Run
## with --path . --script res://tests/shared_camera_trace.gd -- /path/trace.json.
const Game := preload("res://game/game.gd")
const Restaurant := preload("res://modes/restaurant/game/game.tscn")
const Arena := preload("res://modes/versus/arena_catalog.gd")
var samples: Array = []
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func sample(camera: Camera3D, name: String) -> void:
	var p := camera.position
	var r := camera.rotation
	if not p.is_finite() or not r.is_finite(): failures += 1
	samples.append([name, camera.projection, p.x,p.y,p.z,r.x,r.y,r.z,camera.size,camera.fov])

func campaign_trace(room: Game.Kitchen, label: String) -> void:
	room.set_physics_process(false)
	for width in [960,1280,1600]:
		root.size = Vector2i(width,720)
		await process_frame
		for mode in [0,1,2]:
			room.networked = mode == 2
			room.co_op = mode != 1
			room.set_view(mode,mode==1)
			for zoom in [0.0,.8,1.5,2.8,3.0]:
				var chef := room.cooks[maxi(1,mode)]
				chef.position = Vector3(-room.bounds.x*.8,.025,room.bounds.y*.8)
				chef.velocity = Vector3(11,0,-5)
				room.set_zoom(zoom)
				var key := "%s/%s/%s/%s" % [label,width,mode,zoom]
				sample(room.camera,key+"/snap")
				chef.position = Vector3(room.bounds.x*.82,.025,-room.bounds.y*.87)
				chef.velocity = Vector3(-11,0,8)
				if room.is_processing():
					for frame in 30:
						room._process(1.0/60)
						if frame in [0,3,29]: sample(room.camera,key+"/"+str(frame))
				else: sample(room.camera,key+"/fixed")
	room.set_process(false)

func _run() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var game: Game = load("res://game/game.tscn").instantiate()
	game.campaign_path = ""
	root.add_child(game)
	for level in [0,5,27,40]:
		game._select_level(level)
		game._start_practice()
		await process_frame
		await campaign_trace(game.kitchen,"campaign_"+str(level))
		game._show_home()
		await process_frame
	game.queue_free()
	await process_frame
	# The arena loads the exact same Kitchen runtime; cover its authored framing.
	var arena: Game.Kitchen = load(Arena.SCENES[0]).instantiate()
	root.add_child(arena)
	arena.start_shift(true)
	await process_frame
	await campaign_trace(arena,"arena_0")
	arena.queue_free()
	await process_frame
	var restaurant = Restaurant.instantiate()
	root.add_child(restaurant)
	restaurant.begin(4,{"mode":"practice"})
	restaurant.set_physics_process(false)
	await process_frame
	var room = restaurant.room
	for width in [960,1280,1560,844]:
		root.size = Vector2i(width,390 if width==844 else 720)
		await process_frame
		for tutorial in [false,true]:
			for queue in [0,12,32]:
				for actor in [-1,0,3]:
					for zoom in [0.0,.8,1.5,2.8,3.0]:
						var chef = room.chefs[maxi(0,actor)]
						chef.position = Vector3(-7.2,0,4.8)
						chef.velocity = Vector3(11,0,-5)
						room.view_camera.set_view(actor,zoom)
						var key := "restaurant/%s/%s/%s/%s/%s" % [width,tutorial,queue,actor,zoom]
						room.view_camera.frame(room.camera,root.get_visible_rect().size,room.chefs,false,0.0,queue,tutorial)
						sample(room.camera,key+"/snap")
						chef.position = Vector3(7.2,0,-4.8)
						chef.velocity = Vector3(-11,0,8)
						for frame in 30:
							room.view_camera.frame(room.camera,root.get_visible_rect().size,room.chefs,false,1.0/60,queue,tutorial)
							if frame in [0,3,29]: sample(room.camera,key+"/"+str(frame))
	room.view_camera.frame(room.camera,root.get_visible_rect().size,room.chefs,true,0.0)
	sample(room.camera,"restaurant/home")
	restaurant.queue_free()
	await process_frame
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		var file := FileAccess.open(args[0],FileAccess.WRITE)
		if file: file.store_string(JSON.stringify(samples))
		else: failures += 1
	print("CAMERA_TRACE %d samples, %d failures" % [samples.size(),failures])
	quit(int(failures>0))
