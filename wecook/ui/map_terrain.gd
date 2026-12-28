extends RefCounted

# Flat-topped axial coordinates, turned slightly relative to the roads.
const R := 1.08
const ROOT3 := 1.7320508075688772
const ANGLE := PI / 12
const SEA := -2
const WATER := -1.15
const STEP := 0.62
const NEIGHBORS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1)]
const Layout := preload("res://ui/map_layout.gd")
const SAND := Color("917f50")
const COLORS := [Color("609238"), Color("4e883f"), Color("bb9b51"), Color("c5e4ef"), Color("82a83e")]
# Shorelines and terraces are authored in XZ, then snapped to whole cells.
const REGIONS := [
	[-36, 6, -32, 4, -25, 5, -20, 3, -14, 5, -11, 9, -7, 17, -11, 21, -19, 22, -23, 18, -24, 15, -32, 14, -36, 11],
	[-40, -23, -29, -24, -24, -20, -17, -21, -15, -14, -15, -6, -21, -3, -31, -3, -35, -7, -41, -9],
	[-9, -18, -5, -23, 6, -22, 8, -18, 13, -15, 11, -7, 6, -3, -6, -3, -9, -7],
	[-9, 4, -4, 3, 6, 3, 9, 7, 9, 16, 5, 21, -3, 22, -9, 17],
	[15, 4, 21, 1, 23, -4, 31, -6, 37, -1, 38, 12, 33, 18, 25, 19, 22, 16, 16, 17]
]
const BASE := [-44, -14, -38, -19, -25, -23, -20, -21, -16, -15, -12, -10, -7, -18, 11, -19, 14, -8, 7, -4, -7, -4, -10, 0, -10, 16, -13, 21, -25, 23, -37, 22, -42, 16, -41, 8, -45, 4]
const RIDGES := [
	[-42, 5, -40, 1, -32, -1, -29, 3, -34, 4, -38, 8],
	[-21, 3, -18, 0, -13, 0, -11, 5, -16, 6],
	[-39, -21, -28, -21, -30, -16, -37, -13],
	[-6, -21, 7, -21, 5, -17, -3, -16],
	[-7, 16, -3, 15, 1, 18, 3, 21, -5, 22],
	[23, -2, 30, -3, 35, 2, 28, 2, 22, 3]
]
# Map transitions reuse the same immutable surface; the gates are separate nodes.
static var surface: ArrayMesh
static var district_surfaces: Dictionary[StringName, ArrayMesh] = {}
static var district_coasts: Dictionary[StringName, ImageTexture] = {}
var district_id: StringName = &"adventure"
var heights: Dictionary[Vector2i,int] = {}
var tones: Dictionary[Vector2i,Color] = {}
var corners := PackedVector3Array()


static func center(key: Vector2i) -> Vector3:
	var v := Vector2(1.5 * key.x, ROOT3 * (key.y + key.x * 0.5)).rotated(ANGLE) * R
	return Vector3(v.x, 0, v.y)


static func cell(p: Vector3) -> Vector2i:
	var v := Vector2(p.x, p.z).rotated(-ANGLE) / R
	var q := 2.0 * v.x / 3
	var r := v.y / ROOT3 - q * 0.5
	var x := roundi(q)
	var y := roundi(r)
	var z := roundi(-q - r)
	# Repair the largest rounding error to keep the cube sum at zero.
	if absf(q - x) > maxf(absf(r - y), absf(-q - r - z)):
		x = -y - z
	elif absf(r - y) > absf(-q - r - z):
		y = -x - z
	return Vector2i(x, y)


func _init() -> void:
	for j in 6:
		var a := ANGLE + j * PI / 3
		corners.append(Vector3(cos(a), 0, sin(a)) * R)


func generate_island() -> void:
	spans = Layout.spans()
	var shapes: Array[PackedVector2Array] = []
	for outline in [BASE] + REGIONS + RIDGES:
		var shape := PackedVector2Array()
		for i in range(0, outline.size(), 2):
			shape.append(Vector2(outline[i], outline[i + 1]))
		shapes.append(shape)
	for q in range(-50, 62):
		for r in range(-59, 52):
			var key := Vector2i(q, r)
			var p := center(key)
			var v := Vector2(p.x, p.z)
			var tier := -1 if Geometry2D.is_point_in_polygon(v, shapes[0]) else SEA
			var color := SAND
			for i in REGIONS.size():
				var d: Vector3 = (p - Layout.CENTERS[i]).abs()
				if (d.x <= 8.65 and d.z <= 6.15) or Geometry2D.is_point_in_polygon(v, shapes[i + 1]):
					tier = 0
					color = COLORS[i]
					break
			for i in RIDGES.size():
				if Geometry2D.is_point_in_polygon(v, shapes[i + 1 + REGIONS.size()]):
					tier = 1 if i < 2 else 2
					color = SAND if i < 2 else COLORS[mini(i - 1, 4)]
			# Keep a ravine across the whole boundary, with level bridge approaches.
			for g in Layout.CENTERS.size() - 1:
				var axis := Layout.direction(g)
				var offset := p - Layout.middle(g)
				var along := absf(offset.dot(axis))
				var across := absf(offset.cross(axis).y)
				if across < 12 and along < 2.65:
					tier = SEA if g >= 2 or (g == 1 and across < 2.6) else -1
					color = SAND
				elif across < 2.9 and along < 6:
					tier = 0
					var side := g if offset.dot(axis) < 0 else g + 1
					color = COLORS[side]
			if tier != SEA:
				heights[key] = tier
				tones[key] = color


	_expand()
	# The clockhouse sits further up the bank beside the western exit.
	var tower := Layout.DISTRICTS[0][0] as Array
	var base := cell(Layout.CENTERS[0] + Vector3(tower[1], 0, tower[2]))
	for offset in NEIGHBORS + [Vector2i.ZERO]:
		heights[base + offset] = 0
		tones[base + offset] = COLORS[0]


# Roads stay at height zero. A single relief field runs across each group,
# including the strips of land between neighboring parking areas.
const Biome := Layout.Biome
const SOIL := [Color("91ba52"), Color("e3aa6c"), Color("8fba76"), Color("f4cc80"), Color("c5e4ef"), Color("665265")]
const ROCK := [Color("549442"), Color("bd5b3e"), Color("678f51"), Color("d99546"), Color("8ab6cd"), Color("483948")]


func _ground(kind: int, tier: int) -> Color:
	if tier < 0:
		return Color("f47930") if kind == Biome.VOLCANO else SAND
	if tier == 0:
		return SOIL[kind]
	if kind == Biome.SNOW and tier >= 3:
		return Color("f2fbff")
	return ROCK[kind].lightened(0.045 * tier)


var districts: Dictionary[Vector2i, int] = {}
var distances: Dictionary[Vector2i, float] = {}
var spans: Array[Transform3D] = []
var bounds := AABB(Vector3(-46, -2, -26), Vector3(85, 10, 51))


# Rasterise the same splines used for paving, including the bridge approaches.
func _expand() -> void:
	for i in Layout.LINKS.size() - Layout.RETURN_COUNT:
		var kind := Layout.Progress.group_of(Layout.LINKS[i][1] - 1)
		var points := Layout.path(i)
		for j in range(0, points.size(), 3):
			var key := cell(points[j])
			for x in range(-7, 8):
				for z in range(-7, 8):
					var k := key + Vector2i(x,z)
					var p := center(k)
					if heights.has(k) or ((p.x < 15 or p.z > -11) and p.x < 36 and p.x > -48 and p.z > -26 and p.z < 25):
						continue
					var d := p.distance_to(points[j])
					if d < distances.get(k, 12.0):
						distances[k] = d
						districts[k] = kind
	for k in districts:
		var p := center(k)
		var kind := districts[k]
		var tier := _relief(kind, p, distances[k])
		for span in spans:
			var local := span.inverse() * p
			if absf(local.x) < 2.65 and absf(local.z) < 8:
				tier = SEA
				break
		if tier != SEA:
			heights[k] = tier
			tones[k] = _ground(kind, tier)
			bounds = bounds.expand(p)
	# Cut only a narrow strip for each new road through the existing landscape.
	for i in range(Layout.LINKS.size() - Layout.RETURN_COUNT, Layout.LINKS.size()):
		var points := Layout.path(i)
		var span := spans[i - Layout.LINKS.size()]
		for point in points:
			var key := cell(point)
			for x in range(-2, 3):
				for z in range(-2, 3):
					var k := key + Vector2i(x, z)
					var p := center(k)
					if p.distance_to(point) > 3.15:
						continue
					if absf((span.inverse() * p).x) < 2.65:
						heights.erase(k)
					else:
						if heights.get(k, SEA) != 0:
							tones[k] = SOIL[Layout.Progress.group_of(Layout.LINKS[i][1] - 1)]
						heights[k] = 0
					distances[k] = 0.0


func _relief(kind: int, p: Vector3, d: float) -> int:
	if d < 3.55:
		return 0
	var wave := sin(p.x * .43 + p.z * .21) + cos(p.z * .56 - p.x * .16)
	var edge := d + wave
	var v := Vector2(p.x, p.z)
	match kind:
		Biome.HILLS:
			if edge < 9:
				return clampi(roundi((d - 4) * .48 + wave), 0, 4)
		Biome.CANYON:
			if edge < 9.5:
				return clampi(roundi((d - 3.7) * 1.3 + wave * 1.7), 0, 6)
		Biome.BASIN:
			if ((v - Vector2(5,40)) / Vector2(13,7)).length() < 1 + wave * .06:
				return SEA
			if edge < 8:
				return clampi(roundi(d - 5 + wave), 0, 4)
		Biome.DESERT:
			# Wind-shaped ridges run across the whole plateau.
			var crest := sin(p.x * .31 + p.z * .18 + sin(p.z * .26))
			if edge < 10.8:
				return clampi(roundi((d - 3.55) * (.35 + .32 * crest)), 0, 4)
			return -1 if edge < 11.8 else SEA
		Biome.SNOW:
			if edge < 10:
				return clampi(roundi(6 - absf(d - 7) * 1.65 + wave * 2), 0, 6)
		Biome.VOLCANO:
			var rim := v.distance_to(Vector2(35,-32)) + wave
			if rim < 6 or wave < -1.45:
				return -1
			if rim < 10:
				return clampi(roundi(6 - absf(rim - 7) * 2), 1, 6)
			if edge < 9:
				return clampi(roundi(d - 4 + wave), 0, 4)
	return -1 if edge < 10 else SEA


# Districts keep their original rectangular driving limits. Only the visible
# coastline and peripheral relief use the shared terrain renderer. Never
# overwrite the campaign's immutable mesh or coastal distance texture.
func configure_district(id: StringName, extent: Vector3) -> void:
	district_id = id
	heights.clear()
	tones.clear()
	districts.clear()
	distances.clear()
	# Land beneath every drivable point, plus a serrated shoreline outside it.
	var span := extent + Vector3(7.0, 0, 7.0)
	bounds = AABB(Vector3(-span.x, -2.0, -span.z), Vector3(span.x * 2, 4.0, span.z * 2))
	var n := ceili(maxf(span.x, span.z) * 2 / R)
	for q in range(-n,n + 1):
		for r in range(-n,n + 1):
			var key := Vector2i(q,r)
			var p := center(key)
			var edge := Vector2(maxf(absf(p.x) - extent.x, 0.0), maxf(absf(p.z) - extent.z, 0.0)).length()
			var wave := sin(p.x * .67 + p.z * .24) * .7 + cos(p.z * .59 - p.x * .32) * .7
			if edge > 4.1 + wave:
				continue
			var tier := 0
			if edge > 2.7 + wave * .52:
				tier = -1
			elif edge > 1.5 and p.z < -extent.z and wave > .18:
				tier = 1
			heights[key] = tier
			var green := SOIL[Biome.HILLS] if id == &"restaurant" else COLORS[0].lightened(.13)
			var variation := sin(p.x * .47 + p.z * .15) * cos(p.z * .42)
			tones[key] = SAND if tier < 0 else green.lightened(variation * .09)


func floor_at(p: Vector3) -> int:
	return heights.get(cell(p), SEA)


func supports_car(p: Vector3) -> bool:
	for delta in [Vector3.ZERO, Vector3.LEFT, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD]:
		if floor_at(p + delta * 0.72) != 0:
			return false
	return true


# One indexed surface for all cells. The inset creates seams without cracks
# down to the water. Only exposed sides have vertical rock faces.
func build() -> MeshInstance3D:
	var land := MeshInstance3D.new()
	if district_id == &"adventure":
		if surface == null:
			surface = _surface()
		land.mesh = surface
	else:
		if not district_surfaces.has(district_id):
			district_surfaces[district_id] = _surface()
		land.mesh = district_surfaces[district_id]
	return land


func _surface() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for key in heights:
		var tier := heights[key]
		var p := center(key) + Vector3.UP * (tier * STEP)
		var ice: bool = tones[key] == COLORS[3] or districts.get(key, -1) == Biome.SNOW
		var tone := tones[key].lightened(0.012 * posmod(key.x * 11 + key.y * 7, 4))
		for i in 6:
			var a := corners[i]
			var b := corners[(i + 1) % 6]
			var adjacent: int = heights.get(key + NEIGHBORS[i], SEA)
			# A narrow highlight rolls into the seam. Higher neighbours darken
			# the low cell at the base of the cliff without a light map.
			var rim := tone.darkened(0.32) if adjacent > tier else tone
			var flat := adjacent == tier and tier == 0
			var lip := 0.022 if tier == 0 else 0.061
			var inner := 0.963 if flat else 0.922
			var shoulder := 0.986 if flat else 0.968
			var top_a := p + a * inner
			var top_b := p + b * inner
			var bevel_a := p + a * shoulder - Vector3.UP * lip * 0.22
			var bevel_b := p + b * shoulder - Vector3.UP * lip * 0.22
			var low_a := p + a - Vector3.UP * lip
			var low_b := p + b - Vector3.UP * lip
			st.set_color(tone)
			st.add_vertex(p)
			st.set_color(rim)
			st.add_vertex(top_a)
			st.add_vertex(top_b)
			_quad(st, top_a, bevel_a, bevel_b, top_b, rim.lightened(0.035))
			_quad(st, bevel_a, low_a, low_b, bevel_b, rim.darkened(0.09 if flat else 0.19))
			if adjacent >= tier:
				continue
			var height := STEP * (tier - adjacent) - lip
			var stone := Color("749fbc") if ice else (tone.darkened(0.28) if tier > 0 else Color("a77848"))
			var profile := [0.0, 0.11, 0.17, height * 0.58, height * 0.67, height]
			var strata := [tone.darkened(0.19), tone.darkened(0.50), stone, stone.lightened(0.13), stone.darkened(0.2)]
			for layer in strata.size():
				var start := Vector3.UP * float(profile[layer])
				var end := Vector3.UP * float(profile[layer + 1])
				_quad(st, low_a - start, low_a - end, low_b - end, low_b - start, strata[layer])
	st.generate_normals()
	st.index()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1
	# Subtle mottling at two scales. Triplanar mapping keeps the grain
	# continuous across hex borders and along the vertical rock strata.
	var noise := FastNoiseLite.new()
	noise.seed = 429
	noise.frequency = 0.054
	noise.fractal_octaves = 3
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = Gradient.new()
	texture.color_ramp.colors = PackedColorArray([Color("ece7dc"), Color.WHITE])
	material.albedo_texture = texture
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.14
	st.set_material(material)
	return st.commit()


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	st.set_color(color)
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)


# Distance to coastal hex centres, cached alongside the static land mesh.
# Only the first few metres offshore need a distance, even in the overview.
static var coast_map: ImageTexture
const COAST_SCALE := 4
const COAST_RANGE := 6.0


func bind_coast(material: ShaderMaterial) -> void:
	var origin := Vector2(bounds.position.x, bounds.position.z) - Vector2.ONE * (COAST_RANGE + 1)
	var size := Vector2i((Vector2(bounds.size.x, bounds.size.z) + Vector2.ONE * (COAST_RANGE + 1) * 2).ceil()) * COAST_SCALE
	var texture: ImageTexture = coast_map if district_id == &"adventure" else district_coasts.get(district_id)
	if texture == null:
		var pixels := PackedByteArray()
		pixels.resize(size.x * size.y)
		var radius := int(COAST_RANGE * COAST_SCALE)
		for key in heights:
			for offset in NEIGHBORS:
				if heights.has(key + offset):
					continue
				var p := center(key)
				var c := (Vector2(p.x, p.z) - origin) * COAST_SCALE
				for y in range(int(c.y) - radius, int(c.y) + radius + 1):
					var dy := y + .5 - c.y
					var row := y * size.x
					for x in range(int(c.x) - radius, int(c.x) + radius + 1):
						var dx := x + .5 - c.x
						var weight := 1.0 - sqrt(dx * dx + dy * dy) / radius
						pixels[row + x] = maxi(pixels[row + x], roundi(weight * 255))
				break
		var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, pixels)
		image.generate_mipmaps()
		texture = ImageTexture.create_from_image(image)
		if district_id == &"adventure":
			coast_map = texture
		else:
			district_coasts[district_id] = texture
	material.set_shader_parameter("coast", texture)
	material.set_shader_parameter("coast_origin", origin)
	material.set_shader_parameter("coast_size", Vector2(size) / COAST_SCALE)
	material.set_shader_parameter("coast_range", COAST_RANGE)
