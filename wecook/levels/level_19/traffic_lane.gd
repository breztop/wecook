extends "res://kitchen/world/stage_device.gd"

# Four reusable cars in one lane. All poses derive from the level clock.
const VAN := preload("res://assets/map/LS_VAN.glb")
const WHEEL := preload("res://assets/map/LS_VAN_WHEEL.glb")
const COUNT := 4
const LAUNCH_GAP := .88
const TRAVEL_TIME := 3.70
const ROAD_END := 15.5
const HIT_HALF := Vector2(1.04,1.57) # includes the cook capsule radius
@export var direction := 1.0
var cars: Array[Node3D] = []
var wheels: Array[Array] = []


func _ready() -> void:
	add_child(base)
	add_child(art)
	# Original red/green signal style, one actual signal per curb.
	var x := signf(position.x)*1.17
	var z := -direction*1.5
	base.box(Vector3(x,.8,z),Vector3(.12,1.6,.12),"323144")
	base.box(Vector3(x,1.65,z),Vector3(.42,.88,.36),"313941")
	signals.append(base.orb(Vector3(x,1.83,z+.19),Vector3.ONE*.27,"ff3820",true))
	signals.append(base.orb(Vector3(x,1.48,z+.19),Vector3.ONE*.27,"30fe71",true))
	var palette := ["de8d42","5e91bc","cd544f","57967c"]
	for i in COUNT:
		var vehicle := Node3D.new()
		art.add_child(vehicle)
		cars.append(vehicle)
		vehicle.rotation.y = -direction*PI/2
		var body := VAN.instantiate() as Node3D
		vehicle.add_child(body)
		var color := Color(palette[(i+(1 if direction<0 else 0))%palette.size()])
		for mesh in body.find_children("*","MeshInstance3D",true,false):
			for surface in mesh.mesh.get_surface_count():
				var material: Material = mesh.get_active_material(surface)
				if material is StandardMaterial3D and ("orange" in material.resource_name.to_lower() or "cream" in material.resource_name.to_lower()):
					var paint := material.duplicate() as StandardMaterial3D
					paint.albedo_color = color.lightened(.45) if "cream" in material.resource_name else (color.darkened(.18) if "deep" in material.resource_name else color)
					mesh.set_surface_override_material(surface,paint)
		var rims: Array[Node3D] = []
		for axle in [-.76,.76]:
			for side in [-.55,.55]:
				var wheel := WHEEL.instantiate() as Node3D
				body.add_child(wheel)
				wheel.position = Vector3(axle,.30,side)
				wheel.scale = Vector3(1.84,1.84,1.25)
				rims.append(wheel)
		wheels.append(rims)


func car_center(index: int, seconds: float) -> Vector3:
	var age := fposmod(seconds+delay,period)-index*LAUNCH_GAP
	if age < 0.0 or age >= TRAVEL_TIME:
		return Vector3.INF
	return position + Vector3(0,0,direction*lerpf(-ROAD_END,ROAD_END,age/TRAVEL_TIME))


func seek(seconds: float) -> void:
	var phase := fposmod(seconds+delay,period)/period
	signals[0].visible = phase < .54 or phase > .88
	signals[1].visible = not signals[0].visible
	# The generic FIRE-current shove is disabled: actual contact is resolved
	# by the level-specific authoritative movement controller instead.
	active_fire = false
	for i in cars.size():
		var center := car_center(i,seconds)
		cars[i].visible = center != Vector3.INF
		if not cars[i].visible:
			continue
		cars[i].position = center-position
		cars[i].position.y = -.19*smoothstep(4.72,5.5,absf(center.z))
		var age := fposmod(seconds+delay,period)-i*LAUNCH_GAP
		for wheel in wheels[i]:
			wheel.rotation.z = -age*(2.0*ROAD_END/TRAVEL_TIME)/.228


func hits(before: Vector3, after: Vector3, previous: float, seconds: float) -> bool:
	# Use swept relative movement, not just overlapping endpoints. A dash or
	# a car crossing the chef in the same frame must still count.
	for i in COUNT:
		var a := car_center(i,previous)
		var b := car_center(i,seconds)
		if a == Vector3.INF or b == Vector3.INF:
			# Appear/disappear beyond the playable road. Never sweep the
			# wraparound teleport across the kitchen.
			continue
		var from := Vector2(before.x-a.x,before.z-a.z)
		var to := Vector2(after.x-b.x,after.z-b.z)
		if _crosses(from,to):
			return true
	return false


func _crosses(from: Vector2, to: Vector2) -> bool:
	var bounds := Rect2(-HIT_HALF,2.0*HIT_HALF)
	if bounds.has_point(from) or bounds.has_point(to):
		return true
	var corners := [bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(from,to,corners[i],corners[(i+1)%4]) != null:
			return true
	return false
