extends "res://modes/versus/versus_session.gd"

const Arena := preload("res://modes/versus/arena_catalog.gd")
const PanelPage := preload("res://modes/versus/versus_panel.gd")
const ScoreBar := preload("res://modes/versus/versus_hud.gd")
var score_bar: ScoreBar


func _init() -> void:
	title = "1v1 Duel"
	online_title = "Online 1v1"
	lan_title = "LAN 1v1"
	help = "Same orders, separate kitchens. Score the most points."
	directory = "wecook-1v1"
	version = 3 # New paired north service counter: reject earlier race layouts, same wire schema.
	hello_suffix = PackedByteArray([version])
	entry_level = 0
	kitchen_scene_path = Arena.SCENES[0]
	team_size = 1
	room_controls = false
	custom_result = true
	independent_local = true


func bind_ui(owner: Node) -> void:
	super.bind_ui(owner)
	room_opened.connect(_panel)
	countdown_changed.connect(_countdown_page)


func setup_hud() -> void:
	score_bar = ScoreBar.new()
	score_bar.setup(game.hud, session.local_actor())


func update_hud(view) -> void:
	game.hud.bottom.get_node("ScoreBadge").hide()
	game.hud.bottom.get_node("Feedback").hide()
	score_bar.display(view, opponent_score, duration_seconds, opponent_served)
	if game.lan.mode.id==&"versus":
		game.hud.show_race_status(view)


func _panel(results := false) -> void:
	game.kitchen.show()
	game.kitchen.camera.make_current()
	game.kitchen.set_view(1)
	game.hud.hide()
	var panel := PanelPage.new()
	panel.setup(self, results)
	panel.leave.connect(game._show_home)
	panel.back_to_room.connect(_panel)
	game._set_page(panel)


func _countdown_page(seconds: int) -> void:
	if not game.page is PanelPage or not game.page.number:
		score_bar.reset()
		var panel := PanelPage.new()
		panel.show_countdown(seconds)
		game._set_page(panel)
	else:
		game.page.show_countdown(seconds)


func show_result() -> void:
	_panel(true)


func configure_menu(menu: Control) -> void:
	menu.get_node("Dialog/Room").hide()
	menu.get_node("Dialog/Primary").size.x = 384
	menu.get_node("Dialog/Leave").text = "Forfeit"


func handles_page(page: Control) -> bool:
	return page is PanelPage


func back() -> void:
	if game.page.ready_button:
		game._confirm_leave()


func leave_prompt() -> String:
	return "Forfeit this duel?" if phase == Phase.PLAYING else super.leave_prompt()


func leave() -> void:
	if phase == Phase.PLAYING:
		forfeit()
	else:
		super.leave()
