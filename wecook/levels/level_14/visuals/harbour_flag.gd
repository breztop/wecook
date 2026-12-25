extends Node3D
@export var phase:=0.0
@export_range(0.0,.5,.01) var sway:=.19
func seek(seconds:float)->void:
	rotation.y=sway*sin(seconds*2.0+phase)
