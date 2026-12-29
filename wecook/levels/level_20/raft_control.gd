extends "res://kitchen/world/kitchen_station.gd"

const Art := preload("res://kitchen/world/stage_art.gd")
@export_range(0,3) var direction:=0
var pad:MeshInstance3D
var pressed:StandardMaterial3D
var idle:StandardMaterial3D

func _ready() -> void:
	super._ready()
	# This is a walkable floor tile. It only uses the ordinary slot registry
	# for its state; no counter collision, food targeting, or manual use.
	collision_layer=0
	collision_mask=0
	$Collision.disabled=true
	for child in $Visual.get_children():child.hide()
	$ItemAnchor.hide()
	$Selection.hide()
	$Title.hide()
	$Status.hide()
	var art:=Art.new()
	$Visual.add_child(art)
	art.box(Vector3(0,.034,0),Vector3(1.3,.07,1.3),"593f28")
	pad=art.box(Vector3(0,.076,0),Vector3(1.18,.03,1.18),"437764")
	pressed=art.paint("60eeb0",true)
	idle=art.paint("437764")
	var a:=direction*PI/2
	var axis:=Vector3(sin(a),0,-cos(a))
	var cross:=Vector3(cos(a),0,sin(a))
	var p:=Vector3(0,.10,0)
	art.beam(p-axis*.31,p+axis*.33,.11,"fff0c8")
	for s in [-1,1]:
		art.beam(p+axis*.33,p+axis*.04+cross*s*.23,.11,"fff0c8")

# The marker never steals normal kitchen focus or blocks a thrown-food path.
func horizontal_offset(_from:Vector3)->Vector3:
	return Vector3(1000,0,1000)

func render_slot(state:State,_focus_mask:int,_smooth:=false)->void:
	var active:bool=state.slots[station_id].working
	pad.material_override=pressed if active else idle
	pad.position.y=.060 if active else .076
