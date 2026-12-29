extends "res://kitchen/world/motion_piece.gd"
## Visual-only coastline; collision/interaction uses explicitly authored independent deck nodes.
const Art:=preload("res://kitchen/world/stage_art.gd")
const Boat:=preload("res://assets/shared/environment/water_life/boat.tscn")
const Buoy:=preload("res://assets/shared/environment/water_life/buoy.tscn")
const Fish:=preload("res://assets/shared/environment/water_life/fish_school.tscn")
const HouseA:=preload("res://assets/map/LS_HOUSE_A.glb")
const HouseB:=preload("res://assets/map/LS_HOUSE_B.glb")
const SushiCart:=preload("res://assets/map/LS_CS_SUSHI_CART.glb")
const HotStall:=preload("res://assets/map/LS_CS_RAMEN_STALL.glb")
const Blossom:=preload("res://assets/map/LS_CS_BLOSSOM_TREE.glb")
const Crate:=preload("res://assets/map/LS_PROP_CRATE.glb")
const Barrel:=preload("res://assets/map/LS_PROP_BARREL.glb")
const Rock:=preload("res://assets/map/LS_ROCK.glb")
const Bush:=preload("res://assets/map/LS_PROP_BUSH.glb")
const Lantern:=preload("res://assets/map/LS_CS_LANTERN_STRING.glb")
@export var chapter:=22
var art:=Art.new()
var floats:Array[Node3D]=[]
var zones:Array[Rect2]=[]
func _ready()->void:
	add_child(art)
	if chapter==22:
		zones=[Rect2(-7.67,-4.72,7.08,8.26),Rect2(.59,-3.54,7.08,8.26),Rect2(-.59,-.59,1.18,2.36)]
	else:
		zones=[Rect2(-8.26,-3.54,5.90,3.54),Rect2(-8.26,0,3.54,3.54),Rect2(-2.36,-1.18,1.18,1.18),Rect2(-1.18,-4.72,4.72,5.90),Rect2(-1.18,1.18,3.54,1.18),Rect2(3.54,0,1.18,1.18),Rect2(4.72,-1.18,4.72,4.72),Rect2(5.9,3.54,3.54,1.18)]
	_water()
	# Background quay, different stall silhouettes, no walkable collision.
	art.box(Vector3(.5,-.59,-6.95),Vector3(22,1.09,3.35),"8e8c80")
	art.box(Vector3(.5,-.05,-6.95),Vector3(22.1,.22,3.35),"dbc69b")
	for i in 19:
		var x:float=-9.8+i*1.15
		art.box(Vector3(x,-.24,-5.29),Vector3(1.11,.48,.24),"a29b82")
		art.box(Vector3(x,.13,-5.27),Vector3(1.11,.12,.36),"ded3b9")
	for i in 6:
		var x:float=-8.2+i*3.4
		art.prop(HouseA if i%2==0 else HouseB,Vector3(x,1.18,-7.45),2.9+float(i%3)*.18,.10*(i%2))
		art.prop(SushiCart if chapter==22 else HotStall,Vector3(x,.75,-5.85),1.55,(-1 if i%2 else 1)*.11)
		art.prop(Crate,Vector3(x-.95,.28,-5.62),.52,.15)
		art.prop(Barrel,Vector3(x+.95,.29,-5.65),.62,-.2)
	if chapter==22:
		art.prop(Blossom,Vector3(-9.95,.98,-6.2),2.4,.1)
		art.prop(Blossom,Vector3(9.8,.98,-6.0),2.2,.5)
	art.prop(Lantern,Vector3(.25,2.02,-5.17),4.1,0)
	# Posts around only true outside platform edges, never block a connecting bridge.
	for rect in zones:
		if rect.size.x<1.3:continue
		for x in [rect.position.x+.12,rect.end.x-.12]:
			for z in [rect.position.y+.12,rect.end.y-.12]:
				var at:=Vector3(x,-.20,z)
				if chapter==23 and (Rect2(-2.36,-1.18,1.18,1.18).grow(.28).has_point(Vector2(x,z)) or Rect2(3.54,0,1.18,1.18).grow(.28).has_point(Vector2(x,z))):continue
				_post(at)
		# Fascia and structural piers are underneath the playable deck.
		for i in range(1,int(rect.size.x/1.18)):
			var x:float=rect.position.x+i*1.18
			_post(Vector3(x,-.30,rect.end.y-.10),.65)
	# Decorative boats float clear of the decks and passage openings.
	var boats_positions: Array[Vector3]=[Vector3(-9.1,-.64,.8),Vector3(8.9,-.64,1.9),Vector3(-3.7,-.64,5.3),Vector3(4.0,-.64,6.1)]
	if chapter==23:boats_positions=[Vector3(-8.5,-.64,1.3),Vector3(10.1,-.64,1.9),Vector3(-3.8,-.64,4.7),Vector3(3.0,-.64,4.3)]
	for i in boats_positions.size():_float(Boat,boats_positions[i],.4+i*.7,1.26)
	for at in [Vector3(-8.2,-.69,-3.7),Vector3(9.0,-.69,-2.9),Vector3(-1.7,-.69,5.6),Vector3(.5,-.69,5.9)]:_float(Buoy,at,.42,.94)
	_float(Fish,Vector3(-8.9,-.69,3.2),.2,1.3)
	_float(Fish,Vector3(.3,-.69,4.1),-.8,1.25)
	for side in [-1,1]:
		for i in 5:
			var at:=Vector3(side*(9.0+sin(i*1.8)*.24),-.55,-4.7+i*.57)
			art.prop(Rock,at,1.0-.09*(i%3),i*.6)
			if i%2==0:art.prop(Bush,at+Vector3.UP*.30,.61)
func _post(at:Vector3,h:=.86)->void:
	var mesh:=CylinderMesh.new();mesh.top_radius=.10;mesh.bottom_radius=.12;mesh.height=h;mesh.radial_segments=10
	art.shape(mesh,at,"805438")
	art.ring(at+Vector3.UP*(h*.32),.115,.020,"d2be95")
func _float(scene:PackedScene,at:Vector3,yaw:float,sz:float)->void:
	var n:=scene.instantiate() as Node3D
	n.position=at;n.rotation.y=yaw;n.scale=Vector3.ONE*sz
	add_child(n)
	if n.has_method("seek"):floats.append(n)
func _water()->void:
	var sea:=art.box(Vector3(0,-.87,0),Vector3(70,.10,50),"187c91")
	var mat:=ShaderMaterial.new();mat.shader=preload("res://assets/shaders/map_sea.gdshader")
	var noise:=FastNoiseLite.new();noise.frequency=.056;noise.seed=371
	var image:=noise.get_seamless_image(128,128);image.generate_mipmaps()
	var mask:=Image.create(256,160,false,Image.FORMAT_R8)
	for y in 160:
		for x in 256:
			var p:=Vector2(x-127.5,y-79.5)*.14
			var d:=maxf(0,p.y+5.3)
			for zone in zones:
				var e:=((p-zone.get_center()).abs()-zone.size*.5).max(Vector2.ZERO).length()
				d=minf(d,e)
			mask.set_pixel(x,y,Color(clampf(1-(d+.98)/6,0,1),0,0))
	mask.generate_mipmaps()
	mat.set_shader_parameter("waves",ImageTexture.create_from_image(image))
	mat.set_shader_parameter("coast",ImageTexture.create_from_image(mask))
	mat.set_shader_parameter("coast_range",6.0)
	mat.set_shader_parameter("coast_origin",Vector2(-17.92,-11.2))
	mat.set_shader_parameter("coast_size",Vector2(35.84,22.4))
	sea.material_override=mat
func seek(seconds:float)->void:
	for boat in floats:boat.seek(seconds)
