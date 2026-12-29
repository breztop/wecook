extends "res://levels/shared/shift_motion.gd"

const OrbitCart:=preload("res://levels/level_16/orbit_cart.gd")
@onready var cart:OrbitCart=$OrbitCart
@onready var carts: Array[OrbitCart] = [$OrbitCart, $OrbitCart2, $OrbitCart3]
const MOVING_IDS:=[&"bench_2",&"bench_3",&"bench_4",&"bench_5",&"cart_2_bench_1",&"cart_2_bench_2",&"cart_2_bench_3",&"cart_2_bench_4",&"cart_3_bench_1",&"cart_3_bench_2",&"cart_3_bench_3",&"cart_3_bench_4"]

func _dress()->void:
	# Stone pier edges and small colored stop markings identify four docks.
	for deck in [$North,$East,$South,$West]:
		var span:=Vector2(deck.get("tiles"))*1.18
		for side in [-1,1]:
			trim.box(deck.position+Vector3(0,-.10,side*span.y*.5),Vector3(span.x,.13,.09),"b08960")
		for sign_x in [-1,1]:
			for sign_z in [-1,1]:
				var at:Vector3=deck.position+Vector3(sign_x*(span.x*.5-.14),-.12,sign_z*(span.y*.5-.14))
				trim.box(at,Vector3(.28,.37,.28),"a27b56")
				# New pillars follow the actual deck footprint, not the obsolete
				# wider baked island borders. All sit below the platform.
				var foot:Vector3=deck.position+Vector3(sign_x*(span.x*.5-.42),-2.84,sign_z*(span.y*.5-.42))
				trim.box(foot,Vector3(.66,.32,.66),"ad7d4e")
				trim.box(foot+Vector3.UP*.93,Vector3(.44,1.65,.44),"9f6e45")
				trim.box(foot+Vector3.UP*1.67,Vector3(.57,.13,.57),"c69c67")
	trim.batch_details(0.0)

# A chef's feet can span the narrow, visible dock clearance. Only the
# overlap of a nearby car and island's small safety margins is walkable;
# distant track, open abyss and the diagonal switches remain unsupported.
func support(point:Vector3)->Piece:
	var physical:=super.support(point)
	if physical != null:return physical
	var at:=Vector2(point.x,point.z)
	for moving in carts:
		if not moving.area().grow(.20).has_point(at):continue
		for dock in [$North,$East,$South,$West]:
			if dock.area().grow(.20).has_point(at):return moving
	return null
