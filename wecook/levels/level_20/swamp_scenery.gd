extends "res://kitchen/world/stage_scenery.gd"

# A distinct wetland shore for the fixed kitchen rows and steerable raft. All additions
# remain visual children, never motion supports or interactive devices.
const Batch := preload("res://kitchen/world/static_mesh_batch.gd")
const ROCK := preload("res://assets/map/LS_ROCK.glb")
const STUMP := preload("res://assets/map/LS_PROP_STUMP.glb")
const MUSHROOM := preload("res://assets/map/LS_FR_MUSHROOM.glb")
const LOG_FENCE := preload("res://assets/map/LS_FR_LOG_FENCE.glb")
const TREE := preload("res://assets/map/LS_FR_GIANT_TREE.glb")
const BUSH := preload("res://assets/map/LS_PROP_BUSH.glb")
var wetlands := Art.new()
var pad_mesh := ArrayMesh.new()


func _ready() -> void:
	super._ready()
	# Darker jade water separates the lit wooden platforms from the bank.
	# Continue using the original animated water shader and its shift clock.
	if water.material_override is ShaderMaterial:
		water.material_override.set_shader_parameter("tint",Color("456b52"))
	add_child(wetlands)
	_make_pad_mesh()
	_banks()
	_wetland_islands()
	_lilies()
	_fixture_footings()
	# Consolidate the existing side trees, rocks and foam in the same rigid
	# scenery hierarchy; no additional mesh resources or duplicate GLBs.
	for mesh in art.find_children("*","MeshInstance3D",true,false):
		var size: Vector3 = mesh.global_basis.get_scale().abs()*mesh.get_aabb().size
		if size[size.max_axis_index()] <= 0.65:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.batch_details(0.0)
	Batch.batch_region(art,0.0,2,true)
	wetlands.batch_details(0.0)
	Batch.batch_region(wetlands,0.0,2,true)


func _wetland_islands() -> void:
	# Distinct little marsh inlets in the middle of the distant banks.
	for z in [-14.10,14.10]:
		var p := Vector3(0,-1.10,z)
		_island(p,Vector2(2.0,1.10),z*.24)
		wetlands.prop(STUMP,p+Vector3(-.35,.66,0),1.3,z*.22)
		_tree_roots(p+Vector3(-.35,.41,.0),z)
		for j in 4:
			_reeds(p+Vector3(-1.2+j*.8,.25,-.35),1)
		var log:=wetlands.box(p+Vector3(.6,.36,-.18),Vector3(.28,.28,1.55),"74563c")
		log.rotation.y=1.18
		log.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Irregular islands outside the floating kitchens' travel, not new floor.
	# Each cap and bank use one small faceted mesh, rather than rock piles.
	for side in [-1,1]:
		for i in range(3):
			var x: float=side*(15.2+.62*sin(i*1.7))
			var pos := Vector3(x,-1.02,-9.25+i*9.25)
			_island(pos,Vector2(2.75,2.50),i*1.47)
			wetlands.prop(ROCK,pos+Vector3(-side*.95,.33,.75),1.66,i*.9)
			wetlands.prop(TREE,pos+Vector3(side*.7,1.5,-.35),3.6+0.2*(i%2),i*1.8)
			wetlands.prop(BUSH,pos+Vector3(-side*.42,.79,-.6),1.4,side*.5)
			_tree_roots(pos+Vector3(side*.45,.4,-.35),i*.8)
			for bank_i in 4:
				var q:=pos+Vector3(-side*(1.0+.30*sin(bank_i*2.2)),.26,-1.35+bank_i*.82)
				_reeds(q,side)
		# In front and behind the play area, low marsh islets: no tree
		# canopy intersects the platform silhouette.
		for i in range(2):
			var p:=Vector3(side*(7.6+i*3.10),-1.00,9.10+.46*i)
			_island(p,Vector2(1.80,1.25),side*i*.9)
			wetlands.prop(STUMP,p+Vector3(0,.60,.05),.95+i*.2,i*1.4)
			wetlands.prop(BUSH,p+Vector3(.47,.61,.15),1.0,i*.5)
			_tree_roots(p+Vector3(0,.38,.2),i*2.1)
			for j in 3:
				_reeds(p+Vector3(-1.12+j*.76,.24,-.55),side)
			var log:=wetlands.box(p+Vector3(side*.63,.36,-.14),Vector3(.25,.25,1.65),"74563c")
			log.rotation.y=side*.76
			log.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_island(Vector3(side*8.9,-1.03,-9.6),Vector2(2.25,1.3),side*2.1)
		_tree_roots(Vector3(side*8.9,-.58,-9.6),side*1.8)


func _island(p: Vector3, radii: Vector2, seed: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var a := TAU*i/12.0
		var b := TAU*(i+1)/12.0
		var pa := Vector3(cos(a)*radii.x,0,sin(a)*radii.y)*(1.0+.17*sin(i*2.4+seed))
		var pb := Vector3(cos(b)*radii.x,0,sin(b)*radii.y)*(1.0+.17*sin((i+1)%12*2.4+seed))
		var ta := pa*.83+Vector3.UP*.60
		var tb := pb*.83+Vector3.UP*.60
		for v in [pa,ta,pb,pb,ta,tb]:
			st.add_vertex(v)
	st.generate_normals()
	var body:=wetlands.shape(st.commit(),p,"625740")
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var a:=TAU*i/12.0
		var b:=TAU*(i+1)/12.0
		var pa:=Vector3(cos(a)*radii.x,0,sin(a)*radii.y)*(.83*(1.0+.17*sin(i*2.4+seed)))
		var pb:=Vector3(cos(b)*radii.x,0,sin(b)*radii.y)*(.83*(1.0+.17*sin((i+1)%12*2.4+seed)))
		for v in [Vector3.UP*.65,pa+Vector3.UP*.60,pb+Vector3.UP*.60]:
			st.add_vertex(v)
	st.generate_normals()
	var top:=wetlands.shape(st.commit(),p,"6e814c")
	top.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _tree_roots(p: Vector3, seed: float) -> void:
	for j in 5:
		var d:=Vector3(cos(seed+j*TAU/5.0),0,sin(seed+j*TAU/5.0))
		var mid:=p+d*.50+Vector3.UP*.08
		var end:=p+d*(.96+.25*cos(seed+j*1.7))-Vector3.UP*.21
		var a:=wetlands.beam(p+Vector3.UP*.34,mid,.17,"756042")
		var b:=wetlands.beam(mid,end,.105,"756042")
		a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _make_pad_mesh() -> void:
	# One notched ten-triangle lily silhouette, shared by every floating pad.
	var shape := SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(10):
		var a := (0.36 + float(i)*(TAU-0.72)/10.0)
		var b := (0.36 + float(i+1)*(TAU-0.72)/10.0)
		shape.set_normal(Vector3.UP)
		shape.add_vertex(Vector3.ZERO)
		shape.set_normal(Vector3.UP)
		shape.add_vertex(Vector3(cos(a),0,sin(a))*0.5)
		shape.set_normal(Vector3.UP)
		shape.add_vertex(Vector3(cos(b),0,sin(b))*0.5)
	pad_mesh = shape.commit()


func _banks() -> void:
	for side in [-1,1]:
		# Sparse stepped outcrops define a shoreline instead of a flat,
		# repetitive edge. Everything is beyond the rafts' sweep envelopes.
		for i in 3:
			var z := -10.20+i*10.25
			var x: float = side*(15.25 + 0.35*sin(i*2.6))
			var p := Vector3(x,-0.72,z)
			wetlands.prop(ROCK,p,1.75+0.27*(i%2),i*1.3)
			wetlands.prop(BUSH,p+Vector3.UP*0.57,1.22,side*0.65)
			_reeds(Vector3(x-side*0.68,-0.77,z+0.76),side)
		for z in [-9.50,9.50]:
			var p := Vector3(side*(7.5 if z>0 else 9.0),-0.80,z)
			wetlands.prop(ROCK,p,1.25,side*0.8)
			wetlands.prop(STUMP,p+Vector3.UP*0.30,0.85,side*0.33)
			_reeds(p+Vector3(side*0.86,0,0.30),side)
			wetlands.prop(MUSHROOM,p+Vector3(side*0.55,0.33,-0.25),0.54,0.6)
		# Old weathered log barrier on the far shoreline only, never a new
		# traversable bridge near the central game lanes.
		wetlands.prop(LOG_FENCE,Vector3(side*16.9,-0.55,0),2.8,PI/2)
		var root := Vector3(side*13.75,-0.70,9.86)
		for i in 2:
			var log := wetlands.box(root+Vector3(0.45*i,0.03,0.21*i),
				Vector3(0.28,0.18,1.28),"8e7850")
			log.rotation.y = -side*0.67+0.32*i
			log.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _reeds(p: Vector3, side: int) -> void:
	for i in 4:
		var start := p+Vector3((i-1.5)*0.17,0,0.12*cos(i))
		var blade := wetlands.beam(start,start+Vector3(side*(i-1.5)*0.17,0.55+0.12*(i%3),0.08*sin(i)),
			0.06,"779044" if i%2==0 else "416d39")
		blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _lilies() -> void:
	# Floating pads are kept in the visual margins, not between platforms.
	var sites := [Vector3(-5.8,-0.695,-5.8),Vector3(5.8,-0.695,-5.8),
		Vector3(-5.8,-0.695,5.8),Vector3(5.8,-0.695,5.8),Vector3(-11.25,-0.695,3.7),
		Vector3(11.35,-0.695,-3.9),Vector3(-8.15,-0.695,6.8),Vector3(8.25,-0.695,-6.5),Vector3(-9.45,-0.695,-4.5),Vector3(10.1,-0.695,5.15),Vector3(-6.6,-0.695,13.6),Vector3(6.6,-0.695,-13.6)]
	for i in sites.size():
		for j in 5:
			var at: Vector3 = sites[i]+Vector3(0.72*cos(j*TAU/5.0),0.007*j,0.76*sin(j*TAU/5.0))
			var leaf := wetlands.shape(pad_mesh,at,"76a74d" if j==1 else "4b8443")
			leaf.scale = Vector3.ONE*(0.65+0.08*j)
			leaf.rotation.y = i*1.8+j*0.65
			leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i%2 == 0:
			var bloom := wetlands.orb(sites[i]+Vector3.UP*0.08,Vector3(0.19,0.11,0.19),"e9d6b9")
			bloom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Furniture sits on narrow submerged timber footings, exactly beneath the
# occupied table footprint. These are visual-only, not a floor or a dock.
func _fixture_footings() -> void:
	for i in 4:
		var d:=Vector3(sin(i*PI/2),0,-cos(i*PI/2))
		var along:=Vector3(-d.z,0,d.x)
		var width:=12.98 if i==0 else 11.8
		var size:=Vector3(width,.50,1.10) if i%2==0 else Vector3(1.10,.50,width)
		wetlands.box(d*8.26+Vector3.DOWN*.34,size,"5d4533")
		for j in range(9):
			var p:=d*8.26+along*(j-4)*1.18
			wetlands.box(p+Vector3.DOWN*.61,Vector3(.24,.58,.24),"73543a")
			wetlands.ring(p+Vector3.DOWN*.43,.17,.045,"b8a06f")
	# Low navigator buoys in the outer corners; no collision or walkable area.
	for sx in [-1,1]:
		for sz in [-1,1]:
			var p:=Vector3(sx*7.0,-.68,sz*7.0)
			wetlands.orb(p,Vector3(.38,.25,.38),"bd6538")
			wetlands.ring(p+Vector3.UP*.08,.22,.045,"f5dfad")
			wetlands.beam(p,p+Vector3.UP*.43,.09,"b19862")
			wetlands.orb(p+Vector3.UP*.44,Vector3(.14,.13,.14),"e9ba52")
