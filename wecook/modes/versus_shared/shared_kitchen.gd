extends "res://kitchen/world/kitchen.gd"

const DuelState := preload("shared_state.gd")
const OwnFlight := preload("shared_flight.gd")
var markers: Array[Label3D] = []
var hazard_markers: Array[Label3D] = []
var hazard_materials: Array[StandardMaterial3D] = []
var hazard_idle_colors: Array[Color] = []
const MarkerFont := preload("res://assets/ui/moon_dock_theme.tres")
var obstacles: Array[StaticBody3D] = []


func _init() -> void:
	flight.free()
	flight = OwnFlight.new()


func _ready() -> void:
	obstacles = [$World/ObstacleWest,$World/ObstacleEast]
	for id in DuelState.SWITCHES:
		var label := _status_marker()
		$World/Stations.get_node("WestSwitch" if id == &"a_switch" else "EastSwitch").add_child(label)
		markers.append(label)
		var hazard := _status_marker()
		obstacles[markers.size()-1].add_child(hazard)
		hazard_markers.append(hazard)
	# Two persistent materials, shared by each team's four floor stripes.
	# Only the visual emphasis changes; the obstacle collision is immediate.
	for side in ["West","East"]:
		var first:=get_node("World/"+side+"HazardStripe0") as MeshInstance3D
		var material:=first.material_override.duplicate() as StandardMaterial3D
		hazard_idle_colors.append(material.albedo_color)
		hazard_materials.append(material)
		for i in 4:
			(get_node("World/"+side+"HazardStripe"+str(i)) as MeshInstance3D).material_override=material
	super._ready()
	# Keep the same kitchen entry, scene fixtures, flight and controls. Only
	# the order ledger and station permissions are duel-specific.
	state = DuelState.new(level_rules)
	duel_state().switch_occupancy=obstacle_blocker
	for station in stations.values():
		state.register_station(station.station_id,station.kind,station.crate_item)
	_bind_sink_pairs()
	state.reset(actor_ids)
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
	var s := duel_state()
	if s == null:
		return false
	for team in [1,2]:
		if s.blocked(team):
			var offset := obstacles[team-1].position-point
			if absf(offset.x)<.85 and absf(offset.z)<.85:
				return true
	return false


# Capsule/sphere against the real oriented box footprint. The rounded
# corner test rejects only intersections plus a small safety buffer.
func _near_obstacle_footprint(team:int, point:Vector3, padding:float)->bool:
	var obstacle:=obstacles[team-1]
	var shape_node:=obstacle.get_node("Collision") as CollisionShape3D
	var half:Vector3=(shape_node.shape as BoxShape3D).size*.5
	var local:=shape_node.to_local(point)
	var outside:=Vector2(maxf(absf(local.x)-half.x,0),maxf(absf(local.z)-half.z,0))
	return outside.length()<=padding

# Return the same protection reason for the actual interaction and the
# live status chip. 0: free, 1: chef, 2: ingredient or plate.
func obstacle_blocker(team:int)->int:
	for cook in cooks.values():
		if _near_obstacle_footprint(team,cook.position,.37):return 1
	for parcel in flight.food.parcels.values():
		if _near_obstacle_footprint(team,parcel.target,.48):return 2
	return 0


# Switch availability and rejection now use the shared hand resolver,
# including this world's actual occupied footprint. This keeps pointer
# focus, touch readiness, contextual hint and authoritative use aligned.
# Read only the existing synchronized switch timers and actual occupied
# footprint. Unlike the world-space signs, this remains visible off screen.
# A host dash can begin one frame before the normal focus refresh.
# Match the actual Use gate immediately on both the host and replica.
func touch_station(actor:int)->StringName:
	if fallen(actor) or cooks[actor].dash_left>0.0:return &""
	return focused.get(actor,&"")


func clash_status(actor:int)->Dictionary:
	var s:=duel_state()
	if s==null or s.phase!=State.Phase.RUNNING:return {"text":"","urgent":false}
	var rival:=3-actor
	var home_id:=DuelState.SWITCHES[actor-1]
	var rival_id:=DuelState.SWITCHES[rival-1]
	var own_timer:float=s.slots[home_id].timer
	var rival_timer:float=s.slots[rival_id].timer
	var cook:=cooks[actor]
	var held:=s.held_item(actor)
	var empty:=held==State.Item.EMPTY
	var target:=touch_station(actor)
	var rushing:bool=cook.dash_left>0.0
	var near_home:=_can_reach(cook,home_id)
	var near_rival:=_can_reach(cook,rival_id)
	# Use resolves a landed owned ingredient before any station. Query
	# that same flight priority only when a switch can actually be reached.
	var ground:=flight.nearby(actor) if empty and (near_home or near_rival) and not rushing else 0
	var own:=tr("Ready")
	if s.blocked(actor):
		var remain:=maxi(1,ceili(own_timer-DuelState.COOLDOWN+DuelState.ACTIVE_FOR))
		if not empty:
			# A matching owned dish still takes the actual bypass. For
			# other food, name a safe stage only if this exact focused
			# owned counter accepts the existing shared hand action.
			if s._team_order(actor,held)>=0:
				own=tr("Serve first %ds")%remain
			else:
				var slot:State.Slot=s.slots.get(target)
				var plan:=Vector3i(State.HandAction.REJECT,0,0)
				if not rushing and slot!=null and slot.kind==State.Kind.COUNTER and target not in DuelState.SWITCHES and _can_reach(cook,target):
					plan=s.resolve_hand_plan(actor,target)
				# A real surface combination completes the dish on the
				# owned counter, leaving the hand free to clear the crate.
				if plan.x==State.HandAction.COMBINE and plan.y==State.FoodOp.COMBINE_SURFACE:
					own=tr("Plate on counter %ds")%remain
				elif plan.x==State.HandAction.SURFACE_PLACE:own=tr("Stage item %ds")%remain
				else:own=tr("Free hands %ds")%remain
		elif near_home:
			if rushing:own=tr("Dash then clear %ds")%remain
			elif ground!=0:own=tr("Pick up item %ds")%remain
			elif target==home_id and s.can_use(actor,home_id):own=tr("Clear %ds")%remain
			else:own=tr("Target switch %ds")%remain
		else:own=tr("Crate %ds")%remain
	elif own_timer>.01:own=tr("Recharge %ds")%ceili(own_timer)
	elif obstacle_blocker(actor)!=0:own=tr("Area busy")
	var other:=tr("Switch ready")
	if s.blocked(rival):other=tr("Crate %ds")%maxi(1,ceili(rival_timer-DuelState.COOLDOWN+DuelState.ACTIVE_FOR))
	elif rival_timer>.01:other=tr("Recharge %ds")%ceili(rival_timer)
	elif obstacle_blocker(rival)!=0:other=tr("Area busy")
	elif not empty:other=tr("Free hands")
	elif near_rival:
		if rushing:other=tr("Wait dash")
		elif ground!=0:other=tr("Pick up item")
		elif target==rival_id and s.can_use(actor,rival_id):other=tr("Place crate")
		else:other=tr("Target switch")
	return {"text":tr("Own: %s")%own+"\n"+tr("Rival: %s")%other,"urgent":s.blocked(actor)}


func refresh_world() -> void:
	super.refresh_world()
	var s := duel_state()
	if s == null or markers.size()!=2:
		return
	for team in [1,2]:
		var active := s.blocked(team) and s.phase == State.Phase.RUNNING
		var obstacle := obstacles[team-1]
		obstacle.visible = active
		if obstacle.collision_layer != int(active):
			obstacle.collision_layer = int(active)
		var timer: float = s.slots[DuelState.SWITCHES[team-1]].timer
		var stripe:=hazard_materials[team-1]
		var busy:=not active and timer<=.01 and s.phase==State.Phase.RUNNING and obstacle_blocker(team)!=0
		if active:
			if not stripe.emission_enabled:
				stripe.emission_enabled=true
				stripe.emission=Color("#ff6f25")
			var pulse:=0.5+0.5*sin(timer*TAU*1.5)
			stripe.albedo_color=hazard_idle_colors[team-1].lerp(Color("#ff5030"),.55+.4*pulse)
			stripe.emission_energy_multiplier=.2+.55*pulse
		else:
			if stripe.emission_enabled:stripe.emission_enabled=false
			var shade:=hazard_idle_colors[team-1].lerp(Color("#ffc353"),.55) if busy else hazard_idle_colors[team-1]
			if stripe.albedo_color!=shade:stripe.albedo_color=shade
		var label := markers[team-1]
		var remaining := maxi(1,ceili(timer-DuelState.COOLDOWN+DuelState.ACTIVE_FOR))
		var status := tr("Crate") if active else (tr("Recharge %ds") % ceili(timer) if timer>0.01 else tr("Area busy") if busy else tr("Ready"))
		var content := "P%d · %s" % [team,status]
		if label.text != content:
			label.text = content
			label.modulate = Color("#ff8069") if active else Color("#f1c865") if timer>0.01 or busy else Color("#a5ffcb")
		var hazard := hazard_markers[team-1]
		hazard.visible = active
		if active:
			var countdown := "%ds" % remaining
			if hazard.text != countdown:
				hazard.text = countdown
				hazard.modulate = Color("#ff8069")
