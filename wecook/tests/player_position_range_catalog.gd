extends SceneTree
## Early content gate. Authored initial bounds/portals/spawns and standard
## deck travel envelopes aren't a substitute for real dynamic LAN routes.
const Player := preload("res://network/player_sync.gd")
const Catalog := preload("res://levels/catalog.gd")
const Arena := preload("res://modes/versus/arena_catalog.gd")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Motion := preload("res://kitchen/world/room_motion.gd")
const Piece := preload("res://kitchen/world/motion_piece.gd")
const Deck := preload("res://kitchen/world/campaign_deck.gd")
var checks:=0
var failures:=0
var greatest:=0.0
var greatest_path:=""
var wide:Array[String]=[]
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func limit(a:Vector2,label:String)->void:
	var high:=maxf(absf(a.x),absf(a.y))
	if high>greatest:greatest=high;greatest_path=label
	check(high<=Player.POSITION_HALF_RANGE,"declared position exceeds network range: "+label+" "+str(a))
func prop(state:SceneState,i:int,key:StringName,fallback:Variant=null)->Variant:
	for j in state.get_node_property_count(i):
		if state.get_node_property_name(i,j)==key:return state.get_node_property_value(i,j)
	return fallback

func extends_script(script:Script,target:Script)->bool:
	while script!=null:
		if script==target:return true
		script=script.get_base_script()
	return false

func authored_pos(state:SceneState,i:int)->Vector3:
	var transform=prop(state,i,&"transform")
	if transform is Transform3D:return transform.origin
	return prop(state,i,&"position",Vector3.ZERO)

func script_value(script:Script,key:StringName,fallback:Variant)->Variant:
	var value=script.get_property_default_value(key)
	return fallback if value==null else value

func examine(path:String)->void:
	# Load real SceneState (including scripts), without instantiating unready
	# Nodes that own renderer handles only attached during _ready.
	var scene:=load(path) as PackedScene
	check(scene!=null,"scene exists "+path)
	if scene==null:return
	var state:=scene.get_state()
	var bounds:Vector2=prop(state,0,&"bounds",script_value(Kitchen,&"bounds",Vector2(7.2,4.1)))
	limit(bounds,path+" bounds")
	if maxf(absf(bounds.x),absf(bounds.y))>16:wide.append(path)
	for i in state.get_node_count():
		var node_path:=String(state.get_node_path(i)).trim_prefix("./")
		var pos:=authored_pos(state,i)
		if node_path.begins_with("World/Spawn"):
			limit(Vector2(pos.x,pos.z),path+" "+node_path)
		if node_path=="World/Motion":
			for portal in prop(state,i,&"portals",PackedVector3Array()):
				limit(Vector2(portal.x,portal.z),path+" portal")
		if not node_path.begins_with("World/Motion/"):continue
		var script:Script=prop(state,i,&"script")
		if script==null or not extends_script(script,Piece):continue
		if int(prop(state,i,&"mode",script_value(script,&"mode",Piece.Mode.DECK)))!=Piece.Mode.DECK:continue
		var ext:Vector2=prop(state,i,&"extent",Vector2.ZERO)
		if extends_script(script,Deck):
			ext=Vector2(prop(state,i,&"tiles",script_value(script,&"tiles",Vector2i(5,9))))*Deck.PITCH*.5
		var travel:Vector3=prop(state,i,&"travel",Vector3.ZERO)
		var loop_depth:=float(prop(state,i,&"loop_depth",0.0))
		var lo:=Vector2(minf(pos.x,pos.x+travel.x),minf(pos.z,pos.z+travel.z)-absf(loop_depth))-ext
		var hi:=Vector2(maxf(pos.x,pos.x+travel.x),maxf(pos.z,pos.z+travel.z)+absf(loop_depth))+ext
		limit(lo,path+" authored deck low "+node_path);limit(hi,path+" authored deck high "+node_path)
func _initialize()->void:
	run.call_deferred()
func run()->void:
	for i in Catalog.NAMES.size():examine(Catalog.folder(i)+"kitchen.tscn")
	for path in Arena.SCENES:examine(path)
	print("POSITION CATALOG worlds=",Catalog.NAMES.size()," arenas=",Arena.SCENES.size()," max_abs=",greatest," at=",greatest_path," old_bounds_over16=",wide," checks=",checks," failures=",failures)
	quit(int(failures>0))
