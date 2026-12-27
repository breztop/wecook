extends "res://levels/shared/shift_motion.gd"

const MineShuttle := preload("res://levels/level_15/mine_shuttle.gd")
const DIVIDERS := [Vector3(-7.08,0,0),Vector3(-2.36,0,0),Vector3(2.36,0,0),Vector3(3.54,0,0),Vector3(7.08,0,0)]
@onready var shuttle:MineShuttle=$MineShuttle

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
	trim.batch_details(6.0)

func reset(duo:bool)->void:
	super.reset(duo)
	$WestRim.set_blocked(duo)
	$EastRim.set_blocked(duo)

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
	if next==shuttle and not shuttle.docked_at(clock+delta):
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
