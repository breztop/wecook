extends "res://kitchen/world/kitchen.gd"

const DuelState := preload("shared_state.gd")
const OwnFlight := preload("shared_flight.gd")
const Layout := preload("res://kitchen/layout/layout_core.gd")
const Counter := preload("res://kitchen/components/counter.tscn")
const Crate := preload("res://assets/shared/table_decor/cargo_crate_prop.tscn")
const MarkerFont := preload("res://assets/ui/moon_dock_theme.tres")
const PITCH := 1.18
const CRATE_SIZE := Vector3(1.16,1.18,1.16)
const REMOTE := Vector3(0,-50,0)
var obstacles: Array[Station] = []
var markers: Array[Label3D] = []
var hazard_markers: Array[Label3D] = []
var goods: Array[Node3D] = []
var held_visuals: Array[Node3D] = []
var health: Array[Sprite3D] = []
var health_textures: Array[ImageTexture] = []
var placement_previews: Array[MeshInstance3D] = []
var fixed_cells: Dictionary = {}
var placement_query: PhysicsShapeQueryParameters3D


func _init() -> void:
	flight.free()
	flight = OwnFlight.new()


func _proxy(id: StringName, barrier: bool) -> Station:
	var node := Counter.instantiate() as Station
	node.station_id=id
	node.position=REMOTE
	node.visible=false
	node.collision_layer=0
	node.collision_mask=0
	node.reach_size=Vector2(CRATE_SIZE.x,CRATE_SIZE.z)
	node.get_node("Visual").hide()
	if barrier:
		var shape := BoxShape3D.new()
		shape.size=CRATE_SIZE
		node.get_node("Collision").shape=shape
		node.get_node("Collision").position.y=CRATE_SIZE.y*.5
		var crate:=Crate.instantiate() as Node3D
		crate.scale=Vector3(1.07,1.36,1.07)
		node.add_child(crate)
	$World/Stations.add_child(node)
	return node


func _ready() -> void:
	placement_query=PhysicsShapeQueryParameters3D.new()
	var box:=BoxShape3D.new()
	box.size=CRATE_SIZE
	placement_query.shape=box
	placement_query.collision_mask=3
	for units in 11:
		var img:=Image.create_empty(144,20,false,Image.FORMAT_RGBA8)
		img.fill(Color("#273941"))
		img.fill_rect(Rect2i(2,2,140,16),Color("#80433b"))
		if units>0:img.fill_rect(Rect2i(2,2,roundi(140*units/10.0),16),Color("#ffcf82"))
		health_textures.append(ImageTexture.create_from_image(img))
	for id in DuelState.BARRIERS:
		var node:=_proxy(id,true)
		obstacles.append(node)
		var marker:=_status_marker()
		marker.position.y=2.55
		node.add_child(marker)
		hazard_markers.append(marker)
		var bar:=Sprite3D.new()
		bar.position.y=2.05
		bar.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		bar.no_depth_test=true
		bar.pixel_size=.01
		bar.texture=health_textures[10]
		node.add_child(bar)
		health.append(bar)
	for id in DuelState.PLACEMENTS:_proxy(id,false)
	for team in [1,2]:
		var preview:=MeshInstance3D.new()
		var mesh:=BoxMesh.new()
		mesh.size=Vector3(CRATE_SIZE.x,.035,CRATE_SIZE.z)
		preview.mesh=mesh
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(.24,.88,.62,.55)
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		preview.material_override=mat
		$World.add_child(preview)
		preview.hide()
		placement_previews.append(preview)
		var factory: Node3D = $World/Stations.get_node("WestFactory" if team==1 else "EastFactory")
		var marker:=_status_marker()
		factory.add_child(marker)
		markers.append(marker)
		var stock:=Crate.instantiate() as Node3D
		stock.position.y=.90
		stock.scale=Vector3.ONE*.65
		factory.add_child(stock)
		goods.append(stock)
	super._ready()
	state = DuelState.new(level_rules)
	duel_state().placement=placement_cell
	for station in stations.values():
		state.register_station(station.station_id,station.kind,station.crate_item)
		if station.station_id not in DuelState.BARRIERS and station.station_id not in DuelState.PLACEMENTS:
			fixed_cells[Layout.grid(station.position,PITCH)]=true
	_bind_sink_pairs()
	state.reset(actor_ids)
	for team in [1,2]:
		var visual:=Crate.instantiate() as Node3D
		visual.scale=Vector3(.62,.70,.62)
		visual.position=Vector3(0,.95,.58)
		cooks[team].get_node("Avatar").add_child(visual)
		held_visuals.append(visual)
	refresh_world()


func _status_marker() -> Label3D:
	var label := Label3D.new()
	label.position.y = 1.75
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font = MarkerFont.default_font
	label.pixel_size = .012
	label.font_size = 36
	label.outline_size = 10
	return label


func duel_state() -> DuelState:
	return state as DuelState


func obstacle_at(point: Vector3) -> bool:
	var s:=duel_state()
	if s==null:return false
	for i in DuelState.BARRIERS.size():
		if s.lifetimes[i]>0:
			var at:=Layout.world(s.positions[i],PITCH)
			if absf(at.x-point.x)<CRATE_SIZE.x*.5+.31 and absf(at.z-point.z)<CRATE_SIZE.z*.5+.31:return true
	return false


# Snap ahead of the actor to the kitchen's original square grid. Reuse
# LayoutCore occupancy policy and validate the real physics footprint.
func placement_cell(actor: int) -> Variant:
	if not cooks.has(actor):return null
	var cook:=cooks[actor]
	var cell:=Layout.grid(cook.position+cook.facing*1.48,PITCH)
	if abs(cell.x)<3:return null
	var at:=Layout.world(cell,PITCH)
	if fixed_cells.has(cell):return null
	var taken:={}
	var s:=duel_state()
	for i in DuelState.BARRIERS.size():
		if s.lifetimes[i]>0:taken[s.positions[i]]=true
	var people:=[]
	for chef in cooks.values():
		people.append(Layout.grid(chef.position,PITCH))
	if not Layout.fits([cell],taken,Rect2i(-11,-4,23,9),[],people):return null
	# Check offset physical bodies, not only their snapped cell.
	placement_query.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*(CRATE_SIZE.y*.5+.06))
	if not get_world_3d().direct_space_state.intersect_shape(placement_query,1).is_empty():return null
	for parcel in flight.food.parcels.values():
		if absf(parcel.target.x-at.x)<CRATE_SIZE.x*.5+.28 and absf(parcel.target.z-at.z)<CRATE_SIZE.z*.5+.28:return null
	# The placing actor must stand on a reachable face. Hence any placed
	# barrier has at least one clearable approach, even in a tight aisle.
	if not Target.reachable(at-cook.position,REACH+.76):return null
	return cell


func _can_reach(cook: Cook, id: StringName) -> bool:
	var s:=duel_state()
	if s!=null:
		if id in DuelState.PLACEMENTS:return id==DuelState.PLACEMENTS[cook.cook_number-1] and s.carrying(cook.cook_number) and placement_cell(cook.cook_number)!=null
		if id in DuelState.BARRIERS and s.lifetimes[DuelState.BARRIERS.find(id)]<=0:return false
	return super._can_reach(cook,id)


func target_for(cook: Cook) -> StringName:
	var s:=duel_state()
	if s!=null and s.carrying(cook.cook_number):
		if fallen(cook.cook_number) or cook.dash_left>0:return &""
		var cell:Variant=placement_cell(cook.cook_number)
		var id:=DuelState.PLACEMENTS[cook.cook_number-1]
		stations[id].position=Layout.world(cell,PITCH) if cell!=null else REMOTE
		return id
	for id in DuelState.PLACEMENTS:
		if stations.has(id):stations[id].position=REMOTE
	return super.target_for(cook)


func try_interact_result(actor_id:int, id:StringName) -> UseResult:
	if actor_id in actor_ids and id in DuelState.PLACEMENTS:
		var cell:Variant=placement_cell(actor_id)
		if cell!=null:stations[id].position=Layout.world(cell,PITCH)
	var result:=super.try_interact_result(actor_id,id)
	if result==UseResult.APPLIED:_sync_barriers()
	return result


func touch_station(actor:int)->StringName:
	if fallen(actor) or cooks[actor].dash_left>0.0:return &""
	return focused.get(actor,&"")


# Both LAN and split-screen consume the same mode extension to the shared
# HUD. A non-food crate never masquerades as an edible item/icon.
func decorate_hud(view,actor:int) -> bool:
	if not duel_state().carrying(actor):return false
	var i:=actor-1
	if i>=view.held.size():return false
	view.held[i]=tr("Crate")
	view.ingredients[i]=[]
	view.icons[i]=null
	view.preview_icons[i]=false
	view.hints[i]=tr("Place crate") if placement_cell(actor)!=null else tr("Choose a free floor tile")
	return true


func clash_status(actor:int)->Dictionary:
	var s:=duel_state()
	if s==null or s.phase!=State.Phase.RUNNING:return {"text":"","urgent":false}
	var timer:=s.slots[DuelState.FACTORIES[actor-1]].timer
	var empty:=s.held_item(actor)==State.Item.EMPTY and not s.carrying(actor)
	var own:=tr("Take crate" if empty else "Crate ready") if timer<=.01 else tr("Factory %ds")%ceili(timer)
	var target:=touch_station(actor)
	var status:=tr("Place crate") if s.carrying(actor) and placement_cell(actor)!=null else tr("Choose a free floor tile") if s.carrying(actor) else tr(s.action_hint(actor,target)) if target in DuelState.BARRIERS or target in DuelState.FACTORIES and (not empty or target!=DuelState.FACTORIES[actor-1]) else tr("Carry and place obstacles")
	if not s.carrying(actor) and target in DuelState.FACTORIES and target!=DuelState.FACTORIES[actor-1]:
		own="P%d · %s"%[actor,own]
		status="P%d · %s"%[DuelState.team_of(target),status]
	return {"text":own+"\n"+status,"urgent":s.carrying(actor)}


func _sync_barriers() -> void:
	var s:=duel_state()
	if s==null or obstacles.size()!=DuelState.BARRIERS.size():return
	for i in obstacles.size():
		var active:=s.lifetimes[i]>0 and s.phase==State.Phase.RUNNING
		var node:=obstacles[i]
		node.position=Layout.world(s.positions[i],PITCH) if active else REMOTE
		node.visible=active
		node.collision_layer=int(active)
		hazard_markers[i].visible=active
		health[i].visible=active
		if active:
			hazard_markers[i].text="%ds"%ceili(s.lifetimes[i])
			hazard_markers[i].modulate=Color("#ff8069")
			var filled:=clampi(ceili(10*(1.0-s.slots[DuelState.BARRIERS[i]].timer/DuelState.CLEAR_TIME)),0,10)
			health[i].texture=health_textures[filled]


func advance_work(delta:float, holds:Dictionary[int,StringName]) -> void:
	super.advance_work(delta,holds)
	# Remove expired/cleared lock before the pooled station ID can be reused
	# by a later reliable press, including on the authoritative LAN replica.
	var s:=duel_state()
	for actor in holds.keys():
		var id:=holds[actor]
		if id in DuelState.BARRIERS and s.lifetimes[DuelState.BARRIERS.find(id)]<=0:
			holds.erase(actor)
			focused.erase(actor)
			workers &= ~actor
	_sync_barriers()


func refresh_world() -> void:
	super.refresh_world()
	var s:=duel_state()
	if s==null:return
	_sync_barriers()
	for team in [1,2]:
		var timer:float=s.slots[DuelState.FACTORIES[team-1]].timer
		markers[team-1].text="P%d · %s"%[team,tr("Take crate") if timer<=.01 else tr("Factory %ds")%ceili(timer)]
		markers[team-1].modulate=Color("#a5ffcb") if timer<=.01 else Color("#f1c865")
		goods[team-1].visible=timer<=.01 and s.phase==State.Phase.RUNNING
		if held_visuals.size()==2:
			held_visuals[team-1].visible=s.carrying(team) and s.phase==State.Phase.RUNNING
			var cell:Variant=placement_cell(team) if s.carrying(team) and s.phase==State.Phase.RUNNING else null
			placement_previews[team-1].visible=cell!=null
			if cell!=null:placement_previews[team-1].position=Layout.world(cell,PITCH)+Vector3.UP*.04
