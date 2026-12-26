extends Node3D
func _ready()->void:
	var lid:Node3D=$Pot.find_child("K_POT_lid",true,false)
	if lid:lid.hide()
