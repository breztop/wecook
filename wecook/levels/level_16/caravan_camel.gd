extends Node3D

# Cosmetic only. Does not participate in cooking, collisions, or snapshots.
@export var travel:=Vector3(7.2,0,0)
@export var period:=22.0
@export var phase:=0.0
var origin:Vector3
var clock:=0.0
@onready var model:Node3D=$Model
@onready var legs: Array[Node3D]=[$Model/Leg0,$Model/Leg1,$Model/Leg2,$Model/Leg3]

func _ready()->void:
	origin=position
	_sample(phase)

func _process(delta:float)->void:
	clock=fposmod(clock+delta,period)
	_sample(clock+phase)

func _sample(seconds:float)->void:
	var t:=fposmod(seconds,period)/period
	var u:=.5-.5*cos(t*TAU)
	position=origin+travel*u
	# The turnaround is gentle; the feet move in opposing diagonal pairs.
	var yaw:=atan2(-travel.z,travel.x)
	var turning:=smoothstep(.44,.55,t)
	if t>=.94:turning=1.0-.5*smoothstep(.94,1.0,t)
	elif t<.06:turning=.5*(1.0-smoothstep(0.0,.06,t))
	model.rotation.y=yaw+PI*turning
	var activity:=absf(sin(t*TAU))
	var stride:=seconds*TAU*1.15
	model.position.y=.035*sin(stride*2.0)*activity
	for i in 4:
		legs[i].rotation.z=.33*sin(stride+(PI if i in [1,2] else 0.0))*activity
