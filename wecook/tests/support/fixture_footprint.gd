extends RefCounted
## Test-only solid collider coverage. This is NOT visual mesh geometry, a
## route optimizer, a general convex collision solver, or global map audit.
## A missing or unsupported active solid shape is reported as review, not pass.

const EPS := 0.025

static func _local_label(scope:Node,n:Node)->String:
	return str(scope.get_path_to(n))

static func scan(scope:Node)->Dictionary:
	var result:Dictionary={"boxes":[],"areas":[],"disabled":[],"review":[],"complete":true}
	var shapes:Array[Node]=[]
	shapes.append_array(scope.find_children("*","CollisionShape3D",true,false))
	shapes.append_array(scope.find_children("*","CollisionPolygon3D",true,false))
	for n in shapes:
		var label:=_local_label(scope,n)
		if n.disabled:
			result.disabled.append(label)
			continue
		var owner:=n.get_parent()
		if owner is Area3D:
			result.areas.append(label)
			continue
		if not owner is PhysicsBody3D:
			result.review.append(label+" : unclassified collider owner")
			continue
		if owner.collision_layer==0:
			if owner.collision_mask==0:
				result.disabled.append(label+" : zero layer and mask")
			else:
				result.review.append(label+" : zero layer with active mask")
			continue
		if not n is CollisionShape3D:
			result.review.append(label+" : unsupported active collision polygon")
			continue
		var col:=n as CollisionShape3D
		if col.shape==null:
			result.review.append(label+" : missing active collision resource")
			continue
		if not col.shape is BoxShape3D:
			result.review.append(label+" : "+col.shape.get_class()+" (manual/shape-specific review)")
			continue
		var basis:=col.global_transform.basis
		# Non-cardinal rotations have conservative AABBs rather than an
		# exact projected rectangle. Keep them visible as review cases.
		var cardinal:=true
		for axis in [basis.x,basis.y,basis.z]:
			var u:Vector3=axis.normalized().abs()
			if u[u.max_axis_index()]<.9999:cardinal=false
		if not cardinal:
			result.review.append(label+" : non-cardinal box projection (manual review)")
			continue
		var half:Vector3=(col.shape as BoxShape3D).size*.5
		var x:=absf(basis.x.x)*half.x+absf(basis.y.x)*half.y+absf(basis.z.x)*half.z
		var y:=absf(basis.x.y)*half.x+absf(basis.y.y)*half.y+absf(basis.z.y)*half.z
		var z:=absf(basis.x.z)*half.x+absf(basis.y.z)*half.y+absf(basis.z.z)*half.z
		var p:=col.global_position
		result.boxes.append({"body":owner,"label":label,"rect":Rect2(Vector2(p.x-x,p.z-z),Vector2(2*x,2*z)),"low":p.y-y,"high":p.y+y})
	result.complete=result.review.is_empty() and not result.boxes.is_empty()
	return result

## Horizontal projections of distinct bodies only; a vertical disjoint
## projection is still flagged for visual review, not solid collision.
static func overlaps(boxes:Array)->Dictionary:
	var result:Dictionary={"solid":[],"projected_only":[]}
	for i in boxes.size():
		for j in range(i+1,boxes.size()):
			var a:Dictionary=boxes[i];var b:Dictionary=boxes[j]
			if a.body==b.body:continue
			var hit:Rect2=a.rect.intersection(b.rect)
			if hit.size.x<=EPS or hit.size.y<=EPS:continue
			var pair:=[a.label,b.label]
			if minf(a.high,b.high)-maxf(a.low,b.low)>EPS:result.solid.append(pair)
			else:result.projected_only.append(pair)
	return result

## Row alignment in the explicitly chosen fixture-local coordinates, not
## global modulo or automatic snapping of gameplay stations.
static func row_matches(origin:Node3D,nodes:Array[Node3D],expected:Array[Vector3])->bool:
	if nodes.size()!=expected.size():return false
	for i in nodes.size():
		if origin.to_local(nodes[i].global_position).distance_to(expected[i])>EPS:return false
	return true
