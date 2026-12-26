extends "res://levels/level_15/desert_scenery_base.gd"

# Static oasis market, island foundations, plants and props are authored in
# oasis_market_decor.tscn, referenced directly by the kitchen scene.
# Lower only the underlying regional ground down to the visible underpass.
func _ready() -> void:
	super._ready()
	water.position.y=-3.05
	var decor := $MarketDecor
	for node in decor.get_children():
		if node is MultiMeshInstance3D:
			node.multimesh = node.multimesh.duplicate()
			for i in node.multimesh.instance_count:
				var trans: Transform3D = node.multimesh.get_instance_transform(i)
				node.multimesh.set_instance_transform(i, _compact_center(trans))
		elif node is Node3D:
			node.transform = _compact_center(node.transform)


func _compact_center(transform_in: Transform3D) -> Transform3D:
	var at := transform_in.origin
	if absf(at.x) > 3.1 or absf(at.z) > 3.1:
		return transform_in
	var factor := Vector3(.60, 1.0, .54)
	return Transform3D(transform_in.basis.scaled(factor), at * factor)
