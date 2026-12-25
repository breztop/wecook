extends Node3D
@export_range(0.0,6.283,.01) var phase:=0.0
@export_range(0.0,.15,.005) var drift_distance:=.044
var home:Vector3
var home_yaw:float
func _ready()->void:
	home=position
	home_yaw=rotation.y
func seek(seconds:float)->void:
	var angle:=seconds*.8+phase
	position=home+Vector3(drift_distance*sin(angle),.018*sin(angle*1.7),drift_distance*.75*cos(angle))
	rotation.y=home_yaw+.08*sin(angle)
