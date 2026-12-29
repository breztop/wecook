extends "res://kitchen/world/campaign_deck.gd"

@export var paving := ""
@export var circuit := false
@export var lift := false
@export var sweep := false
@export var step_bridge := false
@export var grille := Vector2.ZERO
@export var relay_trim := false
# Authored corner indices (0/1 left, 2/3 right; even rear, odd front).
@export var suspension_corners := PackedInt32Array()
var suspension: Array[Dictionary] = []

const COLORS := {
	"stone": ["82779b", "746c8f"],
	"castle": ["b5a08c", "9a8d81"],
	"arcane": ["6e666f", "8b7c82"],
	"city": ["dcb78b", "d6ac7c"],
	"jungle": ["998357", "887650"],
	"sushi": ["adb4d9", "b9c1e1"],
	"rift": ["442f46", "533547"],
	"keep": ["475448", "37443c"],
	"relay": ["9b7652", "b38e5f"],
	"bistro": ["f2ddb9", "9c9786"],
}


func _ready() -> void:
	super._ready()
	if not suspension_corners.is_empty():
		# Replace the old disconnected ropes with visible load-bearing balloon baskets.
		for child in ropes.get_children():child.free()
		for corner in suspension_corners:
			var sx := -1.0 if corner < 2 else 1.0
			var sz := -1.0 if corner % 2 == 0 else 1.0
			var anchor := Vector3(sx*(extent.x-.15),.25,sz*(extent.y-.15))
			var center := anchor + Vector3(sx*(2.7 if sx>0 and sz>0 else 2.1),2.05,sz*(1.9 if sz>0 else 1.35))
			var balloon := ropes.prop(preload("res://assets/equipment/mechanisms/M_HOT_AIR_BALLOON.glb"),center,2.9,0.25*sx)
			# GLB's local origin is at the basket base.
			# Preserve the shared mesh, recolor only the fabric surface.
			var colors := ["ed7860","deb05c","6cadbc","c88968"]
			for mesh in balloon.find_children("*","MeshInstance3D",true,false):
				for surface in mesh.mesh.get_surface_count():
					var mat:Material=mesh.mesh.surface_get_material(surface)
					if mat and "Fabric" in mat.resource_name:
						mesh.set_surface_override_material(surface,ropes.paint(colors[corner]))
			var basket := balloon.position + Vector3.UP*.08
			var cables:Array[MeshInstance3D]=[]
			for tangent in [-1.0, 1.0]:
				cables.append(ropes.beam(anchor+Vector3(tangent*.10,0,0),basket+Vector3(tangent*.16,0,0),.052,"c6a575"))
			suspension.append({"balloon":balloon,"base":balloon.position,"anchor":anchor,"cables":cables,"phase":corner*1.23})
			art.ring(anchor,.18,.045,"d4ae73")
	if relay_trim:
		# Reusable low inlays read as moving deck edges, never new colliders.
		for side in [-1,1]:
			art.box(Vector3(0,.035,side*(extent.y-.11)),Vector3(extent.x*2-.16,.035,.11),"cba773")
			art.box(Vector3(side*(extent.x-.11),.035,0),Vector3(.11,.035,extent.y*2-.18),"cba773")
			for end in [-1,1]:
				var at:=Vector3(side*(extent.x-.20),.07,end*(extent.y-.20))
				art.box(at,Vector3(.25,.13,.25),"695344")
				art.box(at+Vector3.UP*.08,Vector3(.19,.035,.19),"f4c86a")
	if step_bridge:
		for child in art.get_children():
			child.free()
		for i in tiles.x:
			var x := (i + 0.5) * PITCH - extent.x
			art.box(Vector3(x, -0.1, 0), Vector3(PITCH - 0.13, 0.2, extent.y * 2), "706298")
			for side in [-1, 1]:
				art.box(Vector3(x, 0, side * (extent.y - 0.08)), Vector3(0.99, 0.04, 0.08), "73eaf3", true)
	if not grille.is_zero_approx():
		var center := Vector3(grille.x, 0.045, grille.y)
		art.box(center, Vector3(2.36, 0.06, 2.36), "d3a15c")
		art.box(center + Vector3.UP * 0.04, Vector3(2.16, 0.04, 2.16), "423b36")
		for i in range(-2, 3):
			art.box(center + Vector3(i * 0.4, 0.07, 0), Vector3(0.07, 0.04, 2.18), "afa896")
			art.box(center + Vector3(0, 0.075, i * 0.4), Vector3(2.18, 0.04, 0.07), "afa896")
	if circuit:
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				var foot := Vector3(sx * (extent.x - 0.15), 0, sz * (extent.y - 0.15))
				art.box(foot, Vector3(0.44, 0.42, 0.44), "ffc257")
				ropes.beam(foot, foot + Vector3(sx * 1.2, 8, sz * 0.76), 0.085, "ffda89")


func _tiles() -> void:
	if paving == "oak":
		for i in tiles.y * 3:
			var z := (i + 0.5) * PITCH / 3 - extent.y
			var tint: String = ["d59b51", "e7b664", "ce9044", "e6a55b"][i % 4]
			art.box(Vector3(0, -0.035, z), Vector3(extent.x * 2, 0.1, PITCH / 3 - 0.015), tint)
		return
	super._tiles()
	if not COLORS.has(paving):
		return
	var surface := art.get_child(-1) as MultiMeshInstance3D
	var batch := surface.multimesh
	var origin := ((Vector2(position.x, position.z) - extent) / PITCH + Vector2.ONE * 0.001).floor()
	var palette: Array = COLORS[paving]
	if style == 8 and paving != "relay":
		palette = ["bf474b", "d75852"]
	elif style == 3 and paving == "bistro":
		palette = ["ffdbbd", "bd5247"]
	for x in tiles.x:
		for z in tiles.y:
			var index := x * tiles.y + z
			var side := (int(origin.x + origin.y) + x + z) & 1
			batch.set_instance_color(index, Color(palette[side]))


func offset(seconds: float) -> Vector3:
	if sweep:
		return travel * sin(seconds * TAU / period)
	if not circuit:
		return super.offset(seconds)
	# Inner shaft limits, relative to the initial landing.
	var stops := [Vector3.ZERO, Vector3(-4, 0, 0), Vector3(-4, 0, -2),
		Vector3(4, 0, -2), Vector3(4, 0, 0), Vector3.ZERO]
	var cycle := fposmod(seconds / period, 1.0) * 5
	var segment := floori(cycle)
	var start: Vector3 = stops[segment]
	return start.lerp(stops[segment + 1], smoothstep(0.15, 0.85, cycle - segment)) * PITCH


func seek(seconds: float) -> void:
	super.seek(seconds)
	# Decorative sway is clock-derived; the basket's base and cable endpoints stay joined.
	for rig in suspension:
		var t:float=seconds*.72+rig.phase
		var balloon:Node3D=rig.balloon
		var offset:=Vector3(sin(t)*.12,sin(t*1.3)*.16,cos(t*.81)*.10)
		balloon.position=rig.base+offset
		for i in 2:
			var tangent:float=-1.0 if i==0 else 1.0
			var a:Vector3=rig.anchor+Vector3(tangent*.10,0,0)
			var b:Vector3=balloon.position+Vector3(tangent*.16,.08,0)
			var cable:MeshInstance3D=rig.cables[i]
			cable.position=(a+b)*.5
			cable.look_at(ropes.to_global(b),Vector3.UP)
			cable.scale=Vector3(.052,.052,a.distance_to(b))
	if lift:
		var phase := fposmod(seconds / period, 1.0)
		rise = 0.6 * smoothstep(0.13, 0.37, minf(phase, 1.0 - phase))
		art.position.y = rise
