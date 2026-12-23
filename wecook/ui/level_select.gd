extends Control

const Catalog := preload("res://levels/catalog.gd")
const Layout := preload("res://ui/map_layout.gd")
const Progress := preload("res://game/campaign_progress.gd")
signal start_requested(local_co_op: bool)
signal practice_requested
signal level_requested(index: int)
signal cancelled
signal gate_opened(index: int)

@onready var details: Label = $Briefing/Details
@onready var record: Label = $Briefing/Record
@onready var route := $Route
var progress := Progress.new()
var guest := false
var testing := false
var mobile := false
var sensitivity := 1
var selected := -1
var controls := preload("res://game/local_input.gd").new()
var valid := false
var status := ""


func _ready() -> void:
	controls.install_actions()
	$Briefing/Previous.pressed.connect(func(): select_level(selected-1))
	$Briefing/Next.pressed.connect(func(): select_level(selected+1))
	$Back.pressed.connect(cancelled.emit)
	$Overview.pressed.connect(_toggle)
	$Reset.visible = not guest
	$Reset.pressed.connect(func(): park(progress.last))
	$Briefing/CoOp.visible = not testing
	$Briefing/Solo.visible = testing
	$Briefing/Practice.visible = testing
	$Briefing/CoOp.pressed.connect(_enter)
	$Briefing/Solo.pressed.connect(_enter)
	$Briefing/Practice.pressed.connect(_practice)
	if testing or (progress.all_levels and not guest):
		var list := OptionButton.new()
		list.name = "LevelPicker"
		list.position = Vector2(510, 22)
		list.size = Vector2(310, 56)
		for title in Catalog.NAMES:
			list.add_item(tr(title))
		list.select(progress.last)
		list.item_selected.connect(park)
		add_child(list)
	if mobile and not guest:
		var pad := preload("res://ui/touch_pad.gd").new()
		pad.sensitivity = sensitivity
		pad.movement_only = true
		add_child(pad)
	route.refresh(progress)
	park(progress.last)


func _update_briefing() -> void:
	$Briefing.visible = selected >= 0 and not route.overview
	$Briefing/Preview.show_level(selected if $Briefing.visible else -1)


func _toggle() -> void:
	route.overview = not route.overview
	_update_briefing()
	$Overview.text = "Back" if route.overview else "Map"


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		get_viewport().set_input_as_handled()
		_toggle()


func park(i: int) -> void:
	route.focus = mini(i, 9)
	route.park(mini(i, 9))
	select_level(i)


func select_level(i: int) -> void:
	selected = i
	$Briefing/Previous.visible = i >= 9
	$Briefing/Next.visible = i >= 9
	$Briefing/Previous.disabled = guest or i <= 9
	$Briefing/Next.disabled = guest or i >= Catalog.NAMES.size()-1
	$Briefing.size.y = 564 if i >= 9 else 500
	if i >= 0 and has_node("LevelPicker"):
		$LevelPicker.select(i)
	route.focus = mini(i, 9)
	_update_briefing()
	if i < 0:
		return
	$Briefing/Name.text = "%02d   %s" % [i + 1, tr(Catalog.NAMES[i])]
	var rules = Catalog.rules(i)
	valid = rules != null and rules.validation_error().is_empty()
	if valid and not testing:
		rules = rules.resolved(2)
		valid = rules.validation_error().is_empty()
	if valid:
		var s: Vector3i = rules.star_scores
		details.text = "★ %d    ★★ %d    ★★★ %d" % [s.x, s.y, s.z]
	else:
		details.text = "Level configuration error."
	record.text = tr("Best   %d") % progress.scores[i] + "    " + "★".repeat(progress.stars[i])
	if not progress.available(i) and valid and i < 10 and i % 2 == 0:
		var g := i / 2 - 1
		record.text = (
			tr("Drive onto the switch")
			if progress.can_open(g)
			else tr("Need %d more stars") % maxi(0, Progress.COST[g] - progress.total())
		)
		if not progress.stars[i - 1]:
			record.text = tr("Clear %02d") % i
	elif not progress.available(i) and valid:
		record.text = (
			tr("Clear %02d") % i
			if progress.stars[i - 1] == 0
			else tr("Need %d more stars") % (Progress.COST[4] - progress.total())
		)
	$Briefing/CoOp.disabled = guest or not valid or not progress.available(i)
	$Briefing/CoOp.text = (
		"Waiting for host" if guest else ("Enter kitchen" if progress.available(i) else "Locked")
	)
	$Briefing/Solo.disabled = not valid
	$Briefing/Practice.disabled = not valid


func _enter() -> void:
	if (
		selected >= 0
		and not guest
		and valid
		and route.reveal < 0
		and not route.overview
		and progress.available(selected)
	):
		level_requested.emit(selected)
		start_requested.emit(not testing)


func _practice() -> void:
	if testing and selected >= 0 and valid and not route.overview:
		level_requested.emit(selected)
		practice_requested.emit()


func open_gate(g: int) -> void:
	progress.gates |= 1 << g
	route.refresh(progress, g)
	if not guest:
		progress.save()
		gate_opened.emit(g)


func _physics_process(delta: float) -> void:
	$Total.text = "%s   ★ %02d / %d" % [status, progress.total(), Catalog.NAMES.size()*3]
	if guest:
		$Hint.text = "Waiting for host"
	elif route.overview or selected >= 0:
		$Hint.text = "Duo · Keyboard" if mobile and not testing and status.is_empty() and not route.overview else ""
	else:
		$Hint.text = "Drive to a flag"
	if guest or route.overview or route.reveal >= 0:
		return
	route.drive(controls.movement(1, false), delta, progress.gates)
	var p: Vector3 = route.target
	for g in 4:
		if progress.gates & (1 << g) or p.distance_to(Layout.pad(g)) > 2.3:
			continue
		if progress.can_open(g):
			$Hint.text = "Drive onto the switch"
			if p.distance_to(Layout.pad(g)) < 1.15:
				open_gate(g)
		else:
			$Hint.text = (
				tr("Clear %02d") % (g * 2 + 2)
				if not progress.stars[g * 2 + 1]
				else tr("Need %d more stars") % (Progress.COST[g] - progress.total())
			)
	if selected >= 0 and p.distance_to(Layout.stop(mini(selected, 9))) > 2.5:
		select_level(-1)
	if selected < 0:
		for i in 10:
			if p.distance_to(Layout.stop(i)) < 2:
				select_level(maxi(i, progress.last) if i == 9 else i)
				break
	if Input.is_action_just_pressed("start_shift") or Input.is_action_just_pressed("use_station"):
		_enter()
	elif Input.is_action_just_pressed("practice_shift"):
		_practice()
