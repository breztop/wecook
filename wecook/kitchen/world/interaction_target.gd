extends RefCounted
## Shared interaction geometry and ranking. Geometry is supplied by each
## station; profiles preserve the established focus/authority tolerances of
## existing maps, not separate interaction algorithms.
const CAMPAIGN_REACH := .84
const DINING_FOCUS_REACH := 1.73
const DINING_AUTH_REACH := 1.88
const DINING_FOCUS_DOT := .44
const DINING_AUTH_DOT := .35

static func planar(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

static func box_offset(node: Node3D, from: Vector3, size: Vector2) -> Vector3:
	var local := node.to_local(from)
	var half := size * .5
	return planar(node.to_global(Vector3(clampf(local.x,-half.x,half.x),local.y,clampf(local.z,-half.y,half.y)))-from)

static func closest_center(from: Vector3, first: Vector3, second: Vector3) -> Vector3:
	var a := first-from
	var b := second-from
	return planar(b if b.length_squared() < a.length_squared() else a)

# The selection formula uses distance, center bias, aim, usability and locked
# focus. For an edge, direction can come from the center; for cell fixtures
# the center and reach sample coincide. No candidate can skip physical reach.
static func rank(offset: Vector3, center: Vector3, facing: Vector3, reach: float, aim_weight: float,
		center_weight := 0.0, min_dot := -2.0, use_bonus := 0.0, focus_bonus := 0.0) -> float:
	var squared := offset.length_squared()
	if squared > reach*reach or (min_dot > -1.0 and (squared >= reach*reach or squared <= 0.0)):
		return INF
	var distance := sqrt(squared)
	var towards := center.normalized() if not center.is_zero_approx() else offset.normalized()
	var dot := towards.dot(facing)
	if min_dot > -1.0:
		# Preserve the cell-profile's exact dot/length boundary.
		dot = offset.dot(facing)/distance
		if dot <= min_dot: return INF
	return distance + center_weight*center.length() - aim_weight*dot - use_bonus - focus_bonus

static func campaign_rank(offset: Vector3, center: Vector3, facing: Vector3, usable: bool, focused: bool) -> float:
	return rank(offset,center,facing,CAMPAIGN_REACH,.32,.055,-2.0,.12 if usable else 0.0,.035 if focused else 0.0)

static func dining_rank(offset: Vector3, facing: Vector3) -> float:
	return rank(offset,offset,facing,DINING_FOCUS_REACH,.85,0.0,DINING_FOCUS_DOT)

static func reachable(offset: Vector3, reach: float, facing := Vector3.ZERO, min_dot := -2.0, inclusive := true) -> bool:
	var distance := offset.length()
	if distance > reach or (not inclusive and distance >= reach): return false
	return min_dot < -1.0 or offset.normalized().dot(facing) > min_dot
