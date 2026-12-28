extends "res://kitchen/rules/food_pass.gd"

## Rival visits do not grant permission to steal loose ingredients.
func collect(state: State, actor: int, id: int) -> bool:
	return parcels.has(id) and parcels[id].owner == actor and super.collect(state, actor, id)
