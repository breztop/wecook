extends Node3D

# Independently editable motion settings, driven by any external game clock.
@export_range(0.0, 2.0, 0.01) var drift_distance:=.36
@export_range(0.0, 6.283, .01) var phase:=.5
@export_range(0.0, .3, .005) var bob_height:=.065
var home:Vector3
var home_yaw:float

func _ready()->void:
	home=position
	home_yaw=rotation.y

func is_water_float()->bool:return true

func seek(seconds:float)->void:
	position=home+Vector3(drift_distance*sin(seconds*.42+phase),bob_height*sin(seconds*1.85+phase),.18*drift_distance*cos(seconds*.48+phase))
	rotation.x=.045*sin(seconds*1.38+phase)
	rotation.z=.035*cos(seconds*1.26+phase)
	rotation.y=home_yaw+.07*sin(seconds*.53+phase)
