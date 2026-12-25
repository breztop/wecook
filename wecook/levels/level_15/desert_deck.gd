extends "res://levels/shared/chapter_deck.gd"

# Actual uneven flagstone outlines, staggered courses, thin mortar. Walk mesh
# remains smooth and deterministic; all paths are unobstructed.
func _tiles() -> void:
	art.box(Vector3(0,-0.016,0),Vector3(extent.x*2,0.035,extent.y*2),"aa815d")
	var rng := RandomNumberGenerator.new()
	rng.seed=15621 + int(position.x*270) + int(position.z*70)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shades := ["d5b68c","c0a17b","d8b98e","d1af83","dfc4a0","c2a27b"]
	match paving:
		"prep_clay":shades=["c18d70","d0a482","bf946e","d5a780","cba17a"]
		"oven_stone":shades=["ad957b","bbab95","c6b69d","b69f8b","bca58f"]
		"service_cream":shades=["e0cbb2","d7bfa0","ead5bb","dbc4a8","cdb99f"]
	var z := -extent.y
	while z < extent.y-0.001:
		var depth := minf(rng.randf_range(0.52,0.91),extent.y-z)
		var x := -extent.x
		while x < extent.x-0.001:
			var w := minf(rng.randf_range(0.75,1.59),extent.x-x)
			if w < 0.12: break
			var a:=x+0.016; var b:=x+w-0.016
			var c:=z+0.015; var d:=z+depth-0.015
			var cham:=minf(0.12,minf(w,depth)*0.2)
			var pts: Array[Vector2]=[Vector2(a+cham,c),Vector2(b-cham,c),Vector2(b,c+cham),Vector2(b,d-cham),Vector2(b-cham,d),Vector2(a+cham,d),Vector2(a,d-cham),Vector2(a,c+cham)]
			var tint:=Color(shades[rng.randi_range(0,shades.size()-1)])
			for i in range(1,pts.size()-1):
				for p in [pts[0],pts[i],pts[i+1]]:
					mesh.set_color(tint)
					mesh.set_normal(Vector3.UP)
					mesh.add_vertex(Vector3(p.x,0.021,p.y))
			x+=w
		z+=depth
	var instance:=MeshInstance3D.new()
	instance.mesh=mesh.commit()
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=0.92
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	instance.material_override=material
	art.add_child(instance)
