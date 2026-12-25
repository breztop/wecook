extends "res://levels/shared/chapter_deck.gd"

# Actual uneven flagstone outlines, staggered courses, thin mortar. Walk mesh
# remains smooth and deterministic; all paths are unobstructed.
func _tiles() -> void:
	art.box(Vector3(0,-0.016,0),Vector3(extent.x*2,0.035,extent.y*2),"aa815d")
	var rng := RandomNumberGenerator.new()
	rng.seed=16621 + int(position.x*270) + int(position.z*70)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shades := ["d5b68c","c0a17b","d8b98e","d1af83","dfc4a0","c2a27b"]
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

	# Thin sandstone coping with a repeating muted jade ceramic inlay.
	# This is level with the paving and entirely inside the collision footprint;
	# it makes dock islands read as permanent oasis masonry rather than floating slabs.
	var border := SurfaceTool.new()
	border.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		for axis in 2:
			var length := extent.x*2.0 if axis==0 else extent.y*2.0
			var edge:float = (extent.y if axis==0 else extent.x) - 0.10
			var tile_count:=roundi(length/.46)
			for i in tile_count:
				var along:float = -length*.5+(float(i)+.5)*length/tile_count
				var center:Vector2 = Vector2(along,side*edge) if axis==0 else Vector2(side*edge,along)
				var size:Vector2 = Vector2(length/tile_count-.018,.18) if axis==0 else Vector2(.18,length/tile_count-.018)
				var shade:=Color("c69760")
				if i%4==1 or i%4==3:shade=Color("d7b382")
				if i%4==2:shade=Color("648b75")
				_inlay_quad(border,center,size,.032,shade)
	var trim_mesh:=MeshInstance3D.new()
	trim_mesh.name="CeramicDockCoping"
	trim_mesh.mesh=border.commit()
	trim_mesh.material_override=material
	art.add_child(trim_mesh)

func _inlay_quad(surface:SurfaceTool,center:Vector2,size:Vector2,y:float,color:Color)->void:
	var half:=size*.5
	var corners:=[center-half,Vector2(center.x+half.x,center.y-half.y),center+half,Vector2(center.x-half.x,center.y+half.y)]
	for index in [0,1,2,0,2,3]:
		var point:Vector2=corners[index]
		surface.set_color(color);surface.set_normal(Vector3.UP);surface.add_vertex(Vector3(point.x,y,point.y))
