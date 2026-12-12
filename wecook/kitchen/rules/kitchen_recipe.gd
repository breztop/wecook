extends Resource

## One dish a level can order.
##
## `components` lists ingredient ids in the form each one takes on the plate,
## for example chopped fish plus cooked rice plus raw nori. The level resource
## turns that list into the bit mask the kitchen matches plates against.

@export var title: String
@export var components: Array[StringName] = []
@export_range(1, 1000) var points := 100
## Finished dish model, including its plate.
@export var dish_model: PackedScene
