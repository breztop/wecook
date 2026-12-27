extends "res://levels/shared/chapter_deck.gd"

# Deterministic random dwell variation using the existing synchronized shift
# clock. Same schedule on all clients, without new network fields.
const TRAVEL_SECONDS := 3.0
# Each departure travels into its own off-board mine mouth, then the
# next arrival emerges from the opposite mouth. Transfer between the
# two concealed mines never takes place on the playable floor.
const OUTSIDE_DISTANCE := 7.8
const SCHEDULE_SEED := 15082026
# The dock warns for precisely the final three seconds; six visible flashes.
const WARNING_SECONDS := 3.0
const WARNING_PERIOD := .5
const SIGNAL_RED := Color("ff281e")
const SIGNAL_DARK := Color("70211d")
const SIGNAL_READY := Color("62bf92")
const SIGNAL_CLOSED := Color("4d322a")
var dwell:Array[float]=[]
var total:=0.0
var tracks:=Art.new()
var gates:Array[Node3D]=[]
var lamps:Array[Dictionary]=[]
var _signal_state := Vector3i(-2, 0, 0)

func _ready()->void:
	var rng:=RandomNumberGenerator.new();rng.seed=SCHEDULE_SEED
	for i in 96:
		var seconds:=float(rng.randi_range(8,15))
		dwell.append(seconds);total+=seconds+TRAVEL_SECONDS
	super._ready()
	for child in art.get_children():child.free()
	# An open, riveted ore wagon: recessed timber deck, flanged wheels,
	# axles, brake gear, iron underframe and low wagon cheeks. Boarding
	# ends are intentionally clear when docked.
	var iron:="473c3a"
	var rust:="a64832"
	art.box(Vector3(0,-.22,0),Vector3(extent.x*2,.40,extent.y*2),iron)
	art.box(Vector3(0,-.42,0),Vector3(2.97,.16,1.74),"352b2a")
	for i in tiles.x*5:
		var x:float=-extent.x+(i+.5)*extent.x*2/(tiles.x*5)
		art.box(Vector3(x,-.035,0),Vector3(extent.x*2/(tiles.x*5)-.026,.10,extent.y*2),["c69564","b68553","bf925d"][i%3])
		for z in [-.96,.96]:
			art.orb(Vector3(x,.023,z),Vector3(.045,.024,.045),"59483c")
	for z in [-extent.y+.05,extent.y-.05]:
		# Thick inclined wagon sheets with iron angle frame and rivets.
		art.box(Vector3(0,.27,z),Vector3(extent.x*2,.54,.15),rust)
		art.box(Vector3(0,.56,z),Vector3(extent.x*2,.12,.21),iron)
		art.box(Vector3(0,-.105,z),Vector3(extent.x*2,.12,.16),iron)
		for x in [-1.47,-.74,0.,.74,1.47]:
			art.box(Vector3(x,.27,z),Vector3(.10,.54,.19),"684c3a")
			art.orb(Vector3(x,.475,z+signf(z)*.102),Vector3(.075,.075,.035),"dec296")
			art.orb(Vector3(x,.083,z+signf(z)*.102),Vector3(.075,.075,.035),"dec296")
		# Low solid end beam and visible draw coupling outside the deck.
		art.box(Vector3(0,-.285,z+signf(z)*.09),Vector3(2.83,.22,.13),"392e2b")
		art.beam(Vector3(0,-.30,z),Vector3(0,-.30,z+signf(z)*.32),.13,"6b4b3c")
		art.ring(Vector3(0,-.30,z+signf(z)*.38),.11,.035,"6b4b3c").rotation.x=PI/2
	for z in [-.72,.72]:
		art.beam(Vector3(-1.30,-.30,z),Vector3(1.30,-.30,z),.12,"332d2a")
		for x in [-1.32,1.32]:
			var wheel:=CylinderMesh.new()
			wheel.top_radius=.36;wheel.bottom_radius=.36;wheel.height=.17;wheel.radial_segments=24
			art.shape(wheel,Vector3(x,-.29,z),"403833").rotation.z=PI/2
			var outer:float=x+signf(x)*.09
			art.ring(Vector3(outer,-.29,z),.32,.06,"292725").rotation.z=PI/2
			art.ring(Vector3(outer+signf(x)*.015,-.29,z),.205,.024,"b18a61").rotation.z=PI/2
			art.orb(Vector3(outer+signf(x)*.035,-.29,z),Vector3(.09,.15,.15),"c39766")
			for j in 5:
				var angle:float=TAU*j/5
				art.beam(Vector3(outer,-.29,z),Vector3(outer,-.29+cos(angle)*.22,z+sin(angle)*.22),.035,"987456")
	for side in [-1,1]:
		# Checker safety threshold; traveling gate is a visual warning,
		# floor collision and support are independently disabled in seek().
		var gate:=Art.new();art.add_child(gate);gate.position.x=side*(extent.x-.055)
		for z in [-.98,.98]:gate.box(Vector3(0,.42,z),Vector3(.12,.83,.12),iron)
		gate.box(Vector3(0,.61,0),Vector3(.12,.16,2.03),"bc6249")
		for i in 6:gate.box(Vector3(-side*.066,.62,(i-2.5)*.32),Vector3(.018,.13,.15),"efbf77")
		gates.append(gate)
		art.box(Vector3(side*(extent.x-.15),.035,0),Vector3(.26,.035,1.38),"eabc73")
		for i in 5:
			art.box(Vector3(side*(extent.x-.15),.057,(i-2)*.27),Vector3(.26,.014,.12),"53483a")

func timeline(seconds:float)->Dictionary:
	var t:=fposmod(maxf(seconds,0),total)
	for i in dwell.size():
		var north:=i%2==0
		if t<dwell[i]:
			return {"dock":0 if north else 1,"stopped":true,"remaining":dwell[i]-t,"span":dwell[i],"offset":0.0 if north else 1.0,"index":i,"leg":"dock"}
		t-=dwell[i]
		if t<TRAVEL_SECONDS:
			var departing:=t<TRAVEL_SECONDS*.5
			var leg_t:=fposmod(t,TRAVEL_SECONDS*.5)/(TRAVEL_SECONDS*.5)
			var factor:=smoothstep(0.0,1.0,leg_t) if departing else 1.0-smoothstep(0.0,1.0,leg_t)
			var at_north:=north if departing else not north
			var outside:=OUTSIDE_DISTANCE/travel.z*factor
			return {"dock":0 if at_north else 1,"stopped":false,"remaining":TRAVEL_SECONDS-t,"span":TRAVEL_SECONDS,"offset":-outside if at_north else 1.0+outside,"index":i,"leg":"departure" if departing else "arrival"}
		t-=TRAVEL_SECONDS
	return {"dock":0,"stopped":true,"remaining":dwell[0],"span":dwell[0],"offset":0.0,"index":0,"leg":"dock"}

func offset(seconds:float)->Vector3:
	return travel*float(timeline(seconds).offset)

func docked_at(seconds:float)->bool:
	return bool(timeline(seconds).stopped)

func bind(stations:Dictionary)->void:
	super.bind(stations)
	add_child(tracks)
	# Rails run vertically along the canyon, open trestles beneath the cart.
	var length:=travel.z+OUTSIDE_DISTANCE*2.0+2.36
	for x in [-1.32,1.32]:
		tracks.box(Vector3(x,-.48,travel.z*.5),Vector3(.12,.13,length),"4d3931")
		tracks.box(Vector3(x,-.39,travel.z*.5),Vector3(.065,.04,length),"b9a58b")
		tracks.beam(Vector3(x,-.9,-1.1),Vector3(x,-2.3,travel.z*.5),.15,"79563f")
		tracks.beam(Vector3(x,-2.3,travel.z*.5),Vector3(x,-.9,travel.z+1.1),.15,"79563f")
		for z in [0.4,travel.z*.5,travel.z-.4]:
			tracks.box(Vector3(x,-1.58,z),Vector3(.22,1.75,.24),"8f694a")
	for i in 32:
		var z:float=travel.z*.5-length*.5+(i+.5)*length/32
		tracks.box(Vector3(0,-.53,z),Vector3(3.05,.13,.16),"6c4e39")
	for z in [-6.1,-4.4,-2.4,travel.z+2.4,travel.z+4.4,travel.z+6.1]:
		for x in [-1.32,1.32]:
			tracks.box(Vector3(x,-1.55,z),Vector3(.19,1.9,.22),"8c6549")
		tracks.beam(Vector3(-1.32,-.7,z),Vector3(1.32,-2.3,z),.13,"75543b")
		tracks.beam(Vector3(1.32,-.7,z),Vector3(-1.32,-2.3,z),.13,"75543b")
	for end in [0,1]:
		for side in [-1,1]:
			var at:=Vector3(side*(extent.x+.35),.12,travel.z*end-.82)
			tracks.box(at,Vector3(.32,.34,.35),"684837")
			tracks.box(at+Vector3.UP*.17,Vector3(.36,.13,.36),"302825")
			var bulb:=tracks.orb(at+Vector3.UP*.37,Vector3(.34,.32,.34),"70211d",true)
			bulb.material_override=bulb.material_override.duplicate()
			tracks.box(at+Vector3.UP*.53,Vector3(.29,.07,.29),"493b31")
			var light:=tracks.lamp(at+Vector3.UP*.38,"ff281e",1.65)
			light.light_energy=0.0
			lamps.append({"lamp":bulb,"light":light,"dock":end})
	# Gates are separate scripted children. The car moves as one piece,
	# while the rails need shorter batches for camera culling.
	art.batch_details(0.0)
	tracks.batch_details(6.0)

static func warning_active(status:Dictionary)->bool:
	return bool(status.stopped) and float(status.remaining)<=WARNING_SECONDS

static func warning_lit(status:Dictionary)->bool:
	if not warning_active(status):
		return false
	var elapsed:=WARNING_SECONDS-float(status.remaining)
	return fposmod(elapsed,WARNING_PERIOD)<WARNING_PERIOD*.5

func seek(seconds:float)->void:
	super.seek(seconds)
	tracks.position=home-position
	var status:=timeline(seconds)
	$Floor.collision_layer=1 if bool(status.stopped) else 0
	for gate in gates:gate.visible=not bool(status.stopped)
	var warning:=warning_active(status)
	var lit:=warning_lit(status)
	var signal_state := Vector3i(int(status.dock) if status.stopped else -1, int(warning), int(lit))
	if signal_state == _signal_state:
		return
	_signal_state = signal_state
	for entry in lamps:
		var dock_open:=bool(status.stopped) and int(status.dock)==int(entry.dock)
		var mat:StandardMaterial3D=entry.lamp.material_override
		var light:OmniLight3D=entry.light
		if dock_open and warning:
			mat.albedo_color=SIGNAL_RED if lit else SIGNAL_DARK
			mat.emission=SIGNAL_RED
			mat.emission_enabled=lit
			mat.emission_energy_multiplier=2.4
			light.light_energy=2.1 if lit else 0.0
		else:
			mat.albedo_color=SIGNAL_READY if dock_open else SIGNAL_CLOSED
			mat.emission=SIGNAL_READY
			mat.emission_enabled=dock_open
			mat.emission_energy_multiplier=.55
			light.light_energy=0.0
