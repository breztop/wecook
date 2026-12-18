extends Control

const CARD := preload("res://ui/order_card.tscn")
const LIMIT := preload("res://kitchen/rules/kitchen_level.gd").DISPLAY_ORDER_LIMIT


class TicketView:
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
	var elapsed: float
	var coach: String
	var heading: String
	var held: Array[String] = []
	var hints: Array[String] = []


var cards: Array[Panel] = []
var players: Array[Panel] = []
var empty := Label.new()
var _missed := 0
var _served := 0
var _feedback_until := 0.0
var _feedback := ""
@onready var top := $Layout/Top
@onready var side := $Layout/Sidebar
@onready var bottom := $Layout/Bottom


func _ready() -> void:
	for index in LIMIT:
		var card := CARD.instantiate() as Panel
		card.hide()
		side.add_child(card)
		card.position.y = 45 + 75 * index
		cards.append(card)
	empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(empty)
	empty.position = Vector2(16, 55)
	var second := bottom.get_node("PlayerStatus").duplicate() as Panel
	second.hide()
	bottom.add_child(second)
	second.get_node("Player").text = "P2"
	players.assign([bottom.get_node("PlayerStatus"), second])


func display(view: View, level := 0, connection := "") -> void:
	top.get_node("LevelBadge/Level").text = "%02d" % (level + 1)
	top.get_node("Area").text = "wecook"
	top.get_node("Shift").text = ["FIRST SHIFT", "RELAY SHIFT"][level] + "   " + connection
	top.get_node("Keys").text = view.controls
	top.get_node("PauseKeys").text = view.shortcuts
	top.get_node("Time").text = view.clock
	top.get_node("Time").modulate = Color("#ff9d91") if view.clock_urgent else Color.WHITE
	top.get_node("Score").text = view.score
	top.get_node("Stars").text = view.stars
	for label in ["ScoreLabel", "TimeLabel", "Clock", "ScoreDivider"]:
		top.get_node(label).visible = not view.score.is_empty()
	empty.text = view.empty_orders
	empty.visible = view.tickets.is_empty()
	side.get_node("OrderCount/Count").text = "%02d" % view.tickets.size()
	for index in cards.size():
		cards[index].visible = index < view.tickets.size()
		if cards[index].visible:
			cards[index].display(view.tickets[index])
	side.get_node("KitchenStatus/Plates").text = view.inventory
	side.get_node("KitchenStatus/Summary").text = view.service_log
	side.get_node("KitchenStatus/TargetPanel/Goal").text = view.goals
	if view.elapsed < 0.01:
		_feedback_until = 0.0
	elif view.missed > _missed or view.served > _served:
		_feedback = "ORDER EXPIRED" if view.missed > _missed else "ORDER SERVED"
		_feedback_until = view.elapsed + 2.0
	_missed = view.missed
	_served = view.served
	bottom.get_node("ActionTitle").text = _feedback if view.elapsed < _feedback_until else view.heading
	bottom.get_node("Feedback").text = view.coach
	for i in players.size():
		var panel := players[i]
		panel.visible = i < view.held.size()
		if panel.visible:
			panel.position.x = bottom.size.x - 300 * (view.held.size() - i)
			panel.get_node("HeldItem").text = view.held[i]
			panel.get_node("InteractionHint").text = view.hints[i]
