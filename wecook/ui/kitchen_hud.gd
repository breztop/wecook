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
	var held: Array[String] = []
	var hints: Array[String] = []


var cards: Array[Panel] = []
var players: Array[Panel] = []
var _missed := 0
var _served := 0
var _feedback_until := 0.0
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
	bottom.get_node("ScoreBadge/Score").text = view.score
	bottom.get_node("ScoreBadge/Stars").text = view.stars
	bottom.get_node("ScoreBadge").visible = not view.score.is_empty()
	empty.get_node("Message").text = view.empty_orders
	empty.visible = view.tickets.is_empty()
	for index in cards.size():
		cards[index].visible = index < view.tickets.size()
		if cards[index].visible:
			cards[index].display(view.tickets[index])
	if view.elapsed < 0.01:
		_feedback_until = 0.0
	elif view.missed > _missed or view.served > _served:
		$Toast/Message.text = "Order expired" if view.missed > _missed else "Order served!"
		_feedback_until = view.elapsed + 1.6
	_missed = view.missed
	_served = view.served
	$Toast.visible = view.elapsed < _feedback_until
	bottom.get_node("Feedback").visible = view.held.size() == 1
	bottom.get_node("Feedback/Coach").text = view.coach
	for i in players.size():
		var panel := players[i]
		panel.visible = i < view.held.size()
		if panel.visible:
			panel.get_node("HeldItem").text = view.held[i]
			panel.get_node("InteractionHint").text = view.hints[i]
	pause_details = "\n".join([view.controls, view.shortcuts, "", view.coach, "",
			view.goals, view.inventory, view.service_log])
