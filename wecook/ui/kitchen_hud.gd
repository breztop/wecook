extends Control

## Gameplay overlay. The presenter decides what every line says; this script only
## maps one View onto the widgets. Ticket cards live in the top-right board, the
## clock and score share the bottom-left strip, and each seat keeps its player
## colour so co-op and online cooks stay recognisable.

const OrderCard := preload("res://ui/order_card.gd")

const WARM := Color("#f6f1e6")
const MUTED := Color("#8c9ab4")
const CORAL := Color("#ff9d91")
const MINT := Color("#8ef1d8")


class SeatView:
	var seat := 1
	var item := ""
	var color := Color.WHITE


class View:
	var clock := ""
	var clock_urgent := false
	var score := ""
	var stars := ""
	var supply := ""
	var goals := ""
	var controls := ""
	var coach := ""
	var empty_orders := ""
	var tickets: Array[OrderCard.View] = []
	var seats: Array[SeatView] = []


@onready var cards: Array[OrderCard] = [%Order1, %Order2, %Order3, %Order4]
@onready var seat_chips: Array[Panel] = [%Seat1, %Seat2, %Seat3, %Seat4]
@onready var shift_name: Label = %ShiftName
@onready var empty_orders: Label = %EmptyOrders


## Second title line. The level definition owns the wording, so the HUD only prints it.
func display_title(title: String) -> void:
	shift_name.text = title


func display(view: View) -> void:
	%Clock.text = view.clock
	%Clock.modulate = CORAL if view.clock_urgent else WARM
	%Score.text = view.score
	%Stars.text = view.stars
	%Stars.visible = not view.stars.is_empty()
	%Supply.text = view.supply
	%Goals.text = view.goals
	%Controls.text = view.controls
	%Coach.text = view.coach
	empty_orders.text = view.empty_orders
	empty_orders.visible = view.tickets.is_empty()
	for index in cards.size():
		var card := cards[index]
		card.visible = index < view.tickets.size()
		if card.visible:
			card.display(view.tickets[index])
	_display_seats(view.seats)


func _display_seats(seats: Array[SeatView]) -> void:
	for index in seat_chips.size():
		var chip := seat_chips[index]
		chip.visible = index < seats.size()
		if not chip.visible:
			continue
		var seat := seats[index]
		var dot := chip.get_node("Dot") as ColorRect
		var label := chip.get_node("Name") as Label
		dot.color = seat.color
		label.text = "P%d  %s" % [seat.seat, seat.item]
		# The seat colour is the only clue to who is who once names are gone.
		label.modulate = seat.color if not seat.item.is_empty() else MUTED
