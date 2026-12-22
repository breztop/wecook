extends Resource

@export var multipliers := Vector3(2, 2.5, 3)
@export_range(0.1, 1.0) var cap := 0.9
@export var expiry_penalty := 30
@export var reward_scale := 1.0
@export var combo_bonus := 15
@export var combo_limit := 4
