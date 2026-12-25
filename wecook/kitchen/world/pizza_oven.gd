extends "res://kitchen/world/stage_art.gd"

const State := preload("res://kitchen/rules/kitchen_state.gd")
var fire := Node3D.new()
var indicator: MeshInstance3D
var smoke: Array[MeshInstance3D] = []


func _ready() -> void:
	box(Vector3(0,.89,0),Vector3(1.12,.14,1.08),"e1b47b")
	box(Vector3(0,.97,.12),Vector3(1.05,.055,.91),"624039")
	# The dome sits behind the projecting hearth so the food stays visible from above.
	orb(Vector3(0,1.03,-.13),Vector3(1.04,1.08,.86),"c64920")
	box(Vector3(.24,1.54,-.28),Vector3(.22,.4,.23),"964333")
	box(Vector3(.24,1.75,-.28),Vector3(.3,.08,.31),"f5cb89")
	box(Vector3(.24,1.794,-.28),Vector3(.17,.012,.18),"382339")
	orb(Vector3(0,1.045,.214),Vector3(.81,.74,.15),"301d26")
	for i in 11:
		var a := PI * (i+.5)/11
		var brick := box(Vector3(.436*cos(a),1.02+.418*sin(a),.261),Vector3(.14,.113,.18),
			"ffdfa1" if i%2 else "ec9752")
		brick.rotation.z = a
	add_child(fire)
	fire.position = Vector3(0,1.005,.308)
	for i in range(-2,3):
		var h := .22 if i%2 else .14
		orb(Vector3(i*.105,h*.5,0),Vector3(.125,h,.06),"ff5513",true)
		orb(Vector3(i*.105,h*.29,.026),Vector3(.081,h*.6,.052),"ffdb49",true)
	indicator = orb(Vector3(0,1.46,.366),Vector3(.14,.14,.1),"6f4835")
	for i in 3:
		smoke.append(orb(Vector3.ZERO,Vector3.ONE*.1,"584557"))
	update_fire(State.Item.EMPTY,0,0)


func update_fire(item: State.Item, seconds: float, left: float) -> void:
	if item == State.Item.TRAY_0:
		item = State.Item.EMPTY
	var ready := item in State.COOKED.values()
	var burnt := item == State.Item.BURNT_TRAY
	var warning := ready and left <= 4
	var time := seconds * 9
	fire.scale.y = .24 if not item or burnt else .94 + .17*sin(time)
	var color := "6f4835"
	if burnt or warning and sin(time)>0:
		color = "ff3023"
	elif ready:
		color = "32ffa1"
	elif item:
		color = "ffb522"
	indicator.material_override = paint(color, item != State.Item.EMPTY)
	for i in smoke.size():
		var puff := smoke[i]
		puff.visible = warning or burnt
		if puff.visible:
			var t := fposmod(seconds*.9+i/3.0,1.0)
			puff.position = Vector3(.24+.14*t,1.82+.46*t,-.28)
			puff.scale = Vector3.ONE * (.07+.11*sin(t*PI))
