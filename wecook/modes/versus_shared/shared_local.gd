extends "res://modes/local_duel/local_duel.gd"

## Both viewports render the same World3D and a single live kitchen. No
## duplicate physics, ownership ledger or timers; each view follows its chef.
const Shared := preload("shared_kitchen.gd")
const SharedControls := preload("shared_controls.gd")
const SharedScene := preload("res://modes/versus/levels/shared_arena/kitchen.tscn")
var shared_world: Shared
var personal_cameras: Array[Camera3D] = []
var shared_controls := SharedControls.new()


func _create_side(i: int,device: int) -> void:
	var holder:=SubViewportContainer.new()
	holder.stretch=true
	holder.size_flags_horizontal=SIZE_EXPAND_FILL
	holder.size_flags_vertical=SIZE_EXPAND_FILL
	holder.mouse_filter=MOUSE_FILTER_STOP
	row.add_child(holder)
	panes.append(holder)
	var vp:=SubViewport.new()
	vp.world_3d=World3D.new() if i==0 else views[0].world_3d
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size_2d_override_stretch=true
	vp.msaa_3d=Viewport.MSAA_DISABLED
	holder.add_child(vp)
	views.append(vp)
	shared_controls.seats[i].device=device
	if i==0:
		shared_world=SharedScene.instantiate()
		var rules:=Match.rules_for(Catalog.rules(0),duration_seconds)
		rules.duo=null
		rules.auto_plates=true
		rules.plate_stock=0
		shared_world.level_rules=rules
		shared_world.controls=shared_controls
		vp.add_child(shared_world)
		shared_world.set_physics_process(false)
		shared_world.effects.sound.connect(audio.play)
		personal_cameras.append(shared_world.camera)
	else:
		var camera:=Camera3D.new()
		vp.add_child(camera)
		camera.make_current()
		personal_cameras.append(camera)
	kitchens.append(shared_world)
	var hud:=HUDScene.instantiate() as HUD
	vp.add_child(hud)
	hud.top.hide()
	hud.bottom.get_node("TimeBadge").hide()
	hud.bottom.get_node("ScoreBadge").hide()
	hud.bottom.get_node("Feedback").hide()
	huds.append(hud)
	presenters.append(Presenter.new())
	if mobile:
		var pad:=Pad.new()
		pad.configure(i+1)
		pad.controls=shared_controls.seats[i]
		pad.sensitivity=sensitivity
		hud.add_child(pad)
		pads.append(pad)
	vp.size_changed.connect(_frame_side.bind(i),CONNECT_DEFERRED)


func _controller_changed(device: int,connected: bool) -> void:
	for source in shared_controls.seats:
		if source.device==device:
			if not connected:
				source.device=-1
				shared_controls.flush()
				if phase in [Phase.PLAYING,Phase.COUNTDOWN]:
					toggle_pause()
			return
	if connected:
		for source in shared_controls.seats:
			if source.device<0:
				source.device=device
				shared_controls.flush()
				return


func _frame_side(i: int) -> void:
	if i >= personal_cameras.size() or not is_instance_valid(shared_world):
		return
	var rect:=views[i].get_visible_rect()
	if not rect.has_area():
		return
	var camera:=personal_cameras[i]
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation_degrees=Vector3(-54,0,0)
	camera.size=14.8*rect.size.y/maxf(rect.size.x,1.0)
	camera.position=_camera_spot(i)
	if i==0:
		# The base shared kitchen's overview camera is driven here;
		# don't let its own follow controller compete with this camera.
		shared_world.follow_actor=0
		shared_world.set_process(false)
	var hud:=huds[i]
	var logical:=hud.get_node("Layout") as Control
	var scale_factor:=minf(rect.size.x/1280,rect.size.y/720)
	logical.scale=Vector2.ONE*scale_factor
	logical.position=Vector2((rect.size.x-1280*scale_factor)*.5,0)
	hud.orders.position.y=132/scale_factor
	hud.bottom.position.y=rect.size.y/scale_factor-91
	# Keep the same hand anchor as show_race_status even during a
	# deferred viewport resize; otherwise the hand overlaps the tactics.
	hud.players[i].position.x=247
	hud.get_node("Toast").position.y=160
	_align_race_overlay(i)


func _camera_spot(i: int) -> Vector3:
	var cook:=shared_world.cooks[i+1]
	return Vector3(clampf(cook.position.x,-10.4,10.4),18,18/tan(deg_to_rad(54.0))+clampf(cook.position.z,-2.5,2.5))


func _set_blocked(value: bool) -> void:
	shared_controls.blocked=value
	shared_controls.flush()
	shared_world.set_shift_paused(value)
	for pad in pads:
		pad.visible=not value


func restart() -> void:
	_close_menu()
	round_data=Match.new(duration_seconds)
	countdown_ticks=Match.COUNTDOWN*Engine.physics_ticks_per_second
	phase=Phase.COUNTDOWN
	shared_world.start_shift(true,false)
	shared_world.duel_state().select_team(1)
	_set_blocked(true)
	for i in personal_cameras.size():
		_frame_side(i)
	audio.pause(false)
	_update_hud()


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"pause_shift"):
		request_back()
		return
	if phase==Phase.RESULTS and Input.is_action_just_pressed(&"start_shift"):
		restart()
		return
	if phase==Phase.COUNTDOWN:
		countdown_ticks-=1
		timer.text=str(maxi(1,ceili(float(countdown_ticks)/Engine.physics_ticks_per_second)))
		if countdown_ticks<=0:
			phase=Phase.PLAYING
			_set_blocked(false)
		return
	if phase!=Phase.PLAYING:
		return
	var delta:=round_data.next_step(shared_world.state.elapsed)
	shared_controls.sample()
	shared_world._step(delta)
	shared_world.refresh_world()
	for i in personal_cameras.size():
		var camera:=personal_cameras[i]
		camera.position=camera.position.lerp(_camera_spot(i),1.0-exp(-17.0*delta))
	if shared_world.state.phase==Kitchen.State.Phase.FINISHED:
		_finish()
		return
	hud_elapsed+=delta
	if hud_elapsed>=1.0/30.0:
		hud_elapsed=0
		_update_hud()


func _update_hud() -> void:
	if not is_instance_valid(shared_world) or huds.size()!=2:
		return
	var s:=shared_world.duel_state()
	for i in 2:
		s.select_team(i+1)
		var view:=presenters[i].hud_view(s,shared_world.focused,shared_world.shift_paused,true,i+1)
		# Shared mobile seats use the same concise touch instructions as
		# the independent race, not an inapplicable keyboard legend.
		if mobile and ("WASD" in view.hints[i] or "Arrows" in view.hints[i]):
			view.hints[i]=tr("Move to a station and tap Use")
		var order:=s.matching_order(s.held_item(i+1))
		for j in view.tickets.size():
			view.tickets[j].can_serve=(j==order)
		view.score=""
		view.stars=""
		view.goals=""
		var tactical:=shared_world.clash_status(i+1)
		view.race_status=tactical.text;view.race_urgent=tactical.urgent;view.race_font_max=28
		huds[i].display(view,0)
		_align_race_overlay(i)
		huds[i].players[1-i].hide()
		huds[i].bottom.get_node("ScoreBadge").hide()
		huds[i].show_race_status(view,i+1)
		if i<pads.size():
			pads[i].update_actions(shared_world,i+1)
		scores[i].text="P%d  %d"%[i+1,s.score]
		served_labels[i].text=tr("Served %d") % s.served
		timer.text=view.clock
		timer.modulate=Color("#ff8777") if duration_seconds-s.elapsed<=30 else Color.WHITE
	s.select_team(1)
	var gap: int = s.team_stats(1)[0]-s.team_stats(2)[0]
	lead_label.text=tr("Tied") if gap==0 else "P%d  +%d" % [1 if gap>0 else 2,absi(gap)]
	lead_label.modulate=Color("#fff0c9") if gap>0 else Color("#d4f1ff") if gap<0 else Color.WHITE


func _finish() -> void:
	phase=Phase.RESULTS
	_set_blocked(true)
	_update_hud()
	var s:=shared_world.duel_state()
	round_data.forfeited=0
	round_data.totals=s.team_stats(1)
	round_data.totals.append_array(s.team_stats(2))
	var result:=Result.instantiate() as Control
	_attach_menu(result)
	var title:=tr("Draw") if round_data.winner()==0 else tr("P%d wins!")%round_data.winner()
	result.display(title,"P1  %d    :    %d  P2\n%s  %d : %d\n%s  %d : %d"%[
		round_data.totals[0],round_data.totals[Match.Stat.COUNT],
		tr("Orders served"),round_data.totals[1],round_data.totals[Match.Stat.COUNT+1],
		tr("Orders expired"),round_data.totals[2],round_data.totals[Match.Stat.COUNT+2]])
	result.get_node("Dialog/Secondary").text=tr("Arena")
	result.restart_requested.connect(restart)
	result.home_requested.connect(back_requested.emit)
