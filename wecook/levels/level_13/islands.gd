extends "res://kitchen/world/room_motion.gd"

const Art := preload("res://kitchen/world/stage_art.gd")
const PORTAL_INTERVAL := 9.2
const GATES := [Vector3(-8.26,0,1.18), Vector3(-4.72,0,1.18)]
var fields: Array[ShaderMaterial] = []
var previous := {}


func bind(stations: Dictionary) -> void:
	super.bind(stations)
	# Characters move on the simulation plane even on the tall quay.
	for station in stations.values():
		if support(station.position) == $Service:
			for child in station.get_children():
				if child is CollisionShape3D:
					child.position.y -= $Service.rise
	_cliff()
	for gate in GATES:
		_gate(gate)
	seek(clock)


func _cliff() -> void:
	var rock := Art.new()
	$Service.add_child(rock)
	var h: float = $Service.rise
	for row in 4:
		for col in 5:
			var x := (col-2)*.94
			rock.box(Vector3(x,-.54+row*.51,4.11),Vector3(.92,.49,.22),
				["644861","77556a","89647a"][(row+col*2)%3])
	for side in [-1,1]:
		for i in range(-3,4):
			rock.box(Vector3(side*2.32,.43,i*1.18),Vector3(.28,2.43,1.13),
				"715169" if i%2 else "604862")
		rock.box(Vector3(side*2.36,h-.18,0),Vector3(.38,.26,8.48),"dfa071")
	for i in range(-1,2):
		var x := i*2.15
		rock.box(Vector3(x,.41,4.23),Vector3(.42,2.53,.45),"a87769")
		rock.box(Vector3(x,h-.23,4.25),Vector3(.58,.36,.61),"ffce8b")
		rock.box(Vector3(x,.92,4.51),Vector3(.2,.38,.16),"ffae44",true)
	rock.box(Vector3(0,h-.12,4.14),Vector3(4.94,.23,.34),"ffd39a")


func _gate(at: Vector3) -> void:
	var pad := Art.new()
	add_child(pad)
	pad.position = at + Vector3.UP * (height(at)+.07)
	pad.ring(Vector3.ZERO,.53,.056,"553661")
	pad.ring(Vector3.ZERO,.43,.026,"eeb85c")
	var field := ShaderMaterial.new()
	field.shader = preload("res://levels/level_13/portal.gdshader")
	fields.append(field)
	var disc := QuadMesh.new()
	disc.size = Vector2(2.1,2.1)
	pad.shape(disc,Vector3.UP*.78,"ffffff").material_override = field


func reset(duo: bool) -> void:
	previous.clear()
	for field in fields:
		field.set_shader_parameter("transit",-10.0)
	super.reset(duo)


func seek(seconds: float) -> void:
	super.seek(seconds)
	var entrance := int(seconds / PORTAL_INTERVAL) % 2
	portals = PackedVector3Array([GATES[entrance], GATES[1-entrance]])
	for i in fields.size():
		fields[i].set_shader_parameter("clock",seconds)
		fields[i].set_shader_parameter("incoming",i == entrance)
		fields[i].set_shader_parameter("switch_in",portal_remaining(seconds))
	# Observe both local and replicated crossings, without a new network event.
	for cook in $"../..".cooks.values():
		var pos: Vector3 = cook.position
		var last: Vector3 = previous.get(cook,pos)
		if pos.distance_to(last) > 2.0:
			for i in 2:
				if last.distance_to(GATES[i]) < 1.6 and pos.distance_to(GATES[1-i]) < 1.2:
					for field in fields:
						field.set_shader_parameter("transit",seconds)
		previous[cook] = pos


func throw_distance(start: Vector3, direction: Vector3, distance: float) -> float:
	# The high quay stops uphill throws in the canal.
	if support(start) != $Service and support(start + direction * distance) == $Service:
		return (-6.49 - start.x) / direction.x
	return distance


func support(point: Vector3) -> Piece:
	# Adjacent deck edges can differ by a fraction of a millimetre.
	for deck in decks:
		if deck.visible and deck.area().grow(0.0001).has_point(Vector2(point.x,point.z)):
			return deck
	return null


func portal_count() -> int:
	return 1


func portal_remaining(seconds:float)->float:
	return PORTAL_INTERVAL-fposmod(seconds,PORTAL_INTERVAL)
