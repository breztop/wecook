extends Node3D
## Visual-only cutaway architecture: authored reusable venue exteriors and
## a common shell, with no physics, gameplay, network or editable furniture.
const SURFACE := preload("res://assets/restaurant/stage/surface.gdshader")
const StaticBatch := preload("res://kitchen/world/static_mesh_batch.gd")
# Static market exterior has lightweight repeated beams and awnings.
# Use one measured cell policy per venue; retain local culling elsewhere.
const VENUE_BATCH_CELL := [10.0,10.0,10.0,10.0,6.0,6.0,6.0,6.0,6.0,6.0,6.0,6.0]
const TERRACES := [
	preload("res://assets/restaurant/stage/components/storefront_terrace.tscn"),
	preload("res://assets/restaurant/stage/components/terrace_country.tscn"),
	preload("res://assets/restaurant/stage/components/terrace_courtyard.tscn"),
	preload("res://assets/restaurant/stage/components/terrace_market.tscn"),
	preload("res://assets/restaurant/stage/components/terrace_garden.tscn"),
	preload("res://assets/restaurant/stage/components/terrace_city.tscn"),
	preload("res://assets/restaurant/stage/components/terrace_market.tscn"),
	preload("res://assets/restaurant/stage/components/terrace_courtyard.tscn"),
	preload("res://assets/restaurant/stage/components/terrace_market.tscn"),
	preload("res://assets/restaurant/stage/components/terrace_market.tscn"),
	preload("res://assets/restaurant/stage/components/terrace_city.tscn"),
	preload("res://assets/restaurant/stage/components/terrace_market.tscn"),
]
const FLOWER_BORDER := preload("res://assets/restaurant/stage/components/flower_border.tscn")
const GARDEN_ROW := preload("res://assets/restaurant/stage/components/garden_row.tscn")
const RUG := preload("res://assets/furniture/furnishings/FU_RUG.glb")
const VENUES := [
	preload("res://assets/restaurant/stage/venues/venue_1.tscn"),
	preload("res://assets/restaurant/stage/venues/venue_2.tscn"),
	preload("res://assets/restaurant/stage/venues/venue_3.tscn"),
	preload("res://assets/restaurant/stage/venues/venue_4.tscn"),
	preload("res://assets/restaurant/stage/venues/venue_5.tscn"),
	preload("res://assets/restaurant/stage/venues/venue_6.tscn"),
	preload("res://assets/restaurant/stage/venues/venue_3.tscn"),
	preload("res://assets/restaurant/stage/venues/venue_4.tscn"),
	preload("res://assets/restaurant/stage/venues/venue_9.tscn"),
	preload("res://assets/restaurant/stage/venues/venue_2.tscn"),
	preload("res://assets/restaurant/stage/venues/venue_6.tscn"),
	preload("res://assets/restaurant/stage/venues/venue_9.tscn"),
]
# Exterior, trim, kitchen floor, dining floor, pavement, garden/road.
const PALETTES := [
	["d7baa0","527d77","e7dec8","c0cfca","ad7953","8b674d","b7a798","969081","718177"],
	["dcc7a5","876445","eee1c8","d3c7aa","b28a55","967047","c0b18a","a79c78","81945f"],
	["d7d5c3","6f8f9c","e0e6e6","b9cdd0","bcb4a0","a19985","c2bfb0","9caca8","718c87"],
	["d6b18e","915d4a","e0d9c7","b6b7ae","b38265","96684b","b2a99b","92928b","6c7d79"],
	["ded4b5","5d9273","e8e4d4","b6cec0","c8aa80","ad916b","c5bba1","aeb29a","729357"],
	["cabdb7","5b6076","e5e1de","bbc7c6","aa8d78","927460","b9b7b4","9faaa9","697d81"],
	["e6c8a4","99694c","e4e6d4","bdcdb8","c99769","997453","cabba1","b2a28b","748966"],
	["e9cca1","a3553e","eddcbd","d1c3aa","c59062","a97959","c9b49a","ae9b82","7a9660"],
	["d4e2dc","376f77","e5eee8","b4d5d1","bb9973","9f7d5b","c1d0ca","a8bcb5","6d9c9e"],
	["ead1ae","997047","f0e5c8","d9c99d","b88957","977044","ccb89d","b5a78b","87966b"],
	["e8c7a5","a45b42","e6dfca","c0cdc0","c78a59","9e7452","c3af9c","a69d89","788d80"],
	["d8dfd4","396c77","e1e9df","bdcfca","c3a373","94775d","becac3","9daea9","638c91"],
]
var parts: Dictionary = {}
var art: Node3D
var current_layout := -1

func configure(layout: int, theme: int) -> void:
	if is_instance_valid(art):
		remove_child(art)
		art.queue_free()
	art = Node3D.new()
	art.name = "VenueArt"
	add_child(art)
	current_layout = clampi(layout,0,VENUES.size()-1)
	var p: Array = PALETTES[current_layout]
	var wood: String = p[1] if theme == 0 or (current_layout == 7 and theme == 7) or current_layout in [8,9,10,11] else ["527d77","876445","6f8f9c","915d4a","735d4c","746481","b09065","ad727d"][clampi(theme,0,7)]
	# Dark continuous ground, pavement, raised solid building base.
	_box(Vector3(0,-.52,0),Vector3(64,.24,54),p[8])
	_floor(Vector3(0,-.385,0),Vector2(64,54),3,p[8],p[8],"667467")
	if current_layout in [0,2,3,5,6,7,8,9,10,11]:
		_floor(Vector3(0,-.371,0),Vector2(30,21),2,p[6],p[7],"8d877a")
	_box(Vector3(0,-.24,0),Vector3(21.2,.28,15.4),"9e8e78")
	_floor(Vector3(0,-.095,0),Vector2(21.2,15.4),2,p[6],p[7],"82786b")
	_box(Vector3(0,-.118,0),Vector3(15.85,.22,11.06),"756254")
	_floor(Vector3(0,.002,-2.69),Vector2(15.6,5.38),0,Color(p[2]).darkened(.14).to_html(false),Color(p[3]).darkened(.16).to_html(false),"89968f")
	_floor(Vector3(0,.002,2.71),Vector2(15.6,5.38),1,Color(p[4]).darkened(.09).to_html(false),Color(p[5]).darkened(.10).to_html(false),"6f604d")
	_box(Vector3(0,.014,0),Vector3(15.62,.026,.10),wood)
	# Rear wall is a proper repeating architectural bay: plinth, columns,
	# inset glazed windows, layered cornice. Low cutaway sides expose all cells.
	_box(Vector3(0,.78,-5.54),Vector3(15.9,1.56,.30),p[0])
	_box(Vector3(0,.28,-5.34),Vector3(15.9,.56,.10),wood)
	_box(Vector3(0,.57,-5.28),Vector3(15.9,.11,.15),"e8d5b5")
	_box(Vector3(0,1.63,-5.53),Vector3(16.2,.17,.46),wood)
	_box(Vector3(0,1.75,-5.53),Vector3(16.35,.07,.54),"e9d5b4")
	for x in [-7.5,-4.95,-2.48,0,2.48,4.95,7.5]:
		_box(Vector3(x,1.02,-5.26),Vector3(.15,1.16,.12),wood)
		_box(Vector3(x,1.47,-5.19),Vector3(.22,.14,.20),"d0b48b")
	for x in [-6.2,-3.7,-1.24,1.24,3.7,6.2]:
		_box(Vector3(x,1.06,-5.33),Vector3(1.32,.77,.055),"658b91")
		_box(Vector3(x,.65,-5.25),Vector3(1.45,.10,.21),wood)
		_box(Vector3(x,1.45,-5.25),Vector3(1.45,.10,.16),wood)
		for d in [-.67,0,.67]:
			_box(Vector3(x+d,1.06,-5.25),Vector3(.078,.79,.11),wood)
		_box(Vector3(x,1.06,-5.24),Vector3(1.32,.06,.10),wood)
	# Side walls use substantial continuous sills; entry posts frame the
	# open central entrance without occluding customers or movement.
	for d in [-1,1]:
		_box(Vector3(d*7.94,.23,0),Vector3(.26,.46,11.08),wood)
		_box(Vector3(d*7.94,.49,0),Vector3(.38,.10,11.08),"e1c8a0")
		_box(Vector3(d*4.62,.19,5.54),Vector3(6.61,.38,.24),p[0])
		_box(Vector3(d*4.62,.40,5.54),Vector3(6.65,.10,.34),wood)
		for z in [-5.43,-2.72,0,2.72,5.42]:
			_box(Vector3(d*7.94,.35,z),Vector3(.43,.70,.43),wood)
			_box(Vector3(d*7.94,.73,z),Vector3(.48,.08,.48),"e2c6a0")
		_box(Vector3(d*1.30,.54,5.54),Vector3(.30,1.08,.32),wood)
		_box(Vector3(d*1.30,1.09,5.54),Vector3(.40,.12,.42),"e1c8a0")
		# A single landscape strip, not duplicated rows of flower boxes.
		if current_layout in [1,4]:
			_floor(Vector3(d*11.7,-.369,.35),Vector2(3.4,14.2),3,p[8],p[8],p[8])
		_box(Vector3(d*10.65,-.09,.35),Vector3(.16,.10,14.2),"d6c1a1")
	# Broad rear courtyard; entrance with stone steps to the public walkway.
	if current_layout in [1,4]:
		_floor(Vector3(0,-.367,-8.3),Vector2(28,4.4),2,p[6],p[7],"a29280")
	_box(Vector3(0,-.05,6.12),Vector3(2.30,.12,1.16),"b39c7f")
	_box(Vector3(0,-.16,6.94),Vector3(2.55,.10,.58),"c4b69f")
	# The full 32-seat queue goes to z=11.52. Keep the entire arrival
	# plaza pedestrian, with the street beyond the last waiting guest.
	_floor(Vector3(0,-.369,9.90),Vector2(30,4.80),2,p[6],p[7],"968a79").name = "QueueApron"
	_floor(Vector3(0,-.374,13.92),Vector2(35,3.24),3,"707e7c","616f6e","667570").name = "Street"
	# Continuous curb and understated carriageway markings use the same
	# existing box batches, not per-tile mesh or physics.
	_box(Vector3(0,-.315,12.32),Vector3(30,.105,.16),"d2c7aa")
	for x in range(-15,16,3):
		_box(Vector3(x,-.362,13.92),Vector3(1.12,.018,.09),"cdc6ab")
	_box(Vector3(0,-.365,15.43),Vector3(35,.018,.10),"b7b4a8")
	# Entry mat sits flush with the floor. Low edge trim cannot obstruct.
	var rug := RUG.instantiate() as Node3D
	rug.name = "EntryRug"
	art.add_child(rug)
	rug.position = Vector3(0,.009,4.96)
	rug.scale = Vector3(1.78,1.0,.72)
	# Preserve the shared patterned rug, but match this restaurant's trim.
	for mesh in rug.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface) as StandardMaterial3D
			if not source: continue
			var fabric := source.duplicate() as StandardMaterial3D
			fabric.albedo_color = Color(wood).darkened(.12) if source.resource_name.contains("Blue") else Color("e8c8a0")
			mesh.set_surface_override_material(surface,fabric)
	# Distinct structural details are part of the architecture, not loose props.
	match current_layout:
		0:
			# Street bistro with a carved cornice and terracotta awning.
			_awning(-5.0, -5.67, 3.9, "b2634b", "e2c2a1")
			_awning(5.0, -5.67, 3.9, "b2634b", "e2c2a1")
			_garden_bed(-10.0, 1.0, 1.4, 3.0, "927c63", "81945c")
		1:
			# Country inn: timber half-frame, stone footings and garden plots.
			for x in [-6.2,-3.7,-1.24,1.24,3.7,6.2]:
				_box(Vector3(x,.33,-5.19),Vector3(1.45,.20,.08),"9d947d")
			_garden_bed(-11,2.7,2.1,5.3,"a19579","81965e")
			_garden_bed(11,-.5,2.1,4.7,"a19579","829764")
			_floor(Vector3(-10.5,-.365,-3.1),Vector2(3.2,4.1),2,"a89875","c4b999","968663")
			_floor(Vector3(10.5,-.365,3.2),Vector2(3.2,4.1),2,"a89875","c4b999","968663")
		2:
			# Harbour courtyard with turquoise stone mosaics and a sunken fountain.
			_garden_bed(10.2,1.2,2.4,2.4,"91aab0","5d9db5")
			_box(Vector3(10.2,.24,1.2),Vector3(.35,.65,.35),"bec1b4")
			_box(Vector3(10.2,.60,1.2),Vector3(.78,.13,.78),"bec1b4")
			_floor(Vector3(-10.7,-.365,2.0),Vector2(3.6,5.8),0,"c3d6d3","8fb4b6","adc3c2")
		3:
			# Industrial kitchen: metal lintels and exposed masonry at the rear.
			for x in range(-7,8):
				_box(Vector3(x,1.84,-5.47),Vector3(.18,.35,.36),"886955")
			_box(Vector3(0,1.88,-5.35),Vector3(15.8,.10,.33),"6e8081")
			_awning(-5,-5.68,3.8,"7d9195","a8b0a7")
			_awning(5,-5.68,3.8,"7d9195","a8b0a7")
			_floor(Vector3(-10.2,-.365,-.6),Vector2(3.3,9.2),1,"9d8976","b19a7f","726253")
		4:
			# Formal garden court. Curated beds, stone curb and pergola.
			for d in [-1,1]:
				_garden_bed(d*10.5,-.9,2.4,5.8,"aaa086","80975c")
				_garden_bed(d*10.5,4.8,2.4,2.0,"aaa086","8ba66c")
			_awning(0,-5.68,3.8,"7b9a77","d6c8ab")
			_floor(Vector3(-10.4,-.365,5.05),Vector2(3.1,2.0),2,"c6b69c","b39e84","988b78")
		5:
			# High-street city venue: dark upright pilasters and long marquee.
			for x in [-7.6,-4.95,0,4.95,7.6]:
				_box(Vector3(x,1.28,-5.18),Vector3(.18,1.65,.19),"69747f")
				_box(Vector3(x,2.08,-5.18),Vector3(.27,.13,.29),"d2bda2")
			_awning(0,-5.68,7.5,"596d83","d1bd95")
			_floor(Vector3(-10.6,-.365,2.0),Vector2(3.5,5.6),0,"d0c4b0","b2b7bc","a59c91")
		6:
			_awning(0,-5.68,6.2,"ad6e50","e8d5b5")
			for x in [-10.5,10.5]:
				_garden_bed(x,2.1,2.4,4.5,"b9a48e","71965d")
		8,11:
			_awning(-4.8,-5.68,4.2,"4e8690","e0eadc")
			_awning(4.8,-5.68,4.2,"4e8690","e0eadc")
			_floor(Vector3(12.8,-.350,0),Vector2(4.2,10.5),3,"478795","347984","478795")
			_floor(Vector3(10.1,-.340,0),Vector2(1.5,9.5),1,"bc9470","a98b72","705e4d")
		9:
			_awning(-4.8,-5.68,4.2,"ab6b43","ebd4a5")
			_awning(4.8,-5.68,4.2,"777d47","ebd4a5")
			for x in [-10.5,10.5]:
				_garden_bed(x,2.1,2.4,4.5,"b79e79","89995e")
	# Art for each location is an editable TSCN using actual existing models.
	var exterior := (VENUES[clampi(layout,0,VENUES.size()-1)] as PackedScene).instantiate()
	art.add_child(exterior)
	exterior.add_child(TERRACES[current_layout].instantiate())
	# Reuse the same planted border from the storefront; outside both the
	# outermost queue lanes and the path through the central entrance.
	for side in [-1,1]:
		var border := FLOWER_BORDER.instantiate() as Node3D
		border.name = "QueuePlanterWest" if side < 0 else "QueuePlanterEast"
		exterior.add_child(border)
		border.position = Vector3(side*7.5,-.369,10.60)
		border.rotation_degrees.y = 90.0
	if current_layout in [1,4]:
		var beds := [Vector3(-11,.004,2.7),Vector3(11,.004,-.5)] if current_layout == 1 else [Vector3(-10.5,.004,-.9),Vector3(10.5,.004,-.9)]
		for at in beds:
			var row := GARDEN_ROW.instantiate() as Node3D
			exterior.add_child(row)
			row.position = at
	# Batch the exterior and reused static components as one region.
	StaticBatch.batch_region(exterior,VENUE_BATCH_CELL[current_layout],2,true)
	_flush()

func _floor(pos: Vector3,size: Vector2,kind: int,a: String,b: String,grout: String) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	mat.set_shader_parameter("surface_kind",kind)
	mat.set_shader_parameter("color_a",Color(a))
	mat.set_shader_parameter("color_b",Color(b))
	mat.set_shader_parameter("grout",Color(grout))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = pos
	art.add_child(node)
	return node

func _box(pos: Vector3,size: Vector3,tint: String) -> void:
	if not parts.has(tint):
		parts[tint] = []
	parts[tint].append(Transform3D(Basis.IDENTITY.scaled(size),pos))

func _flush() -> void:
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	for tint in parts:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(tint)
		material.roughness = .83
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = unit
		mm.instance_count = parts[tint].size()
		for j in mm.instance_count:
			mm.set_instance_transform(j,parts[tint][j])
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = mm
		batch.material_override = material
		art.add_child(batch)
	parts.clear()

func _garden_bed(x: float,z: float,w: float,d: float,edge: String,soil: String) -> void:
	_box(Vector3(x,-.20,z),Vector3(w,.34,d),edge)
	_box(Vector3(x,-.015,z),Vector3(w-.18,.035,d-.18),soil)

func _awning(x: float,z: float,width: float,a: String,b: String) -> void:
	# Shallow striped canopy behind the rear wall. Each strip slopes out.
	var count := maxi(4,roundi(width/.30))
	for i in count:
		var xx := x-width*.5+(i+.5)*width/count
		var tint: String = a if i % 2 == 0 else b
		if not parts.has(tint):
			parts[tint] = []
		var basis := Basis(Vector3.RIGHT,deg_to_rad(18.0)).scaled(Vector3.ONE)
		basis = basis * Basis.from_scale(Vector3(width/count+.006,.074,.72))
		parts[tint].append(Transform3D(basis,Vector3(xx,1.99,z)))
	_box(Vector3(x,1.85,z+.35),Vector3(width,.12,.1),a)
