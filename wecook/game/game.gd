extends Node

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Controls := preload("res://game/local_input.gd")
const Record := preload("res://game/kitchen_record.gd")
const Presenter := preload("res://ui/kitchen_presenter.gd")
const Home := preload("res://ui/home.gd")
const HUD := preload("res://ui/kitchen_hud.gd")
const PauseMenu := preload("res://ui/pause_menu.gd")
const PracticeResult := preload("res://ui/practice_result.gd")
const ShiftResult := preload("res://ui/shift_result.gd")

const HOME_SCENE := preload("res://ui/home.tscn")
const HUD_SCENE := preload("res://ui/gameplay_hud.tscn")
const PAUSE_SCENE := preload("res://ui/pause_menu.tscn")
const PRACTICE_RESULT_SCENE := preload("res://ui/practice_result.tscn")
const SHIFT_RESULT_SCENE := preload("res://ui/shift_result.tscn")

@export var level_rules: Kitchen.State.Rules = preload("res://levels/level_01/level_01.tres")
@export var record_path := "user://level_01.cfg"

var kitchen: Kitchen
var page: Control
var hud: HUD
var records: Record
var _presenter := Presenter.new()

@onready var interface: CanvasLayer = $Interface


func _ready() -> void:
	Controls.new().install_actions()
	records = Record.new(record_path)
	if records.load_from_disk() != OK:
		push_warning("Could not load the local level record.")
	_show_home()


func _physics_process(_delta: float) -> void:
	if kitchen == null:
		if Input.is_action_just_pressed(&"practice_shift"):
			_start_practice()
		elif Input.is_action_just_pressed(&"start_shift") or Input.is_action_just_pressed(&"restart_shift"):
			_start_solo()
		return
	if Input.is_action_just_pressed(&"restart_shift"):
		_restart()
	elif kitchen.state.phase == Kitchen.State.Phase.FINISHED:
		if Input.is_action_just_pressed(&"start_shift"):
			_start_shift(kitchen.co_op)
	elif Input.is_action_just_pressed(&"pause_shift"):
		if kitchen.shift_paused:
			_resume()
		else:
			_pause()


func _process(_delta: float) -> void:
	if kitchen != null and not kitchen.shift_paused and kitchen.state.phase == Kitchen.State.Phase.RUNNING:
		_refresh_hud()


func _show_home() -> void:
	_set_page(null)
	if kitchen != null:
		_remove(kitchen)
		_remove(hud)
		kitchen = null
		hud = null

	var home: Home = HOME_SCENE.instantiate()
	_set_page(home)
	var error := level_rules.validation_error() if level_rules != null else "Assign a level resource."
	if not error.is_empty():
		home.show_configuration_error(error)
		set_physics_process(false)
		return
	home.display(_presenter.briefing(level_rules), _presenter.best_scores(records))
	home.start_requested.connect(_start_shift)
	home.practice_requested.connect(_start_practice)


func _start_solo() -> void:
	_start_shift(false)


func _start_shift(local_co_op: bool) -> void:
	_begin(local_co_op, false)


func _start_practice() -> void:
	_begin(false, true)


func _restart() -> void:
	_begin(kitchen.co_op, kitchen.state.practice)


func _begin(local_co_op: bool, practice: bool) -> void:
	_set_page(null)
	if kitchen == null:
		var scene := load("res://levels/level_01/kitchen.tscn") as PackedScene
		kitchen = scene.instantiate()
		kitchen.level_rules = level_rules
		add_child(kitchen)
		kitchen.shift_finished.connect(_show_result)

		hud = HUD_SCENE.instantiate()
		interface.add_child(hud)

	kitchen.start_shift(local_co_op, practice)
	_refresh_hud()


func _pause() -> void:
	kitchen.set_shift_paused(true)
	_refresh_hud()
	var menu: PauseMenu = PAUSE_SCENE.instantiate()
	menu.resume_requested.connect(_resume)
	menu.restart_requested.connect(_restart)
	_set_page(menu)


func _resume() -> void:
	kitchen.set_shift_paused(false)
	_set_page(null)
	_refresh_hud()


func _show_result() -> void:
	_refresh_hud()
	if kitchen.state.practice:
		var result: PracticeResult = PRACTICE_RESULT_SCENE.instantiate()
		result.start_requested.connect(_start_solo)
		result.home_requested.connect(_show_home)
		_set_page(result)
		return

	var state := kitchen.state
	if records.save_result(state, kitchen.co_op) != OK:
		push_warning("Could not save the local level record.")
	var result: ShiftResult = SHIFT_RESULT_SCENE.instantiate()
	result.restart_requested.connect(_restart)
	result.home_requested.connect(_show_home)
	_set_page(result)
	result.display(_presenter.shift_title(state), _presenter.shift_summary(state, records.score(kitchen.co_op)))


func _set_page(next: Control) -> void:
	if page != null:
		_remove(page)
	page = next
	if page != null:
		interface.add_child(page)


func _refresh_hud() -> void:
	hud.display(_presenter.hud_view(kitchen.state, kitchen.focused, kitchen.shift_paused, kitchen.co_op))


func _remove(node: Node) -> void:
	node.get_parent().remove_child(node)
	node.queue_free()
