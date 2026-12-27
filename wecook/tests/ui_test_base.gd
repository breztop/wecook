extends SceneTree

## Reusable UI checks, independent from the retired prototype-model runner.
const Game := preload("res://game/game.gd")
const State := Game.Kitchen.State
var game: Game
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _click(point: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func _check_controls(page: Control) -> void:
	for node in page.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree():
			continue
		var bounds := control.get_global_rect()
		_check(root.get_visible_rect().grow(1).encloses(bounds), "%s outside screen %s" % [node.get_path(), bounds])
		if node is Label and node.get_parent() is Panel:
			_check(node.get_parent().get_global_rect().grow(1).encloses(bounds),
					"%s outside panel %s" % [node.get_path(), bounds])


func _check(condition: bool, label: String) -> void:
	if not condition:
		push_error(label)
		errors += 1
