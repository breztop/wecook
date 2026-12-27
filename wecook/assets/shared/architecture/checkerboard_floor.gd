@tool
extends Node3D
## Visual-only floor covering. Collision and any walkable region belong to
## the owning kitchen; this component does not create them.
@export var columns:int=1:
	set(value):
		columns=maxi(value,1);_schedule()
@export var rows:int=1:
	set(value):
		rows=maxi(value,1);_schedule()
@export var first_center:=Vector3(0,-.056,0):
	set(value):
		first_center=value;_schedule()
@export var spacing:=1.18:
	set(value):
		spacing=value;_schedule()
@export var tile_scale:=Vector3.ONE:
	set(value):
		tile_scale=value;_schedule()
@export var tile_mesh:Mesh:
	set(value):
		tile_mesh=value;_schedule()
@export var even_material:Material:
	set(value):
		even_material=value;_schedule()
@export var odd_material:Material:
	set(value):
		odd_material=value;_schedule()
var pending:=false
func _ready()->void:
	rebuild_checkerboard()
func _schedule()->void:
	if not is_node_ready() or pending:return
	pending=true
	rebuild_checkerboard.call_deferred()
func rebuild_checkerboard()->void:
	pending=false
	for child in get_children():
		if child.has_meta("checkerboard_tile"):
			remove_child(child);child.queue_free()
	if tile_mesh==null:return
	for z in rows:
		for x in columns:
			var tile:=MeshInstance3D.new()
			tile.name="Tile_%d_%d"%[z,x]
			tile.position=Vector3(snappedf(first_center.x+x*spacing,.0001),first_center.y,snappedf(first_center.z+z*spacing,.0001))
			tile.scale=tile_scale
			tile.mesh=tile_mesh
			tile.material_override=even_material if (x+z)%2==0 else odd_material
			tile.set_meta("checkerboard_tile",true)
			add_child(tile)
