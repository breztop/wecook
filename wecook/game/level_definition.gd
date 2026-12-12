extends Resource

const Rules := preload("res://kitchen/rules/kitchen_level.gd")

const NO_ID := "Every level needs a stable ID."
const BAD_SCENE_PATH := "Point the level at a res:// scene."
const MISSING_SCENE := "Level scene is missing."
const NO_RULES := "Assign a level rules resource."

## Stable ID used by level select, records and tests.
@export var id: StringName = &""
@export var title := ""
@export var scene_path := ""
@export var rules: Rules


## Describes why this single definition cannot be played. Empty means usable.
## Cross-entry checks such as duplicate IDs belong to LevelCatalog.
func validation_error() -> String:
	if id.is_empty():
		return NO_ID
	if not scene_path.begins_with("res://"):
		return BAD_SCENE_PATH
	if not ResourceLoader.exists(scene_path):
		return MISSING_SCENE
	if rules == null:
		return NO_RULES
	return rules.validation_error()
