extends Control

const Catalog := preload("res://levels/catalog.gd")
const WorldOrder := preload("res://levels/world_order.gd")

const Widgets := preload("res://ui/hud_widgets.gd")
const CARD := preload("res://ui/order_card.tscn")
const LIMIT := preload("res://kitchen/rules/kitchen_level.gd").DISPLAY_ORDER_LIMIT


class TicketView:
	var key: int
	var title: String
	var ingredients: String
	var components: int
	var remaining: String
	var timed := true
	var fraction := 1.0
	var urgent := false
	var can_serve := false


class View:
	var clock: String
	var clock_urgent := false
	var score: String
	var stars: String
	var tickets: Array[TicketView] = []
	var empty_orders: String
	var goals: String
	var missed: int
	var served: int
	var streak: int
	var finished: bool
	var elapsed: float
	var coach: String
	var lesson_tip := ""
	var race_status := ""
	var race_font_max := 24
	var race_urgent := false
	var held: Array[String] = []
	var ingredients: Array[Array] = []
	var icons: Array[Texture2D] = []
	var preview_icons: Array[bool] = []
	var hints: Array[String] = []


var cards: Array[Panel] = []
var players: Array[Panel] = []
var player_ids: Array[int] = [1, 2]
var campaign_badges := true
var _missed := 0
var _served := 0
var _feedback_until := 0.0
var _score := 0
var _shown := 0.0
var _last := -1.0
var _keys: Array[Vector3i] = []
var _ghosts: Array[Panel] = []
@onready var bubble: Panel = $Layout/Bottom/ScoreBadge/Goal
var bubble_timer := Timer.new()
var _level := -1
var _race_text := ""
var _race_font_max:=24
@onready var top := $Layout/Top
@onready var orders := $Layout/Orders
@onready var _lesson_home: Vector2 = $Layout/LessonCoach.position
@onready var empty := $Layout/Orders/Empty
@onready var bottom := $Layout/Bottom


func _ready() -> void:
	get_viewport().size_changed.connect(_safe_layout)
	_safe_layout()
	bubble_timer.one_shot = true
	add_child(bubble_timer)
	bubble_timer.timeout.connect(bubble.hide)
	if campaign_badges:
		for index in LIMIT:
			var card := CARD.instantiate() as Panel
			card.hide()
			orders.add_child(card)
			card.position.x = 216 * index
			cards.append(card)
	else:
		empty.hide()
		bottom.get_node("ScoreBadge").hide()
		bottom.get_node("TimeBadge").hide()
		bottom.get_node("Feedback").hide()
	var first: Panel = bottom.get_node("PlayerStatus")
	first.configure_actor(player_ids[0])
	players.append(first)
	var factor := 1.0 if player_ids.size() <= 2 else 780.0 / (399.0 * player_ids.size() - 17.0)
	for i in range(1, player_ids.size()):
		var card := Widgets.player_card(bottom, player_ids[i])
		card.hide()
		players.append(card)
	for i in players.size():
		players[i].position = Vector2(247 + i * 399 * factor, 70 * (1 - factor))
		players[i].scale = Vector2.ONE * factor


func mobile_layout(actor: int, online: bool) -> void:
	# Leave the bottom corners clear for thumbs.
	top.get_node("LevelBadge").hide()
	bottom.get_node("ScoreBadge").position = Vector2(867, -619)
	bottom.get_node("ScoreBadge").scale = Vector2(0.76, 0.76)
	bubble.position.y = 78
	$Layout/Bottom/TimeBadge.position = Vector2(1046, -619)
	$Layout/Bottom/TimeBadge.scale = Vector2.ONE * 0.76
	top.get_node("Pause").position.x = 332
	top.get_node("Pause").size.x = 58
	top.get_node("Pause").add_theme_font_size_override("font_size", 17)
	top.get_node("Link").size.x = 340
	top.position.x = 878
	var local := players[actor - 1]
	local.get_node("HeldItem").add_theme_font_size_override("font_size", 19)
	local.get_node("InteractionHint").add_theme_font_size_override("font_size", 17)
	if online:
		local.position.x = 247
		var partner := players[2 - actor]
		partner.position.x = 646
		partner.modulate.a = 0.76
		partner.get_node("InteractionHint").hide()
		partner.get_node("HeldItem").position.y = 22
		partner.get_node("HeldItem").add_theme_font_size_override("font_size", 18)


func _safe_layout() -> void:
	if not is_inside_tree():
		return
	var safe := preload("res://ui/screen_layout.gd").safe_rect(self)
	if safe.has_area():
		$Layout.scale = Vector2.ONE * minf(safe.size.x / 1280, safe.size.y / 720)
		$Layout.position = safe.get_center() - $Layout.scale * Vector2(640, 360)


func display(view: View, level := 0, connection := "") -> void:
	var lesson := $Layout/LessonCoach
	lesson.visible = not view.lesson_tip.is_empty()
	if lesson.visible and lesson.get_node("Text").text != view.lesson_tip:
		lesson.get_node("Text").text = view.lesson_tip
	for i in players.size():
		var panel := players[i]
		panel.visible = i < view.held.size()
		if panel.visible:
			panel.call("display_status", view.held[i], view.hints[i], view.icons[i], view.preview_icons[i], view.ingredients[i])

	if not campaign_badges: return
	if _level != level:
		_level = level
		top.get_node("LevelBadge/Level").text = "%02d" % WorldOrder.display_number(level)
		top.get_node("LevelBadge/Shift").text = tr(Catalog.NAMES[level])
	top.get_node("Link").text = connection
	bottom.get_node("TimeBadge/Time").text = view.clock
	bottom.get_node("TimeBadge/Time").modulate = Color("#ff786b") if view.clock_urgent else Color.WHITE
	var reset := _last < 0 or view.elapsed < _last
	var dt := maxf(0.0, view.elapsed - _last)
	if reset:
		_keys.clear()
		_feedback_until = 0
		_shown = 0
		_score = 0
		for ghost in _ghosts:
			ghost.queue_free()
		_ghosts.clear()
	_last = view.elapsed
	var goal := view.score.to_int()
	_shown = goal if view.finished else move_toward(_shown, goal, 530 * dt)
	bottom.get_node("ScoreBadge/Score").text = str(roundi(_shown))
	var time: Label = bottom.get_node("TimeBadge/Time")
	time.pivot_offset = time.size / 2
	time.scale = Vector2.ONE * (1 + 0.065 * absf(sin(view.elapsed * PI)) if view.clock_urgent else 1.0)
	bubble.get_node("Text").text = view.goals
	bottom.get_node("ScoreBadge/Stars").text = view.stars
	bottom.get_node("ScoreBadge").visible = not view.score.is_empty()
	empty.get_node("Message").text = view.empty_orders
	empty.visible = view.tickets.is_empty()
	_animate_orders(view, dt, reset)
	if not reset and (view.missed > _missed or view.served > _served):
		var text := tr("Order expired")
		if goal < _score:
			text += "  −%d" % (_score - goal)
		if view.served > _served:
			text = tr("Order served!") if view.score.is_empty() else tr("+%d pts") % (goal - _score)
			if view.streak > 1:
				text += "     " + tr("%d in a row!") % view.streak
		$Toast/Message.text = text
		_feedback_until = view.elapsed + 1.6
	_score = goal
	_missed = view.missed
	_served = view.served
	$Toast.visible = view.elapsed < _feedback_until
	$Toast.position.y = 109 + 15 * clampf((_feedback_until - view.elapsed - 1.38) / 0.22, 0, 1)
	layout_lesson(_lesson_home)
	bottom.get_node("Feedback").visible = view.held.size() == 1
	bottom.get_node("Feedback/Coach").text = view.race_status if not view.race_status.is_empty() else view.coach


# The restaurant uses the same coach/toast geometry with its own home
# position and no campaign order cards.
func layout_lesson(home: Vector2, avoid_cards := true) -> void:
	var lesson := $Layout/LessonCoach
	if not lesson.visible: return
	lesson.position = home
	if avoid_cards:
		for card in cards + _ghosts:
			if card.visible and lesson.get_global_rect().intersects(card.get_global_rect()):
				lesson.position = Vector2(orders.position.x, orders.position.y + orders.size.y + 4)
				break
	if $Toast.visible and lesson.get_global_rect().intersects($Toast.get_global_rect()):
		lesson.position.y += ($Toast.get_global_rect().end.y - lesson.get_global_rect().position.y + 4) / $Layout.scale.y


# Independent races use the same bottom feedback panel for live
# local inventory or appliance state, never the rival's state.
func show_race_status(view: View, actor := 1) -> void:
	var panel:Control=bottom.get_node("Feedback")
	panel.visible=not view.race_status.is_empty()
	var label:Label=panel.get_node("Coach")
	if panel.visible:
		players[clampi(actor-1,0,players.size()-1)].position.x=247
		# Layout only when the actual inventory/action changes; don't
		# rewrite the coach text twice or resize it on each HUD tick.
		if _race_text!=view.race_status or _race_font_max!=view.race_font_max:
			_race_text=view.race_status
			_race_font_max=view.race_font_max
			var font:=label.get_theme_font("font")
			var limit:=view.race_font_max
			var larger:=limit>24
			# This compact two-line race gets slightly more vertical room,
			# anchored to the same bottom edge. Other race panels remain
			# the old dimensions and font-size limits.
			panel.position.y=-26.0 if larger else 0.0
			panel.size=Vector2(300,96) if larger else Vector2(394,70)
			label.autowrap_mode=TextServer.AUTOWRAP_OFF if larger else TextServer.AUTOWRAP_WORD
			label.size=Vector2(272,92) if larger else Vector2(366,66)
			var lines:=view.race_status.split("\n")
			var width:=1.0
			for line in lines:
				width=maxf(width,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,limit).x)
			var chosen:=clampi(floori(float(limit)*(label.size.x-6)/width),16,limit)
			# Larger text for the race's compact two-line advice only when
			# the real font metrics still fit its existing panel.
			while larger and chosen>16 and font.get_height(chosen)*lines.size()+label.get_theme_constant("line_spacing")*(lines.size()-1)>label.size.y-2:
				chosen-=1
			label.add_theme_font_size_override("font_size",chosen)
			if larger:
				# Shaped CJK/fallback lines can exceed Font.get_height even
				# when its estimate fits. Measure the actual Label minimum
				# at each size; keep the shared fixed panel clear of touch.
				var minimum:=label.get_minimum_size()
				while chosen>16 and (minimum.x>270.0 or minimum.y>90.0):
					chosen-=1
					label.add_theme_font_size_override("font_size",chosen)
					minimum=label.get_minimum_size()
				label.size=Vector2(272,92)
			else:
				label.size=Vector2(366,66)
		label.modulate=Color("#ffd785") if view.race_urgent else Color.WHITE
	elif not _race_text.is_empty():
		_race_text=""
		_race_font_max=24
		panel.position.y=0.0
		panel.size=Vector2(394,70)
		label.autowrap_mode=TextServer.AUTOWRAP_WORD
		label.size=Vector2(366,66)
		label.add_theme_font_size_override("font_size",15)
		label.modulate=Color.WHITE


func _input(event: InputEvent) -> void:
	if bubble.visible and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		if not $Layout/Bottom/ScoreBadge.get_global_rect().has_point(event.position):
			bubble.hide()


# Slide by ticket identity so removing a middle order keeps its neighbors intact.
# Use the shift clock to freeze transitions while paused.
func _animate_orders(view: View, dt: float, reset: bool) -> void:
	var keys: Array[Vector3i] = []
	for ticket in view.tickets:
		# Simultaneous orders share a deadline. Distinguish repeated dishes too.
		var key := Vector3i(ticket.key, ticket.components, 0)
		while key in keys:
			key.z += 1
		keys.append(key)
	var positions := {}
	for i in _keys.size():
		positions[_keys[i]] = cards[i].position
		if _keys[i] not in keys:
			var ghost := cards[i].duplicate() as Panel
			orders.add_child(ghost)
			ghost.modulate = Color(0.7, 0.7, 0.7) if view.missed > _missed else Color.WHITE
			_ghosts.append(ghost)
	for ghost in _ghosts.duplicate():
		ghost.position.y -= 520 * dt
		ghost.modulate.a = maxf(0, ghost.modulate.a - 6 * dt)
		if ghost.modulate.a <= 0:
			_ghosts.erase(ghost)
			ghost.queue_free()
	for i in cards.size():
		var card := cards[i]
		card.visible = i < keys.size()
		if card.visible:
			var end := Vector2(216 * i, 0)
			var start: Vector2 = positions.get(keys[i], end if reset else end - Vector2(0, 111))
			card.position = start.move_toward(end, 1170 * dt)
			# Only the finale uses a deliberately paced change of the menu rail.
			# A reconnect/reset displays immediately rather than replaying old cards.
			var menu_age := view.elapsed - (330.0 if view.elapsed >= 330.0 else 180.0)
			if _level == 27 and not reset and menu_age >= 0.0 and menu_age < 1.15:
				var appear := smoothstep(0.22+0.07*i,0.82+0.07*i,menu_age)
				card.position.y = -76.0*(1.0-appear)
				card.modulate.a = appear
			else:
				card.modulate.a = 1.0
			card.rotation = 0.019 * sin(view.elapsed * 28) if view.tickets[i].urgent else 0.0
			card.display(view.tickets[i])
	_keys = keys
