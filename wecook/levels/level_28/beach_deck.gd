extends "res://levels/shared/chapter_deck.gd"
## A flat playable sand core, with an organic sloping shore outside its collision.
var sand_material: ShaderMaterial
func _tiles() -> void:
	for child in art.get_children():
		child.free()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var core := PackedVector3Array()
	var shore := PackedVector3Array()
	# Sample a rounded rectangular perimeter; the outer apron dips to water.
	for side in 4:
		for i in 12:
			var t := float(i)/12.0
			var at := Vector2.ZERO
			match side:
				0: at = Vector2(lerpf(-extent.x,extent.x,t),-extent.y)
				1: at = Vector2(extent.x,lerpf(-extent.y,extent.y,t))
				2: at = Vector2(lerpf(extent.x,-extent.x,t),extent.y)
				3: at = Vector2(-extent.x,lerpf(extent.y,-extent.y,t))
			var normal := at.normalized()
			var ripple := .82 + .23*sin(i*.91+side*3.2)+.16*cos(i*1.81)
			core.append(Vector3(at.x,.018,at.y))
			var outer := at + normal*ripple
			shore.append(Vector3(outer.x,-.94,outer.y))
	for i in core.size():
		var j := (i+1)%core.size()
		# Clockwise perimeter: reverse triangle winding for upward normals.
		for v in [Vector3(0,.018,0),core[j],core[i],core[i],core[j],shore[j],core[i],shore[j],shore[i]]:
			surface.add_vertex(v)
	surface.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = surface.commit()
	sand_material = ShaderMaterial.new()
	sand_material.shader = preload("res://levels/level_28/beach_sand.gdshader")
	sand_material.set_shader_parameter("half_extent",extent)
	node.material_override = sand_material
	art.add_child(node)
func tide(progress: float) -> void:
	if sand_material:
		sand_material.set_shader_parameter("tide",progress)
