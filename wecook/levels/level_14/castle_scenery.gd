extends "res://kitchen/world/stage_scenery.gd"

# This level only composes independent artistic scenes and supplies their
# synchronized clock. Each reusable decorative object owns its own animation.
@export var architecture:PackedScene
@export var shore:PackedScene
@export var life:PackedScene
var floats:Array[Dictionary]=[]
var clock_objects:Array[Node3D]=[]


func _ready()->void:
	# Preserve the original shared water implementation exactly.
	super._ready()
	for child in bank.get_children():child.free()
	bank.add_child(architecture.instantiate())
	bank.add_child(shore.instantiate())
	var animated:=life.instantiate()
	bank.add_child(animated)
	for child in animated.get_children():
		if child.has_method("seek"):
			clock_objects.append(child)
		if child.has_method("is_water_float"):
			floats.append({"node":child})


func seek(seconds:float)->void:
	super.seek(seconds)
	for item in clock_objects:
		item.seek(seconds)
