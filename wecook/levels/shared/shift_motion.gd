extends "res://kitchen/world/room_motion.gd"

const Art := preload("res://kitchen/world/stage_art.gd")
const State := preload("res://kitchen/rules/kitchen_state.gd")
const INTERVAL := 1.35
# Ordered counter IDs. A blocked end backs up the line without dropping a dish.
@export var conveyors := PackedStringArray()
@export var refined_belts := false
@export var animate_refined_belts := false
@export var walls := PackedVector3Array()
@export var market_divider := false
@export var change_at := 0.0
@export var safe_portal_arrivals := false
var portal_locks := {}
var tracks: Array[PackedStringArray] = []
var belt_out := {}
var belt_layers: Array[Array] = []
var belt_surface_material: ShaderMaterial
var gate_decks: Array[Piece] = []
var fires: Array[Device] = []
var trim := Art.new()
@onready var room := $"../.."
@onready var landscape := $Scenery
var stage_lights: Array[OmniLight3D] = []


func bind(stations: Dictionary) -> void:
	add_child(trim)
	for point in walls:
		var body := StaticBody3D.new()
		add_child(body)
		body.position = point + Vector3.UP * 0.53
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = Vector3(1.18, 1.06, 1.18)
		body.add_child(shape)
		trim.box(body.position, shape.shape.size, "883c2a")
		trim.box(point + Vector3.UP * 1.06, Vector3(1.18, 0.11, 1.2), "bd4832")
		if market_divider:
			# The original red masonry keeps its collision. Add a warm stone
			# plinth and continuous timber cap to frame the exchange openings.
			trim.box(point+Vector3.UP*.095,Vector3(1.18,.19,1.21),"d1b794")
			trim.box(point+Vector3.UP*1.13,Vector3(1.18,.085,1.23),"a94237")
			for side in [-1,1]:
				trim.box(point+Vector3(0,.83,side*.599),Vector3(1.18,.075,.032),"b98b5b")
	if market_divider:
		# Mark the operating side of each handoff gap without adding
		# colliders, UI labels, or a second interaction system.
		for station:Node3D in stations.values():
			if absf(station.position.z) > .01:continue
			for side in [-1,1]:
				var mark_at:=station.position+Vector3(0,.012,side*1.04)
				trim.box(mark_at,Vector3(.82,.026,.10),"bf8960")
		trim.batch_details(0.0)
	for child in get_children():
		if child is Device and child.device == 8:
			fires.append(child)
			_hearth(child)
	# At junctions, draw one arrow pointing down the outgoing belt.
	var directions := {}
	var outgoing := {}
	for line in conveyors:
		var keys := line.split(",")
		tracks.append(keys)
		for i in keys.size():
			var pos: Vector3 = stations[keys[i]].position
			if i + 1 < keys.size():
				directions[keys[i]] = stations[keys[i + 1]].position - pos
				outgoing[keys[i]] = true
				var src := StringName(keys[i])
				var dst := StringName(keys[i+1])
				if not belt_out.has(src):belt_out[src]=[]
				if dst not in belt_out[src]:belt_out[src].append(dst)
			elif not directions.has(keys[i]):
				directions[keys[i]] = pos - stations[keys[i - 1]].position
	_compile_belts()
	if refined_belts and animate_refined_belts:
		belt_surface_material = ShaderMaterial.new()
		belt_surface_material.shader = preload("res://levels/shared/relay_belt_surface.gdshader")
	for key in directions:
		var station: Node3D = stations[key]
		var dir: Vector3 = directions[key]
		var cap := Art.new()
		station.add_child(cap)
		cap.rotation.y = atan2(-dir.z, dir.x)
		cap.box(Vector3.UP * 0.862, Vector3(1.16, 0.028, 1.12), "38494a" if refined_belts else "394063")
		if refined_belts and belt_out.get(StringName(key),[]).size()>1:
			# A real split: independent small directional arrows on the
			# same tabletop, rather than a misleading final-track arrow.
			cap.rotation.y=0.0
			cap.ring(Vector3.UP*.885,.15,.022,"f7cc72")
			for dst in belt_out[StringName(key)]:
				var axis:Vector3=(stations[dst].position-station.position).normalized()
				var arrow:=Art.new()
				cap.add_child(arrow)
				arrow.rotation.y=atan2(-axis.z,axis.x)
				arrow.position=axis*.30
				for side in [-1,1]:
					arrow.box(Vector3(0,.892,side*.10),Vector3(.30,.024,.057),"f7cc72").rotation.y=side*.74
			continue
		for side in [-1, 1]:
			cap.box(Vector3(0, 0.882, side * 0.51), Vector3(1.14, 0.038, 0.055), "c2b49a" if refined_belts else "f6b248")
			if not refined_belts or outgoing.has(key):
				cap.box(Vector3(0, 0.889, side * 0.14), Vector3(0.46, 0.024, 0.064), "f7cc72" if refined_belts else "72eeff", not refined_belts).rotation.y = side * 0.74
		if refined_belts:
			if belt_surface_material and outgoing.has(key):
				var surface := MeshInstance3D.new()
				var plane := PlaneMesh.new()
				plane.size = Vector2(1.14, .94)
				surface.mesh = plane
				surface.material_override = belt_surface_material
				surface.position.y = .879
				surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				cap.add_child(surface)
			else:
				for rib in [-0.42, -0.21, 0.0, 0.21, 0.42]:
					cap.box(Vector3(rib, 0.878, 0), Vector3(0.023, 0.012, 0.91), "607070")
			if not outgoing.has(key):
				# End of the line is a pickup table, not an arrow into water.
				cap.box(Vector3(0.46, 0.892, 0), Vector3(0.09, 0.046, 0.94), "f7cc72")
			cap.batch_details(0.0)
	_dress()
	super.bind(stations)
	for point in portals:
		gate_decks.append(support(point))
	if safe_portal_arrivals:
		for i in portals.size():
			var gate:=get_node("Portal%d"%i) as Device
			var letter:=Label3D.new()
			letter.name="PairLetter"
			letter.text="A" if i<2 else "B"
			letter.position=Vector3(0,1.90,0)
			letter.font=preload("res://assets/ui/fonts/LilitaOne-Regular.ttf")
			letter.font_size=40
			letter.outline_size=9
			letter.pixel_size=.012
			letter.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			letter.modulate=gate.accent
			letter.no_depth_test=true
			letter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gate.add_child(letter)


func _hearth(fire: Device) -> void:
	var body := StaticBody3D.new()
	fire.add_child(body)
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	collision.shape.size = Vector3(1.16, 0.84, 1.16)
	collision.position.y = 0.42
	body.add_child(collision)
	fire.art.box(Vector3.UP * 0.38, Vector3(1.16, 0.76, 1.16), "6c3632")
	for y in [0.12, 0.69]:
		fire.art.box(Vector3.UP * y, Vector3(1.17, 0.11, 1.17), "df9342")
	for side in [-1, 1]:
		for i in 4:
			fire.art.ring(Vector3(0.23 * side, 0.97 + 0.08 * i, 0), 0.18, 0.04, "bd6a2c")


func support(point: Vector3) -> Piece:
	for wall in walls:
		var offset := (point - wall).abs()
		if maxf(offset.x, offset.z) < 0.59:
			return null
	for fire in fires:
		var d := (point - fire.position).abs()
		if maxf(d.x, d.z) < 0.59:
			return null
	var floor_piece := super.support(point)
	if not floor_piece:
		for deck in decks:
			if deck.visible and deck.area().grow(0.0001).has_point(Vector2(point.x, point.z)):
				return deck
	return floor_piece


# Compile authored tracks into a downstream-first graph once. Equal-depth
# sources and outgoing branches rotate by the authoritative tick, so a filled
# junction cannot starve a competing inlet, and cargo advances at most one tile.
func _compile_belts() -> void:
	var pending := belt_out.keys()
	while not pending.is_empty():
		var layer: Array = []
		for src in pending:
			if belt_out[src].all(func(dst):return dst not in pending):
				layer.append(src)
		if layer.is_empty():
			# Defensive cycle handling; no authored track currently loops.
			layer=pending.duplicate()
		belt_layers.append(layer)
		for src in layer:pending.erase(src)


func advance(food: Pass, seconds: float, free: Callable, replica := false) -> void:
	if not replica and not belt_layers.is_empty():
		var state: State = room.state
		for tick in range(floori(clock / INTERVAL), floori(seconds / INTERVAL)):
			var moved: Dictionary = {}
			for layer in belt_layers:
				for offset in layer.size():
					var src: StringName=layer[(offset+tick)%layer.size()]
					if moved.has(src) or state.slots[src].item==State.Item.EMPTY:
						continue
					var destinations: Array=belt_out[src]
					for choice in destinations.size():
						var dst: StringName=destinations[(choice+tick)%destinations.size()]
						if state.slots[dst].item!=State.Item.EMPTY:continue
						var old:=state.slots[dst]
						state.slots[dst]=state.slots[src]
						state.slots[src]=old
						moved[dst]=true
						room.flight.landed.emit(src)
						room.flight.landed.emit(dst)
						break
	super.advance(food, seconds, free, replica)


func _dress() -> void:
	var bounds: Vector2 = room.bounds
	if landscape.theme in [0, 5]:
		if not landscape.architecture:landscape.bank.hide()
		landscape.water.position.y = -0.82
		landscape.water.material_override = trim.paint("463735")
	if landscape.theme == 6 and not landscape.natural_water and has_node("Floor0") and $Floor0.get("paving") == "rift":
		landscape.water.material_override.set_shader_parameter("tint", Color("68db62"))
	var rear := -bounds.y - 1.75
	# Keep the decorative skyline clear of the outer row on larger maps.
	if landscape.theme in [3, 4, 7] and not landscape.architecture:
		landscape.bank.position.z = minf(0, rear + 6.5)
	if landscape.theme == 1 and not landscape.refined_sky:
		for child in landscape.sky.get_children():
			if child.has_node("Foreground"):
				child.get_node("Foreground").hide()
				child.get_node("Silhouette").position.z -= 7
	for side in [-1, 1]:
		var p := Vector3(side * (bounds.x + 1.68), 0, rear)
		match landscape.theme:
			1:
				if not landscape.refined_sky:
					trim.prop(preload("res://assets/map/LS_FG_BALLOON_CART.glb"), p, 3.4, side * 0.65)
			3, 7:
				trim.prop(preload("res://assets/map/LS_MN_HEADFRAME.glb"), p, 4.8)
				trim.prop(preload("res://assets/map/LS_MN_CART.glb"), p + Vector3.BACK * 4.6, 1.9)
			4:
				if not landscape.architecture:
					trim.prop(preload("res://assets/map/LS_CASTLE_TURRET.glb"), p, 4.6)
					for i in 4:
						var at := Vector3(side * (bounds.x + 0.7), 0.62, (i - 1.5) * bounds.y * 0.54)
						trim.orb(at, Vector3(0.32, 0.55, 0.32), "68f6fa", true)
						trim.ring(at, 0.26, 0.042, "ffcd76")
			5:
				trim.prop(preload("res://assets/map/LS_CS_SHOP_A.glb"), p, 4.6, side * 0.32)
			2, 6:
				trim.prop(preload("res://assets/map/LS_DL_BCH_PALM.glb"), p, 5.4, side * 0.64)
		if (landscape.theme in [0,4] and landscape.architecture and change_at <= 0) or landscape.refined_sky:
			continue
		stage_lights.append(trim.lamp(Vector3(side * bounds.x * 0.54, 2.3, rear + 1.2), "ffbe62", 5.3))


func seek(seconds: float) -> void:
	super.seek(seconds)
	if belt_surface_material:
		belt_surface_material.set_shader_parameter("belt_clock", fposmod(seconds, INTERVAL))
	for i in gate_decks.size():
		var gate := get_node("Portal%d" % i) as Device
		var deck := gate_decks[i]
		if not deck:
			continue
		gate.position = gate.home + deck.position - deck.home
		portals[i] = gate.position
	if change_at > 0 and landscape.theme == 4:
		var shifted := seconds >= change_at
		for lamp in stage_lights:
			lamp.light_color = Color("6bddff") if shifted else Color("ffb254")
			lamp.light_energy = 1.6 + maxf(0, 1 - absf(seconds - change_at)) * 6.0


func reset(duo:bool) -> void:
	portal_locks.clear()
	super.reset(duo)


func portal_entry_allowed(cook:CharacterBody3D,index:int) -> bool:
	if not safe_portal_arrivals:return super.portal_entry_allowed(cook,index)
	var lock:Vector2=portal_locks.get(cook.cook_number,Vector2(-1,0))
	return int(lock.x)!=index or clock>=lock.y


func _portal_exit_clear(cook:CharacterBody3D,at:Vector3) -> bool:
	if not room.flight._clear(at):return false
	for offset in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		if not support(at+offset*.29):return false
	for actor in room.actor_ids:
		var other=room.cooks[actor]
		if other==cook or room.fallen(actor):continue
		if (other.position-at).slide(Vector3.UP).length()<.64:return false
	return true


func portal_arrival(cook:CharacterBody3D,index:int,before:Vector3,at:Vector3) -> Vector3:
	var destination:=portals[index ^ 1]
	if not safe_portal_arrivals or _portal_exit_clear(cook,destination):
		return destination
	# An occupied portal must never put both capsules at the same centre.
	# Prefer a dry nearby exit in the actual travel direction; no teleport
	# through a station, outside the deck, or onto another cook. A brief
	# destination lock avoids immediately bouncing back across the portal.
	var heading:Vector3=(at-before).slide(Vector3.UP).normalized()
	if heading.is_zero_approx():heading=cook.facing
	for radius in [.68,.94,1.18,1.42]:
		for angle in [0.0,PI/4,-PI/4,PI/2,-PI/2,3*PI/4,-3*PI/4,PI]:
			var landing:Vector3=destination+heading.rotated(Vector3.UP,angle)*radius
			if _portal_exit_clear(cook,landing):
				portal_locks[cook.cook_number]=Vector2(index ^ 1,clock+.25)
				return landing
	# All dry exits are blocked: stay just outside the entrance rather
	# than displacing another cook. The next normal walk may try again.
	return before


# Remote presentation only; no authority, command, or encoded pose change.
func presentation_peer_position(cook:CharacterBody3D,sampled:Vector3)->Vector3:
	if not safe_portal_arrivals or support(sampled)!=null:return sampled
	if support(cook.position)!=null:return cook.position
	return room.spawns[cook.cook_number].position
