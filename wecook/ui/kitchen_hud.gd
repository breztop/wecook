extends Control

const Catalog := preload("res://levels/catalog.gd")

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
	var held: Array[String] = []
	var ingredients: Array[Array] = []
	var icons: Array[Texture2D] = []
	var preview_icons: Array[bool] = []
	var hints: Array[String] = []


var cards: Array[Panel] = []
var players: Array[Panel] = []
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
@onready var top := $Layout/Top
@onready var orders := $Layout/Orders
@onready var empty := $Layout/Orders/Empty
@onready var bottom := $Layout/Bottom


func _ready() -> void:
	get_viewport().size_changed.connect(_safe_layout)
	_safe_layout()
	bubble_timer.one_shot = true
	add_child(bubble_timer)
	bubble_timer.timeout.connect(bubble.hide)
	for index in LIMIT:
		var card := CARD.instantiate() as Panel
		card.hide()
		orders.add_child(card)
		card.position.x = 216 * index
		cards.append(card)
	var second := bottom.get_node("PlayerStatus").duplicate() as Panel
	second.hide()
	bottom.add_child(second)
	second.position.x = 646
	second.get_node("Player").text = "P2"
	second.get_node("Player").add_theme_color_override("font_color", Color("#d34d3a"))
	players.assign([bottom.get_node("PlayerStatus"), second])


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
	if _level != level:
		_level = level
		top.get_node("LevelBadge/Level").text = "%02d" % (level + 1)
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
	bottom.get_node("Feedback").visible = view.held.size() == 1
	bottom.get_node("Feedback/Coach").text = view.coach
	for i in players.size():
		var panel := players[i]
		panel.visible = i < view.held.size()
		if panel.visible:
			var icon := panel.get_node("FoodIcon") as TextureRect
			icon.texture = view.icons[i]
			var held := panel.get_node("HeldItem") as Label
			var hint := panel.get_node("InteractionHint") as Label
			var preview := view.preview_icons[i]
			icon.visible = icon.texture != null and (not preview or hint.visible)
			held.offset_left = 94 if icon.visible and not preview else 65
			hint.offset_left = 94 if icon.visible and preview else 65
			icon.position.y = hint.position.y + 7 if preview else held.position.y
			var parts := view.ingredients[i]
			for j in parts.size():
				if j == icon.get_child_count():
					var piece := TextureRect.new()
					piece.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					piece.size = Vector2(22,22)
					piece.position = Vector2(j*24,1)
					piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
					icon.add_child(piece)
				icon.get_child(j).texture = parts[j]
			for j in icon.get_child_count():
				icon.get_child(j).visible = j < parts.size()
			if not parts.is_empty():
				icon.show()
				held.offset_left = 68 + 24 * parts.size()
			held.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			held.text = view.held[i]
			hint.text = view.hints[i]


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
