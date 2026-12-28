extends RefCounted
## Level-08-only geometry policy. The shared StageArt default remains unchanged.
const PLANKS := preload("basket_planks.gdshader")
const CLOUDS := preload("cloud_sea.gdshader")
const CLOUD_NOISE := preload("cloud_noise.tres")
const CLOTH := preload("balloon_cloth.gdshader")
static var envelope: ArrayMesh
static var rings: Dictionary = {}

# These 0.1–0.18m fittings cover only a few pixels in the standard camera.
# The silhouette and radii stay exact, rather than scaling them down.
static func ring(art, at: Vector3, radius: float,width: float,color: String) -> MeshInstance3D:
	var key := Vector2(radius,width)
	if not rings.has(key):
		var torus:=TorusMesh.new()
		torus.inner_radius=radius-width
		torus.outer_radius=radius+width
		torus.rings=24 if radius>.30 else 16
		torus.ring_segments=6 if radius>.30 else 5
		rings[key]=torus
	return art.shape(rings[key],at,color)

static func deck_floor(parent: Node3D, size: Vector2) -> void:
	var floor_mesh:=PlaneMesh.new()
	floor_mesh.size=size
	var mat:=ShaderMaterial.new()
	mat.shader=PLANKS
	var node:=MeshInstance3D.new()
	node.name="ContinuousDeck"
	node.mesh=floor_mesh
	node.material_override=mat
	node.position.y=.003
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

static func cloud_sea(parent: Node3D) -> ShaderMaterial:
	var mesh:=PlaneMesh.new()
	mesh.size=Vector2(110,100)
	var material:=ShaderMaterial.new()
	material.shader=CLOUDS
	material.set_shader_parameter("cloud_noise",CLOUD_NOISE)
	var node:=MeshInstance3D.new()
	node.name="CloudSea"
	node.mesh=mesh
	node.material_override=material
	node.position.y=-4.52
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return material

# One connected envelope instead of eleven overlapping spheres. Smooth normals
# and fine shader seams keep the characteristic striped fabric.
static func _profile(t: float,a: float) -> Vector3:
	var radius:=1.39*sin(t*PI)*(1.04-.12*t)*(1.0+.025*cos(a*10.0))
	var y:=.13+1.0*cos(t*PI)-.19*t*t
	return Vector3(radius*sin(a),y,radius*cos(a))

static func _balloon_mesh() -> ArrayMesh:
	if envelope!=null:
		return envelope
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS:=40
	const LAT:=14
	# Separate UV seam vertices preserve the ten panel bands.
	for j in LAT+1:
		var t:=float(j)/LAT
		for i in SEGMENTS+1:
			var a:=TAU*float(i)/SEGMENTS
			var at:=_profile(t,a)
			var tangent:=_profile(t,a+.002)-_profile(t,a-.002)
			var down:=_profile(minf(1,t+.002),a)-_profile(maxf(0,t-.002),a)
			var normal:=down.cross(tangent).normalized()
			if at.y>.97:normal=Vector3.UP
			elif at.y<-.92:normal=Vector3.DOWN
			st.set_normal(normal)
			st.set_uv(Vector2(float(i)/SEGMENTS,t))
			st.add_vertex(at)
	for j in LAT:
		for i in SEGMENTS:
			var a:=j*(SEGMENTS+1)+i
			var b:=a+SEGMENTS+1
			if j!=0:
				for index in [a,a+1,b]:st.add_index(index)
			if j!=LAT-1:
				for index in [a+1,b+1,b]:st.add_index(index)
	envelope=st.commit()
	return envelope

static func dress_balloon(balloon: Node3D, tint: Color) -> void:
	for node in balloon.get_children():
		if str(node.name).begins_with("Panel") or node.name==&"Canopy":
			balloon.remove_child(node)
			node.free()
	var cloth:=MeshInstance3D.new()
	cloth.name="ClothEnvelope"
	cloth.mesh=_balloon_mesh()
	var mat:=ShaderMaterial.new()
	mat.shader=CLOTH
	mat.set_shader_parameter("band_a",tint)
	mat.set_shader_parameter("band_b",Color("#f6dca0"))
	cloth.material_override=mat
	cloth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	balloon.add_child(cloth)
	# A defined neck and crossed supporting lines stay visible below the envelope.
	var art:=preload("res://kitchen/world/stage_art.gd").new()
	balloon.add_child(art)
	var collar:=CylinderMesh.new()
	collar.top_radius=.28
	collar.bottom_radius=.24
	collar.height=.28
	collar.radial_segments=12
	art.shape(collar,Vector3(0,-1.15,0),"9c5c2c")
	for side in [-1,1]:
		art.beam(Vector3(.35*side,-1.16,.25),Vector3(.46*side,-2.41,.29),.037,"f2c783")
		art.beam(Vector3(.35*side,-1.16,-.25),Vector3(.46*side,-2.41,-.29),.037,"f2c783")
