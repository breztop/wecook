extends "res://kitchen/world/stage_art.gd"

const Art := preload("res://kitchen/world/stage_art.gd")
const PITCH := 1.18
const Timeline := preload("res://levels/level_06/storm_state.gd")
const SKY_COLOR := Color("fff0d6")
const NIGHT_COLOR := Color("b4beff")
var street := Art.new()
var debris := Art.new()
var lashings := Art.new()
var cloud_bank := Art.new()
var planks: Array[MeshInstance3D] = []
var settled := false
var dust: Array[MeshInstance3D] = []
var blaze: Array[MeshInstance3D] = []
var arrows: Array[Node3D] = []
var anchors: Array[Node3D] = []
var incoming: Array[Vector3] = []
var outgoing: Array[Vector3] = []
var sky: Array[Node3D] = []
var spark_lights: Array[OmniLight3D] = []
@onready var sun: DirectionalLight3D = $"../../Lighting/Sun"
@onready var burner: Node3D = $"../Burner"
@onready var basket: Node3D = $"../StormDeck"


func build(stations: Dictionary) -> void:
	add_child(street)
	add_child(debris)
	add_child(lashings)
	add_child(cloud_bank)
	sky.assign([$"../../Backdrop", $"../../Landscape", $"../../Foreground", $"../../Silhouette"])
	for i in 4:
		sky.append(get_node("../CloudStream%d" % i))
		var spark := get_node("../Spark%d" % i)
		var light := lamp(spark.position + Vector3.UP * 0.8, "ff682d", 3.0)
		spark_lights.append(light)
	var bins: Dictionary[Timeline.Item, Node3D] = {}
	for item in Timeline.FEED:
		if item != Timeline.Item.EMPTY:
			var bin := Node3D.new()
			bin.hide()
			add_child(bin)
			bins[item] = bin
	var fixed_parts: Array[MeshInstance3D] = []
	for id in stations:
		var station: Node3D = stations[id]
		if Timeline.on_belt(id):
			fixed_parts.append_array(station.get_node("Visual").find_children("*", "MeshInstance3D", true, false))
		elif station.has_node("Visual/Honey"):
			station.get_node("Visual/Honey").material_override = paint("93502d")
	for track in Timeline.TRACKS:
		for i in track.size():
			var station: Node3D = stations[track[i]]
			var prev: Node3D = stations[track[maxi(0, i - 1)]]
			var next: Node3D = stations[track[mini(i + 1, track.size() - 1)]]
			var anchor := station.get_node("ItemAnchor") as ItemView
			anchor.portion_bins = bins
			anchors.append(anchor)
			incoming.append(station.position - prev.position if i > 0 else next.position - station.position)
			outgoing.append(next.position - station.position if station != next else station.position - prev.position)
			_conveyor(station, fixed_parts, outgoing.back())
	_basket()
	# Only the ropes travel as a single unit. Landing planks move separately.
	lashings.batch_details(3.0)
	_market()
	_wreck(fixed_parts)
	_batch_landing(fixed_parts)
	for i in 18:
		var at := Vector3(cos(i * 2.4) * 7.7, i % 4 * 0.3, sin(i * 2.4) * 6.6)
		cloud_bank.orb(at, Vector3(5.4, 2.5, 4.4), "e3f4ff")


func _basket() -> void:
	# The high ropes are tied to four reinforced corners.
	for side in [-1, 1]:
		_rail(Vector3(0, 0.71, side * 5.21), 10.4, false)
		for end in [-1, 1]:
			_rail(Vector3(side * 5.21, 0.71, end * 3.17), 4.1, true)
			var foot := Vector3(side * 5.18, 0.24, end * 5.18)
			var apex := Vector3(side * 4.3, 5.5, end * 4.4)
			for strand in [-1, 1]:
				var offset := Vector3(strand * 0.048, 0, 0)
				lashings.beam(foot + offset, apex + offset, 0.085, "ffcd77" if strand == 1 else "c98e41")
			lashings.orb(foot * 0.91 + Vector3.UP * 0.12, Vector3(0.67, 0.86, 0.68), "a46a39")
			lashings.ring(foot * 0.91 + Vector3.UP * 0.51, 0.12, 0.039, "f2c685")
		var start := Vector3(side * 4.5, 4.4, -4.7)
		_bunting(start, Vector3(side * 10.7, 3.8, 1.15))
	_bunting(Vector3(-4.46, 4.15, -4.76), Vector3(4.46, 4.15, -4.76))
	lashings.orb(Vector3(0, 4.94, -4.62), Vector3(6.2, 1.93, 2.27), "d38d4d")
	# Both phases share the same charred burner housing.
	box(Vector3.UP * 0.37, Vector3(1.14, 0.74, 1.14), "6a3625")
	for side in [-1, 1]:
		for turn in 5:
			ring(Vector3(side * 0.245, 0.99 + turn * 0.072, 0), 0.19, 0.041, "bb7841")
		box(Vector3(0, 0.68, side * 0.563), Vector3(1.16, 0.125, 0.045), "e7a251")
	for row in 9:
		for joint in 3:
			var x := -4.16 + 2.97 * joint + (row % 2) * 1.54
			lashings.box(Vector3(x, 0.019, (row - 4) * PITCH), Vector3(0.016, 0.007, 0.376), "916038")


func _rail(at: Vector3, span: float, vertical: bool) -> void:
	var axis := Vector3.BACK if vertical else Vector3.RIGHT
	var tilt := Vector3(PI / 2, 0, 0) if vertical else Vector3(0, 0, PI / 2)
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.165
	log_mesh.bottom_radius = 0.165
	log_mesh.height = span
	log_mesh.radial_segments = 12
	lashings.shape(log_mesh, at, "f7d39e").rotation = tilt
	for i in 4:
		var rail := at - Vector3.UP * (0.22 + i * 0.14)
		lashings.beam(rail - axis * span * 0.5, rail + axis * span * 0.5, 0.15, "874324" if i % 2 else "9b592f")
	var count := roundi(span / 1.06)
	for i in count:
		var knot := at + axis * span * ((i + 0.5) / count - 0.5)
		for j in 2 + i % 2:
			lashings.ring(knot + axis * j * 0.073, 0.192, 0.039, "ffd782").rotation = tilt


func _bunting(a: Vector3, b: Vector3) -> void:
	var prev := a
	for i in range(1, 13):
		var t := i / 12.0
		var point := a.lerp(b, t) + Vector3.DOWN * sin(t * PI) * 1.2
		lashings.beam(prev, point, 0.061, "ecca86")
		var cloth := CylinderMesh.new()
		cloth.top_radius = 0.31
		cloth.bottom_radius = 0.015
		cloth.radial_segments = 4
		cloth.height = 0.6
		var flag := lashings.shape(cloth, (point + prev) / 2 + Vector3.DOWN * 0.28,
			["edb338", "dc432d", "52a54b"][i % 3])
		flag.scale.z = 0.09
		flag.rotation.y = atan2(a.z - b.z, b.x - a.x)
		prev = point


func _market() -> void:
	var district := preload("res://levels/shared/night_market.tscn").instantiate()
	street.add_child(district)
	district.position.x = 1.77
	district.get_node("Silhouette").position.z -= 4.1
	district.get_node("Props").scale.x = 1.19
	_wall(Vector3(-0.59, 0, -7.87), 12.2, false)
	_wall(Vector3(6.7, 0, -3.16), 5.65, false)
	_wall(Vector3(5.49, 0, -5.49), 4.96, true)
	_wall(Vector3(-6.69, 0, -5.49), 4.96, true)
	_wall(Vector3(-7.91, 0, 1.7), 9.86, true)
	_wall(Vector3(11.43, 0, 1.73), 9.85, true)
	_wall(Vector3(1.77, 0, 6.71), 19.55, false)
	_sign(Vector3(1.1, 1.82, -7.96), 0, "36c1ff")
	_sign(Vector3(8.55, 1.77, -3.25), 0, "7c92ff")
	_sign(Vector3(-7.97, 1.66, 0.46), PI / 2, "497cff")
	_sign(Vector3(2.4, 1.03, 6.87), 0, "ff51be")
	for at in [Vector3(-7.9, 1.2, -3), Vector3(11.42, 1.15, -2.85), Vector3(2.76, 1.4, -7.8), Vector3(9.23, 0.53, -6.83)]:
		street.box(at, Vector3(0.95, 0.35, 0.91), "632b24")
		for j in 7:
			var fire: Vector3 = at + Vector3(cos(j * 2.4) * 0.25, 0.47, sin(j * 2.4) * 0.25)
			blaze.append(street.orb(fire, Vector3(0.27, 0.83, 0.26), "ffab1f" if j % 2 else "ff5823", true))
		street.lamp(at + Vector3.UP * 0.7, "ff661c", 4).light_energy = 3.2
	for i in 6:
		var at := Vector3(-6.7 + 1.52 * i, 0, -8.68)
		street.orb(at, Vector3(0.77, 1, 0.62), ["4867a7", "d04332", "40978a"][i % 3])
		street.orb(at + Vector3.UP * 0.62, Vector3.ONE * 0.63, "f6b17f")
		street.orb(at + Vector3.UP * 0.8, Vector3(0.72, 0.41, 0.72), "422237")
	for i in 14:
		var corner := Vector3(6.21 + fmod(i * 0.66, 4.6), 0, -4.19 - floorf(i / 7.0) * 0.82)
		street.beam(corner, corner + Vector3(0.09, 0.67 + cos(i) * 0.36, 0), 0.11, "65803b")
	# A repeating tile uses the standard material already drawn in the cabin.
	# Mipmaps filter the fine grout lines as the camera pulls back.
	var tile := Image.create(32, 32, false, Image.FORMAT_RGB8)
	tile.fill(Color(0.59, 0.53, 0.71))
	for i in 32:
		tile.set_pixel(i, 0, Color(0.22, 0.18, 0.27))
		tile.set_pixel(0, i, Color(0.22, 0.18, 0.27))
	tile.generate_mipmaps()
	var texture := ImageTexture.create_from_image(tile)
	for deck in [$"../Square", $"../Arcade"]:
		var floor_size: Vector2 = deck.extent * 2
		var top := street.box(deck.position + Vector3.UP * 0.028,
			Vector3(floor_size.x, 0.012, floor_size.y), "b8abc4")
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = texture
		mat.uv1_scale = Vector3(floor_size.x / 0.295, floor_size.y / 0.295, 1)
		mat.roughness = 0.48
		top.material_override = mat
		top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _wall(at: Vector3, length: float, vertical: bool) -> void:
	var span := Vector3(0.34, 1.92, length) if vertical else Vector3(length, 1.92, 0.34)
	street.box(at + Vector3.UP * 0.32, span, "95263e")
	span.y = 0.13
	street.box(at + Vector3.UP * 1.31, span + Vector3(0.09, 0, 0.09), "ffd397")


func _sign(at: Vector3, yaw: float, color: String) -> void:
	var signboard := Art.new()
	street.add_child(signboard)
	signboard.position = at
	signboard.rotation.y = yaw
	signboard.box(Vector3.ZERO, Vector3(4.63, 0.96, 0.31), "1d1736")
	var label := Label3D.new()
	label.text = "NIGHT  SUSHI"
	label.font = preload("res://assets/ui/fonts/LilitaOne-Regular.ttf")
	label.font_size = 80
	label.pixel_size = 0.009
	label.modulate = Color(color)
	label.outline_modulate = Color("382484")
	label.outline_size = 11
	label.position = Vector3(0, 0.02, 0.18)
	signboard.add_child(label)
	signboard.lamp(Vector3(0, 0.45, 0.71), color, 5.0).light_energy = 2.94


# Belt bases and broken boards appear together and never move after landing.
# Keep selection, food anchors, arrows and bouncing planks independent.
func _batch_landing(parts: Array[MeshInstance3D]) -> void:
	var local_from_world := debris.global_transform.affine_inverse()
	var groups := {}
	for part in parts:
		var key := [part.mesh, part.material_override]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(local_from_world * part.global_transform)
		part.hide()
	for key in groups:
		var transforms: Array = groups[key]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = key[0]
		batch.instance_count = transforms.size()
		for i in transforms.size():
			batch.set_instance_transform(i, transforms[i])
		var visual := MultiMeshInstance3D.new()
		visual.multimesh = batch
		visual.material_override = key[1]
		debris.add_child(visual)


func _conveyor(station: Node3D, parts: Array[MeshInstance3D], direction: Vector3) -> void:
	var track := Art.new()
	track.cube = cube
	track.materials = materials
	station.add_child(track)
	track.rotation.y = atan2(-direction.z, direction.x)
	parts.append(track.box(Vector3.UP * 0.87, Vector3(1.17, 0.052, 1.17), "35334d"))
	for side in [-1, 1]:
		parts.append(track.box(Vector3(0, 0.89, side * 0.55), Vector3(1.18, 0.065, 0.056), "716589"))
	var arrow := Art.new()
	track.add_child(arrow)
	arrows.append(arrow)
	for side in [-1, 1]:
		arrow.beam(Vector3(-0.19, 0.91, side * 0.32), Vector3(0.11, 0.91, 0), 0.072, "877da4")


func _wreck(parts: Array[MeshInstance3D]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 610
	for row in 25:
		var z := (row - 12) * 0.392
		var x := -4.67 + rng.randf_range(-0.81, 0.72)
		var end := 4.44 + rng.randf_range(-0.7, 0.57)
		while x < end:
			var span := minf(end - x, rng.randf_range(1.2, 3.18))
			var plank := debris.box(Vector3(x + span / 2, 0.057, z), Vector3(span - 0.015, 0.041, 0.379),
				["d59a62", "e6b674", "c5854d", "e2a96e"][rng.randi_range(0, 3)])
			plank.rotation.y = rng.randf_range(-0.015, 0.015)
			parts.append(plank)
			x += span
	for i in 28:
		var plank := debris.box(Vector3(rng.randf_range(-6.25, 9.44), 0.103, rng.randf_range(-2.52, 4.92)),
			Vector3(rng.randf_range(0.37, 1.62), 0.052, 0.26), "bf814f" if i % 2 else "f2bd7e")
		plank.rotation.y = rng.randf_range(-1.4, 1.4)
		planks.append(plank)
	for i in 32:
		var puff := orb(Vector3.ZERO, Vector3.ONE, "e6c6a4" if i % 2 else "ffdfad")
		puff.hide()
		dust.append(puff)


func _impact(seconds: float) -> void:
	for i in dust.size():
		var age := seconds - Timeline.LANDED + 0.46 - 0.064 * (i % 6)
		var puff := dust[i]
		puff.visible = age > 0 and age < 1.16
		if not puff.visible:
			continue
		var normal := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / dust.size())
		var distance := 4.81 / maxf(absf(normal.x), absf(normal.z)) + age * 1.52
		puff.position = normal * distance + Vector3.UP * (0.23 + age * (0.97 + (i % 5) * 0.18))
		puff.scale = Vector3(1.84, 1.42, 1.48) * sin(age * PI / 1.16)


func set_ground(active: bool) -> void:
	for layer in sky:
		layer.visible = not active
		layer.position.y = 0
	street.visible = active
	street.position.y = 0
	basket.ropes.visible = not active
	settled = false
	for puff in dust:
		puff.hide()
	lashings.visible = not active
	lashings.position.y = 0
	debris.visible = active
	cloud_bank.hide()
	burner.art.visible = not active
	sun.light_color = NIGHT_COLOR if active else SKY_COLOR
	sun.light_energy = 0.39 if active else 0.89


func descend(progress: float, height: float, impact: float, seconds: float) -> void:
	var night := smoothstep(0.29, 0.91, progress)
	sun.light_color = SKY_COLOR.lerp(NIGHT_COLOR, night)
	sun.light_energy = lerpf(0.89, 0.39, night)
	cloud_bank.visible = progress < 0.69
	cloud_bank.position.y = lerpf(-5.5, 12, smoothstep(0.04, 0.68, progress))
	cloud_bank.rotation.y = progress * 0.95
	for layer in sky:
		layer.visible = progress < 0.48
		if layer != $"../../Backdrop":
			layer.position.y = smoothstep(0.03, 0.52, progress) * 12.0
	street.visible = progress >= 0.28
	street.position.y = height
	lashings.position.y = smoothstep(0.64, 0.93, progress) * 12.0
	lashings.visible = progress < 0.93
	basket.ropes.visible = progress < 0.76
	for i in blaze.size():
		blaze[i].scale.y = 0.81 + impact * sin(seconds * 20 + i) * 0.31


func animate(seconds: float, landed: bool) -> void:
	for i in spark_lights.size():
		var spark := get_node("../Spark%d" % i)
		spark_lights[i].visible = spark.visible and spark.active_fire
	if seconds >= Timeline.LANDED - 0.5 and (not settled or seconds < Timeline.LANDED + 1.2):
		_impact(seconds)
	if not landed:
		return
	var age := maxf(0, seconds - Timeline.LANDED)
	for i in blaze.size():
		blaze[i].scale.y = 0.87 + 0.32 * sin(seconds * 13.7 + i * 1.9)
	# Travel between cell midpoints. Clamp prediction to the last confirmed
	# cell so a delayed snapshot cannot move a pickup into the next slot.
	var tick := Timeline.belt_tick($"..".kitchen.state.elapsed)
	var phase := clampf(age / Timeline.STEP - tick, 0, 1)
	for i in anchors.size():
		var offset := (incoming[i] if phase < 0.5 else outgoing[i]) * (phase - 0.5)
		anchors[i].position = Vector3.UP * 0.95 + offset
		arrows[i].position.x = -0.15 * sin(phase * TAU)
	if age < 1.2 or not settled:
		settled = age >= 1.2
		for i in planks.size():
			var t := clampf(age / (0.56 + (i % 5) * 0.09), 0, 1)
			planks[i].position.y = 0.103 + (1.0 + sin(i) * 0.64) * 4 * t * (1.0 - t)
			planks[i].rotation.z = sin(t * TAU + i) * 0.55 * (1 - t)
