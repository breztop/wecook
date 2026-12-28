extends RefCounted
## Orthographic presentation only. Each device owns its view independently;
## the shared-screen view always retains the whole dining room.

const FULL := 3.0
const TILT := -43.0
const HEIGHT := 16.0
var actor := -1
var zoom := FULL
var snap := true


func set_view(index: int, value: float) -> void:
	if actor != index:
		snap = true
	actor = index
	zoom = clampf(value, 0.0, FULL)


func frame(camera: Camera3D, viewport: Vector2, chefs: Array, home: bool, dt: float) -> void:
	if home:
		camera.size = 10.4
		camera.position = Vector3(-5.35, 16, 14.25)
		camera.rotation_degrees = Vector3(-48, -12, 0)
		snap = true
		return
	var angle := Vector3(TILT, 0, 0)
	if not camera.rotation_degrees.is_equal_approx(angle):
		camera.rotation_degrees = angle
	var overview := maxf(13.0, 25.4 * viewport.y / maxf(1.0, viewport.x))
	var origin := Vector3(0, HEIGHT, HEIGHT / tan(deg_to_rad(-TILT)))
	var target := origin
	var size := overview
	if actor >= 0 and actor < chefs.size() and zoom < FULL:
		# At 3.0 the overview is fixed; at closer settings follow the local
		# chef with a small anticipatory offset, not another player's data.
		var chef = chefs[actor]
		if chef.visible:
			var focus: Vector3 = chef.position + chef.velocity.slide(Vector3.UP).limit_length(5.2)*.045
			focus.y = 0
			var amount := clampf((FULL-zoom)/1.35, 0.0, 1.0)
			target += Vector3(clampf(focus.x,-7.35,7.35),0,clampf(focus.z,-5.05,5.05))*amount
			size = lerpf(overview*.68, overview, zoom/FULL)
	if snap or dt <= 0:
		if not camera.position.is_equal_approx(target):
			camera.position = target
		if not is_equal_approx(camera.size, size):
			camera.size = size
		snap = false
	else:
		var smooth := 1.0 - exp(-13.0*dt)
		# Bound lag in fast movement so a dash cannot take a chef out of view.
		var next := target + ((camera.position-target)*(1.0-smooth)).limit_length(.62)
		if not camera.position.is_equal_approx(next):
			camera.position = next
		if not is_equal_approx(camera.size, size):
			camera.size = lerpf(camera.size,size,smooth)
