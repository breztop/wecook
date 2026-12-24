extends "res://kitchen/world/stage_scenery.gd"


func _ready() -> void:
	super._ready()
	var mine := bank.get_node("District")
	mine.get_node("Props/Entrance-1").position.z -= 1.65
	mine.get_node("Silhouette/Hoist-1").position += Vector3(-0.72, 0, -0.95)
	for seam in mine.get_node("Landscape").get_children():
		if seam.name.begins_with("Fissure"):
			seam.scale.z = 44.0
			seam.scale.x = 0.075
