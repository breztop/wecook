extends Control

const Catalog := preload("res://levels/catalog.gd")
const Order := preload("res://levels/world_order.gd")
const Layout := preload("res://ui/map_layout.gd")
const Progress := preload("res://game/campaign_progress.gd")
const Saves := preload("res://game/save_policy.gd")
const PARK_SECONDS := 0.35
const PARK_RADIUS := 2.0
const ARENA_DURATIONS := [300,600,900]
signal start_requested(local_co_op: bool)
signal practice_requested
signal level_requested(index: int)
signal cancelled
signal gate_opened(index: int)

@onready var details: Label = $Briefing/Details
@onready var record: Label = $Briefing/Record
@onready var route := $Route
@onready var preview := $Briefing/Preview
var _parked_seconds := 0.0
var progress := Progress.new()
var guest := false
var testing := false
var mobile := false
var sensitivity := 1
var selected := -1
var controls := preload("res://game/local_input.gd").new()
var valid := false
var status := ""


const District := preload("district.gd")
signal travel(id: StringName)
signal visit(index: int)
var district := &"adventure"
const Session := preload("res://network/network_session.gd")
var room: Session
var players := 2:
	get:
		return room.members.size() if room else players
var start_stop := 0
# Only the host (or local player) changes the match duration. The selected
# stop + this value are consumed together when the host enters the match.
var arena_duration := 300
@onready var picker := OptionButton.new()
var duration_picker: OptionButton


func _ready() -> void:
	$Total.position.x = 750
	$Total.size.x = 250
	$Total.add_theme_font_size_override("font_size", 22)
	picker.name = "WorldPicker"
	picker.add_theme_constant_override("icon_max_width",32)
	picker.add_theme_font_size_override("font_size",19)
	picker.position = Vector2(1010,20)
	picker.size = Vector2(245,58)
	picker.disabled = guest
	for i in District.IDS.size():
		var icon: Texture2D = [preload("res://assets/ui/icons/star.svg"),
			preload("res://assets/ui/icons/burger.svg"),
			preload("res://assets/ui/icons/fish_sashimi.svg")][i]
		picker.add_icon_item(icon, tr(District.TITLES[i]) + ("  ·  1P" if i == 2 and testing and Saves.testing() else ("  ·  2P" if i != 1 else "  ·  1–4P")))
		picker.get_popup().set_item_icon_max_width(i,32)
		picker.set_item_disabled(i, i != 1 and players > 2)
	picker.select(District.IDS.find(district))
	picker.item_selected.connect(func(i):
		picker.select(District.IDS.find(district))
		travel.emit(District.IDS[i])
	)
	add_child(picker)
	if district == &"arena":
		_configure_arena_duration()
	controls.install_actions()
	$Briefing/Previous.pressed.connect(func(): park(selected-1))
	$Briefing/Next.pressed.connect(func(): park(selected+1))
	$Back.pressed.connect(cancelled.emit)
	$Overview.pressed.connect(_toggle)
	$Reset.visible = not guest
	$Reset.pressed.connect(func(): park(_saved_stop() if district == &"adventure" else 0))
	$Briefing/CoOp.visible = not testing
	$Briefing/Solo.visible = testing
	$Briefing/Practice.visible = testing
	$Briefing/CoOp.pressed.connect(_enter)
	$Briefing/Solo.pressed.connect(_enter)
	$Briefing/Practice.pressed.connect(_practice)
	if district == &"adventure" and (testing or (progress.all_levels and not guest)):
		var list := OptionButton.new()
		list.name = "LevelPicker"
		list.position = Vector2(510, 22)
		list.size = Vector2(224, 56)
		for id in Order.IDS:
			list.add_item(tr(Catalog.NAMES[id]))
		list.select(_saved_stop())
		list.item_selected.connect(park)
		add_child(list)
	if mobile and not guest:
		var pad := preload("res://ui/touch_pad.gd").new()
		pad.sensitivity = sensitivity
		pad.movement_only = true
		add_child(pad)
	route.remote = guest
	if district == &"adventure":
		route.refresh(progress)
		park(_saved_stop())
	else:
		park(start_stop)


func _configure_arena_duration() -> void:
	duration_picker = OptionButton.new()
	duration_picker.name = "MatchLength"
	duration_picker.add_theme_font_size_override("font_size",22)
	duration_picker.position = Vector2(220,340)
	duration_picker.size = Vector2(188,52)
	duration_picker.focus_mode = Control.FOCUS_NONE
	duration_picker.disabled = guest
	duration_picker.visible = not guest
	for seconds in ARENA_DURATIONS:
		duration_picker.add_item(tr("%d min") % int(seconds/60),seconds)
	var index := ARENA_DURATIONS.find(arena_duration)
	if index < 0:
		index = 0
		arena_duration = ARENA_DURATIONS[0]
	duration_picker.select(index)
	duration_picker.item_selected.connect(func(i): arena_duration = duration_picker.get_item_id(i))
	$Briefing.add_child(duration_picker)
	if not guest:
		record.position = Vector2(16,340)
		record.size = Vector2(196,52)


func _saved_stop() -> int:
	return maxi(0, Order.stop_for_id(progress.last))


func _preview_id() -> int:
	return Order.level_id(selected) if district == &"adventure" else selected


func _update_briefing() -> void:
	$Briefing.visible = selected >= 0 and not route.overview
	if route.overview or preview.index != _preview_id():
		_parked_seconds = 0.0
		preview.show_level(-1)


func _update_parked_preview(delta: float) -> void:
	# Check the displayed van after local driving or guest interpolation.
	if district == &"restaurant":
		return
	if (selected < 0 or route.overview or route.reveal >= 0
			or not route.vehicle.velocity.is_zero_approx()
			or route.target.distance_to(route.stop(selected)) > PARK_RADIUS
			or (guest and snapshots.is_empty())):
		_parked_seconds = 0.0
		preview.show_level(-1)
		return
	_parked_seconds += delta
	if _parked_seconds >= PARK_SECONDS and preview.index != _preview_id():
		if district == &"arena":
			preview.show_arena(selected)
		else:
			preview.show_level(_preview_id())


func _nearest_stop() -> int:
	var nearest := -1
	var distance := PARK_RADIUS
	for i in _count():
		var d: float = route.target.distance_to(route.stop(i))
		if d < distance:
			distance = d
			nearest = i
	return nearest


func _toggle() -> void:
	route.overview = not route.overview
	_update_briefing()
	if not route.overview and district != &"adventure":
		select_level(selected)
	$Overview.text = "Back" if route.overview else "Map"


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		get_viewport().set_input_as_handled()
		_toggle()


func park(i: int) -> void:
	if i not in range(_count()):
		return
	select_level(i)
	route.park(i)


func _count() -> int:
	if district == &"adventure":
		return Order.IDS.size()
	return District.ARENA_STOPS.size() if district == &"arena" else District.SHOPS.size()


func can_start() -> bool:
	if testing and district == &"arena" and (not Saves.testing() or selected != 0):
		return false
	return room.can_start(district, testing) if room else Session.supports_players(district, players, testing)


func refresh_room() -> void:
	status = room.roster_title() if room else ""
	for i in District.IDS.size():
		picker.set_item_disabled(i, i != 1 and players > 2)
	select_level(selected)


func select_level(i: int) -> void:
	if i < -1 or i >= _count():
		return
	selected = i
	$Briefing/Previous.visible = i >= Order.DISPLAY_GROUPS[0]-1
	$Briefing/Next.visible = i >= Order.DISPLAY_GROUPS[0]-1
	$Briefing/Previous.disabled = guest or i <= Order.DISPLAY_GROUPS[0]-1
	$Briefing/Next.disabled = guest or i >= _count()-1
	$Briefing.size.y = 564 if i >= Order.DISPLAY_GROUPS[0]-1 else 500
	if i >= 0 and has_node("LevelPicker"):
		$LevelPicker.select(i)
	route.focus = i
	_update_briefing()
	$Briefing/Split.hide()
	if i < 0:
		return
	if district != &"adventure":
		var arena := district == &"arena"
		$Briefing/Name.text = "%02d   %s" % [i+1,tr(District.ARENA_NAMES[i])] if arena else tr(District.SHOPS[i])
		$Briefing/Previous.visible = true
		$Briefing/Next.visible = true
		$Briefing/Previous.disabled = guest or i == 0
		$Briefing/Next.disabled = guest or i == _count()-1
		$Briefing.size.y = 564
		if not arena:
			preview.show_restaurant(i)
		details.text = tr(["Separate kitchens","Shared kitchens · Interference"][i]) if arena else tr(District.Tutorial.brief(i))
		var solo_duel := arena and i == 0 and testing and Saves.testing() and players == 1 and not guest
		record.text = tr("Host chooses duration" if guest else "Match length") if arena else "1–4P"
		$Briefing/Solo.visible = solo_duel
		$Briefing/Solo.text = tr("Play solo")
		$Briefing/Solo.disabled = not solo_duel
		$Briefing/Practice.hide()
		$Briefing/CoOp.visible = not solo_duel
		var supported := can_start()
		$Briefing/CoOp.disabled = guest or not supported
		$Briefing/CoOp.text = tr("Waiting for host" if guest else ("Enter kitchen" if supported else "Requires 2 players"))
		return
	$Briefing/Name.text = "%02d   %s" % [i + 1, tr(Catalog.NAMES[Order.level_id(i)])]
	var rules = Catalog.rules(Order.level_id(i))
	valid = rules != null and rules.validation_error().is_empty()
	if valid and not testing:
		rules = rules.resolved(2)
		valid = rules.validation_error().is_empty()
	if valid and Order.tutorial(Order.level_id(i)):
		details.text = tr("50s · Training") + "\n" + tr(["Wash and reuse plates", "Boil pasta and make sauce", "Throw and fry potatoes"][Order.TUTORIAL_IDS.find(Order.level_id(i))])
	elif valid:
		var s: Vector3i = rules.star_scores
		details.text = "★ %d    ★★ %d    ★★★ %d" % [s.x, s.y, s.z]
	else:
		details.text = "Level configuration error."
	record.text = tr("Completed" if progress.stars_at(i) > 0 else "Training") if Order.tutorial(Order.level_id(i)) else tr("Best   %d") % progress.scores_at(i) + "    " + "★".repeat(progress.stars_at(i))
	var physical := Order.physical_stop(i)
	if not progress.available_stop(i) and valid and physical >= 0 and physical < 10 and physical % 2 == 0:
		var g := physical / 2 - 1
		record.text = (
			tr("Drive onto the switch")
			if progress.can_open(g)
			else tr("Need %d more stars") % maxi(0, Progress.COST[g] - progress.total())
		)
		if progress.gate_missing_stop(g) >= 0:
			record.text = tr("Clear %02d") % (progress.gate_missing_stop(g)+1)
	elif physical >= 10 and not progress.available_stop(i) and valid:
		record.text = tr("Clear %02d") % (progress.missing_stop(i) + 1)
	elif not progress.available_stop(i) and valid:
		record.text = (
			tr("Clear %02d") % i
			if progress.stars_at(i - 1) == 0
			else tr("Need %d more stars") % (Progress.COST[4] - progress.total())
		)
	var supported := can_start()
	$Briefing/CoOp.disabled = guest or not valid or not progress.available_stop(i) or not supported
	$Briefing/CoOp.text = (
		"Waiting for host" if guest else ("Requires 2 players" if not supported else ("Enter kitchen" if progress.available_stop(i) else "Locked"))
	)
	$Briefing/Solo.disabled = not valid
	$Briefing/Practice.disabled = not valid


func _enter() -> void:
	if not can_start():
		return
	if district != &"adventure":
		if selected >= 0 and not guest and not route.overview:
			visit.emit(selected)
		return
	if (
		selected >= 0
		and not guest
		and valid
		and route.reveal < 0
		and not route.overview
		and progress.available_stop(selected)
	):
		level_requested.emit(Order.level_id(selected))
		start_requested.emit(not testing)


func _practice() -> void:
	if district != &"adventure":
		return
	if testing and selected >= 0 and valid and not route.overview:
		level_requested.emit(Order.level_id(selected))
		practice_requested.emit()


func open_gate(g: int) -> void:
	progress.gates |= 1 << g
	route.refresh(progress, g)
	if not guest:
		progress.save()
		gate_opened.emit(g)


func _physics_process(delta: float) -> void:
	$Total.text = "%s   ★ %02d / %d" % [status, progress.total(), (Order.IDS.size()-Order.TUTORIAL_IDS.size())*3]
	if district != &"adventure":
		$Total.text = status
	if guest:
		$Hint.text = "Waiting for host"
	elif district == &"adventure" and selected >= Order.DISPLAY_GROUPS[0] and not route.overview:
		var group := Progress.display_group_of(selected)
		$Hint.text = "%s   %02d – %02d" % [tr(Progress.GROUP_NAMES[group]), Order.DISPLAY_GROUPS[group] + 1, Order.DISPLAY_GROUPS[group + 1]]
	elif route.overview or selected >= 0:
		$Hint.text = "Duo · Keyboard" if mobile and not testing and status.is_empty() and not route.overview else ""
	else:
		$Hint.text = "Drive to a flag"
	if guest:
		return
	if route.overview or route.reveal >= 0:
		route.previous = route.target
		route.vehicle.velocity = Vector3.ZERO
		return
	route.drive(controls.movement(1, false), delta, progress.gates)
	var p: Vector3 = route.target
	for g in (4 if district == &"adventure" else 0):
		if progress.gates & (1 << g) or p.distance_to(Layout.pad(g)) > 2.3:
			continue
		if progress.can_open(g):
			$Hint.text = "Drive onto the switch"
			if p.distance_to(Layout.pad(g)) < 1.15:
				open_gate(g)
		else:
			$Hint.text = (
				tr("Clear %02d") % (progress.gate_missing_stop(g)+1)
				if progress.gate_missing_stop(g) >= 0
				else tr("Need %d more stars") % (Progress.COST[g] - progress.total())
			)
	if selected >= 0 and p.distance_to(route.stop(selected)) > 2.5:
		select_level(-1)
	if selected < 0:
		var arrived := _nearest_stop()
		if arrived >= 0:
			select_level(arrived)
	if Input.is_action_just_pressed("start_shift") or Input.is_action_just_pressed("use_station"):
		_enter()
	elif Input.is_action_just_pressed("practice_shift"):
		_practice()


# Play host time, independent of packet arrival intervals. Only observers buffer.
var snapshots: Array[PackedFloat32Array] = []
var playback_ms := 0.0
var delay_ms := 250.0


func receive_drive(d: PackedFloat32Array) -> void:
	if snapshots.is_empty() or d[9] != snapshots[-1][9]:
		snapshots.clear()
		playback_ms = d[8] - delay_ms
		route.heading = d[4]
		route.target = Vector3(d[2], 0, d[3])
		route.van.position = route.target + Vector3.UP * .08
		route.van.rotation.y = d[4]
		route.vehicle.velocity = Vector3.ZERO
		if selected != int(d[5]):
			select_level(int(d[5]))
		route._camera(1.0)
	elif d[8] <= snapshots[-1][8]:
		return
	elif playback_ms >= snapshots[-1][8]:
		delay_ms = minf(500, delay_ms + 50)
	else:
		delay_ms = maxf(250, delay_ms - .5)
	snapshots.append(d)


func _process(delta: float) -> void:
	if not snapshots.is_empty():
		_interpolate_drive(delta)
	_update_parked_preview(delta)


func _interpolate_drive(delta: float) -> void:
	var latest := snapshots[-1][8]
	var rate := clampf(1 + (latest - playback_ms - delay_ms + 33) * .001, .9, 1.1)
	playback_ms = clampf(playback_ms + delta * 1000 * rate, latest - 500, latest + 100)
	while snapshots.size() > 1 and snapshots[1][8] <= playback_ms:
		snapshots.pop_front()
	var a := snapshots[0]
	var b := snapshots[mini(1, snapshots.size()-1)]
	var t := clampf((playback_ms - a[8]) / maxf(1, b[8] - a[8]), 0, 1)
	var from := Vector3(a[2], 0, a[3])
	var to := Vector3(b[2], 0, b[3])
	route.vehicle.velocity = Vector3(a[6], 0, a[7]).lerp(Vector3(b[6], 0, b[7]), t)
	route.target = from.lerp(to, t) + route.vehicle.velocity * maxf(0, playback_ms - latest) * .001
	if playback_ms >= latest + 100:
		route.vehicle.velocity = Vector3.ZERO
	route.heading = lerp_angle(a[4], b[4], t)
	if selected != int(a[5]):
		select_level(int(a[5]))
