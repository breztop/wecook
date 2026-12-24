extends "res://kitchen/world/stage_device.gd"

const CLOSED := 12.0
const TURN := 5.0
const OPEN := 6.0
const HALF_CYCLE := CLOSED + OPEN + TURN * 2


func turntable_angle(seconds: float) -> float:
	if not owner.co_op:
		return super.turntable_angle(seconds)
	# The horizontal row closes both passages. Each half turn swaps the end pans.
	var t := fposmod(seconds, HALF_CYCLE)
	var opening := smoothstep(CLOSED, CLOSED + TURN, t)
	var closing := smoothstep(HALF_CYCLE - TURN, HALF_CYCLE, t)
	return floorf(seconds / HALF_CYCLE) * PI + (opening + closing) * PI / 2
