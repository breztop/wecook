extends "res://kitchen/world/motion_piece.gd"

const Piece := preload("res://kitchen/world/motion_piece.gd")
@onready var kitchen_deck: Piece = $"../Port"


# Dock at the middle twice per cycle so cooks can pass around the central bench.
func offset(seconds: float) -> Vector3:
	var phase := fposmod(seconds / period, 1.0)
	var leg := fposmod(phase, 0.5)
	var distance := smoothstep(0.08, 0.22, minf(leg, 0.5 - leg))
	var direction := 1.0 if phase < 0.5 else -1.0
	return kitchen_deck.offset(seconds) + travel * direction * distance
