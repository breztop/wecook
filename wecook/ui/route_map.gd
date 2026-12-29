extends "res://ui/diorama.gd"

const Progress := preload("res://game/campaign_progress.gd")
const Order := preload("res://levels/world_order.gd")
const Layout := preload("res://ui/map_layout.gd")
var _models: Dictionary[String, PackedScene] = {}
var vehicle := preload("res://ui/map_vehicle.gd").new()
var details := preload("res://ui/map_details.gd").new()
var van: Node3D
var wheels: Array[Node3D] = []
var flags: Array[Node3D] = []
var locks: Array[Node3D] = []
var labels: Array[Label3D] = []
var bridges: Array[Node3D] = []
var hinges: Array[Node3D] = []
var pads: Array[Node3D] = []
var road_gates := {}
var focus := -1
var overview := false
var reveal := -1
var target := Vector3.ZERO
var previous := Vector3.ZERO
var remote := false
var relocation := 0
var framing := Vector3.ZERO
var heading := 0.0
var dust: CPUParticles3D
var clock := 0.0
var tracks: Array[MeshInstance3D] = []
var track_index := 0
var traveled := 0.0


# Build the static island in stages off-tree, before activating the camera.
var _stage := 0
var district := &"adventure"
var lift := 0.0


func stop(i: int) -> Vector3:
	if district == &"adventure":
		return Layout.campaign_stop(i)
	return preload("district.gd").arena_stop(i) if district == &"arena" else preload("district.gd").stop(i)



func _ready() -> void:
	while not prepare_next():
		pass


func prepare_next() -> bool:
	if district != &"adventure":
		if not _stage:
			preload("district.gd").build(self, district == &"arena")
			_stage = 1
		return true
	match _stage:
		0:
			vehicle.terrain.generate_island()
			_lighting()
		1: add_child(vehicle.terrain.build())
		2, 3, 4, 5, 6: _village(_stage - 2)
		7: details.coast(vehicle.terrain)
		8: _roads()
		9: _landmarks()
		10:
			_vehicle()
			_models.clear()
		_: return true
	_stage += 1
	return _stage == 11


func _lighting() -> void:
	light_stage(15, deg_to_rad(43), Vector3.ZERO)
	camera.environment.ambient_light_color = Color("ffeaf4")
	camera.environment.ambient_light_energy = 0.235
	sun.rotation = Vector3(-1.01, -2.35, 0)
	sun.light_energy = 0.38
	sun.shadow_opacity = 0.83
	sun.shadow_normal_bias = 0.72
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	rim.rotation = Vector3(-0.45, 0.47, 0)
	rim.light_energy = 0.185
	preload("res://ui/lighting.gd").apply(camera.environment, sun, rim, true, false)
	var ocean := sea(vehicle.terrain.WATER, 340)
	var water := ocean.material_override as ShaderMaterial
	water.shader = preload("res://assets/shaders/map_sea.gdshader")
	vehicle.terrain.bind_coast(water)
	# The offline overview captures immediately, so supply ripples on frame one.
	var noise := FastNoiseLite.new()
	noise.seed = 371
	noise.frequency = .045
	noise.fractal_octaves = 4
	var image := noise.get_seamless_image(256, 256)
	image.generate_mipmaps()
	var wave_texture := ImageTexture.create_from_image(image)
	water.set_shader_parameter("waves", wave_texture)


func _roads() -> void:
	add_child(preload("res://ui/map_roads.gd").new().build(details))
	details.flush(self)


func _landmarks() -> void:
	_countryside()
	details.flush(self)
	for g in 4:
		_bridge(g, Layout.middle(g), Layout.direction(g))
	for span in vehicle.terrain.spans:
		_bridge(bridges.size(), span.origin, span.basis.x)
	for g in 4:
		details.place(&"SwitchRim", Layout.pad(g))
	for i in Order.IDS.size():
		var p := Layout.campaign_stop(i)
		var tutorial := Order.tutorial(Order.level_id(i))
		if not tutorial:
			details.place(&"Landing", p, PI / 6 - vehicle.terrain.ANGLE)
		# Starter tutorials use the existing junction, no overlapping landing mesh.
		var pole := p + Vector3(0, 0, -1.55)
		flags.append(_flag(pole, tutorial))
		locks.append(_model("LOCK", pole + Vector3.UP * (0.98 if tutorial else 1.43), 1.0 if tutorial else 1.45))
		var number := _caption(p + Vector3(0, 0.15, 1.65), "%02d" % (i + 1))
		labels.append(number)
		if tutorial:
			number.outline_modulate = Color("23494e")
			number.modulate = Color("9ef4df")
		for slot in 3:
			_star(number, Vector2((slot - 1) * 0.54, -0.59 + 0.10 * absf(slot - 1)))
	details.flush(self)


func _vehicle() -> void:
	van = prop(load("res://assets/map/LS_VAN.glb"), Vector3.ZERO, 1.01)
	details.place(&"CateringRack", Vector3.ZERO)
	details.contact(Vector3(0, 0.003, 0), 1.54, 0.87)
	details.flush(van)
	details.meshes.clear()
	var wheel_scene: PackedScene = load("res://assets/map/LS_VAN_WHEEL.glb")
	for x in [-0.76, 0.76]:
		for z in [-0.55, 0.55]:
			var wheel := wheel_scene.instantiate() as Node3D
			van.add_child(wheel)
			wheel.position = Vector3(x, 0.30, z)
			wheel.scale = Vector3(1.84, 1.84, 1.25)
			wheels.append(wheel)

	for i in 20:
		var track := block(Vector3.ZERO, Vector3(0.24, 0.01, 0.115), "a27550")
		track.hide()
		tracks.append(track)
	dust = CPUParticles3D.new()
	dust.mesh = SphereMesh.new()
	dust.amount = 12
	dust.lifetime = 0.5
	dust.scale_amount_min = 0.1
	dust.scale_amount_max = 0.28
	dust.direction = Vector3.UP
	dust.gravity = Vector3.UP
	dust.emitting = false
	var powder := StandardMaterial3D.new()
	powder.albedo_color = Color("ffe6b9")
	dust.mesh.material = powder
	van.add_child(dust)
	dust.position.x = -1


func _caption(p: Vector3, value: String) -> Label3D:
	var tag := Label3D.new()
	tag.position = p
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font = preload("res://assets/ui/fonts/LilitaOne-Regular.ttf")
	tag.font_size = 54
	tag.outline_size = 14
	tag.pixel_size = 0.016
	tag.no_depth_test = true
	tag.outline_modulate = Color("39283b")
	tag.text = value
	add_child(tag)
	return tag


func _star(tag: Label3D, offset: Vector2) -> void:
	var sprite := Sprite3D.new()
	sprite.texture = preload("res://assets/ui/icons/star.svg")
	sprite.pixel_size = 0.0064
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.no_depth_test = true
	sprite.position = Vector3.RIGHT * offset.x + camera.basis.y * offset.y
	tag.add_child(sprite)


func _model(id: String, p: Vector3, factor: float, angle := 0.0) -> Node3D:
	if not _models.has(id):
		_models[id] = load("res://assets/map/LS_%s.glb" % id)
	return prop(_models[id], p, factor, angle)


# Only the cloth has fine overlapping surfaces in the imported flag. Use
# a static single-volume cloth for the distant overview, and suppress its
# tiny moving shadows (subpixel shadow/geometry aliasing on mobile).
func _flag(pole: Vector3, tutorial := false) -> Node3D:
	var factor := 0.78 if tutorial else 1.16
	var base := _model("FLAG_BASE", pole, factor)
	for child in base.find_children("*", "MeshInstance3D",true,false):
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cloth := _model("FLAG_NORMAL", pole, factor)
	for child in cloth.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if tutorial:
			for surface in mesh.mesh.get_surface_count():
				var mat := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
				if mat and "red" in mat.resource_name.to_lower():
					var mint := mat.duplicate() as StandardMaterial3D
					mint.albedo_color = Color("51c9b6")
					mesh.set_surface_override_material(surface, mint)
	var marker := Node3D.new()
	add_child(marker)
	marker.position = pole
	cloth.reparent(marker)
	cloth.name = "Detail"
	var solid := BoxMesh.new()
	solid.size = Vector3(1.16,0.72,0.085)*factor
	var distant := MeshInstance3D.new()
	distant.name = "OverviewCloth"
	distant.mesh = solid
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("51c9b6" if tutorial else "f05a51")
	paint.roughness = 0.88
	distant.material_override = paint
	distant.position = Vector3(0.62,1.61,0)*factor
	distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	distant.hide()
	marker.add_child(distant)
	return marker


func _on_return_road(p: Vector3, radius: float) -> bool:
	for i in range(Layout.LINKS.size() - Layout.RETURN_COUNT, Layout.LINKS.size()):
		var path := Layout.path(i)
		if Geometry3D.get_closest_point_to_segment(p, path[0], path[-1]).distance_to(p) < radius + 1.1:
			return true
	return false


func _village(region: int) -> void:
	var center: Vector3 = Layout.CENTERS[region]
	for entry in Layout.DISTRICTS[region]:
		_landmark(center, entry)
	_garden(region)
	for side in [-1, 1]:
		var lamp := center + Vector3(side * 1.91, 0, 1.77 if region == 0 else -1.78)
		if vehicle.clear_of_props(lamp) and not _on_return_road(lamp, .68):
			_model("PROP_LAMP", lamp, 0.84)
			vehicle.reserve(lamp, 0.68)


func _landmark(center: Vector3, entry: Array) -> void:
	var terrain = vehicle.terrain
	var id := StringName(entry[0])
	var p := center + Vector3(entry[1], 0, entry[2])
	var size: float = entry[3]
	var yaw: float = entry[4]
	var clearance: float = entry[5]
	if _on_return_road(p, clearance):
		return
	p.y = terrain.floor_at(p) * terrain.STEP
	if clearance > 0:
		vehicle.reserve(p, clearance)
		details.contact(p, clearance * 0.96, clearance * 0.78)
	if details.meshes.has(id):
		details.place(id, p, yaw, Vector3.ONE * size)
	else:
		var model := _model(id, p, size, yaw)
		if id in [&"FERRIS", &"WINDMILL", &"MN_WATERWHEEL"]:
			var rotor := model.find_child("*_rotor", true, false)
			if rotor:
				var axis := "rotation:x" if id == &"WINDMILL" else "rotation:z"
				rotor.create_tween().set_loops().tween_property(
					rotor, axis, TAU, 18 if id == &"FERRIS" else 6
				)
		if id == &"FG_CAROUSEL":
			model.create_tween().set_loops().tween_property(model, "rotation:y", yaw + TAU, 12)
		if id == &"FR_CAMPFIRE":
			_embers(model)


const SCENERY := [
	["WINDMILL", "HOUSE_A", "FR_LOG_FENCE", "HOUSE_B"],
	["MN_HEADFRAME", "MN_CART", "MN_ENTRANCE", "MN_ORE", "TENT", "MN_SIGN"],
	["MN_WATERWHEEL", "HOUSE_A", "CS_SHOP_B", "HOUSE_B", "DL_MOON_LANTERN", "CS_AWNING"],
	["TENT", "ROCK", "MN_CART", "TENT", "FR_CAMPFIRE", "MN_SIGN"],
	["DL_WIN_TREE", "DL_WIN_SLED", "HOUSE_B", "DL_WIN_GINGER", "SP_CRYSTAL", "HOUSE_A"],
	["CASTLE_TOWER", "FR_CAMPFIRE", "CASTLE_ROUND", "SP_CRYSTAL", "CASTLE_GATE", "CASTLE_KEEP"]
]


func _countryside() -> void:
	var terrain = vehicle.terrain
	var rng := RandomNumberGenerator.new()
	rng.seed = 812
	# Find a clear backdrop behind each landing, favouring the north side.
	for i in range(10, 44):
		var kind := Progress.group_of(i)
		var id: String = SCENERY[kind][i - Progress.GROUPS[kind]]
		var best := -INF
		var spot := Vector3.ZERO
		for j in 24:
			var p := Layout.stop(i) + Vector3.FORWARD.rotated(Vector3.UP, j * TAU / 24) * 5.6
			var key := terrain.cell(p)
			if terrain.floor_at(p) < 0 or terrain.distances.get(key, 0) < 4 or not vehicle.clear_of_props(p, 2):
				continue
			var score: float = terrain.distances[key] - p.z
			if score > best:
				best = score
				spot = terrain.center(key)
		if best > -INF:
			_landmark(spot, [id, 0, 0, .85, rng.randf_range(-.45,.45), 1.9])
	for key in terrain.districts:
		if not terrain.heights.has(key) or terrain.distances[key] < 3.8 or rng.randf() > .44:
			continue
		var p: Vector3 = terrain.center(key)
		var tier: int = terrain.heights[key]
		if tier < 0 or not vehicle.clear_of_props(p, .6):
			continue
		var kind: int = terrain.districts[key]
		p.y = tier * terrain.STEP
		var id: StringName = [&"Orchard", &"Scree", &"PetalTree", &"Scree", &"DL_WIN_TREE", &"Scree"][kind]
		if rng.randf() < .35:
			id = &"Meadow" if kind in [0,2] else &"Scree"
		var scale_factor := rng.randf_range(.55,1.05) * (1.9 if id == &"Scree" else 1.0)
		if details.meshes.has(id):
			details.place(id, p, rng.randf() * TAU, Vector3.ONE * scale_factor)
		else:
			_model(id, p, scale_factor, rng.randf() * TAU)
		if tier == 0:
			vehicle.reserve(p, .7)


func _garden(region: int) -> void:
	var terrain = vehicle.terrain
	var rng := RandomNumberGenerator.new()
	rng.seed = 710 + region
	# Small clusters follow the edge of each plateau. Leave the centre
	# open for all four bridge approaches and the parking circles.
	for key in terrain.heights:
		var p: Vector3 = terrain.center(key)
		if terrain.districts.has(key) or terrain.distances.get(key, 1) == 0:
			continue
		var d: Vector3 = (p - Layout.CENTERS[region]).abs()
		if d.x > 11 or d.z > 9 or d.x < 1.8 or d.z < 2.25:
			continue
		var tier: int = terrain.heights[key]
		if tier < 0 or rng.randf() > 0.70 or not vehicle.clear_of_props(p, 0.45):
			continue
		p.y = tier * terrain.STEP
		var size := rng.randf_range(0.55, 0.96)
		var grove := (d.x > 6.4 or d.z > 5.25) and rng.randf() < 0.57
		if grove:
			var tree: StringName = [
				&"PetalTree", &"Orchard", &"DL_BCH_PALM", &"DL_WIN_TREE", &"Orchard"
			][region]
			if rng.randf() < 0.37:
				tree = &"PINE"
			if details.meshes.has(tree):
				details.place(tree, p, rng.randf() * TAU, Vector3.ONE * size)
			else:
				_model(tree, p, size, rng.randf() * TAU)
			details.contact(p, 1.22 * size, 1.12 * size)
			if tier == 0:
				vehicle.reserve(p, 0.85)
		var at := p + Vector3(.38, 0, .38)
		if terrain.floor_at(at) == tier:
			details.place(
				&"Scree" if region == 3 or rng.randf() < .23 else &"Meadow",
				at,
				rng.randf() * TAU,
				Vector3.ONE * size
			)
			details.contact(at, 0.62 * size, 0.46 * size)


func _embers(fire: Node3D) -> void:
	var sparks := CPUParticles3D.new()
	sparks.mesh = SphereMesh.new()
	var ember := StandardMaterial3D.new()
	ember.albedo_color = Color("ff8a24")
	sparks.mesh.material = ember
	sparks.amount = 14
	sparks.gravity = Vector3(0.6, 2.4, 0)
	sparks.scale_amount_min = 0.05
	sparks.scale_amount_max = 0.15
	sparks.direction = Vector3.UP
	sparks.position.y = 0.45
	fire.add_child(sparks)


func _bridge(g: int, mid: Vector3, axis: Vector3) -> void:
	var paint: String = Layout.PAINT[g % Layout.PAINT.size()]
	var deck := Node3D.new()
	add_child(deck)
	deck.position = mid
	deck.rotation.y = atan2(-axis.z, axis.x)
	bridges.append(deck)
	details.deck(deck)
	for side in [-1, 1]:
		var rail := block(Vector3.ZERO, Vector3(7.6, 0.19, 0.16), paint)
		rail.reparent(deck, false)
		rail.position = Vector3(0, 0.38, side * 1.72)
		for x in [-3.6, 0, 3.6]:
			details.place(&"Piling", Vector3(x, 0, side * 1.72))
	details.flush(deck)
	if g >= 4:
		if vehicle.span_groups[g - 4] >= 0:
			road_gates[g - 4] = _model("GATE", mid, 1.1, deck.rotation.y)
		return
	var p := Layout.pad(g)

	var button := drum(p + Vector3.UP * 0.13, Vector3(2.2, 0.22, 2.2), paint)
	pads.append(button)
	var arrow := MeshInstance3D.new()
	arrow.mesh = details.meshes[&"Chevron"]
	arrow.material_override = details.paint
	button.add_child(arrow)
	arrow.basis = button.basis.inverse() * Basis(Vector3.UP, deck.rotation.y)
	var cost := _caption(p + Vector3(1.84, 1.1, -0.8), str(Progress.COST[g]))
	_star(cost, Vector2(-0.8 if Progress.COST[g] >= 10 else -0.61, 0))
	var gate := _model("GATE", mid + axis * 3.3, 1.1, deck.rotation.y)
	hinges.append(gate.find_child("*_hinge", true, false))
	if g == 3:
		_model("CASTLE_GATE", mid + axis * 3.8, 1.1, PI / 2)


func refresh(progress, animate := -1) -> void:
	vehicle.closed.clear()
	for i in road_gates:
		var group := vehicle.span_groups[i]
		var opened: bool = progress.available_stop(Order.stop_from_physical(Progress.GROUPS[group]))
		road_gates[i].visible = not opened
		if not opened:
			vehicle.closed.append(i)
	for i in flags.size():
		flags[i].visible = progress.available_stop(i)
		locks[i].visible = not flags[i].visible
		var earned: int = progress.stars_at(i)
		for slot in 3:
			var star := labels[i].get_child(slot) as Sprite3D
			star.visible = earned > 0 and (not Order.tutorial(Order.level_id(i)) or slot == 1)
			star.modulate = Color.WHITE if slot < earned else Color("59545f")
		labels[i].modulate = Color("9ef4df") if Order.tutorial(Order.level_id(i)) else (Color("ffd854") if earned == 3 else Color.WHITE)
	for g in 4:
		var opened := bool(progress.gates & (1 << g))
		pads[g].position.y = 0.065 if opened else 0.13
		if hinges[g]:
			if animate == g:
				create_tween().tween_property(hinges[g], "rotation:y", PI / 2, 0.8)
			else:
				hinges[g].rotation.y = PI / 2 if opened else 0.0
		if animate == g:
			reveal = g
			var tween := create_tween()
			tween.tween_property(bridges[g], "position:y", 0.0, 0.85).set_trans(Tween.TRANS_SINE)
			tween.tween_interval(0.35)
			tween.tween_callback(func(): reveal = -1)
		else:
			bridges[g].position.y = 0 if opened else -1.7


func park(i: int) -> void:
	traveled = 0
	target = stop(i)
	previous = target
	relocation += 1
	van.position = target + Vector3.UP * 0.08
	vehicle.velocity = Vector3.ZERO
	_camera(1.0)


func drive(axis: Vector2, delta: float, gates: int) -> void:
	previous = target
	target = vehicle.drive(target, axis, delta, gates)
	if vehicle.velocity.length() > 0.1:
		heading = atan2(-vehicle.velocity.z, vehicle.velocity.x)


func _camera(weight: float) -> void:
	var offset := vehicle.velocity * .15
	if focus >= 0:
		offset += Vector3(3.35, 0, -.46)
	framing = framing.lerp(offset, weight)
	var look := van.position + framing + Vector3.FORWARD * 1.48
	if reveal >= 0:
		look = Layout.middle(reveal)
	var box: AABB = vehicle.terrain.bounds
	if overview:
		look = box.get_center()
	var viewport := get_viewport().get_visible_rect().size
	var full_size := maxf(camera.basis.y.abs().dot(box.size), box.size.x * viewport.y / maxf(1, viewport.x)) + 8
	var normal_size := full_size if overview else 15.0
	if lift > 0.0:
		weight = 1.0
	var wanted_size := lerpf(normal_size, full_size + 16, lift)
	camera.size = wanted_size if absf(camera.size-wanted_size)<.025 else lerpf(camera.size,wanted_size,weight)
	look = look.lerp(box.get_center(),lift)
	var distance := camera.size + 11
	sun.directional_shadow_max_distance = distance + camera.size * 0.70
	var wanted_position := look + camera.basis.z * distance
	camera.position = wanted_position if camera.position.distance_to(wanted_position)<.015 else camera.position.lerp(wanted_position,weight)


func _process(delta: float) -> void:
	clock += delta
	var old := van.position
	var pose := target if remote else previous.lerp(target, Engine.get_physics_interpolation_fraction())
	van.position = pose + Vector3.UP * .08
	var distance := old.distance_to(van.position)
	var turn := angle_difference(van.rotation.y, heading)
	van.rotation.y += turn * (1 - exp(-19 * delta))
	van.rotation.x = clampf(turn, -1, 1) * 0.085
	dust.emitting = distance > delta * 2
	traveled += distance
	if traveled > 0.55 and distance < 0.5:
		traveled = 0
		for side in [-1, 1]:
			var track := tracks[track_index]
			track_index = (track_index + 1) % tracks.size()
			track.position = van.position + van.basis * Vector3(-0.75, 0, 0.53 * side)
			track.position.y = 0.078
			track.rotation.y = van.rotation.y
			track.show()
			create_tween().tween_callback(track.hide).set_delay(0.6)
	for wheel in wheels:
		wheel.rotation.z -= distance / 0.228
	for i in flags.size():
		var marker := flags[i]
		if marker.has_node("OverviewCloth"):
			marker.get_node("Detail").visible = not overview
			marker.get_node("OverviewCloth").visible = overview
		# Fixed model at all zooms; never rotate a thin cloth around its pole.
		var pulse := 1.4 + sin(clock * 5) * 0.08 if focus == i else 1.0
		labels[i].scale = Vector3.ONE * (1.85 if overview else pulse)
	_camera(1 - exp(-10 * delta))
