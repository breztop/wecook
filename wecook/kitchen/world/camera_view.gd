extends RefCounted
## Presentation math shared by campaign, arena and restaurant cameras.
## Mode authors provide the overview, playable extents, lookahead and lag;
## this layer owns the actual continuous zoom, projection, pan and easing.
const FULL := 3.0
const MAX_FOCUS_SPEED := 5.2

static func aspect_span(viewport: Vector2, height: float, width: float) -> float:
	return maxf(height,width*viewport.y/maxf(1.0,viewport.x))

static func zoom_span(overview: float, minimum: float, zoom: float) -> float:
	return lerpf(minf(minimum,overview),overview,zoom/FULL)

static func authored_span(camera: Camera3D, size: float, fov: float, diameter: float) -> float:
	return diameter*tan(deg_to_rad(fov)*.5) if camera.projection == Camera3D.PROJECTION_PERSPECTIVE else size

static func apply_span(camera: Camera3D, span: float, diameter := 0.0, weight := 1.0) -> void:
	if camera.projection == Camera3D.PROJECTION_PERSPECTIVE:
		assert(diameter>0.0,"Perspective framing needs the authored overview diameter.")
		var fov := rad_to_deg(2.0*atan(span/diameter))
		if not is_equal_approx(camera.fov,fov): camera.fov = lerpf(camera.fov,fov,weight)
	elif not is_equal_approx(camera.size,span):
		camera.size = lerpf(camera.size,span,weight)

static func focus(position: Vector3, velocity: Vector3, lookahead: float) -> Vector3:
	return position + velocity.slide(Vector3.UP).limit_length(MAX_FOCUS_SPEED)*lookahead

static func bounded_pan(anchor: Vector3, center: Vector3, at: Vector3, bounds: Vector2, amount: float) -> Vector3:
	var target := Vector3(clampf(at.x,-bounds.x,bounds.x),0.0,clampf(at.z,-bounds.y,bounds.y))
	return anchor + (target-center).slide(Vector3.UP)*amount

# A snap and a smooth frame use the same bounded-lag solver. The optional
# span lets restaurant zoom ease along with the position; campaign zoom snaps
# before solving its camera-relative screen-space safety target.
static func approach(camera: Camera3D, target: Vector3, dt: float, rate: float, lag: float, span := -1.0, diameter := 0.0) -> void:
	var remaining := exp(-rate*dt) if dt>0.0 else 0.0
	var position := target + ((camera.position-target)*remaining).limit_length(lag)
	if not camera.position.is_equal_approx(position): camera.position = position
	if span>0.0: apply_span(camera,span,diameter,1.0-remaining)
