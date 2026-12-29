extends "res://levels/shared/chapter_deck.gd"
const StaticBatch := preload("res://kitchen/world/static_mesh_batch.gd")
const PLANK_SHADER := preload("res://assets/shared/coastal/harbour_planks.gdshader")
@export var detailed_planks := false
@export_enum("None","Along X","Along Z") var route_guides := 0
const GUIDE := preload("res://assets/shared/coastal/bridge_edge_guides.tscn")

func _ready() -> void:
	super._ready()
	if route_guides:
		var guides := GUIDE.instantiate() as Node3D
		art.add_child(guides)
		guides.rotation.y = PI * .5 if route_guides == 1 else 0.0
		guides.scale = Vector3(extent.y / 1.18, 1, extent.x / 1.18) if route_guides == 1 else Vector3(extent.x / 1.18, 1, extent.y / 1.18)
	StaticBatch.batch_region(art, 4.0)

# Narrow staggered timber planks, worn in the footpath. Functional deck remains collision-compatible.
func _tiles()->void:
	if detailed_planks:
		var plane := PlaneMesh.new()
		plane.size = extent * 2.0
		var material := ShaderMaterial.new()
		material.shader = PLANK_SHADER
		var surface := MeshInstance3D.new()
		surface.mesh = plane
		surface.position.y = .012
		surface.material_override = material
		art.add_child(surface)
		_fascia()
		return
	var palette:=["b99162","c29a67","bd925d","b58b60","caa775","bf9866","c49f71"]
	var rows:=tiles.y*4
	var cols:=tiles.x
	var row_depth:=extent.y*2/rows
	var part:=extent.x*2/cols
	for z in rows:
		var dz:float=-extent.y+(z+.5)*row_depth
		var shift:=part*.5 if z%2 else 0.0
		var x:float=-extent.x
		for j in range(cols+1):
			var end:float=minf(extent.x,-extent.x+part*(j+1)-shift)
			if end-x<.02:continue
			var hue:String=palette[(z*3+j*5)%palette.size()]
			art.box(Vector3((x+end)*.5,-.025,dz),Vector3(end-x-.012,.07,row_depth-.014),hue)
			x=end
	_fascia()


# Dark edge fascia is below the play surface, not a misleading extra walkable path.
func _fascia() -> void:
	for side in [-1,1]:
		art.box(Vector3(side*(extent.x-.045),-.06,0),Vector3(.09,.12,extent.y*2),"8f6848")
		art.box(Vector3(0,-.06,side*(extent.y-.045)),Vector3(extent.x*2,.12,.09),"8f6848")
