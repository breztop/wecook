extends Node3D
## Independent visual motion; no authoritative capture state is changed.
@export_enum("Fish","Prawn") var species:=0
@export var phase_offset:=0.0
@onready var rig:Node3D=$Rig
var time:=0.0
var carried:=false
func set_carried(active:bool)->void:
	carried=active
var parts:Dictionary={}
func _ready()->void:
	for node in rig.find_children("*","Node3D",true,false):
		var label:=String(node.name)
		if label=="Tail" or label.begins_with("Fin") or label.begins_with("Leg") or label.begins_with("Antenna"):
			parts[node]=node.rotation
	animate_at(phase_offset)
func _process(delta:float)->void:
	time+=delta
	animate_at(phase_offset+time)
func animate_at(t:float)->void:
	# Scaled by <=4.1 in the pool: maximum horizontal span <0.71m, under one 1.18m tile.
	rig.position=Vector3(0,.004*(1+sin(t*1.8)),0)
	rig.rotation.y=(.65 if species==0 else -.50)+(.06 if carried else .24)*sin(t*.69)
	for node in parts:
		var label:=String(node.name)
		var side:float=-1.0 if label.contains("L") else 1.0
		var phase:=t*5.4+float(label.hash()%11)*.31
		var angle:Vector3
		if label=="Tail":
			angle=Vector3(.11*sin(phase),.42*sin(phase),0.0) if species==0 else Vector3(.28*sin(phase),.14*sin(phase),0.0)
		elif label.begins_with("Antenna"):
			angle=Vector3(.06*sin(phase),side*.21*sin(phase*.62),.07*sin(phase*.5))
		elif label.begins_with("Fin"):
			angle=Vector3(.20*sin(phase),side*.14*sin(phase*.82),side*.18*cos(phase))
		else:
			angle=Vector3(.16*sin(phase),side*.12*sin(phase),.10*cos(phase))
		node.rotation=parts[node]+angle
