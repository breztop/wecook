extends Resource

## One ingredient a level can stock.
##
## A level lists the ingredients it uses in `kitchen_level.gd`. Their order in
## that list fixes the bit each ingredient owns inside a recipe mask, so two
## levels can use the same ingredient in different positions without clashing.

const RAW := 0
const CUT := 1
const COOKED := 2
const BURNT := 3
const FORM_NAMES := ["Raw", "Chopped", "Cooked", "Burnt"]

@export var id: StringName
@export var title: String
## The form that may be set on a plate and that a recipe asks for.
@export_enum("Raw", "Chopped", "Cooked") var plate_form := 1
## Whether a chopping board accepts this ingredient.
@export var can_chop := true
## Whether a stove accepts this ingredient.
@export var can_cook := false
## The form a stove takes in before it starts cooking.
@export_enum("Raw", "Chopped") var cook_form := 0
## Used in station status text, for example "Boiling" or "Roasting".
@export var cook_verb := "Boil"
@export var raw_model: PackedScene
@export var cut_model: PackedScene
@export var cooked_model: PackedScene
@export var burnt_model: PackedScene


func model_for(form: int) -> PackedScene:
	match form:
		RAW:
			return raw_model
		CUT:
			return cut_model
		COOKED:
			return cooked_model
	return burnt_model


## "Chopped fish", "Cooked rice" and so on.
func label(form: int) -> String:
	return "%s %s" % [FORM_NAMES[form], title.to_lower()]
