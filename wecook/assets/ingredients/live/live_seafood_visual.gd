extends Node3D
## Decorative movement only; host-owned capture state controls actual position.
@export_enum("Lobster", "Crab", "Clam") var species := 0
@export var roaming := true
@export var phase_offset := 0.0
@export var animate := true
@onready var rig: Node3D = $Rig
var elapsed := 0.0
var legs: Array[Node3D] = []
var claws: Array[Node3D] = []
var jaws: Array[Node3D] = []
var valve: Node3D
var home: Dictionary = {}
func _ready() -> void:
	for c in rig.find_children("*", "Node3D", true, false):
		var n := String(c.name)
		if n.begins_with("Leg") and n.length() == 5:
			legs.append(c)
		elif n in ["ClawL", "ClawR"]:
			claws.append(c)
		elif n in ["JawL", "JawR"]:
			jaws.append(c)
		elif n == "ValveTop":
			valve = c
		else:
			continue
		home[c] = c.rotation
	legs.sort_custom(func(a, b): return String(a.name) < String(b.name))
	animate_at(phase_offset)
func _process(delta: float) -> void:
	if animate:
		elapsed += delta
		animate_at(elapsed + phase_offset)
func animate_at(t: float) -> void:
	var weight := 1.0 if roaming and species != 2 else 0.0
	rig.position = Vector3(.025*sin(t*.93), .003*(1+sin(t*4.1)), .019*sin(t*1.39))*weight
	rig.rotation.y = .1*sin(t*.85)*weight
	for i in legs.size():
		var limb := legs[i]
		var side := -1.0 if String(limb.name).contains("L") else 1.0
		var gait := t*7.5+float(i%4)*PI+(PI*.5 if side>0 else 0.0)
		limb.rotation = home[limb]+Vector3(.10*sin(gait), .24*sin(gait)*side, .12*maxf(0.0,cos(gait))*side)
	for limb in claws:
		var side := -1.0 if limb.name == &"ClawL" else 1.0
		limb.rotation = home[limb]+Vector3(.08*sin(t*2.4), side*.15*sin(t*2.2+side), .07*side*sin(t*3.1))
	for jaw in jaws:
		var side := -1.0 if jaw.name == &"JawL" else 1.0
		jaw.rotation = home[jaw]+Vector3(0, side*(.12+.13*(1+sin(t*3.1+side))), 0)
	if valve:
		var opening := sin(PI*clampf((fposmod(t,5.7)-1.0)/1.9,0.0,1.0))
		valve.rotation = home[valve]+Vector3(-.77*opening,0,0)
func set_carried(active: bool) -> void:
	roaming = not active
