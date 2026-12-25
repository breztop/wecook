extends Node3D

# A school owns its authored meshes and tail pivots. Only the motion is
# evaluated from the supplied clock, independent of any kitchen.
@export var swim_radius:=Vector2(.6,.4)
@export_range(0.0, 6.283, .01) var phase:=.8
@export_range(.05, 2.0, .01) var swim_speed:=.52
@export_range(.05, .5, .005) var tail_wag:=.35
@export_range(.25, 2.5, .05) var formation_scale:=1.0

func seek(seconds:float)->void:
	var angle:=seconds*swim_speed+phase
	var direction:=Vector3(-swim_radius.x*sin(angle),0,swim_radius.y*cos(angle)).normalized()
	var lateral:=Vector3(-direction.z,0,direction.x)
	var center:=Vector3(swim_radius.x*cos(angle),0,swim_radius.y*sin(angle))
	for child in get_children():
		var fish:Node3D=child
		var info:Dictionary=fish.get_meta("formation",{})
		var wag:float=info.get("wag",0)
		fish.position=center+Vector3(0,.018*sin(angle*2.0+wag),float(info.get("vary",0)))-direction*float(info.get("trail",0))*formation_scale+lateral*float(info.get("side",0))*formation_scale
		fish.rotation.y=atan2(-direction.z,direction.x)
		fish.get_node("Tail").rotation.y=tail_wag*sin(seconds*8.2+wag+phase)
