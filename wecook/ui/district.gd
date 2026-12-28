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
	route.vehicle.terrain.bounds = AABB(-extent, extent * 2)
	route.light_stage(15, deg_to_rad(43), Vector3.ZERO)
	route.sea(-1.0, 220)
	route.block(Vector3.DOWN * .78, extent * 2 + Vector3(2,1.5,2), "ffc27d" if not arena else "494880")
	route.block(Vector3.DOWN * .36, extent * 2 + Vector3(1,.7,1), "75bc83" if not arena else "7772bf")
	if arena:
		for side in [-1,1]:
			for row in 3:
				route.block(Vector3(side*(7+row),row*.45,0),Vector3(1,.6,13),"f25366" if side < 0 else "488de9")
				for i in 12:
					var seat := Vector3(side*(7+row),row*.45+.54,i-5.5)
					route.oval(seat,Vector3(.48,.64,.48),["ffe078","73edc4","f78fc6"][(row+i)%3])
					route.oval(seat+Vector3.UP*.4,Vector3.ONE*.46,"ffdcad")
			route.vehicle.reserve(Vector3(side*7,0,0),2.2)
			route._model("FG_BALLOON_CART",Vector3(side*5,0,-5),1.6)
		route.drum(Vector3.ZERO,Vector3(12,.04,12),"ffca58")
		route.drum(Vector3.ZERO,Vector3(11,.05,11),"495da2")
		route.block(Vector3(0,.035,0),Vector3(.15,.01,11),"ffffff")
		route._model("FG_LIGHT_ARCH",Vector3(0,0,-4),2.4)
		route._caption(Vector3(0,3,-4),"1 v 1")
		route.vehicle.limit = Vector3(5,0,5)
	else:
		for row in [-1,0,1]:
			route.block(Vector3(0,0,row*9),Vector3(34,.04,4.2),"efc09b")
			for side in [-1,1]:
				route.block(Vector3(side*5,.004,0),Vector3(3.5,.04,29),"efc09b")
				route._model("CS_LANTERN_STRING",Vector3(side*5,0,row*9-3),1.2)
			for x in range(-16,17,2):
				route.block(Vector3(x,.03,row*9),Vector3(.9,.01,.1),"fff3d2")
		for i in SHOPS.size():
			var p := stop(i)
			route.block(p+Vector3(0,.04,-4.3),Vector3(6.6,.18,4.6),"ffe0ad")
			if route.details.meshes.has(StringName(BUILDINGS[i])):
				route.details.place(StringName(BUILDINGS[i]),p+Vector3(0,.13,-4.3),0,Vector3.ONE*1.23)
			else:
				route._model(BUILDINGS[i],p+Vector3(0,.13,-4.3),1.23)
			route.vehicle.reserve(p+Vector3(0,0,-4.3),2.7)
			route._model("CS_BLOSSOM_TREE",p+Vector3(3,.14,-4.5),1.07)
			route.vehicle.reserve(p+Vector3(3,0,-4.5),1.14)
			route._caption(p+Vector3(0,.26,1.35),"%02d"%(i+1))
			route.drum(p+Vector3.UP*.04,Vector3(2.7,.025,2.7),"ffe46b")
	route.details.flush(route)
	route._vehicle()
	route._models.clear()
