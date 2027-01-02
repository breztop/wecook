extends "res://kitchen/world/motion_piece.gd"

const Art := preload("res://kitchen/world/stage_art.gd")
const PITCH := 1.18
@export var tiles := Vector2i(5, 9)
@export_enum("Street","Basket","Raft","Mine","Castle","Steps","Bridge","Road","Landing") var style := 0
@export var rise := 0.0
@export var ramp := false
@export var begin := 0.0
@export var retract := false
@export var retract_signal := false
@export var landing := false
var art := Art.new()
var ropes := Art.new()
const SIGNAL_COLORS := [Color("#57ed88"), Color("#ffcc48"), Color("#ff5656")]
var signal_mesh: MultiMeshInstance3D
var signal_paint: StandardMaterial3D
var _signal_phase := -1


func bind(stations: Dictionary) -> void:
	super.bind(stations)
	if not retract_signal or not retract:
		return
	# Banks stay visible when the bridge itself is retracted. Reuse one
	# mesh/material; these are presentation only, never collision.
	signal_paint = StandardMaterial3D.new()
	signal_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var stripe := BoxMesh.new()
	stripe.size = Vector3(.18,.055,extent.y*1.6)
	stripe.material = signal_paint
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = stripe
	batch.instance_count = 2
	for i in 2:
		var edge := (extent.x+.17)*(-1 if i==0 else 1)
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,home+Vector3(edge,.075,0)))
	signal_mesh = MultiMeshInstance3D.new()
	signal_mesh.name = name + "Signal"
	signal_mesh.multimesh = batch
	get_parent().add_child(signal_mesh)


func bridge_phase(seconds: float) -> int:
	var phase := fposmod(seconds+delay,period)
	var closes := period*.6
	return 2 if phase>=closes else (1 if closes-phase<=2.5 else 0)



func height_at(point: Vector3) -> float:
	if ramp:
		return rise * clampf(0.5 - (point.z-position.z)/(2*extent.y),0,1)
	return rise


func _ready() -> void:
	add_child(art)
	add_child(ropes)
	extent = Vector2(tiles) * PITCH * 0.5
	var size := Vector3(extent.x * 2, 0.36, extent.y * 2)
	var body := StaticBody3D.new()
	body.name = "Floor"
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.position.y = -0.18
	body.add_child(shape)
	add_child(body)
	var edges := ["824e39","824024","764021","57292b","3b304f","786796","9d5621","343643","7d5778"]
	art.box(Vector3(0,-0.26,0),size+Vector3.UP*0.14,edges[style])
	if rise > 0 and not ramp:
		art.box(Vector3.DOWN * (rise*0.5+0.04),Vector3(size.x,rise,size.z),edges[style])
		art.position.y = rise
	match style:
		1,2:
			_wood(size)
		5:
			var steps := tiles.y * 3
			for i in steps:
				var y := rise * (1.0-(i+0.5)/steps)
				var z := -extent.y+(i+0.5)*size.z/steps
				art.box(Vector3(0,y-0.09,z),Vector3(size.x,0.18,size.z/steps-0.015),"a69fcd")
				art.box(Vector3(0,y-0.04,z+size.z/steps*0.5),Vector3(size.x,0.04,0.03),"68e6eb",true)
		6:
			for i in tiles.x:
				var x := -extent.x+(i+0.5)*PITCH
				art.box(Vector3(x,-0.04,0),Vector3(1.12,0.12,size.z),"b6814b")
				for sign_z in [-1,1]:
					art.box(Vector3(x,0,sign_z*(extent.y-0.09)),Vector3(1.1,0.06,0.095),"ffcb60")
		7:
			art.box(Vector3.ZERO,Vector3(size.x,0.04,size.z),"535062")
			for crossing in road_crosswalks():
				for i in 7:
					art.box(Vector3((i-3)*size.x/8,0.035,crossing.x),Vector3(size.x/14,0.025,crossing.y),"fff7d1")
			for sign_x in [-1,1]:
				art.box(Vector3(sign_x*(extent.x-0.17),0.03,0),Vector3(0.08,0.025,size.z),"ffbe41")
				for i in 3:
					art.box(Vector3(0,0.035,sign_x*(1.95+i*1.45)),Vector3(0.11,0.02,0.86),"f9e8d2")
		_:
			_tiles()
	if style == 3 or style == 4:
		for side in [-1,1]:
			art.box(Vector3(0,0.006,side*(extent.y-0.08)),Vector3(size.x,0.045,0.13),edges[style])


# Override only when the authored kitchen has different pedestrian access.
func road_crosswalks() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0,2.2)])


func _tiles() -> void:
	var colors := ["d2a879","d2a879","d2a879","cb854e","9486ac","9486ac","d2a879","4b4853","b9a4aa"]
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	var tile := BoxMesh.new()
	tile.size = Vector3(PITCH - 0.016,0.042,PITCH - 0.016)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	tile.material = paint
	batch.mesh = tile
	batch.instance_count = tiles.x*tiles.y
	for x in tiles.x:
		for z in tiles.y:
			var point := (Vector2(x,z)+Vector2.ONE*0.5)*PITCH - extent
			var i := x*tiles.y+z
			batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(point.x,0,point.y)))
			batch.set_instance_color(i,Color(colors[style]).darkened(0.025*((i*7+x*3)%5)))
	var floor_tiles := MultiMeshInstance3D.new()
	floor_tiles.multimesh = batch
	art.add_child(floor_tiles)


func _wood(size: Vector3) -> void:
	var bamboo := style == 2
	var count := (tiles.x if bamboo else tiles.y)*3
	for i in count:
		var shade: String = ["d59b51","e7b664","ce9044","e6a55b"][i%4]
		if bamboo:
			var x := (i+0.5)*size.x/count-extent.x
			var log_mesh := CylinderMesh.new()
			log_mesh.top_radius = 0.201
			log_mesh.bottom_radius = 0.201
			log_mesh.radial_segments = 8
			log_mesh.height = size.z
			art.shape(log_mesh,Vector3(x,-0.16,0),shade).rotation.x = PI/2
		else:
			var z := (i+0.5)*size.z/count-extent.y
			art.box(Vector3(0,-0.035,z),Vector3(size.x,0.1,size.z/count-0.015),shade)
	for sx in [-1,1]:
		art.box(Vector3(sx*(extent.x-0.08),0,0),Vector3(0.15,0.2,size.z),"925126")
		art.box(Vector3(0,0,sx*(extent.y-0.08)),Vector3(size.x,0.2,0.15),"925126")
		for sz in [-1,1]:
			var at := Vector3(sx*(extent.x-0.12),0,sz*(extent.y-0.12))
			art.box(at,Vector3(0.28,0.72,0.28),"89542e")
			art.ring(at+Vector3.UP*0.18,0.18,0.05,"efc477")
			if not bamboo:
				ropes.beam(at,at+Vector3(sx*1.4,4.5,sz*1.8),0.065,"ffdc90")
				ropes.beam(at,at+Vector3(sx*2.3,4.5,sz*0.6),0.065,"c79850")
		if bamboo:
			for j in tiles.x:
				art.ring(Vector3((j+0.5)*PITCH-extent.x,-0.08,sx*(extent.y-0.14)),0.23,0.047,"ffdf87").rotation.x=PI/2


func offset(seconds: float) -> Vector3:
	return super.offset(maxf(0,seconds-begin))


func seek(seconds: float) -> void:
	super.seek(seconds)
	if landing:
		visible = seconds >= begin
		$Floor.collision_layer = int(visible)
	if retract:
		var phase := fposmod(seconds+delay,period)/period
		visible = phase < 0.6
		$Floor.collision_layer = int(visible)
		art.position.y = -0.38*smoothstep(0.52,0.6,phase)
		if is_instance_valid(signal_mesh):
			var value := bridge_phase(seconds)
			if value != _signal_phase:
				signal_paint.albedo_color = SIGNAL_COLORS[value]
				_signal_phase = value
	if style == 1 and begin > 0:
		ropes.visible = seconds < begin
