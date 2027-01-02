extends "res://levels/shared/shift_motion.gd"

# Two independently clocked bridges; no portal, no extra network state.
const WARNING_SECONDS := 3.0
const LANDING_INSET := 0.62
var bridge_signals: Array[Dictionary] = []
var bridges: Array[Piece] = []
var signal_art := Art.new()


func _dress() -> void:
	bridges.assign([$Platform0, $Platform1])
	add_child(signal_art)
	# The mechanism scaffold remains visible when the deck retracts.
	for index in bridges.size():
		var deck: Piece = bridges[index]
		var span := deck.extent.x * 2.0
		var center := deck.position
		for side in [-1, 1]:
			var lip := center + Vector3(side * span * 0.5, 0, 0)
			# Compact stone-and-brass hydraulic cradle below the exposed edge.
			trim.box(lip + Vector3(side*0.13,-0.38,0), Vector3(0.42,0.62,1.70), "4d414b")
			trim.box(lip + Vector3(side*0.14,-0.095,0), Vector3(0.52,0.10,1.73), "9f8260")
			for z in [-0.74, 0.74]:
				var winch := lip + Vector3(side*0.28,-0.18,z)
				trim.box(winch,Vector3(0.28,0.33,0.30),"302c3d")
				trim.ring(winch+Vector3.UP*0.12,0.14,0.04,"d0a76a").rotation.x = PI/2
				# Visible gear teeth and axle on the outside of the bridge channel.
				var wheel := winch + Vector3(0,0.03,signf(z)*0.21)
				trim.ring(wheel,0.24,0.055,"b88b4d").rotation.x = PI/2
				for tooth in range(8):
					var angle := tooth * TAU / 8.0
					var gear := trim.box(wheel+Vector3(cos(angle),sin(angle),0)*0.25, Vector3(0.105,0.075,0.07),"d1a466")
					gear.rotation.z = angle
				trim.beam(winch+Vector3.DOWN*0.12, center+Vector3(0,-0.62,z), 0.08, "9b805a")
			# Four visible landings: metal arrow inlay + readiness beacon.
			var sign_at := lip + Vector3(side*0.38,0.0,0.72)
			trim.box(sign_at+Vector3.UP*0.055,Vector3(0.76,0.11,0.38),"413949")
			var lamp := signal_art.box(sign_at+Vector3.UP*0.13,Vector3(0.64,0.085,0.27),"66efb3",true)
			lamp.material_override = lamp.material_override.duplicate()
			lamp.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			for z in [-0.16,0.16]:
				var beam := trim.box(lip + Vector3(side*0.35,0.052,z),Vector3(0.36,0.025,0.06),"f0dca9",true)
				beam.rotation.y = -side * signf(z) * 0.65
			bridge_signals.append({"deck":deck,"lamp":lamp})
	# Brass line along centre deck and island foundations. These are decoration only.
	for deck in [$Floor0,$Floor1,$Floor2]:
		var span := Vector2(deck.get("tiles")) * 1.18
		for side in [-1,1]:
			trim.box(deck.position + Vector3(0,-0.11,side*(span.y*0.5+0.02)),Vector3(span.x,0.14,0.09),"b19672")
			for i in int(deck.get("tiles").x):
				var at: Vector3 = deck.position+Vector3((i+0.5)*1.18-span.x*0.5,-0.17,side*(span.y*0.5+0.07))
				trim.box(at,Vector3(0.12,0.14,0.15),"e3c38a")
	# Only stationary hydraulic cradles and island trim. Lamps are
	# separate, and the retracting bridge artwork is never batched here.
	preload("res://kitchen/world/static_mesh_batch.gd").batch_region(trim,4.0,3)


func seek(seconds: float) -> void:
	super.seek(seconds)
	for beacon in bridge_signals:
		var deck: Piece = beacon.deck
		var phase := fposmod(seconds + deck.delay, deck.period)
		var open_until: float = deck.get("open_seconds")
		var remaining := bridge_remaining(deck,seconds)
		var warning := phase < open_until and remaining <= WARNING_SECONDS
		var is_open := phase < open_until
		# During the last three open seconds the LED pulses red at 2Hz.
		# Its dark-red and bright-red phases stay distinct even without glow.
		var flash_on := fposmod(remaining, 0.5) >= 0.25
		var color := Color("ff1824") if warning and flash_on else Color("521218") if warning else Color("65e6a9") if is_open else Color("c41e2b")
		var material: StandardMaterial3D = beacon.lamp.material_override
		material.albedo_color = color
		material.emission = color
		material.emission_energy_multiplier = 0.65 if warning and flash_on else 0.0 if warning else 0.25



func _closed_bridge(point: Vector3) -> Piece:
	for deck in bridges:
		if not deck.visible and deck.area().grow(-0.001).has_point(Vector2(point.x,point.z)):
			return deck
	return null


func _landing(deck: Piece, point: Vector3, lane := 0.0) -> Vector3:
	var side := -1.0 if point.x < deck.position.x else 1.0
	return Vector3(deck.position.x + side*(deck.extent.x+LANDING_INSET),0.001,lane)


# Use the normal host-side falling and respawn system. A retracting bridge
# is no longer a safe teleport; grounded ingredients on its deck also splash.
func advance(food: Pass, seconds: float, free: Callable, replica := false) -> void:
	super.advance(food,seconds,free,replica)
	if replica:
		return
	for id in food.parcels.keys():
		var parcel := food.parcels[id]
		if parcel.age >= Pass.TIME and parcel.station.is_empty() and _closed_bridge(parcel.target) != null:
			if not parcel.cookware():
				food.parcels.erase(id)
				room.flight.splashed.emit(parcel.target)


func throw_distance(start: Vector3, direction: Vector3, distance: float) -> float:
	# A straight throw from the marked landing can reach the opposite bank
	# even while its bridge is closed. Other throws retain the global range.
	if absf(direction.x) < 0.97 or absf(direction.z) > 0.11 or absf(start.z) > 0.42:
		return distance
	for deck in bridges:
		var side := -1.0 if start.x < deck.position.x else 1.0
		var lip := deck.position.x + side*deck.extent.x
		if absf(start.x-lip) <= 1.18 and signf(direction.x) == -side:
			var end_x := deck.position.x - side*(deck.extent.x+LANDING_INSET)
			return maxf(distance, (end_x-start.x)/direction.x)
	return distance


func bridge_remaining(deck:Piece,seconds:float)->float:
	var phase:=fposmod(seconds+deck.delay,deck.period)
	var open_until:float=deck.get("open_seconds")
	return open_until-phase if phase<open_until else deck.period-phase
