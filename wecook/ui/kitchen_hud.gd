extends Control

const OrderCard := preload("res://ui/order_card.gd")
const MINT := Color("#8ef1d8")
const CORAL := Color("#ff9d91")


class TicketView:
	var text: String
	var timed := true
	var fraction := 1.0
	var urgent := false
	var can_serve := false


class View:
	var clock: String
	var clock_urgent := false
	var score: String
	var controls: String
	var tickets: Array[TicketView] = []
	var empty_orders: String
	var inventory: String
	var service_log: String
	var goals: String
	var coach: String
	var player_one_hint: String
	var player_two_hint: String


@onready var cards: Array[OrderCard] = [%Order1, %Order2, %Order3, %Order4]


func display(view: View) -> void:
	%Clock.text = view.clock
	%Clock.modulate = CORAL if view.clock_urgent else MINT
	%Score.text = view.score
	%Controls.text = view.controls
	%EmptyOrders.visible = view.tickets.is_empty()
	%EmptyOrders.text = view.empty_orders
	for index in cards.size():
		var card := cards[index]
		card.visible = index < view.tickets.size()
		if card.visible:
			var ticket := view.tickets[index]
			card.display(ticket.text, ticket.timed, ticket.fraction, ticket.urgent, ticket.can_serve)
	%Inventory.text = view.inventory
	%ServiceLog.text = view.service_log
	%Goals.text = view.goals
	%Coach.text = view.coach
	%PlayerOneHint.text = view.player_one_hint
	%PlayerTwoHint.text = view.player_two_hint
