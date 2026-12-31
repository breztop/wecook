extends RefCounted
## Orthographic presentation only. Each device owns its view independently;
## the shared-screen view always retains the whole dining room.

const View := preload("res://kitchen/world/camera_view.gd")
const FULL := View.FULL
const TILT := -43.0
const HEIGHT := 16.0
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Service = preload("res://modes/restaurant/customers/service.gd")
const Screen := preload("res://ui/screen_layout.gd")
# HUD logical viewport is at least 720 high from the shared stretch settings:
# 78-unit player strip + margin below the play area, and top ticket/tutorial.
const HUD_BOTTOM := .865
const HUD_TOP := .105
const TUTORIAL_TOP := .20

static func overview_frame(viewport: Vector2, queue_count: int, tutorial: bool) -> Dictionary:
	var base := View.aspect_span(viewport,14.4,27.0)
	var origin := Vector3(0,HEIGHT,HEIGHT/tan(deg_to_rad(-TILT)))
	var slant := sin(deg_to_rad(-TILT))
	var upright := cos(deg_to_rad(-TILT))
	# Account for tall back-row fixtures and the complete planned queue lane
	# before the day begins; no zoom turbulence as a party comes or goes.
	var last := Service.queue_slot(clampi(queue_count-1,0,31))
	var front := maxf(7.5,last.y*Map.PITCH+.42)
	var rear := -5.45*slant-1.8*upright
	var end := front*slant+.38*upright
	# The actual shared HUD scales its authored 1280×720 layout in
	# narrow views. Fit the dining queue to the same visible rail.
	var margin := minf(Screen.user_margin, viewport.x * .08)
	var scale := minf((viewport.x - margin * 2) / 1280.0, viewport.y / 720.0)
	var center_y := viewport.y * .5
	var bottom := minf(HUD_BOTTOM, (center_y + 268 * scale) / viewport.y)
	var top := maxf(TUTORIAL_TOP if tutorial else HUD_TOP, (center_y - (220 if tutorial else 300) * scale) / viewport.y)
	var size := maxf(base,(end-rear)/(bottom-top))
	# The preferred original origin is kept unless a boundary actually
	# needs shifting. Projected depth is independent of camera height.
	var lo := end-(bottom-.5)*size
	var hi := rear+(.5-top)*size
	var depth := clampf(0.0,minf(lo,hi),maxf(lo,hi))
	return {"origin":origin+Vector3(0.0,0.0,depth/slant),"anchor":origin,"size":size,"base":base,"bottom":bottom,"top":top}

var actor := -1
var zoom := FULL
var snap := true


func set_view(index: int, value: float) -> void:
	if actor != index:
		snap = true
	actor = index
	zoom = clampf(value, 0.0, FULL)


func frame(camera: Camera3D, viewport: Vector2, chefs: Array, home: bool, dt: float, queue_count := 0, tutorial := false) -> void:
	if home:
		View.approach(camera,Vector3(-5.35,16,14.25),0.0,13.0,.62,10.4)
		camera.rotation_degrees = Vector3(-48, -12, 0)
		snap = true
		return
	var angle := Vector3(TILT, 0, 0)
	if not camera.rotation_degrees.is_equal_approx(angle):
		camera.rotation_degrees = angle
	var overview := overview_frame(viewport,queue_count,tutorial)
	var target: Vector3 = overview.origin
	var size: float = overview.size
	if actor >= 0 and actor < chefs.size() and zoom < FULL:
		# At 3.0 the overview is fixed; at closer settings follow the local
		# chef with a small anticipatory offset, not another player's data.
		var chef = chefs[actor]
		if chef.visible:
			var at := View.focus(chef.position,chef.velocity,.045)
			var amount := clampf((FULL-zoom)/1.35, 0.0, 1.0)
			target = View.bounded_pan(overview.origin.lerp(overview.anchor,amount),Vector3.ZERO,at,Vector2(7.35,5.05),amount)
			size = View.zoom_span(overview.size,overview.base*.68,zoom)
	View.approach(camera,target,0.0 if snap else dt,13.0,.62,size)
	snap = false
