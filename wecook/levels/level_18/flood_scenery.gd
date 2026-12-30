extends "res://kitchen/world/stage_scenery.gd"

# Rolling forest river becomes a mineral lava channel. Only visual segments scroll.
const REED := preload("res://assets/shared/environment/vegetation/reed_patch_low.tscn")
const DRIFTWOOD := preload("res://assets/shared/environment/vegetation/driftwood.tscn")
const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
const Batch := preload("res://kitchen/world/static_mesh_batch.gd")
const BARREL := preload("res://assets/map/LS_PROP_BARREL.glb")
const CRATE := preload("res://assets/map/LS_PROP_CRATE.glb")
const ROCK := preload("res://assets/map/LS_ROCK.glb")
const TREE := preload("res://assets/map/LS_PINE.glb")
const BROADLEAF := preload("res://assets/map/LS_TREE.glb")
const FLOWER := preload("res://assets/map/LS_PROP_FLOWER.glb")
const MUSHROOM := preload("res://assets/map/LS_FR_MUSHROOM.glb")
const BUSH := preload("res://assets/map/LS_PROP_BUSH.glb")
const STUMP := preload("res://assets/map/LS_PROP_STUMP.glb")
const SEGMENT_COUNT := 6
const SEGMENT_SPAN := 8.0
const SCROLL_SPEED := 1.65
const GROUND_Y := -0.27
var rolling := Node3D.new()
var segments: Array[Node3D] = []
var forest_segments: Array[Node3D] = []
var mine_segments: Array[Node3D] = []
var flotsam := Node3D.new()
var groups: Array[Node3D] = []
var anchors: Array[Vector3] = []
var lava_paint: ShaderMaterial
var flood_paint: ShaderMaterial
var terrain_paint: ShaderMaterial
var ash_materials: Array[StandardMaterial3D] = []
var forest_mesh_cache := {}
var trim_hidden := false


func _ready() -> void:
	# Do not build the generic stationary mine. Preserve inherited roots used
	# by the shared controller and the inherited water property.
	add_child(art)
	add_child(bank)
	add_child(sky)
	water = art.box(Vector3(0,-.80,0),Vector3(95,.2,95),"167d91")
	var lava := art.box(Vector3(0,-1.65,0),Vector3(95,.16,95),"c34517")
	_lava_surface(lava)
	_flood_surface()
	for tone in ["3c3434","51403a","69514a"]:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(tone)
		material.roughness = .96
		ash_materials.append(material)
	add_child(rolling)
	for i in SEGMENT_COUNT:
		var segment := Art.new()
		rolling.add_child(segment)
		segments.append(segment)
		var forest := Art.new()
		var mine := Art.new()
		segment.add_child(forest)
		segment.add_child(mine)
		forest_segments.append(forest)
		mine_segments.append(mine)
		for side in [-1.0,1.0]:
			_bank_band(segment,side,i*1.9+side)
			_rock_edge(forest,i,side)
			_forest_decor(forest,i,side)
			_volcanic_decor(mine,i,side)
		# Each biome is independently batched and recycled with its parent;
		# never flatten across groups that move during the conversion.
		for region in [forest,mine]:
			region.batch_details(0.0)
			Batch.batch_region(region,0.0,2,true)
		# Batch the shared shore rocks separately from the moving biome props.
		forest.hide()
		mine.hide()
		segment.batch_details(0.0)
		Batch.batch_region(segment,0.0,2,true)
		forest.show()
	add_child(flotsam)
	flotsam.hide()
	_debris(Vector3(-4.65,0,-1.80),0)
	_debris(Vector3(4.55,0,1.85),1)
	_debris(Vector3(4.45,0,-1.50),2)
	_debris(Vector3(-4.55,0,1.65),3)


func _plant(region: Node3D, scene: PackedScene, at: Vector3, span: float, yaw: float) -> Node3D:
	var obj: Node3D = region.prop(scene, at, span, yaw)
	var bounds := ItemView.model_bounds(obj)
	if bounds.has_volume():
		obj.position.y = GROUND_Y - bounds.position.y * obj.scale.y
	for mesh in obj.find_children("*","MeshInstance3D",true,false):
		# LS_TREE is a pink map tree. Reuse its geometry with two cached
		# woodland-leaf colors, preserving the authored trunk and batching.
		if scene==BROADLEAF:
			var key: RID = mesh.mesh.get_rid()
			if not forest_mesh_cache.has(key):
				var copy_mesh: Mesh = mesh.mesh.duplicate()
				for surface in copy_mesh.get_surface_count():
					var material: Material = copy_mesh.surface_get_material(surface)
					if material is StandardMaterial3D and "pink" in material.resource_name:
						var green := material.duplicate() as StandardMaterial3D
						green.albedo_color = Color("78ad50") if "light" in material.resource_name else Color("4e914c")
						copy_mesh.surface_set_material(surface,green)
				forest_mesh_cache[key] = copy_mesh
			mesh.mesh = forest_mesh_cache[key]
		if span < 1.7:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return obj


func _rock_edge(region: Node3D, index: int, side: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 180013 + index*193 + (31 if side>0 else 0)
	for i in 3:
		var z := -2.7+i*2.55+rng.randf_range(-.28,.28)
		_plant(region,ROCK,Vector3(side*rng.randf_range(6.95,7.45),0,z),rng.randf_range(.82,1.4),rng.randf_range(0,TAU))


func _forest_decor(region: Node3D, index: int, side: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 180113 + index*193 + (31 if side>0 else 0)
	# Layer broadleaf canopy, pines, undergrowth and ground flowers.
	for i in 3:
		var z := -2.75+i*2.65+rng.randf_range(-.20,.20)
		_plant(region,BROADLEAF if rng.randf()>.30 else TREE,Vector3(side*rng.randf_range(8.8,11.5),0,z),rng.randf_range(3.1,4.15),rng.randf_range(0,TAU))
		_plant(region,BUSH,Vector3(side*rng.randf_range(7.7,8.6),0,z+.36),rng.randf_range(1.0,1.4),rng.randf_range(0,TAU))
		_plant(region,FLOWER if i%2==0 else MUSHROOM,Vector3(side*rng.randf_range(7.5,8.6),0,z-.65),rng.randf_range(.46,.70),rng.randf_range(0,TAU))
		_plant(region,REED,Vector3(side*7.35,0,z+.68),.80,i*.95)
	_plant(region,DRIFTWOOD,Vector3(side*8.0,0,1.1),1.15,index*.95)
	_plant(region,TREE,Vector3(side*13.1,0,rng.randf_range(-1.75,1.75)),3.7,rng.randf_range(0,TAU))


func _ash_rock(region: Node3D, at: Vector3, span: float, yaw: float, shade: int) -> void:
	var rock := _plant(region,ROCK,at,span,yaw)
	for mesh in rock.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = ash_materials[shade%ash_materials.size()]


func _dead_tree(region: Node3D, at: Vector3, height: float, yaw: float) -> void:
	# A burnt trunk and three irregular snapped branches, made from shared
	# low-face beams rather than a new tree mesh.
	var lean := Vector3(cos(yaw),0,sin(yaw))*.18
	var fork := at+Vector3.UP*height*.55+lean*.50
	var tip := at+Vector3.UP*height+lean
	region.beam(at,fork,.23,"322824")
	region.beam(fork,tip,.15,"3b2e29")
	for j in 3:
		var angle := yaw+j*2.4
		var branch := Vector3(cos(angle),.8,sin(angle))*(.44+float(j%2)*.18)
		region.beam(fork+Vector3.UP*j*.13,fork+Vector3.UP*j*.13+branch,.085,"43342e")


func _volcanic_decor(region: Node3D, index: int, side: float) -> void:
	# Scorched stone slopes, fractured rocks and bare trees. The eruptive
	# landscape deliberately omits the ordinary mine buildings.
	var rng := RandomNumberGenerator.new()
	rng.seed = 180213 + index*193 + (31 if side>0 else 0)
	for i in 4:
		var z := -2.8+i*1.85+rng.randf_range(-.16,.16)
		_ash_rock(region,Vector3(side*rng.randf_range(6.95,7.65),0,z),rng.randf_range(.95,1.55),rng.randf_range(0,TAU),i%3)
		_ash_rock(region,Vector3(side*rng.randf_range(9.2,12.0),0,z),rng.randf_range(1.9,3.25),rng.randf_range(0,TAU),(i+1)%3)
		if i%2==0:
			_dead_tree(region,Vector3(side*rng.randf_range(8.0,9.0),GROUND_Y,z+.3),rng.randf_range(1.9,2.8),rng.randf_range(0,TAU))
		# Scatter ash and small broken rock pieces outside the lane.
		for j in 2:
			var p := Vector3(side*rng.randf_range(7.8,10.5),0,z+rng.randf_range(-.42,.42))
			_ash_rock(region,p,rng.randf_range(.28,.53),rng.randf_range(0,TAU),j+1)
	_ash_rock(region,Vector3(side*13.1,0,rng.randf_range(-1.8,1.8)),3.5,rng.randf_range(0,TAU),1)


func _hide_static_trim() -> void:
	var trim := get_parent().get("trim") as Node3D
	if trim == null:
		return
	for model in trim.get_children():
		if model is Node3D and ("LS_MN_HEADFRAME" in model.scene_file_path or "LS_MN_CART" in model.scene_file_path):
			model.hide()
	trim_hidden = true


func _lava_surface(lava: MeshInstance3D) -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform float clock;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){
vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
vec2 p=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz*.73;
p.y-=clock*.55;
	vec2 q=p+vec2(noise(p*.7),noise(p*.7+22.))*1.35;
float n=noise(q)+.34*noise(q*2.8)+.11*noise(q*8.);
float channel=n+.09*sin(clock*.32+q.x*.42+q.y*.31);
float crack=smoothstep(.53,.92,channel);
float core=smoothstep(.76,1.05,channel);
float veins=1.-smoothstep(.012,.055,abs(n-.56));
float pulse=.75+.25*sin(clock*.7+noise(q)*9.);
vec3 basalt=mix(vec3(.10,.055,.062),vec3(.27,.13,.105),smoothstep(.35,.88,n));
ALBEDO=mix(basalt,vec3(.92,.27,.035),max(crack*.94,veins*.48));
ALBEDO=mix(ALBEDO,vec3(1.0,.72,.15),core*.57);
EMISSION=(vec3(1.0,.26,.028)*crack*.65+vec3(.95,.49,.08)*core*.5+vec3(.9,.24,.06)*veins*.18)*pulse;
ROUGHNESS=.86;
}
"""
	lava_paint = ShaderMaterial.new()
	lava_paint.shader = shader
	lava.material_override = lava_paint


func _bank_band(region: Node3D, side: float, seed: float) -> void:
	var outward := Vector2(side,0)
	var along := Vector2(0,1)
	var near := 6.45
	var far := 31.0
	var start := -SEGMENT_SPAN*.5
	var finish := SEGMENT_SPAN*.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var topsoil := Color("806b58")
	var stone := Color("60514b")
	var top_y := GROUND_Y
	for i in 8:
		var ta := lerpf(start,finish,float(i)/8)
		var tb := lerpf(start,finish,float(i+1)/8)
		var wa := near+sin(PI*i/8.0)*(.33*sin(i*1.7+seed)+.12*cos(i*2.5))
		var wb := near+sin(PI*(i+1)/8.0)*(.33*sin((i+1)*1.7+seed)+.12*cos((i+1)*2.5))
		var a := outward*wa+along*ta
		var b := outward*wb+along*tb
		var c := outward*far+along*ta
		var d := outward*far+along*tb
		var pa := Vector3(a.x,top_y,a.y)
		var pb := Vector3(b.x,top_y,b.y)
		var pc := Vector3(c.x,top_y,c.y)
		var pd := Vector3(d.x,top_y,d.y)
		_face(st,[pa,pb,pc,pc,pb,pd],Vector3.UP,topsoil)
		# Waterline has stepped strata, not a thin flat platform.
		var foot_a := a-outward*.35
		var foot_b := b-outward*.35
		var qa := Vector3(foot_a.x,-1.10,foot_a.y)
		var qb := Vector3(foot_b.x,-1.10,foot_b.y)
		var ra := qa-Vector3.UP*1.2
		var rb := qb-Vector3.UP*1.2
		var normal := Vector3(-outward.x,.2,-outward.y).normalized()
		_face(st,[pa,qa,pb,pb,qa,qb],normal,stone.lightened(.12))
		_face(st,[qa,ra,qb,qb,ra,rb],normal,stone)
	var mesh: MeshInstance3D = region.shape(st.commit(),Vector3.ZERO,"ffffff")
	if terrain_paint == null:
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
uniform float lava_progress;
uniform float clock;
varying vec2 ground_uv;
varying float shore_z;
void vertex(){ground_uv=VERTEX.xz; shore_z=(MODEL_MATRIX*vec4(VERTEX,1.)).z;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 p=ground_uv;
	float broad=noise(p*.46);
	float gravel=noise(p*3.)*.55+hash(floor(p*13.))*.45;
	vec3 dust=COLOR.rgb*(.81+.24*broad+.16*gravel);
	ALBEDO=mix(dust,dust*vec3(.81,.91,.68),smoothstep(.72,.95,broad)*.28);
	float front=clamp((shore_z+12.)/24.,0.,1.);
	float burnt=smoothstep(front-.07,front+.07,lava_progress);
	if (lava_progress<=0.) burnt=0.;
	if (lava_progress>=1.) burnt=1.;
	vec3 grass=mix(vec3(.23,.43,.17),vec3(.36,.49,.20),broad)*(.82+.20*gravel);
	float split=noise(p*.65)+.26*noise(p*1.9);
	float fissure=(1.-smoothstep(.012,.052,abs(split-.62)))*smoothstep(.43,.69,broad);
	vec3 ash=mix(vec3(.115,.087,.081),vec3(.24,.17,.14),broad)*(.83+.25*gravel);
	ash=mix(ash,vec3(.62,.085,.018),fissure*.68);
	ALBEDO=mix(grass,ash,burnt);
	EMISSION=vec3(.86,.085,.012)*fissure*burnt*(.38+.12*sin(clock*.68+p.y));
	ROUGHNESS=.94;
}
"""
		terrain_paint = ShaderMaterial.new()
		terrain_paint.shader = shader
	mesh.material_override = terrain_paint
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _face(st: SurfaceTool, vertices: Array, normal: Vector3, tint: Color) -> void:
	for i in range(0,vertices.size(),3):
		var a: Vector3 = vertices[i]
		var b: Vector3 = vertices[i+1]
		var c: Vector3 = vertices[i+2]
		# Godot front faces are clockwise. Normalize both opposing banks,
		# avoiding the backface lighting inversion on the opposite shore.
		if (b-a).cross(c-a).dot(normal)>0:
			var swap := b
			b = c
			c = swap
		for vertex in [a,b,c]:
			st.set_normal(normal)
			st.set_color(tint)
			st.add_vertex(vertex)


func _flood_surface() -> void:
	# Same ripple style; a molten front advances downstream onto the existing
	# river over the six-second transition clock.
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform vec3 tint : source_color = vec3(.09,.46,.57);
uniform float clock;
uniform float lava_progress;
void fragment(){
	vec2 p=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz;
	float front=clamp((p.y+12.)/24.+.027*sin(p.x*1.8)+.02*sin(p.x*3.4+p.y),0.,1.);
	if (lava_progress>=1.0 || (lava_progress>0.0 && front<lava_progress)) discard;
	p.y-=clock*1.12;
	float ripple=sin(p.x*3.+sin(p.y*4.1+clock)+clock)+cos(p.y*6.2-clock*1.7+sin(p.x*4.));
	float stream=sin(p.y*2.1+sin(p.x*2.4)*.65);
	float foam=(1.-smoothstep(.0,.032,front-lava_progress))*smoothstep(.01,.08,lava_progress)*(1.-smoothstep(.94,1.,lava_progress));
	ALBEDO=tint*(.96+ripple*.09+stream*.07)+vec3(.30,.44,.45)*smoothstep(1.55,2.,ripple)+vec3(.44,.46,.42)*foam;
	EMISSION=vec3(.65,.22,.04)*foam*.14;
	ROUGHNESS=.42;
}
"""
	flood_paint = ShaderMaterial.new()
	flood_paint.shader = shader
	flood_paint.set_shader_parameter("tint",Color("167d91"))
	water.material_override = flood_paint


func _debris(home: Vector3, kind: int) -> void:
	var cluster := Art.new()
	flotsam.add_child(cluster)
	groups.append(cluster)
	anchors.append(home)
	cluster.position = home
	# Flat timbers, small broken crate fragments and faded barrels read as
	# scattered debris, distinctly lower than cooking platforms.
	var color := "8a664b" if kind%2 == 0 else "9a7850"
	for i in 3:
		var beam := cluster.box(Vector3((i-1)*0.36,0.035,0.12*(i%2)),
			Vector3(0.24,0.13,1.38-0.18*i),color)
		beam.rotation.y = 0.26+0.16*i
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var item := cluster.prop(BARREL if kind%2 == 0 else CRATE,Vector3(0.55,0.14,-0.16),0.72,0.35)
	for mesh in item.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:
		# Short cream wake streaks avoid a costly transparent plane.
		var foam := cluster.box(Vector3((i-0.5)*0.7,-0.035,0.75+0.08*i),
			Vector3(0.05,0.013,0.72-0.15*i),"a8dce4")
		foam.rotation.y = 0.22
		foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Batch.batch_region(cluster,0.0,2,true)


func _biome_conversion(world_z: float, progress: float) -> float:
	if progress <= 0.0:
		return 0.0
	if progress >= 1.0:
		return 1.0
	var front := clampf((world_z+12.0)/24.0,0.0,1.0)
	return smoothstep(front-.12,front+.12,progress)


func seek(seconds: float) -> void:
	super.seek(seconds)
	if not trim_hidden:
		_hide_static_trim()
	lava_paint.set_shader_parameter("clock",seconds)
	var melt := smoothstep(change_at-6.0,change_at,seconds)
	water.position.y = lerpf(-.80,-1.49,melt) if melt < 1.0 else -3.6
	flood_paint.set_shader_parameter("lava_progress",melt)
	terrain_paint.set_shader_parameter("lava_progress",melt)
	terrain_paint.set_shader_parameter("clock",seconds)
	var length := SEGMENT_COUNT*SEGMENT_SPAN
	for i in segments.size():
		var z := fposmod(i*SEGMENT_SPAN+seconds*SCROLL_SPEED+length*.5,length)-length*.5
		segments[i].position.z = z
		var blend := _biome_conversion(z,melt)
		# Vegetation sinks into the soil as mine features emerge behind the
		# molten front. No nodes are created, replaced or deleted at runtime.
		forest_segments[i].visible = blend<.98
		mine_segments[i].visible = blend>.02
		forest_segments[i].scale.y = maxf(.001,1.0-blend)
		mine_segments[i].scale.y = maxf(.001,blend)
	flotsam.visible = melt < .999
	if not flotsam.visible:
		return
	for i in groups.size():
		var bob := seconds*.74+i*1.73
		var fade := 1.0-_biome_conversion(anchors[i].z,melt)
		groups[i].visible = fade>.02
		groups[i].position = anchors[i]+Vector3(.18*sin(bob*.45),
			water.position.y+.16+.035*sin(bob),.26*sin(bob*.62))
		groups[i].rotation.y = i*1.15+.12*sin(bob*.55)
		groups[i].scale = Vector3.ONE*fade
