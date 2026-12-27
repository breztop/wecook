@tool
extends MeshInstance3D
## Editable decorative reef stone: the mesh is unique to this instance,
## while its surface material is shared. No physics or frame processing.
@export_range(0.0, 1.0, 0.001, "or_greater") var top_radius:float=0.72:
	set(value):
		top_radius=value
		_stone_mesh().top_radius=value
@export var stone_material:Material:
	set(value):
		stone_material=value
		_stone_mesh().material=value

func _stone_mesh()->CylinderMesh:
	if not mesh is CylinderMesh:
		var cylinder:=CylinderMesh.new()
		cylinder.bottom_radius=1.0
		cylinder.height=1.0
		cylinder.radial_segments=7
		mesh=cylinder
	return mesh as CylinderMesh

func _enter_tree()->void:
	var cylinder:=_stone_mesh()
	cylinder.top_radius=top_radius
	cylinder.material=stone_material
