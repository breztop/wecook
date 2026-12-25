extends Node3D
@export_range(0.0,6.283,.01) var phase:=0.0
@export_range(0.0,.3,.01) var sway:=.12
func seek(seconds:float)->void:
	rotation.x=sway*sin(seconds*1.7+phase)
	rotation.z=sway*.667*cos(seconds*1.35+phase)
