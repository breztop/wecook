extends "res://kitchen/rules/food_pass.gd"

func collect(state: State, actor: int, id: int) -> bool:
	return not state.carrying(actor) and super.collect(state, actor, id)
