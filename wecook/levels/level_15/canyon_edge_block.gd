extends Node3D

# The solo-only bypass is replaced by this non-walkable cliff face in co-op.
# The decorative rocks are never a motion Piece or throwable landing area.
const Art := preload("res://kitchen/world/stage_art.gd")
const ROCK := preload("res://assets/map/LS_ROCK.glb")

func _ready()->void:
	var art:=Art.new()
	add_child(art)
	# Tall reddish sandstone and uneven crags, rather than pavement or a
	# second corridor. All base surfaces are below the dock floor.
	for i in 8:
		var z:float=(i-3.5)*1.10
		var broad:=art.prop(ROCK,Vector3(-.14,-.12,z),1.46+.19*cos(i*1.8),.44*i)
		broad.scale.y*=1.25+.22*sin(i*2.1)
		var peak:=art.prop(ROCK,Vector3(-.17,.53,z+.16*cos(i)),1.22+.17*sin(i*2.3),.63*i)
		peak.scale.y*=1.5+.25*cos(i*2.0)
		_recolor(broad,Color("98674f"))
		_recolor(peak,Color("bd926b"))
	# A visibly impassable eroded central outcrop extends above the divider.
	var core:=art.prop(ROCK,Vector3(-.07,.70,0),1.67,.84)
	core.scale.y*=1.6
	_recolor(core,Color("ad7d60"))
	set_blocked(true)

func _recolor(rock:Node3D,tint:Color)->void:
	for mesh in rock.find_children("*","MeshInstance3D",true,false):
		for n in mesh.mesh.get_surface_count():
			var source:Material=mesh.get_active_material(n)
			if source is StandardMaterial3D:
				var mat:StandardMaterial3D=source.duplicate()
				mat.albedo_color*=tint
				mat.roughness=.94
				mesh.set_surface_override_material(n,mat)

func set_blocked(blocked:bool)->void:
	visible=blocked
	$Barrier.collision_layer=1 if blocked else 0
