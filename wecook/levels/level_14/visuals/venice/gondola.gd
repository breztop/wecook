extends Node3D

# Reusable scenic gondola: model/anchor are independent scene resources.
@export_range(0.0,2.0,.01) var drift:=.21
@export_range(0.0,6.283,.01) var phase:=0.0
@export_range(0.0,.25,.005) var bob:=.045
var anchor:Vector3
var heading:float

func _ready()->void:
	anchor=position
	heading=rotation.y

func seek(seconds:float)->void:
	var p:=seconds*.51+phase
	position=anchor+Vector3(drift*cos(p),bob*sin(p*2.1),drift*.35*sin(p))
	rotation.y=heading+.055*sin(p)
	rotation.x=.025*cos(p*1.7)
	rotation.z=.038*sin(p*1.3)
