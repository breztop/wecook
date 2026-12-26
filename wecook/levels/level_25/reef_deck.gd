extends "res://levels/shared/chapter_deck.gd"
# Salt-worn slate and limestone, visual-only irregular stone surfaces.
func _tiles()->void:
	art.box(Vector3(0,-.018,0),Vector3(extent.x*2,.04,extent.y*2),"76898a")
	var r:=RandomNumberGenerator.new();r.seed=25011+int(position.x*49)+int(position.z*73)
	var mesh:=SurfaceTool.new();mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palette:=["aebdba","b9c5bd","a3b1ad","c4cdc0","929fa1","b4beb4"]
	var z:float=-extent.y
	while z<extent.y-.01:
		var len_z:=minf(r.randf_range(.65,1.12),extent.y-z)
		var x:float=-extent.x
		while x<extent.x-.01:
			var len_x:=minf(r.randf_range(.86,1.55),extent.x-x)
			var a:=x+.018;var b:=x+len_x-.018;var c:=z+.018;var d:=z+len_z-.018
			var chamfer:=minf(.14,minf(len_x,len_z)*.23)
			var points:=[Vector2(a+chamfer,c),Vector2(b-chamfer,c),Vector2(b,c+chamfer),Vector2(b,d-chamfer),Vector2(b-chamfer,d),Vector2(a+chamfer,d),Vector2(a,d-chamfer),Vector2(a,c+chamfer)]
			var hue:=Color(palette[r.randi_range(0,palette.size()-1)])
			for i in range(1,points.size()-1):
				for p in [points[0],points[i],points[i+1]]:
					mesh.set_color(hue);mesh.set_normal(Vector3.UP);mesh.add_vertex(Vector3(p.x,.025,p.y))
			x+=len_x
		z+=len_z
	var n:=MeshInstance3D.new();n.mesh=mesh.commit();var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true;m.roughness=.95;m.cull_mode=BaseMaterial3D.CULL_DISABLED
	n.material_override=m;art.add_child(n)
