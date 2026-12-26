extends "res://kitchen/world/motion_piece.gd"

const Pavilion := preload("res://levels/level_13/shore_pavilion.tscn")
const Terrace := preload("res://levels/level_13/shore_terrace.tscn")
const Art := preload("res://kitchen/world/stage_art.gd")
var quay := Art.new()
var boats: Array[Node3D] = []
var flags: Array[Node3D] = []
static var waves: ImageTexture
static var shore: ImageTexture


func _ready() -> void:
	add_child(quay)
	_water()
	var simple := get_viewport().has_meta("kitchen_preview")
	for side in [-1,1]:
		var x: float = 15.5 * side
		quay.box(Vector3(x,-.5,0),Vector3(3.8,1,16),"88655e")
		for i in range(-6,7):
			quay.box(Vector3(side*13.75,0,i*1.14),Vector3(.42,.24,1.105),"e8c391")
		# Modular waterside cafe and pavilion; no physics bodies, never on cook decks.
		for z in [-3.65,3.65]:
			var pavilion := Pavilion.instantiate() as Node3D
			quay.add_child(pavilion)
			pavilion.position = Vector3(side*13.88,0.0,z)
			pavilion.rotation.y = 0.0 if side > 0 else PI
		var terrace := Terrace.instantiate() as Node3D
		quay.add_child(terrace)
		terrace.position = Vector3(side*13.88,0.0,0.0)
		terrace.rotation.y = 0.0 if side>0 else PI

		_boat(side)
		for i in range(-2,3):
			quay.box(Vector3(12.31*side,-.45,i*1.96),Vector3(.36,.95,.36),"784236")
			quay.box(Vector3(12.31*side,.06,i*1.96),Vector3(.42,.12,.42),"ce925a")
	quay.box(Vector3(0,-.55,-8.55),Vector3(24,1.1,3.3),"73505a")
	quay.prop(preload("res://assets/map/LS_CASTLE_BRIDGE.glb"),Vector3(0,.35,-7.25),3.9)
	for i in [-3,-2,-1,1,2,3]:
		var x: float = i*3.17
		quay.prop(preload("res://assets/map/LS_HOUSE_B.glb") if i%2 else preload("res://assets/map/LS_HOUSE_A.glb"),
			Vector3(x,1.44,-8.84),3.45)
		if not simple:
			_awning(x,i)
	quay.prop(preload("res://assets/map/LS_CASTLE_TOWER.glb"),Vector3(0,2.5,-10),5.7)
	if simple:
		return
	for i in range(-12,13):
		var at := Vector3(i*.62,1.21+.34*cos(i*PI/6),-6.7)
		if i > -12:
			quay.beam(Vector3((i-1)*.62,1.21+.34*cos((i-1)*PI/6),-6.7),at,.026,"53383e")
		quay.orb(at-Vector3.UP*.09,Vector3(.115,.17,.115),"ffdb79",true)
		if i%3 == 0:
			flags.append(quay.box(at-Vector3.UP*.17,Vector3(.23,.34,.04),"ee6250" if i%2 else "28aaa4"))
	for x in [-11.8,-8.26,8.26,11.8]:
		quay.box(Vector3(x,-.46,4.6),Vector3(1.02,.92,1.34),"784236")
		_post(x,5.14)
		var keg := CylinderMesh.new()
		keg.top_radius = .25
		keg.bottom_radius = .23
		keg.height = .58
		quay.shape(keg,Vector3(x,.3,4.49),"a96439")
		for y in [.13,.48]:
			quay.ring(Vector3(x,y,4.49),.247,.021,"483852")


func _water() -> void:
	var sea := quay.box(Vector3(0,-.92,0),Vector3(70,.1,45),"187c91")
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/map_sea.gdshader")
	if not waves:
		var noise := FastNoiseLite.new()
		noise.frequency = .056
		noise.seed = 371
		var image := noise.get_seamless_image(128,128)
		image.generate_mipmaps()
		waves = ImageTexture.create_from_image(image)
		# Distance to the kitchen and the two banks, in world metres.
		var mask := Image.create(192,128,false,Image.FORMAT_R8)
		for y in 128:
			for x in 192:
				var p := Vector2(x-95.5,y-63.5)*.15
				var edge := ((p-Vector2(-1.77,0)).abs()-Vector2(3.54,5.31)).max(Vector2.ZERO).length()
				var island := (Vector2(absf(p.x)-10.03,p.y).abs()-Vector2(2.36,4.13)).max(Vector2.ZERO).length()
				edge = minf(edge,island)
				var depth := maxf(0,minf(edge,minf(13.6-absf(p.x),p.y+6.9)))
				mask.set_pixel(x,y,Color(1-(depth+.98)/6,0,0))
		mask.generate_mipmaps()
		shore = ImageTexture.create_from_image(mask)
	material.set_shader_parameter("waves",waves)
	material.set_shader_parameter("coast",shore)
	material.set_shader_parameter("coast_range",6.0)
	material.set_shader_parameter("coast_origin",Vector2(-14.4,-9.6))
	material.set_shader_parameter("coast_size",Vector2(28.8,19.2))
	material.set_shader_parameter("sunset",true)
	sea.material_override = material


func _boat(side: int) -> void:
	var boat := Art.new()
	quay.add_child(boat)
	boats.append(boat)
	boat.position = Vector3(-6.49 if side<0 else 4.72,-.75,-2.85)
	boat.orb(Vector3.ZERO,Vector3(1,.56,2.91),"95392e" if side>0 else "22546c")
	boat.orb(Vector3(0,.16,0),Vector3(.88,.31,2.65),"fac573")
	boat.orb(Vector3(0,.23,0),Vector3(.73,.22,2.4),"703634")
	for z in [-.53,0,.53]:
		boat.box(Vector3(0,.35,z),Vector3(.82,.065,.19),"c98746")
	boat.beam(Vector3(-.51,.16,-.84),Vector3(.5,.53,.78),.064,"ffe3aa")


func _post(x: float,z: float) -> void:
	quay.box(Vector3(x,.42,z),Vector3(.125,.9,.125),"573f50")
	quay.box(Vector3(x,.93,z),Vector3(.24,.32,.24),"ffb94b",true)
	quay.box(Vector3(x,1.14,z),Vector3(.33,.09,.33),"44334a")


func _cafe(x: float,z: float) -> void:
	quay.box(Vector3(x,.47,z),Vector3(.86,.1,.86),"fff0b5")
	quay.box(Vector3(x,.23,z),Vector3(.14,.45,.14),"a46032")
	for side in [-1,1]:
		quay.box(Vector3(x,.19,z+side*.63),Vector3(.43,.38,.39),"944737")
	quay.orb(Vector3(x,.6,z),Vector3(.28,.28,.28),"e4583b")


func _awning(x: float,i: int) -> void:
	for j in range(-3,4):
		var tone := "f8dcaa" if j%2 else ("bb3d30" if i%2 else "169084")
		quay.box(Vector3(x+j*.32,1.3,-7.28),Vector3(.32,.12,.92),tone).rotation.x = .31
		quay.orb(Vector3(x+j*.32,1.13,-6.84),Vector3(.32,.32,.12),tone)
	quay.box(Vector3(x,.45,-7.12),Vector3(2,.36,.45),"ad5b38")
	for j in 8:
		quay.orb(Vector3(x-.87+j*.25,.73,-7.1),Vector3(.34,.37,.38),"57913b")
		quay.orb(Vector3(x-.87+j*.25,.9,-7.02),Vector3(.18,.16,.18),"ff7061")


func seek(seconds: float) -> void:
	for boat in boats:
		var t := seconds*1.4+boat.position.x
		boat.position.y = -.75 + .065*sin(t)
		boat.rotation.z = .065*cos(t)
		boat.rotation.y = .14*sin(t*.48)
	for flag in flags:
		flag.rotation.x = .32*sin(seconds*2.8+flag.position.x)
