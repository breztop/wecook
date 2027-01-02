extends "res://levels/shared/shift_motion.gd"

const MineShuttle := preload("res://levels/level_15/mine_shuttle.gd")
const DIVIDERS := [Vector3(-7.08,0,0),Vector3(-2.36,0,0),Vector3(2.36,0,0),Vector3(3.54,0,0),Vector3(7.08,0,0)]
@onready var shuttle:MineShuttle=$MineShuttle
var dock_arrows:Array[Dictionary]=[]
var arrow_art:=Art.new()
var arrow_phase:=Vector3i(-2,0,0)

func _dress()->void:
	for key in [&"oven",&"oven_2"]:
		var station:Node3D=room.get_node("World/Stations/Oven" if key==&"oven" else "World/Stations/Oven2")
		var at:=station.position
		trim.box(at+Vector3(0,-.09,0),Vector3(1.32,.18,1.32),"9a6346")
		for side in [-1,1]:
			trim.box(at+Vector3(side*.58,.22,0),Vector3(.12,.50,1.12),"b27c52")
			trim.box(at+Vector3(side*.58,.51,0),Vector3(.17,.10,1.15),"e0b880")
		trim.lamp(at+Vector3(0,1.3,.36),"ffbd70",2.5).light_energy=.75
	# These occupied worktops are real colliders, not interactive food slots.
	# Remaining decorative worktops preserve the full divider. The west bank
	# now has three interactive counters, including the converted worktop.
	for at in DIVIDERS:
		var body:=StaticBody3D.new()
		add_child(body);body.position=at+Vector3.UP*.43
		var shape:=CollisionShape3D.new();shape.shape=BoxShape3D.new();shape.shape.size=Vector3(1.18,.86,1.18);body.add_child(shape)
		trim.box(at+Vector3.UP*.41,Vector3(1.14,.76,1.14),"855a3b")
		trim.box(at+Vector3.UP*.84,Vector3(1.17,.12,1.17),"ca9555")
		trim.box(at+Vector3.UP*.9,Vector3(1.03,.022,1.03),"d4a467")
		for x in [-.44,.44]:
			trim.box(at+Vector3(x,.36,.50),Vector3(.11,.66,.09),"be9059")
		trim.prop(preload("res://assets/map/LS_PROP_CRATE.glb"),at+Vector3(0,1.12,0),.43)
	# Region-specific visual underlays, safe clear access at docking positions.
	for deck in [$Floor0,$Floor1,$Floor6,$Floor7]:
		var span:=Vector2(deck.get("tiles"))*1.18
		for side in [-1,1]:
			trim.box(deck.position+Vector3(0,-.12,side*span.y*.5),Vector3(span.x,.12,.09),"a66e48")
	# Flush lane chevrons at all four actual boarding lips. Only the
	# illuminated dock suggests boarding; collision remains unchanged.
	add_child(arrow_art)
	for dock in [0,1]:
		var z:float=-2.95 if dock==0 else 2.95
		var multimesh:=MultiMesh.new()
		multimesh.transform_format=MultiMesh.TRANSFORM_3D
		multimesh.mesh=BoxMesh.new()
		multimesh.instance_count=4
		var index:=0
		for side in [-1.0,1.0]:
			var at:=Vector3(side*2.12,.029,z)
			trim.box(at,Vector3(.60,.028,.82),"60443a")
			for wing in [-1.0,1.0]:
				var basis:=Basis(Vector3.UP,-side*wing*.65).scaled_local(Vector3(.42,.013,.095))
				multimesh.set_instance_transform(index,Transform3D(basis,at+Vector3(side*.09,.022,wing*.19)))
				index+=1
		var arrows:=MultiMeshInstance3D.new()
		arrows.multimesh=multimesh
		arrows.material_override=arrow_art.paint("62bf92",true).duplicate()
		arrows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arrow_art.add_child(arrows)
		dock_arrows.append({"dock":dock,"arrows":[arrows]})
	trim.batch_details(6.0)

func reset(duo:bool)->void:
	super.reset(duo)
	$WestRim.set_blocked(duo)
	$EastRim.set_blocked(duo)

func seek(seconds:float)->void:
	super.seek(seconds)
	var status:=shuttle.timeline(seconds)
	var warning:=shuttle.warning_active(status)
	var lit:=shuttle.warning_lit(status)
	var phase:=Vector3i(int(status.dock) if status.stopped else -1,int(warning),int(lit))
	if phase==arrow_phase:return
	arrow_phase=phase
	for entry in dock_arrows:
		var open:bool=status.stopped and status.dock==entry.dock
		var color:=shuttle.SIGNAL_READY if open else shuttle.SIGNAL_CLOSED
		if open and warning:color=shuttle.SIGNAL_RED if lit else shuttle.SIGNAL_DARK
		for arrow in entry.arrows:
			var mat:StandardMaterial3D=arrow.material_override
			mat.albedo_color=color
			mat.emission=color
			mat.emission_enabled=open and (not warning or lit)
			mat.emission_energy_multiplier=.6

func landing_risk(point:Vector3,station:StringName)->bool:
	if station!=&"":return false
	# Static supported banks are safe even while the cart is travelling.
	var floor_piece:=support(point)
	if floor_piece!=null and floor_piece!=shuttle:return false
	# Predict support at actual flight arrival using the same dock timetable.
	# Never imply that a travelling cart can catch food.
	var arrival:=shuttle.timeline(clock+Pass.TIME)
	if not arrival.stopped:return true
	var center:=shuttle.home+shuttle.travel*float(arrival.offset)
	var d:Vector3=(point-center).abs()
	return d.x>=shuttle.extent.x or d.z>=shuttle.extent.y

func landing_warning()->String:
	return tr("May land in ravine")

func support(point:Vector3)->Piece:
	for wall in DIVIDERS:
		var delta:Vector3=(point-wall).abs()
		if maxf(delta.x,delta.z)<.59:return null
	var deck:=super.support(point)
	if deck==shuttle and not shuttle.docked_at(clock):
		return null
	return deck

func carry(cook:CharacterBody3D,before:Vector3,delta:float,can_fall:=false)->bool:
	# No hitchhiking on a departing cart. A chef who has stepped all the
	# way onto the bank before zero is safe; anyone still on it falls.
	var previous:=support(before)
	var next:=support(cook.position)
	if (next==shuttle or (previous==shuttle and next==null)) and not shuttle.docked_at(clock+delta):
		if can_fall:
			return true
		# Replica prediction only: wait for the normal host recovery snapshot.
		cook.position=before
		cook.velocity=Vector3.ZERO
		return false
	if previous==shuttle and next!=shuttle and next!=null:
		# Physical steps onto a bank are continuous and do not inherit the
		# departing cart's displacement.
		return super.carry(cook,before,delta,can_fall)
	return super.carry(cook,before,delta,can_fall)

func advance(food:Pass,seconds:float,free:Callable,replica:=false)->void:
	# Grounded raw/chopped ingredients left on the departing cart fall
	# with it. Do not manufacture phantom stations or change parcel schema.
	if not replica and shuttle.docked_at(clock) and seconds-clock>=float(shuttle.timeline(clock).remaining):
		for id in food.parcels.keys():
			var parcel:=food.parcels[id]
			if parcel.age>=Pass.TIME and support(parcel.target)==shuttle and not parcel.cookware():
				food.parcels.erase(id)
				room.flight.splashed.emit(parcel.target)
	super.advance(food,seconds,free,replica)
