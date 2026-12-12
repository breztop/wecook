extends Node3D

## Shows whatever the kitchen state says sits on a station or in a cook's hands.
## Models come from the level's ingredient and recipe resources, so a level only
## has to list its ingredients once.

const State := preload("res://kitchen/rules/kitchen_state.gd")
const PLATE_SCENE := preload("res://assets/equipment/containers/K_PLATE.glb")
## The art kit is authored on a 0.60 m grid while stations are 1.65 m wide, so
## loose items are drawn at twice their native size to stay readable.
const ITEM_SCALE := 2.0

var state: State
var _displayed := -1


func show_item(item: int) -> void:
	if item == _displayed:
		return
	_displayed = item
	for child in get_children():
		remove_child(child)
		child.queue_free()
	if item == State.EMPTY or state == null:
		return
	if State.is_plate(item):
		var dish := state.item_model(item)
		if dish != null:
			_add(dish, Vector3.ZERO)
			return
		_add(PLATE_SCENE, Vector3.ZERO)
		var parts := state.plated_parts(item)
		for index in parts.size():
			_add(parts[index], _plate_slot(index, parts.size()))
		return
	var model := state.item_model(item)
	if model != null:
		_add(model, Vector3.ZERO)


func _add(scene: PackedScene, at: Vector3) -> void:
	var node := scene.instantiate() as Node3D
	if node == null:
		return
	node.position = at
	node.scale = Vector3.ONE * ITEM_SCALE
	add_child(node)


## Spreads the parts of a half-built plate around its rim.
func _plate_slot(index: int, count: int) -> Vector3:
	if count <= 1:
		return Vector3(0, 0.012, 0)
	var angle := TAU * index / count
	return Vector3(cos(angle) * 0.055, 0.012, sin(angle) * 0.055)
