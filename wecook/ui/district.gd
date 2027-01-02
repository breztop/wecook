extends RefCounted

const IDS := [&"adventure", &"restaurant", &"arena"]
const TITLES := ["Co-op World", "Corner Grill", "Arena"]
const Tutorial := preload("res://modes/restaurant/data/tutorial_course.gd")
const SHOPS := Tutorial.BASE_NAMES + ["Headquarters","Practice","Downtown"] + Tutorial.EXTRA_NAMES

# Arena stops are a separate district index, not campaign level numbers.
const Arena := preload("res://modes/versus/arena_catalog.gd")
const ARENA_NAMES := Arena.NAMES
const ARENA_STOPS := [Vector3(-8,0,0), Vector3(8,0,0), Vector3(0,0,7.4), Vector3(8,0,7.4), Vector3(-8,0,7.4), Vector3(0,0,0), Vector3(8,0,14.0), Vector3(-8,0,14.0), Vector3(0,0,17.2), Vector3(14,0,14.0)]
const ARENA_EXTENT := Vector3(19,0,23)
const BUILDINGS := ["CS_RAMEN_STALL","Clockhouse","CS_SUSHI_CART","CS_SHOP_A",
	"CS_SHOP_B","Bakery","NoodleBar","Orchard","CS_SHOP_B","CS_RAMEN_STALL","Bakery","CS_SUSHI_CART","CS_SHOP_A","Bakery","CS_RAMEN_STALL"]


static func stop(i: int) -> Vector3:
	return Vector3((i % 3 - 1) * 10, 0, (i / 3 - 1) * 9)


static func arena_stop(i: int) -> Vector3:
	return ARENA_STOPS[i]


static func build(route, arena: bool) -> void:
	var extent := ARENA_EXTENT if arena else Vector3(17,0, maxf(15.0, (ceili(SHOPS.size()/3.0)-2)*9.0+6.0))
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
	route.add_child(preload("res://ui/map_roads.gd").new().build_district(route.details,SHOPS.size()))
	for row in range(-1,ceili(SHOPS.size()/3.0)-1):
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
		route._caption(p+Vector3(0,.26,1.55 if Tutorial.is_lesson(i) else -1.55),"%02d"%Tutorial.chapter(i) if Tutorial.is_lesson(i) else ["HQ","P","D"][i-Tutorial.HEADQUARTERS])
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


# Three authored venues on one connected seaside road loop. Reuse the normal
# van, parking circles, road mesh and batched scenery kit of the co-op map.
static func _arena(route) -> void:
	route.add_child(preload("res://ui/map_roads.gd").new().build_arena(route.details, ARENA_STOPS))
	for i in ARENA_STOPS.size():
		var p := arena_stop(i)
		if i == 2:
			_heat_venue(route,p)
			continue
		if i == 3:
			_fry_venue(route,p)
			continue
		if i==4:
			_bao_venue(route,p)
			continue
		if i==5:
			_pizza_venue(route,p)
			continue
		if i==6:
			_seafood_venue(route,p)
			continue
		if i==7:
			_burger_venue(route,p)
			continue
		if i==8:
			_pasta_venue(route,p)
			continue
		if i==9:
			_wrap_venue(route,p)
			continue
		var court := p + Vector3(0,0,-5.25)
		route.block(court + Vector3.DOWN * .08,Vector3(12.2,.18,6.3),"d9b27e" if i == 0 else "b6c4bc")
		route.block(court + Vector3(0,.015,-2.6),Vector3(12.1,.04,.24),"b98b60" if i == 0 else "7895a3")
		route.details.contact(court,11.7,5.8)
		# Identical storefronts on the race side visually communicate fairness.
		# The clash venue is one joined court with a marked shared approach.
		for side in [-1,1]:
			var shop := court + Vector3(side*2.65,0,-.65)
			route._model("CS_SHOP_A" if i == 0 else "CS_SHOP_B",shop,.89)
			route.vehicle.reserve(shop,2.05)
			var paint := "d76357" if side < 0 else "538dcc"
			route.block(shop + Vector3(0,.12,2.1),Vector3(3.72,.20,.22),paint)
			route.details.place(&"Planter",shop + Vector3(side*1.9,0,1.7),0,Vector3.ONE*.63)
			var frontage := shop + Vector3(side*2.05,0,.1)
			route.details.place(&"PetalTree",frontage,side*.22,Vector3.ONE*.70)
			route.vehicle.reserve(frontage,1.0)
			var lamp := p + Vector3(side*3.1,0,-2.15)
			route._model("PROP_LAMP",lamp,.82)
			route.vehicle.reserve(lamp,.48)
		if i == 0:
			# A low median separates the two restaurant models, never the road.
			route.block(court + Vector3(0,.22,-.9),Vector3(.19,.44,3.8),"f9e3ad")
			for z in [-6.8,-5.2]:
				route.details.place(&"Planter",Vector3(p.x,0,z),0,Vector3.ONE*.5)
		else:
			route._model("FG_LIGHT_ARCH",court+Vector3(0,0,1.05),1.25)
			route.details.place(&"Bunting",court + Vector3(0,0,-2.1),0,Vector3.ONE*.70)
		# All stops use the same flag/landing marker as campaign levels.
		route.details.place(&"SwitchRim",p + Vector3.UP*.015,0,Vector3.ONE*.89)
		var pole := p + Vector3(0,0,-1.55)
		route.flags.append(route._flag(pole))
		route.labels.append(route._caption(p+Vector3(0,.26,1.55),"%02d"%(i+1)))
	# Central hub, separated from the through road by garden edging.
	var hub := Vector3(0,0,-7.6)
	route.drum(hub+Vector3.UP*.012,Vector3(6.7,.025,6.7),"e4c18e")
	route.drum(hub+Vector3.UP*.034,Vector3(6.1,.025,6.1),"f7e9c1")
	route._model("FG_TICKET_BOOTH",hub,1.05)
	route.vehicle.reserve(hub,2.5)
	route._caption(hub + Vector3(0,2.2,0),"1 v 1")
	for side in [-1,1]:
		var p := hub + Vector3(side*2.6,0,1.25)
		route._model("FG_BALLOON_CART",p,.85)
		route.vehicle.reserve(p,1.1)
		# Matching picnic gardens along the rear loop: clear of road and stops.
		for x in [12.4]:
			var garden := Vector3(side*x,0,11.8 if side>0 else 11.9)
			route.details.place(&"PetalTree",garden,side*.32,Vector3.ONE*.94)
			route.details.contact(garden,1.65,1.55)
			route.vehicle.reserve(garden,.95)
			route._model("PROP_LAMP",garden + Vector3(-side*1.25,0,0),.72)
			route.vehicle.reserve(garden + Vector3(-side*1.25,0,0),.45)
		route._model("FG_POPCORN_CART",Vector3(side*3.9,0,3.8),.85)
		route.vehicle.reserve(Vector3(side*3.9,0,3.8),1.1)
		route.details.place(&"Bunting",Vector3(side*4.1,0,5.3),0,Vector3.ONE*.75)
	# A compact stadium stand decorates each outer shore rather than blocking
	# the playable road loop. Keep the original instanced audience budget.
	var crowd := {}
	for side in [-1,1]:
		var paint := "dc6262" if side < 0 else "5194ce"
		for row in 3:
			var x: float = side*(15.1+row)
			route.block(Vector3(x,row*.45-.06,0),Vector3(1.05,.75,13.3),"886947")
			route.block(Vector3(x,row*.45+.3,0),Vector3(1.02,.13,13.0),"e9c68b")
			route.block(Vector3(x+side*.38,row*.45+.49,0),Vector3(.12,.43,13.0),paint)
			for k in 12:
				var seat := Vector3(x,row*.45+.54,k-5.5)
				_crowd_part(crowd,seat,Vector3(.48,.64,.48),["ffe078","73edc4","f78fc6"][(row+k)%3])
				_crowd_part(crowd,seat+Vector3.UP*.4,Vector3.ONE*.46,"ffdcad")
		# Overlapping circles reserve the entire stand footprint for the van.
		for z in [-5.7,-2.85,0,2.85,5.7]:
			route.vehicle.reserve(Vector3(side*16.1,0,z),2.0)
		var booth := Vector3(side*15.7,0,-9.8)
		route._model("FG_TICKET_BOOTH",booth,.87)
		route.vehicle.reserve(booth,1.45)
	var marquees := [["FG_BIG_TOP",Vector3(9.5,0,-12.8),.83],["FERRIS",Vector3(-9.5,0,-12.8),.68]]
	for entry in marquees:
		var p: Vector3 = entry[1]
		p.y = maxf(0,route.vehicle.terrain.floor_at(p))*route.vehicle.terrain.STEP
		route._model(entry[0],p,entry[2])
		route.vehicle.reserve(p,2.4)
	_crowd_batches(route,crowd)


# The south venue fronts the already connected road; no separate driving map.
static func _heat_venue(route,p:Vector3)->void:
	var court:=p+Vector3(0,0,4.35)
	route.block(court+Vector3.DOWN*.08,Vector3(11.5,.18,5.6),"c5ad78")
	route.details.contact(court,11.1,5.2)
	route.block(court+Vector3(0,.22,.75),Vector3(.18,.44,3.0),"dace9b")
	for side in [-1,1]:
		var shop:=court+Vector3(side*2.65,0,.6)
		route.details.place(&"Planter",shop+Vector3(side*1.95,0,-1.35),PI,Vector3.ONE*.65)
		route._model("CS_RAMEN_STALL",shop,.89,PI)
		route.vehicle.reserve(shop,2.05)
		var lamp:=p+Vector3(side*3.4,0,2.05)
		route._model("PROP_LAMP",lamp,.82)
		route.vehicle.reserve(lamp,.48)
		route.block(shop+Vector3(0,.12,-1.9),Vector3(3.7,.20,.22),"d76357" if side<0 else "538dcc")
	route.details.place(&"SwitchRim",p+Vector3.UP*.015,0,Vector3.ONE*.89)
	route.flags.append(route._flag(p+Vector3(0,0,1.6)))
	route.labels.append(route._caption(p+Vector3(0,.26,-1.55),"03"))


# Eastern lower plaza: existing south road and a separate compact food court.
static func _fry_venue(route,p:Vector3)->void:
	var court:=p+Vector3(4.2,0,0)
	route.block(court+Vector3.DOWN*.08,Vector3(4.2,.18,5.8),"dcb88b")
	route.details.contact(court,3.8,5.5)
	route.block(court+Vector3(0,.22,0),Vector3(3.6,.44,.16),"e8d5b5")
	for side in [-1,1]:
		var shop:=court+Vector3(.25,0,side*1.55)
		route._model("FG_POPCORN_CART",shop,1.02,-PI/2)
		route.vehicle.reserve(shop,1.2)
		route.block(shop+Vector3(-1.35,.1,0),Vector3(.22,.20,2.5),"d76357" if side<0 else "538dcc")
		route.details.place(&"Planter",shop+Vector3(.95,0,side*.7),0,Vector3.ONE*.5)
	route.details.place(&"SwitchRim",p+Vector3.UP*.015,0,Vector3.ONE*.89)
	route.flags.append(route._flag(p+Vector3(1.55,0,0)))
	route.labels.append(route._caption(p+Vector3(-1.55,.26,0),"04"))


# Southwest twin steamer stalls stand outside the existing loop.
static func _bao_venue(route,p:Vector3)->void:
	var court:=p+Vector3(-4.2,0,0)
	route.block(court+Vector3.DOWN*.08,Vector3(4.2,.18,5.8),"e5c798")
	route.details.contact(court,3.8,5.5)
	route.block(court+Vector3(0,.22,0),Vector3(3.6,.44,.16),"dfb25e")
	for side in [-1,1]:
		var shop:=court+Vector3(-.25,0,side*1.55)
		route._model("CS_RAMEN_STALL",shop,.78,PI/2)
		route.vehicle.reserve(shop,1.35)
		route.block(shop+Vector3(1.35,.1,0),Vector3(.22,.20,2.5),"d76357" if side<0 else "538dcc")
	route.details.place(&"SwitchRim",p+Vector3.UP*.015,0,Vector3.ONE*.89)
	route.flags.append(route._flag(p+Vector3(-1.55,0,0)))
	route.labels.append(route._caption(p+Vector3(1.55,.26,0),"05"))


# Sixth stop uses the existing central north junction and shared storefronts.
static func _pizza_venue(route,p:Vector3)->void:
	var court:=p+Vector3(0,0,-3.8)
	route.block(court+Vector3.DOWN*.08,Vector3(4.9,.18,3.4),"d7a477")
	route.details.contact(court,4.6,3.1)
	for side in [-1,1]:
		var shop:=court+Vector3(side*1.55,0,-.05)
		route._model("CS_SHOP_A",shop,.68)
		route.vehicle.reserve(shop,1.28)
		route.block(shop+Vector3(0,.10,1.1),Vector3(2.55,.20,.16),"d76357" if side<0 else "538dcc")
	route.details.place(&"SwitchRim",p+Vector3.UP*.015,0,Vector3.ONE*.89)
	route.flags.append(route._flag(p+Vector3(0,0,-1.55)))
	route.labels.append(route._caption(p+Vector3(0,.26,1.55),"06"))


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

# Seventh venue fronts a new south-eastern pier spur; all old stops stay put.
static func _seafood_venue(route,p:Vector3)->void:
	var court:=p+Vector3(0,0,3.6)
	route.block(court+Vector3.DOWN*.08,Vector3(5.4,.18,3.8),"9fb7af")
	route.details.contact(court,5.1,3.5)
	for side in [-1,1]:
		var shop:=court+Vector3(side*1.45,0,.1)
		route._model("CS_SUSHI_CART",shop,.80,PI)
		route.vehicle.reserve(shop,1.25)
		route.block(shop+Vector3(0,.10,-1.15),Vector3(2.5,.20,.16),"d76357" if side<0 else "538dcc")
	route.details.place(&"SwitchRim",p+Vector3.UP*.015,0,Vector3.ONE*.89)
	route.flags.append(route._flag(p+Vector3(0,0,1.55)))
	route.labels.append(route._caption(p+Vector3(0,.26,-1.55),"07"))

# Southwest arcade fronts the mirrored new spur, leaving old stops untouched.
static func _burger_venue(route,p:Vector3)->void:
	var court:=p+Vector3(0,0,3.6)
	route.block(court+Vector3.DOWN*.08,Vector3(5.4,.18,3.8),"d0a06f")
	route.details.contact(court,5.1,3.5)
	for side in [-1,1]:
		var shop:=court+Vector3(side*1.45,0,.1)
		route._model("CS_SHOP_B",shop,.71,PI)
		route.vehicle.reserve(shop,1.25)
		route.block(shop+Vector3(0,.10,-1.15),Vector3(2.5,.20,.16),"d76357" if side<0 else "538dcc")
	route.details.place(&"SwitchRim",p+Vector3.UP*.015,0,Vector3.ONE*.89)
	route.flags.append(route._flag(p+Vector3(0,0,1.55)))
	route.labels.append(route._caption(p+Vector3(0,.26,-1.55),"08"))


# Ninth venue sits beyond the older south court. Two matching market
# storefronts preserve the independent race identity and the first eight stops.
static func _pasta_venue(route, p: Vector3) -> void:
	var court := p + Vector3(0,0,3.55)
	route.block(court+Vector3.DOWN*.08,Vector3(5.9,.18,3.8),"b9c6a5")
	route.details.contact(court,5.6,3.5)
	for side in [-1,1]:
		var shop := court+Vector3(side*1.62,0,.12)
		route._model("CS_SHOP_A",shop,.74,PI)
		route.vehicle.reserve(shop,1.32)
		route.block(shop+Vector3(0,.1,-1.11),Vector3(2.65,.20,.16),"d76357" if side<0 else "538dcc")
		route.details.place(&"Planter",shop+Vector3(side*1.3,0,-.95),0,Vector3.ONE*.42)
	route.details.place(&"SwitchRim",p+Vector3.UP*.015,0,Vector3.ONE*.89)
	route.flags.append(route._flag(p+Vector3(0,0,1.55)))
	route.labels.append(route._caption(p+Vector3(0,.26,-1.55),"09"))


static func _wrap_venue(route, p: Vector3) -> void:
	var court := p + Vector3(3.55,0,0)
	route.block(court+Vector3.DOWN*.08,Vector3(3.8,.18,5.9),"d4a06b")
	route.details.contact(court,3.5,5.6)
	for side in [-1,1]:
		var shop := court+Vector3(.12,0,side*1.62)
		route._model("CS_SHOP_B",shop,.74,-PI/2)
		route.vehicle.reserve(shop,1.32)
		route.block(shop+Vector3(-1.11,.1,0),Vector3(.16,.20,2.65),"d76357" if side<0 else "538dcc")
		route.details.place(&"Planter",shop+Vector3(-.95,0,side*1.3),0,Vector3.ONE*.42)
	route.details.place(&"SwitchRim",p+Vector3.UP*.015,0,Vector3.ONE*.89)
	route.flags.append(route._flag(p+Vector3(1.55,0,0)))
	route.labels.append(route._caption(p+Vector3(-1.55,.26,0),"10"))
