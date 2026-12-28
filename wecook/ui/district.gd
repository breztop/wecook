extends RefCounted

const IDS := [&"adventure", &"restaurant", &"arena"]
const TITLES := ["Co-op World", "Corner Grill", "Arena"]
const SHOPS := ["Burger Express", "Headquarters", "Practice", "Corner", "Main Street",
	"Courtyard", "Twin Kitchens", "Garden", "Downtown"]
const BUILDINGS := ["CS_RAMEN_STALL","Clockhouse","CS_SUSHI_CART","CS_SHOP_A",
	"CS_SHOP_B","Bakery","NoodleBar","Orchard","CS_SHOP_B"]


static func stop(i: int) -> Vector3:
	return Vector3((i % 3 - 1) * 10, 0, (i / 3 - 1) * 9)


static func build(route, arena: bool) -> void:
	var extent := Vector3(12,0,9) if arena else Vector3(17,0,15)
	route.vehicle.limit = extent
	route.vehicle.terrain.configure_district(&"arena" if arena else &"restaurant", extent)
	route._lighting()
	route.add_child(route.vehicle.terrain.build())
	route.details.coast(route.vehicle.terrain)
	_coastal_gardens(route, extent, arena)
	if arena:
		_arena(route)
	else:
		_restaurants(route)
	route.details.flush(route)
	route._vehicle()
	route._models.clear()


# All new coastal scenery is beyond the original vehicle bounds. The
# reservation map, parking coordinates and play rules are untouched.
static func _coastal_gardens(route, extent: Vector3, arena: bool) -> void:
	var terrain = route.vehicle.terrain
	var rng := RandomNumberGenerator.new()
	rng.seed = 821 if arena else 1729
	for key in terrain.heights:
		var p: Vector3 = terrain.center(key)
		var tier: int = terrain.heights[key]
		var beyond := maxf(absf(p.x) - extent.x, absf(p.z) - extent.z)
		if tier < 0 or beyond < 1.35 or rng.randf() > .65:
			continue
		p.y = tier * terrain.STEP
		var size := rng.randf_range(.48,.88)
		var id: StringName = &"Meadow"
		if rng.randf() < .34:
			id = &"Scree"
		elif rng.randf() < .35:
			id = &"PetalTree" if arena else &"Orchard"
		route.details.place(id, p, rng.randf() * TAU, Vector3.ONE * size)
		if id in [&"PetalTree", &"Orchard"]:
			route.details.contact(p, size * 1.74, size * 1.5)


static func _restaurants(route) -> void:
	route.add_child(preload("res://ui/map_roads.gd").new().build_district(route.details))
	for row in [-1,0,1]:
		for side in [-1,1]:
			var corner := Vector3(side*5,0,row*9-3)
			route._model("CS_LANTERN_STRING",corner,1.2)
	for i in SHOPS.size():
		var p := stop(i)
		var shop := p+Vector3(0,.13,-4.3)
		route.block(shop-Vector3.UP*.09,Vector3(6.6,.18,4.6),"dcb382")
		route.details.contact(shop,5.3,3.65)
		route.details.contact(p+Vector3(3,0,-4.5),1.9,1.6)
		if route.details.meshes.has(StringName(BUILDINGS[i])):
			route.details.place(StringName(BUILDINGS[i]),shop,0,Vector3.ONE*1.23)
		else:
			route._model(BUILDINGS[i],shop,1.23)
		route.vehicle.reserve(p+Vector3(0,0,-4.3),2.7)
		route._model("CS_BLOSSOM_TREE",p+Vector3(3,.14,-4.5),1.07)
		route.vehicle.reserve(p+Vector3(3,0,-4.5),1.14)
		# Frontage decoration stays on the already reserved shop footprint.
		for side in [-1,1]:
			var front := shop + Vector3(side * 1.25,-.01,1.68)
			route.details.place(&"Planter",front,0,Vector3.ONE*.45)
		route._caption(p+Vector3(0,.26,1.55),"%02d"%(i+1))
		route.details.place(&"SwitchRim",p + Vector3.UP * .015,0,Vector3.ONE * .89)
	# Low peripheral town furniture stays outside the driving limit.
	for side in [-1,1]:
		for z in [-11,-2,8]:
			var at := Vector3(side*18.7,0,z)
			at.y = maxf(0,route.vehicle.terrain.floor_at(at)) * route.vehicle.terrain.STEP
			route.details.place(&"Planter",at,PI/2,Vector3.ONE*.8)
			route._model("PROP_LAMP",at+Vector3(0,0,1.25),.75)
		var beacon := Vector3(side*17.8,0,-16.5)
		beacon.y = maxf(0,route.vehicle.terrain.floor_at(beacon)) * route.vehicle.terrain.STEP
		route.details.place(&"Beacon",beacon,0,Vector3.ONE*.69)


static func _arena(route) -> void:
	# Keep the central circle and the 5x5 driving boundary unchanged.
	route.drum(Vector3(0,.007,0),Vector3(12.8,.03,12.8),"dca35a")
	route.drum(Vector3(0,.026,0),Vector3(12.2,.035,12.2),"ffdf82")
	route.drum(Vector3(0,.047,0),Vector3(11.5,.035,11.5),"4b79a2")
	route.drum(Vector3(0,.069,0),Vector3(10.9,.014,10.9),"4f8ab1")
	route.block(Vector3(0,.084,0),Vector3(.1,.012,10.8),"fff5d8")
	var crowd := {}
	for side in [-1,1]:
		var paint := "dc6262" if side < 0 else "5194ce"
		for row in 3:
			var x: float = side*(7+row)
			# Layered timber edging and a matching row of bench seats.
			route.block(Vector3(x,row*.45-.06,0),Vector3(1.05,.75,13.3),"886947")
			route.block(Vector3(x,row*.45+.3,0),Vector3(1.02,.13,13.0),"e9c68b")
			route.block(Vector3(x+side*.38,row*.45+.49,0),Vector3(.12,.43,13.0),paint)
			for i in 12:
				var seat := Vector3(x,row*.45+.54,i-5.5)
				_crowd_part(crowd,seat,Vector3(.48,.64,.48),["ffe078","73edc4","f78fc6"][(row+i)%3])
				_crowd_part(crowd,seat+Vector3.UP*.4,Vector3.ONE*.46,"ffdcad")
		route.vehicle.reserve(Vector3(side*7,0,0),2.2)
		route._model("FG_BALLOON_CART",Vector3(side*5,0,-5),1.6)
		route._model("FG_TICKET_BOOTH",Vector3(side*9.4,0,-7.1),.83)
		route._model("FG_POPCORN_CART",Vector3(side*10.5,0,6.7),.85)
		route.details.place(&"Bunting",Vector3(side*10.8,0,-2),PI/2)
		route.details.place(&"Bunting",Vector3(side*10.8,0,3),PI/2)
		for z in [-6.7,6.7]:
			var p := Vector3(side*11.5,0,z)
			route.details.place(&"PetalTree",p,side*.46,Vector3.ONE*.84)
			route.details.contact(p,1.8,1.5)
			route._model("PROP_LAMP",p+Vector3(-side*1.15,0,-.65),.73)
		for z in [-5,-3,-1,1,3,5]:
			var p := Vector3(side*6.3,0,z)
			route.details.place(&"Kerb",p,PI/2,Vector3(1.6,1,1))
	route._model("FG_LIGHT_ARCH",Vector3(0,0,-4),2.4)
	var marquees := [["FG_BIG_TOP",Vector3(3.2,0,-11.1),.86],["FERRIS",Vector3(-5.4,0,-10.4),.68]]
	for entry in marquees:
		var p: Vector3 = entry[1]
		p.y = maxf(0, route.vehicle.terrain.floor_at(p)) * route.vehicle.terrain.STEP
		route._model(entry[0],p,entry[2])
	_crowd_batches(route,crowd)
	route._caption(Vector3(0,3,-4),"1 v 1")
	route.vehicle.limit = Vector3(5,0,5)

# The audience is static decoration, not simulated NPCs. Four solid-color
# batches replace 144 separate sphere nodes from the old district.
static func _crowd_part(crowd: Dictionary, p: Vector3, size: Vector3, color: String) -> void:
	if not crowd.has(color):
		crowd[color] = []
	crowd[color].append(Transform3D(Basis.IDENTITY.scaled(size),p))


static func _crowd_batches(route, crowd: Dictionary) -> void:
	for color in crowd:
		var mesh := SphereMesh.new()
		mesh.radial_segments = 20
		mesh.rings = 10
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = .85
		mesh.material = mat
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = mesh
		instances.instance_count = crowd[color].size()
		for i in instances.instance_count:
			instances.set_instance_transform(i,crowd[color][i])
		var node := MultiMeshInstance3D.new()
		node.name = "StandCrowd_" + color
		node.multimesh = instances
		route.add_child(node)
