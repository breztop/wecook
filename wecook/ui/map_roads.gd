extends RefCounted

const Layout := preload("res://ui/map_layout.gd")
const EDGE := Color("424657")
const ROAD := Color("626779")
const PAINT := Color("fff1bb")
var strips := SurfaceTool.new()


# Shared road surface. Each street ends under a landing or a turning circle,
# where the next street can change direction without overlapping paint.
func build(details) -> MeshInstance3D:
	strips.begin(Mesh.PRIMITIVE_TRIANGLES)
	strips.set_normal(Vector3.UP)
	for region in Layout.CENTERS.size():
		var center: Vector3 = Layout.CENTERS[region]
		details.place(&"Junction", center)
		for side in 2:
			_street(details, center, Layout.stop(region * 2 + side), false)
	for gate in 4:
		var mid := Layout.middle(gate)
		for i in [gate, gate + 1]:
			var start: Vector3 = Layout.CENTERS[i]
			var end := mid + mid.direction_to(start) * 3.55
			if Layout.direction(gate).x:
				start = Layout.stop(i * 2 + int(i == gate))
			_street(details, start, end, true)
	strips.index()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	strips.set_material(mat)
	var node := MeshInstance3D.new()
	node.name = "Streets"
	node.mesh = strips.commit()
	return node


func _street(details, a: Vector3, b: Vector3, approach: bool) -> void:
	var length := a.distance_to(b)
	var forward := a.direction_to(b)
	var side := forward.cross(Vector3.UP)
	# Bend the final stretch into the axis of the bridge.
	var tangent := Vector3.RIGHT * signf(forward.x) if absf(forward.x) > 0.5 else forward
	var ctrl := b - tangent * length * 0.45
	var count := roundi(length)
	for j in count:
		var t := float(j) / count
		var u := float(j + 1) / count
		var p := a.bezier_interpolate(a + forward * length * 0.33, ctrl, b, t)
		var q := a.bezier_interpolate(a + forward * length * 0.33, ctrl, b, u)
		var next_side := (
			a
			. bezier_derivative(a + forward * length * 0.33, ctrl, b, u)
			. normalized()
			. cross(Vector3.UP)
		)
		var height := 0.025 if approach else 0.015
		p.y = height
		q.y = height
		_strip(p, q, side, next_side, -1.35, 1.35, EDGE)
		p.y += 0.004
		q.y += 0.004
		_strip(p, q, side, next_side, -1.21, 1.21, ROAD)
		p.y += 0.004
		q.y += 0.004
		if j >= 1 and (approach or j < count - 1):
			_strip(p, q, side, next_side, -1.08, -1.026, PAINT)
			_strip(p, q, side, next_side, 1.026, 1.08, PAINT)
			if j >= 2 or not approach:
				_strip(p.lerp(q, .24), p.lerp(q, .76), side, next_side, -.054, .054, PAINT)
			var yaw := atan2(p.z - q.z, q.x - p.x)
			var curb := (p + q) * .5
			curb.y = 0
			for s in [-1, 1]:
				details.place(
					&"Kerb",
					curb + (side + next_side) * .65 * s,
					yaw,
					Vector3(p.distance_to(q), 1, 1)
				)
		side = next_side


func _strip(
	a: Vector3, b: Vector3, left: Vector3, right: Vector3, lo: float, hi: float, tint: Color
) -> void:
	strips.set_color(tint)
	for v in [
		a + left * lo, b + right * lo, b + right * hi, a + left * lo, b + right * hi, a + left * hi
	]:
		strips.add_vertex(v)
