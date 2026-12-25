extends "res://kitchen/world/stage_scenery.gd"

const ROCK := preload("res://assets/map/LS_ROCK.glb")
const BARREL := preload("res://assets/map/LS_PROP_BARREL.glb")
const CRATE := preload("res://assets/map/LS_PROP_CRATE.glb")
const PALM := preload("res://assets/map/LS_DL_BCH_PALM.glb")

# Regional base: actual softly rippled sand plane, not a flat water recolour.
func _ready() -> void:
	add_child(art)
	add_child(bank)
	add_child(sky)
	water = art.box(Vector3(0,-0.83,0),Vector3(95,0.18,95),"d2a06a")
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
void fragment(){
  vec2 p = (INV_VIEW_MATRIX * vec4(VERTEX,1.0)).xz;
  float waves = 0.5+0.24*sin(p.x*0.8 + sin(p.y*1.62)*0.6) + 0.14*cos(p.y*3.15+p.x*0.45);
  float fine = fract(sin(dot(floor(p*20.0),vec2(12.9898,78.233)))*43758.5453);
  ALBEDO = mix(vec3(.60,.34,.15),vec3(.83,.57,.31),clamp(waves,0.,1.)) + (fine-.5)*.035;
  ROUGHNESS = .91;
  SPECULAR = .18;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	water.material_override = material


# Hand-built stratified rock mesh. Several broad horizontal strata create
# a readable canyon silhouette without adding collision or huge textures.
func mesa(at: Vector3, width: float, height: float, depth: float, seed: int) -> MeshInstance3D:
	var rows := [0.0,0.12,0.38,0.43,0.64,0.72,0.91,1.0]
	var taper := [1.02,1.05,0.94,0.97,0.82,0.85,0.72,0.58]
	var colors := ["a95d3b","c7834e","b8673e","db9560","bb754b","e2a66e","c98858"]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 12
	for band in rows.size()-1:
		var lower: float = rows[band]
		var upper: float = rows[band+1]
		for i in sides:
			var a := _rock_point(float(i),sides,lower,float(taper[band]),width,height,depth,seed)
			var b := _rock_point(float(i+1),sides,lower,float(taper[band]),width,height,depth,seed)
			var c := _rock_point(float(i+1),sides,upper,float(taper[band+1]),width,height,depth,seed)
			var d := _rock_point(float(i),sides,upper,float(taper[band+1]),width,height,depth,seed)
			var tint := Color(colors[band]).lightened(0.035*sin(i*1.4+seed))
			for v in [a,b,c,a,c,d]:
				tool.set_color(tint)
				tool.add_vertex(v)
	for i in sides:
		for v in [Vector3(0,height,0),_rock_point(float(i),sides,1.0,0.58,width,height,depth,seed),_rock_point(float(i+1),sides,1.0,0.58,width,height,depth,seed)]:
			tool.set_color(Color("e6ad78"));tool.add_vertex(v)
	tool.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.93
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = paint
	bank.add_child(mesh)
	mesh.position = at
	return mesh

func _rock_point(i: float, sides: int, y: float, taper: float, width: float, height: float, depth: float, seed: int) -> Vector3:
	var angle := i*TAU/float(sides)
	var radial := 1.0+0.12*sin(angle*3+seed)+0.09*cos(angle*5+seed*0.5)
	return Vector3(cos(angle)*width*0.5*taper*radial + y*0.22*sin(seed),y*height,sin(angle)*depth*0.5*taper*radial+y*0.13*cos(seed))

func tint_prop(scene: PackedScene, at: Vector3, span: float, tint: Color, yaw := 0.0) -> Node3D:
	var node := bank.prop(scene,at,span,yaw)
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var source: Material = mesh.get_active_material(i)
			if source is StandardMaterial3D:
				var paint: StandardMaterial3D = source.duplicate()
				paint.albedo_color *= tint
				paint.roughness = 0.85
				mesh.set_surface_override_material(i,paint)
	return node

func gravel(center: Vector3, count: int, spread_x: float, spread_z: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new();rng.seed = seed
	for i in count:
		var at := center+Vector3(rng.randf_range(-spread_x,spread_x),0,rng.randf_range(-spread_z,spread_z))
		var width := rng.randf_range(0.13,0.43)
		bank.orb(at,Vector3(width,width*0.48,width*0.73),["b47e50","deb38b","bb8959"][i%3])

func seek(_seconds: float) -> void:
	pass


# Lightweight original desert fauna and vegetation, geometry only, no physics.
func cactus(at:Vector3, height:float, yaw:float)->void:
	var model:=preload("res://kitchen/world/stage_art.gd").new()
	bank.add_child(model)
	model.position=at;model.rotation.y=yaw;model.scale=Vector3.ONE*height
	var green:="427d59"
	var light:="699766"
	var trunk:=CylinderMesh.new();trunk.top_radius=.092;trunk.bottom_radius=.115;trunk.height=.79;trunk.radial_segments=10
	model.shape(trunk,Vector3(0,.40,0),green)
	model.orb(Vector3(0,.80,0),Vector3(.184,.18,.184),green)
	for side in [-1,1]:
		var y:=.36 if side<0 else .51
		model.beam(Vector3(0,y,0),Vector3(side*.23,y+.08,0),.15,green)
		var arm:=CylinderMesh.new();arm.top_radius=.070;arm.bottom_radius=.083;arm.height=.27;arm.radial_segments=10
		model.shape(arm,Vector3(side*.23,y+.21,0),green)
		model.orb(Vector3(side*.23,y+.35,0),Vector3(.14,.14,.14),green)
	for i in 6:
		var angle:=TAU*i/6.0
		model.box(Vector3(.101*cos(angle),.40,.101*sin(angle)),Vector3(.018,.72,.018),light)
	model.orb(Vector3(.0,.9,.0),Vector3(.12,.10,.13),"df8860")


func camel(at:Vector3, scale_factor:float, yaw:float)->void:
	var model:=preload("res://kitchen/world/stage_art.gd").new()
	bank.add_child(model)
	model.position=at;model.rotation.y=yaw;model.scale=Vector3.ONE*scale_factor
	var tan:="c99862"
	var shadow:="a8794e"
	# Long slender legs, pronounced shoulders, raised neck and separate snout.
	model.orb(Vector3(0,.91,0),Vector3(1.32,.64,.57),tan)
	model.orb(Vector3(-.12,1.24,0),Vector3(.68,.63,.57),tan)
	for x in [-.45,.45]:
		for z in [-.20,.20]:
			var knee:=Vector3(x+(.09 if x<0 else -.08),.39,z)
			model.beam(Vector3(x,.75,z),knee,.13,tan)
			model.beam(knee,Vector3(x+(.04 if x<0 else .07),.08,z),.10,shadow)
			model.orb(Vector3(x+(.04 if x<0 else .07),.065,z),Vector3(.19,.12,.14),"73503a")
	model.beam(Vector3(.51,.94,0),Vector3(.78,1.48,0),.24,tan)
	model.beam(Vector3(.78,1.48,0),Vector3(.96,1.76,0),.18,tan)
	model.orb(Vector3(1.03,1.73,0),Vector3(.43,.24,.24),tan)
	model.orb(Vector3(1.20,1.68,0),Vector3(.28,.18,.22),"b18356")
	for z in [-.09,.09]:
		model.orb(Vector3(.92,1.89,z),Vector3(.085,.21,.062),shadow)
		model.orb(Vector3(1.04,1.77,z*1.3),Vector3(.04,.04,.04),"422d22")
	model.beam(Vector3(-.62,.96,0),Vector3(-.82,.62,0),.065,shadow)
	model.orb(Vector3(-.84,.58,0),Vector3(.08,.17,.08),"71503d")
	# Woven caravan saddle and side packs distinguish the camel from a horse.
	model.box(Vector3(-.12,1.29,0),Vector3(.48,.12,.58),"a95b46")
	for side in [-1,1]:
		model.box(Vector3(-.17,1.0,side*.33),Vector3(.48,.42,.13),"c2804f")
		model.box(Vector3(-.17,1.0,side*.405),Vector3(.47,.075,.025),"dfc58e")
		model.box(Vector3(-.34,1.0,side*.407),Vector3(.055,.40,.025),"77553b")
