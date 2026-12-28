extends "res://kitchen/world/room_motion.gd"

const Art := preload("res://kitchen/world/stage_art.gd")
const SKY := preload("res://levels/shared/skyline.tscn")
const SkyArt := preload("visuals/airship_art.gd")
const AEROSTAT := preload("res://assets/shared/sky/aerostat_a.tscn")
const CHAIR := preload("res://assets/furniture/furnishings/FU_CHAIR.glb")
const PLATE := preload("res://assets/equipment/containers/K_PLATE.glb")
const TABLE := preload("res://assets/furniture/furnishings/FU_TABLE_ROUND.glb")

@onready var burners: Array[Device] = [$PortValve, $Valve]
var scenery := Art.new()
var balloons: Node3D
var cloud_material: ShaderMaterial


func _ready() -> void:
	add_child(scenery)
	var district := SKY.instantiate()
	scenery.add_child(district)
	district.get_node("Foreground").hide()
	district.get_node("Backdrop").hide()
	district.get_node("Landscape").hide()
	cloud_material=SkyArt.cloud_sea(scenery)
	balloons = district.get_node("Silhouette")
	balloons.get_node("Aerostat-1").position = Vector3(-6.46, -0.91, -7.32)
	balloons.get_node("Aerostat-1").scale = Vector3.ONE * 0.92
	balloons.get_node("Aerostat1").position = Vector3(12.7, -1.74, -6.81)
	balloons.get_node("Distant-1").position = Vector3(-2.56, -1.94, -11.44)
	balloons.get_node("Distant1").position = Vector3(4.25, -1.9, -10.7)
	# Keep original four silhouettes and add two varied far silhouettes at
	# almost no geometry cost. All remain visual, not rideable platforms.
	var tints := [Color("#c75a3d"),Color("#d9a344"),Color("#40898b"),Color("#b76a45")]
	for i in balloons.get_child_count():
		SkyArt.dress_balloon(balloons.get_child(i),tints[i%tints.size()])
	for i in 2:
		var distant := AEROSTAT.instantiate() as Node3D
		balloons.add_child(distant)
		distant.position=Vector3(8.6 if i==0 else -10.2,-2.65,-13.8 if i==0 else -12.0)
		distant.scale=Vector3.ONE*(.5 if i==0 else .42)
		SkyArt.dress_balloon(distant,Color("#72a8a5") if i==0 else Color("#b3a175"))
	_terrace()
	for burner in burners:
		_burner(burner)


func seek(seconds: float) -> void:
	super.seek(seconds)
	balloons.position = Vector3(0.62 * sin(seconds * 0.27), 0.23 * sin(seconds * 0.65), 0)
	if cloud_material:
		cloud_material.set_shader_parameter("phase",seconds)


func support(point: Vector3) -> Piece:
	for burner in burners:
		var d := (point - burner.position).abs()
		if maxf(d.x, d.z) < Deck.PITCH * 0.5:
			return null
	return super.support(point)


func _burner(burner: Device) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(Deck.PITCH, 0.88, Deck.PITCH)
	collider.position.y = 0.44
	body.add_child(collider)
	burner.add_child(body)
	var art := burner.art
	art.box(Vector3.UP * 0.36, Vector3(1.14, 0.72, 1.14), "63332b")
	for y in [0.14, 0.68]:
		art.box(Vector3.UP * y, Vector3(1.17, 0.09, 1.17), "d48d42")
	var coils := Art.new()
	burner.add_child(coils)
	for side in [-1, 1]:
		for turn in 5:
			SkyArt.ring(coils, Vector3(side * 0.235, 0.98 + 0.072 * turn, 0), 0.18, 0.041, "c97933")
	coils.batch_details(0.0)


func _terrace() -> void:
	# The tables sit outside the playable space, alongside the two-cell pass.
	var terrace := Art.new()
	scenery.add_child(terrace)
	terrace.position = Vector3(-12.74, -0.43, -0.3)
	terrace.box(Vector3.DOWN * 0.37, Vector3(4.02, 0.64, 13.5), "6d3624")
	for row in 22:
		terrace.box(Vector3(0, 0, (row - 10.5) * 0.61), Vector3(4.02, 0.12, 0.59),
			"944823" if row % 2 else "af6437")
	for side in [-1, 1]:
		terrace.box(Vector3(side * 1.9, 0.35, 0), Vector3(0.2, 0.74, 13.5), "843d23")
		terrace.beam(Vector3(side * 1.9, 0.8, -6.75), Vector3(side * 1.9, 0.8, 6.75), 0.18, "ffda91")
		for z in [-6.5, -1.4, 5.9]:
			var foot := Vector3(side * 1.9, 0, z)
			terrace.beam(foot, foot + Vector3(side * 0.51, 6.4, -1.1), 0.11, "f7c973")
	for i in 4:
		var at := Vector3(0.23, 0.52, -5.4 + i * 3.29)
		var table := terrace.prop(TABLE,at,1.78)
		# Existing shared chairs/plates are decorative only, outside the arena.
		# A small table runner replaces the old 21-box floating checker cloth.
		var tabletop : AABB = table.transform * preload("res://kitchen/world/kitchen_item_view.gd").model_bounds(table)
		var top := Vector3(at.x,tabletop.end.y+.017,at.z)
		terrace.box(top,Vector3(1.15,.023,.55),"c5724e").rotation.y=.12
		for side in [-1,1]:
			terrace.prop(PLATE,top+Vector3(.23,.034,side*.36),.36)
			terrace.prop(CHAIR,at+Vector3(.05,-.14,side*1.12),.79,0 if side==1 else PI)
			var guest := at + Vector3(0.05, 0.25, side * 1.12)
			terrace.orb(guest, Vector3(0.74, 0.82, 0.74), "42936a" if side == 1 else "dc5633")
			terrace.orb(guest + Vector3.UP * 0.59, Vector3.ONE * 0.63, "ffc392")
			terrace.orb(guest + Vector3.UP * 0.78, Vector3(0.67, 0.42, 0.68), "5e3727")
	# Decorative barrel and small landing light outside the serving edge.
	for z in [-6.0,6.0]:
		var base := Vector3(-1.35,.1,z)
		terrace.box(base,Vector3(.44,.16,.44),"795333")
		terrace.box(base+Vector3.UP*.38,Vector3(.31,.63,.31),"a86c3c")
		terrace.box(base+Vector3.UP*.73,Vector3(.40,.11,.40),"deb570")
		terrace.orb(base+Vector3.UP*.84,Vector3(.23,.25,.23),"ffd990",true)
	terrace.batch_details(4.0)
