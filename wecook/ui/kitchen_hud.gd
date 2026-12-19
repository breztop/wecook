extends Control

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
	var controls: String
	var shortcuts: String
	var tickets: Array[TicketView] = []
	var empty_orders: String
	var inventory: String
	var service_log: String
	var goals: String
	var missed: int
	var served: int
	var streak: int
	var finished: bool
	var elapsed: float
	var coach: String
	var held: Array[String] = []
	var hints: Array[String] = []


var cards: Array[Panel] = []
var players: Array[Panel] = []
var _missed := 0
var _served := 0
var _feedback_until := 0.0
var _score := 0
var _shown := 0.0
var _last := -1.0
var _keys: Array[int] = []
var _ghosts: Array[Panel] = []
var pause_details := ""
@onready var top := $Layout/Top
@onready var orders := $Layout/Orders
@onready var empty := $Layout/Orders/Empty
@onready var bottom := $Layout/Bottom


func _ready() -> void:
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


func display(view: View, level := 0, connection := "") -> void:
	top.get_node("LevelBadge/Level").text = "%02d" % (level + 1)
	top.get_node("LevelBadge/Shift").text = ["Orbital Pier", "Blossom Market"][level]
	top.get_node("Link").text = connection
	bottom.get_node("Time").text = view.clock
	bottom.get_node("Time").modulate = Color("#ff786b") if view.clock_urgent else Color.WHITE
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
	var time: Label = bottom.get_node("Time")
	time.pivot_offset = time.size / 2
	time.scale = Vector2.ONE * (1 + 0.065 * absf(sin(view.elapsed * PI))) if view.clock_urgent else Vector2.ONE
	bottom.get_node("ScoreBadge/Stars").text = view.stars
	bottom.get_node("ScoreBadge").visible = not view.score.is_empty()
	empty.get_node("Message").text = view.empty_orders
	empty.visible = view.tickets.is_empty()
	_animate_orders(view, dt, reset)
	if not reset and (view.missed > _missed or view.served > _served):
		var text := tr("Order expired")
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
			panel.get_node("HeldItem").text = view.held[i]
			panel.get_node("InteractionHint").text = view.hints[i]
	pause_details = "\n".join([tr(view.controls), tr(view.shortcuts), tr("M   Mute     - / +   Volume"), tr(view.coach), "",
			tr(view.goals), view.inventory, view.service_log])


# Slide by ticket deadline so removing a middle order keeps its neighbors intact.
# Use the shift clock to freeze transitions while paused.
func _animate_orders(view: View, dt: float, reset: bool) -> void:
	var keys: Array[int] = []
	for ticket in view.tickets:
		keys.append(ticket.key)
	var positions := {}
	for i in _keys.size():
		positions[_keys[i]] = cards[i].position
		if _keys[i] not in keys:
			var ghost := cards[i].duplicate() as Panel
			orders.add_child(ghost)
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
			card.rotation = 0.019 * sin(view.elapsed * 28) if view.tickets[i].urgent else 0.0
			card.display(view.tickets[i])
	_keys = keys
