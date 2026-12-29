extends "res://kitchen/world/motion_piece.gd"
# Reusable presentation only; no station, collision or recipe logic.
const StaticBatch := preload("res://kitchen/world/static_mesh_batch.gd")
const Art := preload("res://kitchen/world/stage_art.gd")
const Boat := preload("res://assets/shared/environment/water_life/boat.tscn")
const Buoy := preload("res://assets/shared/environment/water_life/buoy.tscn")
const Fish := preload("res://assets/shared/environment/water_life/fish_school.tscn")
const Crate := preload("res://assets/map/LS_PROP_CRATE.glb")
const Barrel := preload("res://assets/map/LS_PROP_BARREL.glb")
const Rock := preload("res://assets/map/LS_ROCK.glb")
const Bush := preload("res://assets/map/LS_PROP_BUSH.glb")
const HouseA := preload("res://assets/map/LS_HOUSE_A.glb")
const HouseB := preload("res://assets/map/LS_HOUSE_B.glb")
const Market := preload("res://assets/map/LS_CS_SHOP_B.glb")
const Lamp := preload("res://assets/map/LS_PROP_LAMP.glb")
var art := Art.new()
var floats: Array[Node3D] = []
var rng := RandomNumberGenerator.new()
func _ready() -> void:
	add_child(art)
	rng.seed = 21013
	_water()
	# Under-deck beams and pilings, plus asymmetrical service quays.
	for side in [-1,1]:
		for z in [-3.9,-2.2,0.0,2.2,3.9]:
			_post(Vector3(side*6.38,-0.2,z),1.0)
		art.box(Vector3(side*6.44,-.33,0),Vector3(.18,.32,8.5),"815335")
	for x in [-5.65,-3.7,-1.8,1.3,3.7,5.65]:
		_post(Vector3(x,-.2,4.09),.95)
	for x in [-6.48,-3.95,3.95,6.48]:
		_post(Vector3(x,-.2,-4.13),1.0)
	# Background waterfront has weathered stone retaining walls and pastel fishing huts.
	art.box(Vector3(0,-.59,-6.85),Vector3(17.6,1.07,3.45),"807d76")
	art.box(Vector3(0,-.06,-6.85),Vector3(17.75,.22,3.45),"d0ba91")
	for i in 16:
		var x := -8.25+i*1.1
		art.box(Vector3(x,-.26,-5.13),Vector3(1.06,.50,.26),"b0a18b")
		art.box(Vector3(x,.13,-5.15),Vector3(1.04,.12,.35),"cec3a6")
	for i in 5:
		var x := -6.7+i*3.4
		art.prop(HouseA if i%2==0 else HouseB,Vector3(x,1.2,-7.28),3.0+float(i%3)*.28,float(i%2)*.12)
		art.prop(Crate,Vector3(x-.8,.35,-5.7),.70,.25)
		art.prop(Barrel,Vector3(x+.62,.33,-5.62),.68,-.2)
		if i%2==0:
			art.prop(Lamp,Vector3(x+.12,.48,-5.43),1.16)
	# Harbour shopfronts: louvered signs, shallow shuttered windows, stacked fishing baskets.
	for x in [-6.9,-3.55,0.0,3.55,6.9]:
		for side in [-1,1]:
			art.box(Vector3(x+side*.48,.97,-6.17),Vector3(.47,.67,.055),"425f68")
			art.box(Vector3(x+side*.48,.97,-6.13),Vector3(.055,.67,.065),"d5d3b8")
			art.box(Vector3(x+side*.48,.97,-6.12),Vector3(.47,.055,.065),"d5d3b8")
		art.box(Vector3(x,1.43,-6.15),Vector3(.92,.19,.075),"327b85")
		art.box(Vector3(x,.27,-5.8),Vector3(.85,.15,.46),"93643e")
		art.prop(Crate,Vector3(x+.45,.37,-5.68),.43,.35)
		art.prop(Bush,Vector3(x-.75,.27,-5.81),.52)
	_awning(-4.6,-5.25,"317f87")
	_awning(4.7,-5.25,"ef8b59")
	# Two irregular little piers, moored rowing boats and floating markers.
	_dock(Vector3(-7.15,-.30,1.6),Vector2(1.3,3.3))
	_dock(Vector3(7.22,-.30,-1.2),Vector2(1.45,2.8))
	_dock(Vector3(4.8,-.30,4.7),Vector2(2.1,1.15))
	for pair in [[Vector3(-8.2,-.63,.45),.9],[Vector3(8.18,-.63,-.2),1.47],[Vector3(-3.6,-.63,5.45),.2],[Vector3(7.7,-.63,3.8),-.55]]:
		_float(Boat,pair[0],pair[1],1.15)
	for at in [Vector3(-7.1,-.69,-3.6),Vector3(7.3,-.69,2.4),Vector3(2.8,-.69,5.8),Vector3(-5.6,-.69,5.2)]:
		_float(Buoy,at,rng.randf_range(-.5,.5),.82)
	_float(Fish,Vector3(-8.6,-.72,3.7),.35,1.2)
	_float(Fish,Vector3(1.0,-.72,5.55),-.6,1.1)
	# Habitat and fishing equipment kept off the playable deck.
	for side in [-1,1]:
		for i in 5:
			var at := Vector3(side*(8.2+rng.randf_range(0,1.1)),-.48,-4.65+i*.56)
			art.prop(Rock,at,rng.randf_range(.46,1.1),rng.randf_range(0,TAU))
			if i%2==0:
				art.prop(Bush,at+Vector3.UP*.32,.65)
		for i in 3:
			var at := Vector3(side*(6.89+i*.29),.01,-3.85+float(i)*.35)
			art.prop(Crate,at+Vector3.UP*.28,.58,.2)
			art.ring(at+Vector3(.28,.02,.3),.16,.028,"d6b28a")
	# Nets stretched on timber rails and a small buoy line near catch basket.
	for side in [-1,1]:
		var a := Vector3(side*6.67,-.02,-3.45)
		var b := Vector3(side*6.67,-.02,-1.35)
		art.beam(a,b,.10,"795137")
		for i in 8:
			var z := -3.40+i*.26
			art.beam(Vector3(a.x,.12,z),Vector3(a.x,-.39,z+.24),.018,"bcab85")
			art.beam(Vector3(a.x,.12,z+.24),Vector3(a.x,-.39,z),.018,"bcab85")
	StaticBatch.batch_region(art, 4.0)
func _post(at: Vector3,h:float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius=.105
	mesh.bottom_radius=.125
	mesh.height=h
	mesh.radial_segments=10
	art.shape(mesh,at,"815437")
	art.ring(at+Vector3.UP*(h*.32),.118,.022,"c7b58d")
func _dock(at:Vector3,size:Vector2)->void:
	art.box(at-Vector3.UP*.13,Vector3(size.x,.32,size.y),"805438")
	var n:=ceili(size.y/.30)
	for i in n:
		art.box(at+Vector3(0,.07,(i+.5)*size.y/n-size.y*.5),Vector3(size.x,.12,size.y/n-.018),["d5a56c","c69860","ba8756"][i%3])
	for x in [-1,1]:
		for z in [-1,1]:
			_post(at+Vector3(x*(size.x*.5-.10),-.21,z*(size.y*.5-.1)),.86)
func _awning(x:float,z:float,hue:String)->void:
	for dx in [-.98,.98]:
		art.box(Vector3(x+dx,.95,z),Vector3(.10,1.75,.10),"785b3f")
	for i in 7:
		var xx:=x-.9+i*.3
		var roof:=art.box(Vector3(xx,1.80,z-.31),Vector3(.295,.09,1.2),"f9e2ae" if i%2 else hue)
		roof.rotation.x=.24
		art.box(Vector3(xx,1.64,z+.26),Vector3(.295,.23,.08),"f9e2ae" if i%2 else hue)
	art.box(Vector3(x,.44,z-.23),Vector3(1.87,.27,.52),"ba8954")
	art.prop(Barrel,Vector3(x+.57,.83,z-.25),.44)
	art.prop(Crate,Vector3(x-.51,.81,z-.24),.56)
func _float(scene:PackedScene,at:Vector3,yaw:float,sz:float)->void:
	var n:=scene.instantiate() as Node3D
	n.position=at
	n.rotation.y=yaw
	n.scale=Vector3.ONE*sz
	add_child(n)
	if n.has_method("seek"):
		floats.append(n)
func _water()->void:
	var sea:=art.box(Vector3(0,-.87,0),Vector3(70,.10,50),"187c91")
	var material:=ShaderMaterial.new()
	material.shader=preload("res://assets/shaders/map_sea.gdshader")
	var noise:=FastNoiseLite.new()
	noise.frequency=.056;noise.seed=371
	var image:=noise.get_seamless_image(128,128)
	image.generate_mipmaps()
	var mask:=Image.create(192,128,false,Image.FORMAT_R8)
	for y in 128:
		for x in 192:
			var at:=Vector2(x-95.5,y-63.5)*.15
			var dock:float=(at.abs()-Vector2(6.49,4.13)).max(Vector2.ZERO).length()
			var shore:float=maxf(0,at.y+5.13)
			var d:=minf(dock,shore)
			mask.set_pixel(x,y,Color(clampf(1-(d+.98)/6,0,1),0,0))
	mask.generate_mipmaps()
	material.set_shader_parameter("waves",ImageTexture.create_from_image(image))
	material.set_shader_parameter("coast",ImageTexture.create_from_image(mask))
	material.set_shader_parameter("coast_range",6.0)
	material.set_shader_parameter("coast_origin",Vector2(-14.4,-9.6))
	material.set_shader_parameter("coast_size",Vector2(28.8,19.2))
	sea.material_override=material
func seek(seconds:float)->void:
	for n in floats:n.seek(seconds)
