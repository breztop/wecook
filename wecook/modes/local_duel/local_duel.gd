extends Control
signal back_requested

const Life := preload("res://game/activity_lifecycle.gd")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Match := preload("res://modes/versus/versus_match.gd")
const Catalog := preload("res://levels/catalog.gd")
const Controls := preload("local_duel_input.gd")
const Pad := preload("local_duel_pad.gd")
const Presenter := preload("res://ui/kitchen_presenter.gd")
const HUDScene := preload("res://ui/gameplay_hud.tscn")
const HUD := preload("res://ui/kitchen_hud.gd")
# Authored layout properties support other local arenas without duplicating gameplay.
@export var level_index := 0
@export var kitchen_scene: PackedScene
@export var duration_seconds := Match.DURATION
@export var scenery: PackedScene
@export var half_view_width := 22.6
@export var road_seam := 12.7
## The street venue keeps its seamless overview; larger arenas track each chef.
@export var split_screen := false
@export_range(0.0, 3.0, 0.1) var split_zoom := 0.8
const Layout := preload("res://ui/screen_layout.gd")
const Result := preload("res://ui/shift_result.tscn")
const PauseMenu := preload("res://ui/pause_menu.tscn")
const Prompt := preload("res://ui/game_prompt.gd")
enum Phase { COUNTDOWN, PLAYING, PAUSED, RESULTS }
var phase := Phase.COUNTDOWN
var previous_phase := Phase.COUNTDOWN
var kitchens: Array[Kitchen] = []
var pads: Array[Pad] = []
var presenters: Array[Presenter] = []
var huds: Array[HUD] = []
var panes: Array[SubViewportContainer] = []
var views: Array[SubViewport] = []
var round_data := Match.new()
var countdown_ticks := 0
var timer: Label
var scores: Array[Label] = []
var served_labels: Array[Label] = []
var lead_label: Label
var menu: Control
var exit_prompt: Prompt
var audio: Node
var mobile := OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()
var sensitivity := 1
var hud_elapsed := 0.0
var row := HBoxContainer.new()

func _ready() -> void:
	if not Match.valid_duration(duration_seconds):
		duration_seconds = Match.DURATION
	set_meta("independent_layout", true)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if audio == null:
		audio = preload("res://game/sound_stage.gd").new()
		add_child(audio)
	audio.begin(level_index)
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.add_theme_constant_override("separation",0)
	add_child(row)
	var controllers := Input.get_connected_joypads()
	for i in 2:
		_create_side(i,controllers[i] if i < controllers.size() else -1)
		if split_screen and i == 0:
			var divider := ColorRect.new()
			divider.name = "SplitDivider"
			divider.color = Color("#32384a")
			divider.custom_minimum_size.x = 6
			divider.mouse_filter = MOUSE_FILTER_IGNORE
			row.add_child(divider)
	# One shared scoreboard above both halves; each kitchen has its own orders.
	var top := HBoxContainer.new()
	top.name = "MatchHeader"
	top.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	top.position = Vector2(0,10)
	top.add_theme_constant_override("separation",10)
	add_child(top)
	scores.append(_badge(top,"P1  0",Color("#fff0c9"),200))
	served_labels.append(scores[0].get_parent().get_node("Detail"))
	timer = _badge(top,"%02d:00" % (duration_seconds / 60),Color.WHITE,142)
	lead_label = timer.get_parent().get_node("Detail")
	scores.append(_badge(top,"P2  0",Color("#d4f1ff"),200))
	served_labels.append(scores[1].get_parent().get_node("Detail"))
	var button := Button.new()
	button.text = tr("Menu")
	button.focus_mode=FOCUS_NONE
	button.custom_minimum_size = Vector2(96,52)
	button.pressed.connect(toggle_pause)
	top.add_child(button)
	resized.connect(_resize)
	Input.joy_connection_changed.connect(_controller_changed)
	_resize.call_deferred()
	restart()

func _badge(parent: Control,text: String,color: Color,width: float) -> Label:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"Chip"
	panel.custom_minimum_size=Vector2(width,70)
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",0)
	column.alignment=BoxContainer.ALIGNMENT_CENTER
	panel.add_child(column)
	var label := Label.new()
	label.text=text
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.theme_type_variation = &"Display"
	label.add_theme_font_size_override("font_size",30)
	label.add_theme_color_override("font_color",color)
	column.add_child(label)
	var detail := Label.new()
	detail.name="Detail"
	detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	detail.add_theme_font_size_override("font_size",16)
	detail.add_theme_color_override("font_color",color)
	column.add_child(detail)
	return label

func _create_side(i: int,device: int) -> void:
	var holder := SubViewportContainer.new()
	holder.stretch=true
	holder.size_flags_horizontal=SIZE_EXPAND_FILL
	holder.size_flags_vertical=SIZE_EXPAND_FILL
	holder.mouse_filter=MOUSE_FILTER_STOP
	row.add_child(holder)
	panes.append(holder)
	var vp := SubViewport.new()
	vp.world_3d=World3D.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size_2d_override_stretch=true
	vp.msaa_3d=Viewport.MSAA_DISABLED
	holder.add_child(vp)
	views.append(vp)
	var scene := kitchen_scene if kitchen_scene else load(Catalog.folder(level_index)+"kitchen.tscn") as PackedScene
	var world := scene.instantiate() as Kitchen
	world.level_rules=Match.rules_for(world.level_rules if kitchen_scene else Catalog.rules(level_index),duration_seconds)
	var source:=Controls.new()
	source.side=i+1
	source.device=device
	world.controls=source
	world.mouse_aim_enabled = i == 0
	world.get_node("World/Cook").cook_number=i+1
	if scenery != null and not split_screen:
		var old_street := world.get_node_or_null("World/Street")
		if is_instance_valid(old_street):
			old_street.get_parent().remove_child(old_street)
			old_street.free()
		var street := scenery.instantiate() as Node3D
		if i == 1:
			for prop: Node3D in street.get_children():
				prop.position.x = -prop.position.x
				prop.rotation.y = -prop.rotation.y
		world.get_node("World").add_child(street)
	vp.add_child(world)
	world.set_physics_process(false)
	world.effects.sound.connect(audio.play)
	kitchens.append(world)
	var hud := HUDScene.instantiate() as HUD
	vp.add_child(hud)
	hud.top.hide()
	hud.bottom.get_node("TimeBadge").hide()
	hud.bottom.get_node("ScoreBadge").hide()
	hud.bottom.get_node("Feedback").hide()
	huds.append(hud)
	presenters.append(Presenter.new())
	if mobile:
		var pad := Pad.new()
		pad.configure(i+1)
		pad.controls=source
		pad.sensitivity=sensitivity
		hud.add_child(pad)
		pads.append(pad)
	vp.size_changed.connect(_frame_side.bind(i),CONNECT_DEFERRED)

func _controller_changed(device: int, connected: bool) -> void:
	for world in kitchens:
		if world.controls.device == device:
			if not connected:
				world.controls.device = -1
				world.controls.flush()
				if phase in [Phase.PLAYING,Phase.COUNTDOWN]:
					toggle_pause()
			return
	if connected:
		for world in kitchens:
			if world.controls.device < 0:
				world.controls.device = device
				world.controls.flush()
				return

func _resize() -> void:
	var header := get_node_or_null("MatchHeader") as Control
	if header:
		header.position=Vector2((size.x-header.size.x)*.5,8)
	for i in views.size():
		var pane_size := panes[i].size
		if pane_size.x > 8:
			views[i].size_2d_override=Vector2i(1280,roundi(1280.0*pane_size.y/pane_size.x))
		_frame_side(i)

func _frame_side(i: int) -> void:
	if i >= kitchens.size() or not is_instance_valid(kitchens[i]):
		return
	var world := kitchens[i]
	var vp := views[i]
	var rect := vp.get_visible_rect()
	if not rect.has_area():
		return
	if split_screen:
		# Two real viewport cameras reuse the campaign's personal camera framing.
		# Keep the authored angle and a fair fixed zoom for both players.
		world.set_view(1, true)
		world.set_zoom(split_zoom)
		world.set_process_unhandled_input(false)
	else:
		# The two seam edges are exactly x=±12.7. Identical camera tilt,
		# projection and scale produce a continuous, symmetrical central street.
		var side := 1.0 if i == 0 else -1.0
		var camera := world.camera
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.rotation_degrees=Vector3(-54,0,0)
		world._overview=Vector3(side*(road_seam-half_view_width*.5),18,18/tan(deg_to_rad(54.0)))
		var span := half_view_width*rect.size.y/maxf(rect.size.x,1.0)
		# Campaign camera applies aspect compensation itself; supply an
		# adjusted authored width so the default road framing stays exact.
		var extra := maxf(1.0,16.0*rect.size.y/(9.0*maxf(1.0,rect.size.x)))
		world._overview_size=span/extra
		world._overview_fov=32.5
		world.set_view(0)
		world.set_zoom(3.0)
		camera.size=span
		camera.position=world._overview
		world.set_process(false)
	var hud := huds[i]
	var logical := hud.get_node("Layout") as Control
	var f := minf(rect.size.x/1280,rect.size.y/720)
	logical.scale=Vector2.ONE*f
	logical.position=Vector2((rect.size.x-1280*f)*.5,0)
	hud.orders.position.y=132/f
	hud.bottom.position.y=rect.size.y/f-91
	# Deferred viewport resize may render before the next HUD tick.
	# Keep the already-visible race panel clear even for auto plates.
	var feedback:Control=hud.bottom.get_node("Feedback")
	hud.players[0].position.x=247 if feedback.visible or (not world.level_rules.auto_plates and world.level_rules.plate_stock>0) else 442
	hud.players[0].get_node("Player").text="P%d"%(i+1)
	if i==1:
		hud.players[0].get_node("Player").add_theme_color_override("font_color",Color("#527da8"))
	hud.get_node("Toast").position.y=160
	_align_race_overlay(i)

# The shared header lives in the main viewport, while each order/feedback
# layer is in a scaled SubViewport. Reserve its *actual* screen height.
func _align_race_overlay(i: int) -> void:
	var header := get_node_or_null("MatchHeader") as Control
	var hud := huds[i]
	var logical := hud.get_node("Layout") as Control
	var ratio: float = panes[i].size.y / maxf(1.0,views[i].get_visible_rect().size.y)
	if header == null or ratio <= .01 or logical.scale.y <= .01: return
	var clearance := (header.position.y + maxf(70.0,header.size.y) + 12.0) / ratio
	var order_y := maxf(132.0,(clearance-logical.position.y)/logical.scale.y)
	if not is_equal_approx(hud.orders.position.y,order_y):hud.orders.position.y=order_y
	# HUD.display animates this toast's y; constrain it below the tickets
	# rather than allowing it to pass under either score chip.
	var toast := hud.get_node("Toast") as Control
	toast.position.y = maxf(toast.position.y, clearance + 58.0/ratio)


func _set_blocked(value: bool) -> void:
	for world in kitchens: Life.pause_world(world,value)
	Life.show_pads(pads,not value)

func restart() -> void:
	_close_menu()
	round_data=Match.new(duration_seconds)
	countdown_ticks=Match.COUNTDOWN*Engine.physics_ticks_per_second
	phase=Phase.COUNTDOWN
	_restart_worlds()
	_set_blocked(true)
	_after_restart_worlds()
	audio.pause(false)
	_update_hud()

# Independent and shared-kitchen local arenas use one lifecycle. Subclasses
# provide only the distinct world ownership, simulation and scoring rules.
func _restart_worlds() -> void:
	for i in kitchens.size():
		kitchens[i].start_shift(false,false)
		if split_screen: _frame_side(i)


func _after_restart_worlds() -> void:
	pass


func _round_elapsed() -> float:
	return kitchens[0].state.elapsed


func _advance_worlds(delta: float) -> bool:
	for world in kitchens:
		world.controls.sample()
		world._step(delta)
		world.refresh_world()
	return kitchens[0].state.phase==Kitchen.State.Phase.FINISHED and kitchens[1].state.phase==Kitchen.State.Phase.FINISHED


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"pause_shift"):
		request_back()
		return
	if phase == Phase.RESULTS and Input.is_action_just_pressed(&"start_shift"):
		restart()
		return
	if phase == Phase.COUNTDOWN:
		countdown_ticks-=1
		timer.text=str(maxi(1,ceili(float(countdown_ticks)/Engine.physics_ticks_per_second)))
		if countdown_ticks<=0:
			phase=Phase.PLAYING
			_set_blocked(false)
		return
	if phase != Phase.PLAYING:
		return
	var delta := round_data.next_step(_round_elapsed())
	if _advance_worlds(delta):
		_finish()
		return
	hud_elapsed+=delta
	if hud_elapsed >= 1.0/30.0:
		hud_elapsed=0
		_update_hud()

func _update_hud() -> void:
	if kitchens.size()!=2:
		return
	for i in 2:
		var world := kitchens[i]
		var view := presenters[i].hud_view(world.state,world.focused,world.shift_paused,false,1,true)
		view.score=""
		view.stars=""
		view.goals=""
		if i==1 and world.state.elapsed<7.0 and world.focused.get(1,&"")==&"":
			view.hints[0]="Arrows   / Use   RShift Dash   . Throw"
		if mobile and ("WASD" in view.hints[0] or "Arrows" in view.hints[0]):
			view.hints[0]=tr("Move to a station and tap Use")
		huds[i].display(view,level_index)
		_align_race_overlay(i)
		huds[i].bottom.get_node("ScoreBadge").hide()
		huds[i].show_race_status(view)
		if i<pads.size():
			pads[i].update_actions(world,1)
		scores[i].text="P%d  %d"%[i+1,world.state.score]
		served_labels[i].text=tr("Served %d") % world.state.served
		if i==0:
			timer.text=view.clock
			timer.modulate=Color("#ff8777") if duration_seconds-world.state.elapsed<=30 else Color.WHITE
	var delta: int = kitchens[0].state.score-kitchens[1].state.score
	lead_label.text=tr("Tied") if delta==0 else "P%d  +%d" % [1 if delta>0 else 2,absi(delta)]
	lead_label.modulate=Color("#fff0c9") if delta>0 else Color("#d4f1ff") if delta<0 else Color.WHITE

func _finish() -> void:
	phase=Phase.RESULTS
	_set_blocked(true)
	_update_hud()
	_settle_round()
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


func _settle_round() -> void:
	round_data.settle(kitchens[0].state,kitchens[1].state,0)

func _attach_menu(next: Control) -> void:
	_close_menu()
	menu=next
	add_child(menu)
	Layout.fit_page(menu)

func _close_menu() -> void:
	if is_instance_valid(exit_prompt):
		exit_prompt.queue_free()
		exit_prompt = null
	Life.dispose(menu)
	menu=null

func toggle_pause() -> void:
	if phase==Phase.RESULTS:
		return
	if phase==Phase.PAUSED:
		phase=previous_phase
		_close_menu()
		_set_blocked(phase!=Phase.PLAYING)
		audio.pause(false)
		return
	previous_phase=phase
	phase=Phase.PAUSED
	_set_blocked(true)
	audio.pause(true)
	var page:=PauseMenu.instantiate()
	_attach_menu(page)
	page.configure(audio,false,false,false)
	page.get_node("Dialog/Map").text=tr("Arena")
	page.get_node("Dialog/View").hide()
	page.get_node("Dialog/ViewLabel").hide()
	page.get_node("Dialog/Primary").pressed.connect(toggle_pause)
	page.get_node("Dialog/Secondary").pressed.connect(restart)
	page.get_node("Dialog/Map").pressed.connect(_confirm_exit)
	page.get_node("Dialog/Leave").pressed.connect(_confirm_exit)

func _confirm_exit() -> void:
	if is_instance_valid(exit_prompt):
		return
	var prompt:=Prompt.new()
	exit_prompt=prompt
	add_child(prompt)
	prompt.configure(tr("Arena"),tr("Discard this round and return to the world map?"),tr("Arena"),tr("Back"),true)
	prompt.confirmed.connect(back_requested.emit)
	prompt.canceled.connect(func():
		prompt.queue_free()
		exit_prompt=null
	)
	prompt.open()

func request_back() -> void:
	if is_instance_valid(exit_prompt):
		exit_prompt.queue_free()
		exit_prompt=null
		return
	if phase==Phase.RESULTS:
		back_requested.emit()
	else:
		toggle_pause()

func suspend_for_background() -> void:
	if phase in [Phase.PLAYING,Phase.COUNTDOWN]:
		toggle_pause()

func resume_from_background() -> void:
	pass

func _exit_tree() -> void:
	if is_instance_valid(audio):
		audio.end()
