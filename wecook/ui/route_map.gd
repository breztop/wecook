extends "res://ui/diorama.gd"

const Progress := preload("res://game/campaign_progress.gd")
const Layout := preload("res://ui/map_layout.gd")
const WHEEL := preload("res://assets/map/LS_VAN_WHEEL.glb")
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
var focus := -1
var overview := false
var reveal := -1
var target := Vector3.ZERO
var heading := 0.0
var dust: CPUParticles3D
var clock := 0.0
var tracks: Array[MeshInstance3D] = []
var track_index := 0
var traveled := 0.0


# Build the static island in stages off-tree, before activating the camera.
var _stage := 0


func _ready() -> void:
	while not prepare_next():
		pass


func prepare_next() -> bool:
	match _stage:
		0: _lighting()
		1: add_child(vehicle.terrain.build())
		2, 3, 4, 5, 6: _village(_stage - 2)
		7: details.coast(vehicle.terrain)
		8: _roads()
		9: _landmarks()
		10: _vehicle()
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
	var ocean := sea(vehicle.terrain.WATER, 145)
	(ocean.material_override as ShaderMaterial).set_shader_parameter("deep_water", true)


func _roads() -> void:
	add_child(preload("res://ui/map_roads.gd").new().build(details))
	details.flush(self)


func _landmarks() -> void:
	for gate in 4:
		_bridge(gate)
	for g in 4:
		details.place(&"SwitchRim", Layout.pad(g))
	for i in 10:
		var p := Layout.stop(i)
		details.place(&"Landing", p, PI / 6 - vehicle.terrain.ANGLE)
		var pole := p + Vector3(0, 0, -1.55)
		_model("FLAG_BASE", pole, 1.16)
		flags.append(_model("FLAG_NORMAL", pole, 1.16))
		locks.append(_model("LOCK", pole + Vector3.UP * 1.43, 1.45))
		var number := _caption(p + Vector3(0, 0.15, 1.65), "%02d" % (i + 1))
		labels.append(number)
		for slot in 3:
			_star(number, Vector2((slot - 1) * 0.54, -0.59 + 0.10 * absf(slot - 1)))
	details.flush(self)


func _vehicle() -> void:
	van = prop(preload("res://assets/map/LS_VAN.glb"), Vector3.ZERO, 1.01)
	details.place(&"CateringRack", Vector3.ZERO)
	details.contact(Vector3(0, 0.003, 0), 1.54, 0.87)
	details.flush(van)
	for x in [-0.76, 0.76]:
		for z in [-0.55, 0.55]:
			var wheel := WHEEL.instantiate() as Node3D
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
	return prop(load("res://assets/map/LS_%s.glb" % id), p, factor, angle)


func _village(region: int) -> void:
	var center: Vector3 = Layout.CENTERS[region]
	var terrain = vehicle.terrain
	for entry in Layout.DISTRICTS[region]:
		var id := StringName(entry[0])
		var p := center + Vector3(entry[1], 0, entry[2])
		var size: float = entry[3]
		var yaw: float = entry[4]
		var clearance: float = entry[5]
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
	_garden(region)
	for side in [-1, 1]:
		var lamp := center + Vector3(side * 1.91, 0, 1.77 if region == 0 else -1.78)
		if vehicle.clear_of_props(lamp):
			_model("PROP_LAMP", lamp, 0.84)
			vehicle.reserve(lamp, 0.68)


func _garden(region: int) -> void:
	var terrain = vehicle.terrain
	var rng := RandomNumberGenerator.new()
	rng.seed = 710 + region
	# Small clusters follow the edge of each plateau. Leave the centre
	# open for all four bridge approaches and the parking circles.
	for key in terrain.heights:
		var p: Vector3 = terrain.center(key)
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


func _bridge(g: int) -> void:
	var axis := Layout.direction(g)
	var mid := Layout.middle(g)
	var paint: String = Layout.PAINT[g]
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
	for i in 10:
		flags[i].visible = progress.available(i)
		locks[i].visible = not flags[i].visible
		for slot in 3:
			var star := labels[i].get_child(slot) as Sprite3D
			star.visible = progress.stars[i] > 0
			star.modulate = Color.WHITE if slot < progress.stars[i] else Color("59545f")
		labels[i].modulate = Color("ffd854") if progress.stars[i] == 3 else Color.WHITE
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
	target = Layout.stop(i)
	van.position = target + Vector3.UP * 0.08
	vehicle.velocity = Vector3.ZERO
	_camera(1.0)


func drive(axis: Vector2, delta: float, gates: int) -> void:
	target = vehicle.drive(target, axis, delta, gates)
	if vehicle.velocity.length() > 0.1:
		heading = atan2(-vehicle.velocity.z, vehicle.velocity.x)


func _camera(weight: float) -> void:
	var look := target + vehicle.velocity * 0.24 + Vector3.FORWARD * 1.48
	if focus >= 0:
		look.x += 3.35
		look.z -= 0.46
	if reveal >= 0:
		look = Layout.middle(reveal)
	if overview:
		look = Vector3(-2, 0, 0)
	camera.size = lerpf(camera.size, 53 if overview else 15, weight)
	var distance := camera.size + 11
	sun.directional_shadow_max_distance = distance + camera.size * 0.70
	camera.position = camera.position.lerp(look + camera.basis.z * distance, weight)


func _process(delta: float) -> void:
	clock += delta
	var old := van.position
	van.position = old.lerp(target + Vector3.UP * 0.08, 1 - exp(-23 * delta))
	var distance := old.distance_to(van.position)
	var turn := angle_difference(van.rotation.y, heading)
	van.rotation.y += turn * (1 - exp(-11 * delta))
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
	for i in 10:
		flags[i].rotation.y = sin(clock * 4 + i) * 0.2
		var pulse := 1.4 + sin(clock * 5) * 0.08 if focus == i else 1.0
		labels[i].scale = Vector3.ONE * (1.85 if overview else pulse)
	_camera(1 - exp(-6 * delta))
