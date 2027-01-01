extends SceneTree

const RoomCatalog := preload("res://modes/mode_catalog.gd")
const LocalCatalog := preload("res://modes/local_mode_catalog.gd")
const GameScene := preload("res://game/game.tscn")
const Home := preload("res://ui/home.gd")
const Challenge := preload("res://modes/challenge/challenge.gd")
const FreeKitchen := preload("res://modes/free_kitchen/free_kitchen.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(description)

func _triangles(mesh: Mesh) -> int:
	var triangles:=0
	for i in mesh.get_surface_count():
		var arrays:=mesh.surface_get_arrays(i)
		triangles+=int((arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX]!=null and not arrays[Mesh.ARRAY_INDEX].is_empty() else arrays[Mesh.ARRAY_VERTEX].size())/3.0)
	return triangles

func _frames(count := 2) -> void:
	for _i in count:
		await process_frame

func _run() -> void:
	check(RoomCatalog.ids() == [&"adventure", &"arena", &"restaurant", &"versus", &"versus_bao", &"versus_burger", &"versus_fry", &"versus_heat", &"versus_pasta", &"versus_pizza", &"versus_seafood", &"versus_shared", &"versus_wrap"], "network room discovery includes registered arenas only")
	check(LocalCatalog.create(&"versus") == null, "network mode not accepted locally")
	check(LocalCatalog.create(&"unknown") == null, "unknown mode refused")
	var game = GameScene.instantiate()
	game.campaign_path = ""
	root.add_child(game)
	await _frames()
	check(game.page is Home, "startup home")
	var face: Font = game.page.get_node("Briefing/Challenge").get_theme_font("font")
	for char in "承担浪源艺费资部仅件作删坊尝布持撤操支旋替档消添留称编自该谱辑销除":
		check(face.has_char(char.unicode_at(0)), "Shared home font covers former supplements: " + char)
	check(not game.lan.active, "home not connected")
	var local_actions := InputMap.get_actions()
	if "--fish-only" not in OS.get_cmdline_user_args():
		game.page.get_node("Briefing/Challenge").pressed.emit()
		await _frames()
		check(game.local_activity is Challenge and game.page == null, "challenge entered through home")
		check(not game.lan.active and game.kitchen == null, "challenge local-only")
		var challenge = game.local_activity
		check(challenge.start(&"last_sashimi"), "start actual kitchen")
		await _frames()
		game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		check(challenge._paused and challenge.kitchen.shift_paused, "focus lost pauses challenge")
		game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		check(challenge._paused, "timed challenge explicit resume")
		challenge.configure(&"last_sashimi")
		game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await _frames(4)
		check(game.page is Home and game.local_activity == null, "challenge Android back to home")
		check(not is_instance_valid(challenge), "challenge unloaded")
		game.page.get_node("Briefing/FreeKitchen").pressed.emit()
		await _frames()
		check(game.local_activity is FreeKitchen and game.page == null, "free kitchen entered from home")
		var free = game.local_activity
		check(free.edit_mode and free.world.shift_paused, "editor first")
		check(free.start({"preset": "fresh", "layout": free.layout, "editor": false}), "play edited layout")
		await _frames()
		game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		check(free.world.shift_paused, "free kitchen paused in background")
		game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		check(not free.world.shift_paused, "returns to active free kitchen")
		game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(free.edit_mode, "play back returns to editor")
		game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await _frames(4)
		check(game.page is Home and game.local_activity == null, "free editor back to home")
		check(not is_instance_valid(free), "free kitchen unloaded")
	# Enter the real amusement game from Home; no campaign or room state.
	game.page.get_node("Briefing/Entertainment").pressed.emit()
	await _frames()
	var fish = game.local_activity
	check(fish != null and game.page == null and not game.lan.active and game.kitchen == null, "fish activity is standalone")
	check(fish.start_button.visible and not fish.running and fish.remaining==120.0, "fish initial 120 second start screen")
	var source_mesh:Mesh=fish.visual.original.mesh
	var source_triangles:=_triangles(source_mesh)
	print("FISH SOURCE TRIANGLES ",source_triangles)
	var body_bounds:=source_mesh.get_aabb()
	check(fish.visual.original.visible and source_triangles>=9000 and source_triangles<=10500,"intact fish uses real refined Blender GLB within mobile budget")
	check(body_bounds.position.is_equal_approx(Vector3(-.061007697,.002,-.156)) and body_bounds.size.is_equal_approx(Vector3(.122007697,.113,.273298968)),"shared original fish dimensions and pivot unchanged")
	var skin:StandardMaterial3D=fish.visual.body.material
	check(skin.albedo_texture!=null and skin.normal_texture!=null,"fine scales from embedded PBR texture instead of geometry")
	if "--capture" in OS.get_cmdline_user_args():
		TranslationServer.set_locale("zh_CN")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1].path_join("fish-start.png"))
	fish.start_button.pressed.emit()
	fish.set_process(false) # drive the real time step, not state or scores
	fish.rng.seed=2027
	var dodge_captured:=false
	var split_captured:=false
	var pieces_captured:=false
	var spread_checked:=false
	var mince_captured:=false
	var board_miss:=false
	var refined:=false
	var paused_window:=false
	var expired:=false
	var openings:=0
	var initial_attempts:=0
	var total_cuts:=0
	var i:=0
	while (initial_attempts<25 or fish.reward_active) and i<100:
		if fish.reward_active and (fish.reward_left<.32 or (fish.visual.complete() and refined)):
			if "--capture" in OS.get_cmdline_user_args():
				mince_captured=true
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1].path_join("fish-mince.png"))
			var left:float=fish.reward_left
			var overall:float=fish.remaining
			fish._process(left+.01)
			check(not fish.reward_active and fish.visual.parts.size()==1 and fish.remaining<overall and fish.finished_fish==1,"15-second window ends automatically, next fish keeps round score/time")
			expired=true
			if initial_attempts>=25:break
		var cold:bool=not fish.reward_active
		var part:=0
		var deliberately_miss:=not cold and not board_miss
		var point:Vector2=fish.camera.unproject_position(fish.visual.target_point(0))
		if not cold and not deliberately_miss:
			# Select a visible actual fragment by ray, not a scripted score.
			var best:=-INF
			for k in fish.visual.parts.size():
				var section:Dictionary=fish.visual.parts[k]
				var target:Vector2=fish.camera.unproject_position(fish.visual.target_point(k))
				if fish.visual.pick(fish._point(fish._board_point(target)))!=k:continue
				var priority:float=section.b-section.a
				if fish.visual.parts.size()>=5 and not refined:
					if section.mince==1:priority=4.
					elif section.mince==0:priority=1.-priority
				if section.mince==2:priority=-1.
				if priority>best:
					best=priority;part=k;point=target
		if deliberately_miss:point=fish.camera.unproject_position(fish._point(Vector2(0,2.3)))
		var old_parts:int=fish.visual.parts.size()
		var old_bag:int=fish.bag.size()
		var old_marks:int=fish.marks_count
		var old_hits:int=fish.hits
		var prior_mince:int=fish.visual.parts[part].mince
		var event:InputEvent
		if i%2==0:
			event=InputEventMouseButton.new()
			event.button_index=MOUSE_BUTTON_LEFT
		else:
			event=InputEventScreenTouch.new()
			event.index=0
		event.position=root.get_final_transform()*point
		event.pressed=true
		Input.parse_input_event(event);Input.flush_buffered_events()
		await _frames()
		i+=1
		check(fish.busy and fish.strikes==i,"actual press starts exactly one chop")
		var prior:Vector2=fish.fish_pos
		fish._process(fish.reaction*.58)
		if not dodge_captured and fish.dodge and "--capture" in OS.get_cmdline_user_args():
			dodge_captured=true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1].path_join("fish-dodge.png"))
		if fish.dodge:check(fish.fish_pos.distance_to(prior)>.5,"evade physically moves fish")
		if cold:
			initial_attempts+=1
			if not fish.dodge:openings+=1
		else:check(not fish.dodge,"captured fish pieces cannot evade in reward window")
		fish._process(fish.reaction*.42+.002)
		if deliberately_miss:
			board_miss=true
			check(fish.visual.parts.size()==old_parts and fish.bag.size()==old_bag and fish.hits==old_hits,"off-target miss preserves actual fragments")
			check(fish.marks_count==old_marks+1,"miss leaves visible board mark")
		elif fish.dodge:
			check(fish.hits==old_hits,"actual evasive motion avoids blade")
		elif fish.hits==old_hits+1:
			total_cuts+=1
			if prior_mince==1:
				refined=true
				check(fish.visual.parts[part].mince==2,"further cutting fine fragments creates smaller pieces")
			if cold:
				check(fish.visual.parts.size()==2 and fish.visual.parts[0].b==fish.visual.parts[1].a and fish.visual.parts[0].pose!=fish.visual.parts[1].pose,"first contact separates two individually posed physical sections")
				check(fish.reward_active and absf(fish.reward_left-15.)<.001 and fish.reward_panel.visible,"first contact starts visible 15-second window")
				check(not fish.visual.original.visible and fish.visual.parts[0].mesh.surface_get_material(0)==skin and fish.visual.parts[1].mesh.surface_get_material(0)==skin,"both actual clipped meshes preserve source PBR material")
				check(_triangles(fish.visual.parts[0].mesh)+_triangles(fish.visual.parts[1].mesh)<source_triangles+1500,"first cut only adds real cut-cap faces")
				check(Vector2(fish.knife.position.x,fish.knife.position.z).distance_to(fish.strike)<.001,"actual knife contacts strike coordinates")
				if not paused_window:
					paused_window=true
					var old_window:float=fish.reward_left
					var old_time:float=fish.remaining
					game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
					fish._process(2.)
					check(fish.paused and fish.reward_left==old_window and fish.remaining==old_time,"background pauses both reward and round clocks")
					game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
					fish.start_button.pressed.emit()
					check(not fish.paused and fish.reward_left==old_window,"explicit resume keeps reward time")
			elif fish.visual.parts.size()>old_parts:
				check(fish.visual.parts.size()==old_parts+1,"one actual fragment splits into two")
				var total_triangles:=0
				for section in fish.visual.parts:
					if section.mince==0:total_triangles+=_triangles(section.mesh)
				print("FISH FRAGMENT TRIANGLES ",fish.visual.parts.size()," pieces: ",total_triangles)
				check(total_triangles<mini(22000,source_triangles+1000*(fish.visual.parts.size()-1)),"only actual clipped triangles rendered")
		else:
			check(not cold and fish.marks_count==old_marks+1,"missed a scattered piece leaves a real scratch")
		fish._process(fish.recovery+.01)
		if not spread_checked and fish.visual.parts.size()>=5:
			spread_checked=true
			var nearest:=INF
			for a in fish.visual.parts.size():
				for b in range(a+1,fish.visual.parts.size()):
					var p:Vector3=fish.visual.target_point(a)
					var q:Vector3=fish.visual.target_point(b)
					var ratio:float=Vector2(p.x-q.x,p.z-q.z).length()/(fish.visual._radius(fish.visual.parts[a])+fish.visual._radius(fish.visual.parts[b]))
					nearest=minf(nearest,ratio)
			print("FISH SETTLED FRAGMENT MIN CENTER/RADIUS RATIO ",nearest)
			check(nearest>.45,"settled real slices do not stack at the same center")
		if cold and fish.reward_active and not split_captured and "--capture" in OS.get_cmdline_user_args():
			split_captured=true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1].path_join("fish-split.png"))
		if not pieces_captured and fish.visual.parts.size()>=5 and "--capture" in OS.get_cmdline_user_args():
			pieces_captured=true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1].path_join("fish-pieces.png"))
		event.pressed=false
		Input.parse_input_event(event);Input.flush_buffered_events()
		await _frames()
	check(initial_attempts==25 and openings==1,"25 cold well-aimed strikes open exactly 4 percent")
	check(fish.hits==total_cuts and total_cuts>8 and fish.finished_fish==1 and board_miss and refined and expired and paused_window,"15s actual capture, fragmentation, fine mince, automatic fresh fish")
	check(fish.marks_count>=25 and fish.marks.visible_instance_count==fish.marks_count,"misses leave persistent batched fine scratches")
	var veg: Node3D=fish.garnish[0]
	var point: Vector2=fish.camera.unproject_position(veg.position)
	var tap:=InputEventScreenTouch.new()
	tap.index=0;tap.position=root.get_final_transform()*point;tap.pressed=true
	Input.parse_input_event(tap);Input.flush_buffered_events()
	await _frames()
	fish._process(.24);fish._process(.28)
	check(fish.vegetables==1 and veg.get_meta("cut") and veg.get_child_count()==4 and veg.get_child(0).position.distance_to(veg.get_child(2).position)>.8,"actual cut-face vegetable clusters separate on the board")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1].path_join("fish-vegetable.png"))
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	var saved: float=fish.remaining
	fish._process(2)
	check(fish.paused and fish.remaining==saved,"background pauses minigame")
	game._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	check(fish.paused,"explicit resume")
	fish.start_button.pressed.emit()
	fish._process(120)
	check(not fish.running and fish.start_button.visible and fish.best==1,"round ends with actual score")
	fish.start_button.pressed.emit()
	check(fish.running and fish.hits==0 and fish.finished_fish==0 and fish.visual.parts.size()==1 and fish.strikes==0 and fish.vegetables==0 and fish.marks_count==0,"replay resets all board objects")
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(4)
	check(game.page is Home and game.local_activity==null and not is_instance_valid(fish),"fish Android back unloads")
	check(InputMap.get_actions() == local_actions, "input map unchanged")
	check(not game.lan.active and RoomCatalog.ids() == [&"adventure", &"arena", &"restaurant", &"versus", &"versus_bao", &"versus_burger", &"versus_fry", &"versus_heat", &"versus_pasta", &"versus_pizza", &"versus_seafood", &"versus_shared", &"versus_wrap"], "network mode discovery retained")
	check(game.page.get_node("Briefing/Multiplayer") != null and game.page.get_node("Briefing/Cookbook") != null, "old home entries preserved")
	game.queue_free()
	await _frames(4)
	print("LOCAL_MODE_ENTRY: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
