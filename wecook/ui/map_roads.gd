extends RefCounted

const Layout := preload("res://ui/map_layout.gd")
const EDGE := Color("424657")
const ROAD := Color("626779")
const PAVING := [Color("867354"), Color("a65e42"), Color("75785a"), Color("b58955"), Color("68849a"), Color("514454")]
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
			_street(details, center, Layout.stop(region * 2 + side), false, region)
	for gate in Layout.CENTERS.size() - 1:
		var mid := Layout.middle(gate)
		for i in [gate, gate + 1]:
			var start: Vector3 = Layout.CENTERS[i]
			var end := mid + mid.direction_to(start) * 3.55
			var axis := start.direction_to(Layout.stop(i * 2))
			if absf(axis.dot(Layout.direction(gate))) > 0.8:
				var first := Layout.stop(i * 2)
				var second := Layout.stop(i * 2 + 1)
				start = first if first.distance_to(mid) < second.distance_to(mid) else second
			_street(details, start, end, true, i)
	for i in Layout.LINKS.size():
		var link: Array = Layout.LINKS[i]
		var points := Layout.path(i)
		var kind := Layout.Progress.group_of(link[1] - 1)
		if link.size() == 4:
			var cut := roundi((points.size() - 1) * .5 - 7)
			_ribbon(details, points.slice(0, cut + 1), PAVING[kind], true)
			_ribbon(details, points.slice(points.size() - cut - 1), PAVING[kind], true)
		else:
			_ribbon(details, points, PAVING[kind], false)
	return _finish()


func _finish() -> MeshInstance3D:
	strips.index()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	strips.set_material(mat)
	var node := MeshInstance3D.new()
	node.name = "Streets"
	node.mesh = strips.commit()
	return node


# Same asphalt, edging and instanced kerbs as the co-op world. Split at
# parking plazas and intersections so the road paint never z-fights.
func build_district(details,stop_count:=9) -> MeshInstance3D:
	strips.begin(Mesh.PRIMITIVE_TRIANGLES)
	strips.set_normal(Vector3.UP)
	for row in ceili(stop_count/3.0):
		var z:float=(row-1)*9.0
		var last := -17.0
		for x in [-10, -5, 0, 5, 10]:
			var plaza := Vector3(x, 0, z)
			_district_segment(details, Vector3(last, 0, z), plaza - Vector3.RIGHT * 1.45)
			details.place(&"Landing" if x % 10 == 0 and row*3+(x+10)/10<stop_count else &"Junction", plaza)
			last = x + 1.45
		_district_segment(details, Vector3(last, 0, z), Vector3(17, 0, z))
	for x in [-5, 5]:
		var last := -14.0
		for row in ceili(stop_count/3.0):
			var z:float=(row-1)*9.0
			_district_segment(details, Vector3(x, 0, last), Vector3(x, 0, z - 1.45))
			last = z + 1.45
		_district_segment(details, Vector3(x, 0, last), Vector3(x, 0, (ceili(stop_count/3.0)-2)*9+5))
	return _finish()


# Arena venues linked by a loop and its central shortcut. As in
# build_district, segments stop under landing/junction meshes to avoid seams.
func build_arena(details, stops: Array) -> MeshInstance3D:
	strips.begin(Mesh.PRIMITIVE_TRIANGLES)
	strips.set_normal(Vector3.UP)
	var west: Vector3 = stops[0]
	var east: Vector3 = stops[1]
	var x_positions := [west.x, (west.x+east.x)*.5, east.x]
	for row in [0.0,7.4]:
		for i in x_positions.size():
			var p := Vector3(x_positions[i],0,row)
			var landing: bool = (row == 0.0 and (i != 1 or stops.size()>5)) or (row == 7.4 and i == 1 and stops.size()>2) or (row == 7.4 and i == 2 and stops.size()>3) or (row == 7.4 and i == 0 and stops.size()>4)
			details.place(&"Landing" if landing else &"Junction",p)
			if i+1 < x_positions.size():
				_district_segment(details,p+Vector3.RIGHT*1.45,Vector3(x_positions[i+1]-1.45,0,row))
	for x in x_positions:
		_district_segment(details,Vector3(x,0,1.45),Vector3(x,0,7.4-1.45))
	for i in range(6,mini(8,stops.size())):
		var pier:Vector3=stops[i]
		_district_segment(details,Vector3(pier.x,0,7.4+1.45),pier-Vector3.BACK*1.45)
		details.place(&"Landing",pier)
	# The central heat court occupies the direct north-south approach.
	# Approach the ninth landing via the outer two old pier spurs instead.
	if stops.size()>8:
		var ninth:Vector3=stops[8]
		for side in [-1,1]:
			var branch:=Vector3(side*8.0,0,14.0)
			var bend:=Vector3(side*4.4,0,ninth.z)
			var a:=branch+branch.direction_to(bend)*1.45
			var b:=ninth+Vector3(side*1.45,0,0)
			# One continuous ribbon follows the two approach legs, with
			# a rounded turn instead of a disconnected extra landing.
			var pre:=bend+bend.direction_to(a)*1.0
			var post:=bend+bend.direction_to(b)*1.0
			var points:=PackedVector3Array()
			var first:=maxi(2,roundi(a.distance_to(pre)))
			for j in first:points.append(a.lerp(pre,float(j)/first))
			for j in 5:points.append(pre.bezier_interpolate(bend,bend,post,float(j)/4))
			var last:=maxi(2,roundi(post.distance_to(b)))
			for j in range(1,last+1):points.append(post.lerp(b,float(j)/last))
			_ribbon(details,points,ROAD,false)
		details.place(&"Landing",ninth)
	if stops.size()>9:
		var tenth:Vector3=stops[9]
		_district_segment(details,stops[6]+Vector3.RIGHT*1.45,tenth+Vector3.LEFT*1.45)
		details.place(&"Landing",tenth)
	return _finish()


func _district_segment(details, a: Vector3, b: Vector3) -> void:
	var points := PackedVector3Array()
	var count := maxi(2, roundi(a.distance_to(b)))
	for i in count + 1:
		points.append(a.lerp(b, float(i) / count))
	_ribbon(details, points, ROAD, false)


func _street(details, a: Vector3, b: Vector3, approach: bool, _region: int) -> void:
	var paving := ROAD
	var length := a.distance_to(b)
	var forward := a.direction_to(b)
	# Bend the final stretch into the axis of the bridge.
	var tangent := Vector3.RIGHT * signf(forward.x) if absf(forward.x) > 0.5 else forward
	var ctrl := b - tangent * length * 0.45
	var count := roundi(length)
	var points := PackedVector3Array()
	for j in count + 1:
		points.append(a.bezier_interpolate(a + forward * length * .33, ctrl, b, float(j) / count))
	_ribbon(details, points, paving, approach)


func _ribbon(details, points: PackedVector3Array, paving: Color, approach: bool) -> void:
	var count := points.size() - 1
	var side := points[0].direction_to(points[1]).cross(Vector3.UP)
	for j in count:
		var p := points[j]
		var q := points[j + 1]
		var next_side := p.direction_to(points[mini(j + 2, count)]).cross(Vector3.UP)
		var height := 0.025 if approach else 0.015
		p.y = height
		q.y = height
		_strip(p, q, side, next_side, -1.35, 1.35, EDGE)
		p.y += 0.004
		q.y += 0.004
		_strip(p, q, side, next_side, -1.21, 1.21, paving)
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
