extends "res://kitchen/world/motion_piece.gd"
# Visual coastline only. No gameplay or mechanism assumptions.
@export var coast_rects: Array[Rect2] = []
var floats:Array[Node3D]=[]
func _ready()->void:
	var ocean:=MeshInstance3D.new()
	var mesh:=BoxMesh.new();mesh.size=Vector3(90,.1,65)
	ocean.mesh=mesh;ocean.position.y=-.87
	var material:=ShaderMaterial.new()
	material.shader=preload("res://assets/shaders/map_sea.gdshader")
	var noise:=FastNoiseLite.new();noise.frequency=.056;noise.seed=371
	var waves:=noise.get_seamless_image(128,128);waves.generate_mipmaps()
	var mask:=Image.create(256,192,false,Image.FORMAT_R8)
	for y in mask.get_height():
		for x in mask.get_width():
			var at:=Vector2(float(x)/mask.get_width()*40.0-20.0,float(y)/mask.get_height()*30.0-15.0)
			var distance:=99.0
			for rect in coast_rects:
				var d:Vector2=(at-rect.get_center()).abs()-rect.size*.5
				distance=minf(distance,d.max(Vector2.ZERO).length())
			mask.set_pixel(x,y,Color(clampf(1.0-(distance+.95)/6.0,0,1),0,0))
	mask.generate_mipmaps()
	material.set_shader_parameter("waves",ImageTexture.create_from_image(waves))
	material.set_shader_parameter("coast",ImageTexture.create_from_image(mask))
	material.set_shader_parameter("coast_range",6.0)
	material.set_shader_parameter("coast_origin",Vector2(-20,-15))
	material.set_shader_parameter("coast_size",Vector2(40,30))
	ocean.material_override=material;add_child(ocean)
	for node in get_children():
		if node.has_method("seek") and node!=ocean:floats.append(node)
func seek(seconds:float)->void:
	for node in floats:node.seek(seconds)
