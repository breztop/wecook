extends "res://kitchen/world/stage_scenery.gd"

const StaticBatch := preload("res://kitchen/world/static_mesh_batch.gd")

# This level only composes independent artistic scenes and supplies their
# synchronized clock. Each reusable decorative object owns its own animation.
@export var shore:PackedScene
@export var life:PackedScene
var floats:Array[Dictionary]=[]
var clock_objects:Array[Node3D]=[]


func _ready()->void:
	super._ready()
	# StageScenery already owns the architecture property and instantiates
	# it once. Reuse that authored city rather than shadowing its member
	# (which prevented this entire script from loading) or rebuilding it.
	var city:Node3D
	for child in bank.get_children():
		if child.scene_file_path==architecture.resource_path and city==null:
			city=child as Node3D
		else:
			child.free()
	if city==null:
		city=architecture.instantiate() as Node3D
		city.position=architecture_at
		city.scale=architecture_scale
		bank.add_child(city)
	bank.add_child(shore.instantiate())
	var animated:=life.instantiate()
	bank.add_child(animated)
	for child in animated.get_children():
		if child.has_method("seek"):
			clock_objects.append(child)
		if child.has_method("is_water_float"):
			floats.append({"node":child})
	# KitchenScenery sets shadows on individual small meshes during kitchen ready.
	_batch_details.call_deferred(city, animated)


func _batch_details(city: Node, animated: Node) -> void:
	if not is_inside_tree() or not StaticBatch.enabled():
		return
	for ledge in city.get_children():
		if ledge.name.begins_with("ErodedIslandEdge_"):
			StaticBatch.batch_region(ledge, 0.0)
	# Batch within each rigid prop. Fish and their tails move independently.
	for prop in animated.get_children():
		match prop.scene_file_path.get_file():
			"boat.tscn", "gondola.tscn", "reed_clump.tscn", "reed_clump_b.tscn", "lily_flower.tscn":
				StaticBatch.batch_region(prop, 0.0)


func seek(seconds:float)->void:
	super.seek(seconds)
	for item in clock_objects:
		item.seek(seconds)
