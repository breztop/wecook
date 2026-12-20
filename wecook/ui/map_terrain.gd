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
	var shapes: Array[PackedVector2Array] = []
	for outline in [BASE] + REGIONS + RIDGES:
		var shape := PackedVector2Array()
		for i in range(0, outline.size(), 2):
			shape.append(Vector2(outline[i], outline[i + 1]))
		shapes.append(shape)
	for q in range(-38, 32):
		for r in range(-36, 42):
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
			for g in 4:
				var axis := Layout.direction(g)
				var offset := p - Layout.middle(g)
				var along := absf(offset.dot(axis))
				var across := absf(offset.cross(axis).y)
				if across < 12 and along < 2.65:
					tier = SEA if g >= 2 or (g == 1 and across < 2.6) else -1
					color = SAND
				elif across < 2.9 and along < 6:
					tier = 0
					color = COLORS[g if offset.dot(axis) < 0 else g + 1]
			if tier != SEA:
				heights[key] = tier
				tones[key] = color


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
	if surface == null:
		surface = _surface()
	var land := MeshInstance3D.new()
	land.mesh = surface
	return land


func _surface() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for key in heights:
		var tier := heights[key]
		var p := center(key) + Vector3.UP * (tier * STEP)
		var ice := tones[key] == COLORS[3]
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
			var stone := Color("749fbc") if ice else Color("a77848")
			var profile := [0.0, 0.11, 0.17, height * 0.58, height * 0.67, height]
			var strata := [tone.darkened(0.19), tone.darkened(0.50), stone, stone.lightened(0.13), stone.darkened(0.2)]
			for layer in strata.size():
				var start := Vector3.UP * float(profile[layer])
				var end := Vector3.UP * float(profile[layer + 1])
				_quad(st, low_a - start, low_a - end, low_b - end, low_b - start, strata[layer])
			if adjacent == SEA:
				_shore(st, key, i)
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


# At an inside corner both banks extend toward the same water cell.
# At an outside corner the two foam strips share the land cell's radius.
func _shore(st: SurfaceTool, key: Vector2i, i: int) -> void:
	var p := center(key) + Vector3.UP * (WATER + 0.015)
	var a := corners[i]
	var b := corners[(i + 1) % 6]
	var da := b if heights.has(key + NEIGHBORS[(i + 5) % 6]) else a
	var db := a if heights.has(key + NEIGHBORS[(i + 1) % 6]) else b
	var edge_a := p + a + da * 0.09
	var edge_b := p + b + db * 0.09
	_quad(st, p + a, edge_a, edge_b, p + b, Color("ecfff9"))
	_quad(st, edge_a, p + a + da * 0.23, p + b + db * 0.23, edge_b, Color("55cbda"))
