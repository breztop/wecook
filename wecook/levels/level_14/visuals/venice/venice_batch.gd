extends Node3D
const StaticBatch := preload("res://kitchen/world/static_mesh_batch.gd")
func _ready() -> void:
	for child in get_children():
		if child is Node3D and _static_region(str(child.name)):
			StaticBatch.batch_region(child, 0.0)
func _static_region(label: String) -> bool:
	for tag in ["CanalHouse","Palazzo","Merchant","ShopHouse","Bridge_","SideGold","SideAqua","SideRose","SidePeach","FruitMarket","CanalLanding","Campanile"]:
		if tag in label:
			return true
	return false
