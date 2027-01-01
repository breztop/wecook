extends Node3D
## Local visual only: smooth sections of the existing fish, native longitudinal
## coordinates shared with its original eye/fin surfaces. The same section bounds
## are used for picking, cutting, geometry and real cross-section faces.
const START := -.090
const END := .116
const PROFILE_SAMPLES := 32
const CAP_SAMPLES := 28
var parts: Array[Dictionary] = []
var surfaces: Array[Dictionary] = []
var body: Dictionary
var profiles: Array[Vector3] = []
var original: MeshInstance3D
var flesh := StandardMaterial3D.new()
var minced := StandardMaterial3D.new()
var _completed := false
var board_y := .584
var ray_up := Vector3(0,1,.258)
var _picked_local := Vector3.ZERO
var _picked_index:=0

func setup(source: MeshInstance3D) -> void:
	original=source
	flesh.albedo_color=Color("#eab99c")
	flesh.roughness=.65
	flesh.cull_mode=BaseMaterial3D.CULL_DISABLED
	minced.albedo_color=Color.WHITE
	minced.vertex_color_use_as_albedo=true
	minced.roughness=.72
	for i in source.mesh.get_surface_count():
		var arrays:=source.mesh.surface_get_arrays(i)
		var mat:=source.get_active_material(i)
		var surface:Dictionary={"v":arrays[Mesh.ARRAY_VERTEX],"n":arrays[Mesh.ARRAY_NORMAL],"uv":arrays[Mesh.ARRAY_TEX_UV],"t":arrays[Mesh.ARRAY_TANGENT],"indices":arrays[Mesh.ARRAY_INDEX],"material":mat}
		surfaces.append(surface)
		if mat is StandardMaterial3D and mat.normal_texture != null: body=surface
	for i in PROFILE_SAMPLES+1:
		var z:=lerpf(START+.0001,END-.0001,float(i)/PROFILE_SAMPLES)
		var points:=_cross_section(z)
		var bounds:=Rect2()
		if not points.is_empty():
			bounds.position=Vector2(points[0].x,points[0].y)
			for point in points:bounds=bounds.expand(Vector2(point.x,point.y))
		profiles.append(Vector3(bounds.size.x*.5,bounds.size.y*.5,bounds.get_center().y))
	reset()

func reset() -> void:
	parts.assign([{"a":START,"b":END,"mince":0,"pose":Transform3D.IDENTITY,"live":Transform3D.IDENTITY,"age":1.0}])
	_completed=false
	_rebuild()

func fragmented() -> bool:
	return parts.size()>1 or parts[0].mince>0

func complete() -> bool:
	return _completed

func _profile(z: float) -> Vector3:
	var f:=clampf((z-START)/(END-START),0.0,1.0)*PROFILE_SAMPLES
	var i:=mini(int(f),PROFILE_SAMPLES-1)
	return profiles[i].lerp(profiles[i+1],f-i)

# Each fragment stores only its actual triangles from the imported Blender asset.
# No whole mesh repeated behind shader clipping; only the two new pieces are cut.
func _vertex(surface: Dictionary,i: int) -> Array:
	var t:PackedFloat32Array=surface.t if surface.t is PackedFloat32Array else PackedFloat32Array()
	var tangent:=Vector4(t[i*4],t[i*4+1],t[i*4+2],t[i*4+3]) if t.size()>=i*4+4 else Vector4(1,0,0,1)
	return [surface.v[i],surface.n[i],surface.uv[i] if surface.uv!=null and i<surface.uv.size() else Vector2.ZERO,tangent]

func _clip(poly: Array,z: float,greater: bool) -> Array:
	var result:Array=[]
	for i in poly.size():
		var a:Array=poly[i]
		var b:Array=poly[(i+1)%poly.size()]
		var inside_a:bool=a[0].z>=z if greater else a[0].z<=z
		var inside_b:bool=b[0].z>=z if greater else b[0].z<=z
		if inside_a:result.append(a)
		if inside_a!=inside_b:
			var f:float=(z-a[0].z)/(b[0].z-a[0].z)
			result.append([a[0].lerp(b[0],f),a[1].lerp(b[1],f).normalized(),a[2].lerp(b[2],f),a[3].lerp(b[3],f)])
	return result

func _triangle_vertex(st: SurfaceTool,v: Array) -> void:
	st.set_normal(v[1])
	st.set_uv(v[2])
	var tangent:Vector4=v[3]
	st.set_tangent(Plane(Vector3(tangent.x,tangent.y,tangent.z).normalized(),1.0 if tangent.w>=0 else -1.0))
	st.add_vertex(v[0])

# Intersection of the original closed body surface with the actual blade plane.
func _cross_section(z: float) -> Array[Vector3]:
	var points:Dictionary={}
	var vertices:PackedVector3Array=body.v
	var indices:PackedInt32Array=body.indices
	for i in range(0,indices.size(),3):
		var a:=vertices[indices[i]]
		var b:=vertices[indices[i+1]]
		var c:=vertices[indices[i+2]]
		if z<minf(a.z,minf(b.z,c.z)) or z>maxf(a.z,maxf(b.z,c.z)):continue
		for pair in [[a,b],[b,c],[c,a]]:
			var p:Vector3=pair[0]
			var q:Vector3=pair[1]
			if (p.z<z and q.z>=z) or (p.z>=z and q.z<z):
				var at:=p.lerp(q,(z-p.z)/(q.z-p.z))
				points[Vector2i(roundi(at.x*1000000),roundi(at.y*1000000))]=at
	var result:Array[Vector3]=[]
	result.assign(points.values())
	if result.size()>2:
		var center:=Vector3.ZERO
		for p in result:center+=p
		center/=result.size()
		result.sort_custom(func(a,b):return atan2(a.y-center.y,a.x-center.x)<atan2(b.y-center.y,b.x-center.x))
	return result

func _section(lo: float,hi: float) -> ArrayMesh:
	var mesh:=ArrayMesh.new()
	for surface in surfaces:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(surface.material)
		var vertices:PackedVector3Array=surface.v
		var indices:PackedInt32Array=surface.indices
		var lower:float=lo if lo>START+.0001 else -.17
		var upper:float=hi if hi<END-.0001 else .13
		var emitted:=false
		for i in range(0,indices.size(),3):
			var a:=indices[i];var b:=indices[i+1];var c:=indices[i+2]
			var min_z:=minf(vertices[a].z,minf(vertices[b].z,vertices[c].z))
			var max_z:=maxf(vertices[a].z,maxf(vertices[b].z,vertices[c].z))
			if max_z<lower or min_z>upper:continue
			var polygon:=[_vertex(surface,a),_vertex(surface,b),_vertex(surface,c)]
			if min_z<lower:polygon=_clip(polygon,lower,true)
			if max_z>upper:polygon=_clip(polygon,upper,false)
			for j in range(1,polygon.size()-1):
				_triangle_vertex(st,polygon[0]);_triangle_vertex(st,polygon[j]);_triangle_vertex(st,polygon[j+1])
				emitted=true
		if emitted:
			st.commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count()-1,surface.material)
	var cap:=SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	cap.set_material(flesh)
	var capped:=false
	for z in [lo,hi]:
		if z<=START+.0001 or z>=END-.0001:continue
		var ring:=_cross_section(z)
		if ring.size()<3:continue
		var center:=Vector3.ZERO
		for point in ring:center+=point
		center/=ring.size()
		# Intersections from dense source triangles can have hundreds of
		# nearly collinear points. Keep actual contour samples around the
		# entire perimeter rather than rendering redundant cap triangles.
		if ring.size()>CAP_SAMPLES:
			var sectors:Dictionary={}
			for p in ring:
				var angle:=atan2(p.y-center.y,p.x-center.x)+PI
				var f:=angle/TAU*CAP_SAMPLES
				var sector:=mini(CAP_SAMPLES-1,int(f))
				var error:=absf(f-sector-.5)
				if not sectors.has(sector) or error<sectors[sector][1]:sectors[sector]=[p,error]
			ring.clear()
			for i in CAP_SAMPLES:
				if sectors.has(i):ring.append(sectors[i][0])
		var sign_z:float=-1.0 if z==lo else 1.0
		for i in ring.size():
			var a:=ring[i];var b:=ring[(i+1)%ring.size()]
			for point in [center,a,b]:
				cap.set_normal(Vector3(0,0,sign_z));cap.add_vertex(point)
		capped=true
	if capped:
		cap.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count()-1,flesh)
	return mesh

func _chips(part: Dictionary, node: Node3D) -> void:
	# Food fragments, not particles that disappear after an animation.
	var boxes:=BoxMesh.new()
	boxes.size=Vector3.ONE
	boxes.material=minced
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=boxes
	mm.use_colors=true
	mm.instance_count=18 if part.mince==1 else 35
	var rng:=RandomNumberGenerator.new()
	rng.seed=int(part.a*1000000)
	var center:float=(part.a+part.b)*.5
	var radius:=_profile(center)
	for i in mm.instance_count:
		var size:=rng.randf_range(.003,.0065) if part.mince==1 else rng.randf_range(.0016,.0035)
		var pos:=Vector3(-radius.x*.7+size,radius.z+rng.randf_range(-radius.y*.65,radius.y*.65),rng.randf_range(part.a,part.b))
		mm.set_instance_transform(i,Transform3D(Basis.from_euler(Vector3(rng.randf(),rng.randf(),rng.randf())).scaled(Vector3(size*.8,size,size*1.3)),pos))
		mm.set_instance_color(i,Color("#587884") if rng.randf()<.09 else Color("#bb8064").lerp(Color("#e3c0a0"),rng.randf()))
	var chips:=MultiMeshInstance3D.new()
	chips.multimesh=mm
	node.add_child(chips)

func _center(part: Dictionary) -> Vector3:
	var z:float=(part.a+part.b)*.5
	return Vector3(0,_profile(z).z,z)

func _settle(part: Dictionary,pose: Transform3D) -> Transform3D:
	# Real vertices determine contact height after a slice tips onto the board.
	var low:=Vector3(INF,INF,INF)
	var high:=Vector3(-INF,-INF,-INF)
	for surface in part.mesh.get_surface_count():
		for v:Vector3 in part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			var at:Vector3=global_transform*pose*v
			low=low.min(at);high=high.max(at)
	if is_finite(low.y):
		var shift:=Vector3(0,board_y-low.y+.018,0)
		if low.x< -4.4:shift.x=-4.4-low.x
		elif high.x>4.4:shift.x=4.4-high.x
		if low.z< -2.45:shift.z=-2.45-low.z
		elif high.z>2.45:shift.z=2.45-high.z
		pose.origin+=global_transform.basis.inverse()*shift
	return pose

func _split_part(a: float,b: float,prior: Transform3D,side: float) -> Dictionary:
	var part:Dictionary={"a":a,"b":b,"mince":0,"mesh":_section(a,b)}
	var center:=_center(part)
	var rng:=RandomNumberGenerator.new()
	rng.seed=absi(roundi((a+b)*1000000.0))
	# Small slices tip farther, exposing their actual flesh planes.
	var tipped:=rng.randf_range(.18,.52) if b-a<.05 else rng.randf_range(.12,.28)
	var basis:Basis=prior.basis*Basis(Vector3.RIGHT,side*rng.randf_range(.12,.35))*Basis(Vector3.UP,side*tipped)
	var position:Vector3=prior*center+prior.basis*Vector3(0,rng.randf_range(-.008,.008),side*rng.randf_range(.009,.015))
	var world:=to_global(position)
	world.x=clampf(world.x,-4.05,4.05)
	world.z=clampf(world.z,-2.65,2.65)
	position=to_local(world)
	var pose:=_settle(part,Transform3D(basis,position-basis*center))
	part.pose=pose
	part.start=prior.interpolate_with(pose,.36)
	part.live=part.start
	part.age=0.0
	return part

func _radius(part: Dictionary) -> float:
	if part.mince:return .15
	var shape:=_profile((part.a+part.b)*.5)
	var scale_to_board:=global_transform.basis.x.length()
	return clampf(maxf(shape.y*.68,(part.b-part.a)*.44)*scale_to_board,.15,.43)

func _spread() -> void:
	# A short bounded contact relaxation so neighbouring slices roll aside
	# rather than stack. All hit transforms follow these real settled poses.
	var old_origins:Array[Vector3]=[]
	for p in parts:old_origins.append(p.pose.origin)
	var inv:=global_transform.basis.inverse()
	for pass_id in 3:
		for i in parts.size():
			var p:=parts[i]
			for j in range(i+1,parts.size()):
				var q:=parts[j]
				var a:=to_global(p.pose*_center(p))
				var b:=to_global(q.pose*_center(q))
				var delta:=Vector2(b.x-a.x,b.z-a.z)
				var gap:=_radius(p)+_radius(q)
				if delta.length()>=gap:continue
				var direction:=delta.normalized() if delta.length_squared()>.0001 else Vector2.from_angle((i+j)*2.39)
				var move:=direction*(gap-delta.length())*.49
				for item in [[p,a,-move],[q,b,move]]:
					var part:Dictionary=item[0]
					var center:Vector3=item[1]
					var push:Vector2=item[2]
					var radius:=_radius(part)
					var target:=Vector2(clampf(center.x+push.x,-4.4+radius,4.4-radius),clampf(center.z+push.y,-2.45+radius,2.45-radius))
					var pose:Transform3D=part.pose
					pose.origin+=inv*Vector3(target.x-center.x,0,target.y-center.z)
					part.pose=pose
	for i in parts.size():
		var part:=parts[i]
		if not part.pose.origin.is_equal_approx(old_origins[i]):
			if part.age>=1.:part.start=part.live
			part.age=0.0

func _rebuild() -> void:
	for child in get_children():child.free()
	original.visible=not fragmented()
	if original.visible:return
	for part in parts:
		var node:=Node3D.new()
		add_child(node)
		node.transform=part.live
		part.node=node
		if part.mince:
			_chips(part,node)
			continue
		var section:=MeshInstance3D.new()
		section.mesh=part.mesh
		node.add_child(section)

func advance(dt: float) -> void:
	for part in parts:
		if part.age>=1.0:continue
		part.age=minf(1.0,part.age+dt/.18)
		part.live=part.start.interpolate_with(part.pose,smoothstep(0.0,1.0,part.age))
		if is_instance_valid(part.get("node")):part.node.transform=part.live

func pick(world_point: Vector3) -> int:
	# Screen ray through the actual rotated sections, sampled at their height.
	# The cross-sectional ellipse is derived from the original Blender mesh.
	for step in range(15,-1,-1):
		var local:=to_local(world_point+ray_up*(step*.12))
		for i in parts.size():
			var p:=parts[i]
			var q:Vector3=p.live.affine_inverse()*local
			if q.z<p.a-.0003 or q.z>p.b+.0003:continue
			var shape:=_profile(clampf(q.z,p.a,p.b))
			if pow(q.x/maxf(.007,shape.x+.004),2)+pow((q.y-shape.z)/maxf(.007,shape.y+.004),2)>1.0:continue
			_picked_local=q
			_picked_index=i
			return i
	return -1

func cut(world_point: Vector3) -> bool:
	var i:=pick(world_point)
	if i<0:return false
	var p:=parts[i]
	if p.b-p.a>.018 and parts.size()<18:
		var z:=clampf(_picked_local.z,p.a+.002,p.b-.002)
		parts[i]=_split_part(p.a,z,p.live,-1.0)
		parts.insert(i+1,_split_part(z,p.b,p.live,1.0))
	else:
		p.mince=mini(p.mince+1,2)
	_completed=parts.all(func(part):return part.mince>0)
	_spread()
	_rebuild()
	return true

func target_point(index: int) -> Vector3:
	var p:=parts[index]
	return to_global(p.live*_center(p))

func cut_yaw() -> float:
	var axis:Vector3=global_transform.basis*parts[_picked_index].live.basis.z
	return wrapf(-Vector2(axis.x,axis.z).angle(),-PI*.5,PI*.5)
