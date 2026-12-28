extends "res://kitchen/world/motion_piece.gd"

const Art := preload("res://kitchen/world/stage_art.gd")
@export_enum("Cart","Turntable","Hearth","Gate","Traffic","Belt","Rail","Table","Burner","Dining","Crystals") var device := 0
@export var accent := Color("32d5fa")
@export var length := 1
var art := Art.new()
var base := Art.new()
var markers: Array[Node3D] = []
var signals: Array[Node3D] = []
var rotations := {}


func bind(stations: Dictionary) -> void:
	home = position
	for id in riders:
		var station: Node3D = stations[id]
		fixtures[station] = station.position
		rotations[station] = station.rotation.y


func _ready() -> void:
	add_child(base)
	add_child(art)
	var tint := accent.to_html(false)
	match device:
		0:
			var span := length*1.18
			art.box(Vector3(0,0.12,0),Vector3(span+0.08,0.28,1.26),"543c3a")
			for side in [-1,1]:
				art.box(Vector3(0,0.37,side*0.61),Vector3(span,0.11,0.08),"f5b948")
				for j in length:
					art.ring(Vector3((j-(length-1)*0.5)*1.18,0.15,side*0.62),0.17,0.07,"30273a").rotation.x=PI/2
		1:
			base.ring(Vector3(0,0.05,0),3.58,0.1,"582e29")
			base.ring(Vector3(0,0.07,0),3.5,0.044,"f4bc5e")
			for i in 32:
				var at := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/32.0)*3.47
				base.box(at+Vector3.UP*0.04,Vector3(0.51,0.075,0.16),"61342d").rotation.y=i*TAU/32.0
			for i in 2:
				for side in [-1,1]:
					var dir := Vector3.RIGHT if i else Vector3.BACK
					base.box(dir*side*0.39+Vector3.UP*0.045,Vector3(0.08,0.06,9.3) if i else Vector3(13,0.06,0.08),"73534b")
			art.box(Vector3.UP*0.14,Vector3(6.14,0.18,1.24),"342439")
			for side in [-1,1]:
				art.box(Vector3(0,0.28,side*0.61),Vector3(6.12,0.1,0.08),"ffb32c",true)
		2:
			_hearth()
		8:
			var span := 1.1
			art.box(Vector3(0,0.84,0),Vector3(span,0.23,span),"67262b")
			art.box(Vector3(0,0.98,0),Vector3(span*0.82,0.06,span*0.82),"e9420e",true)
			for i in 7:
				var at := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*span*0.28
				markers.append(art.orb(at+Vector3.UP*1.14,Vector3(0.25,0.55,0.28),"ffb51c" if i%2 else "ff4a0e",true))
			art.lamp(Vector3.UP*1.48,"ff650e")
		3:
			for side in [-1,1]:
				art.box(Vector3(side*0.68,0.8,-0.15),Vector3(0.22,1.76,0.36),"523959")
				art.box(Vector3(side*0.68,1.6,-0.15),Vector3(0.34,0.12,0.42),"dfa962")
			art.ring(Vector3.UP*0.95,0.66,0.095,tint,true).rotation.x=PI/2
			art.ring(Vector3.UP*0.07,0.53,0.04,tint,true)
			art.lamp(Vector3.UP*1.2,tint)
			for i in 6:
				markers.append(art.orb(Vector3.ZERO,Vector3.ONE*0.17,"fffde2",true))
		4:
			art.box(Vector3.UP*0.44,Vector3(1.56,0.56,2.8),tint)
			art.box(Vector3(0,0.9,-0.21),Vector3(1.37,0.57,1.54),"254465")
			art.box(Vector3(0,1.21,-0.21),Vector3(1.47,0.12,1.64),tint)
			for side in [-1,1]:
				art.box(Vector3(side*0.51,0.48,1.41),Vector3(0.34,0.17,0.05),"fff6ae",true)
				for axle in [-1,1]:
					art.ring(Vector3(side*0.76,0.3,axle*0.83),0.22,0.09,"242035").rotation.z=PI/2
				base.box(Vector3(side*3.12,0.8,-1.79),Vector3(0.12,1.6,0.12),"323144")
				base.box(Vector3(side*3.12,1.65,-1.79),Vector3(0.42,0.88,0.36),"313941")
				signals.append(base.orb(Vector3(side*3.12,1.83,-1.58),Vector3.ONE*0.27,"ff3820",true))
				signals.append(base.orb(Vector3(side*3.12,1.48,-1.58),Vector3.ONE*0.27,"30fe71",true))
		5:
			var span := length*1.18
			art.rotation.y = -PI/2 if vertical else 0.0
			art.box(Vector3.ZERO,Vector3(span,0.1,1.14),"253041")
			for side in [-1,1]:
				art.box(Vector3(0,0.06,side*0.54),Vector3(span,0.055,0.055),"f5bb53")
			for i in length:
				var arrow := Art.new()
				art.add_child(arrow)
				markers.append(arrow)
				for side in [-1,1]:
					arrow.beam(Vector3(-signf(belt_speed)*0.15,0.09,side*0.26),Vector3(signf(belt_speed)*0.15,0.09,0),0.085,"ffe775")
		6:
			for i in length:
				art.box(Vector3((i-(length-1)*0.5)*1.18,-0.01,0),Vector3(0.99,0.16,1.42),"9b4a25")
			for side in [-1,1]:
				art.box(Vector3(0,0.08,side*0.46),Vector3(length*1.18,0.08,0.1),"ffbf74")
		7:
			art.box(Vector3(0,0.33,0),Vector3(1.18,0.68,1.18),"8d583b")
			art.ring(Vector3.UP*0.69,0.48,0.04,"eeb14b")
		9:
			var stool: PackedScene = load("res://assets/furniture/furnishings/FU_STOOL.glb")
			var table: PackedScene = load("res://assets/furniture/furnishings/FU_TABLE_ROUND.glb")
			for i in length:
				var x := (i-(length-1)*0.5)*2.1
				art.prop(table,Vector3(x,0.4,0),1.35)
				for side in [-1,1]:
					art.prop(stool,Vector3(x,0.28,side*0.86),0.72)
					art.orb(Vector3(x,0.88,side*0.86),Vector3(0.56,0.72,0.55),"34446e")
					art.orb(Vector3(x,1.34,side*0.86),Vector3.ONE*0.47,"ffc291")
		10:
			art.prop(load("res://assets/map/LS_SP_CRYSTAL.glb"),Vector3.ZERO,1.3)
			art.lamp(Vector3.UP*0.3,tint)


func turntable_angle(seconds: float) -> float:
	var quarter := seconds * 4 / period
	return (floorf(quarter) + smoothstep(0.45, 1, fposmod(quarter, 1.0))) * PI / 2


func seek(seconds: float) -> void:
	var phase := fposmod(seconds + delay,period)/period
	match device:
		1:
			var angle := turntable_angle(seconds)
			art.rotation.y = angle
			for station in fixtures:
				station.position = home+(fixtures[station]-home).rotated(Vector3.UP,angle)
				station.rotation.y = rotations[station]+angle
		2,8:
			position = home+offset(seconds)
			active_fire = device==8 and phase > 0.48 and phase < 0.83
			for i in markers.size():
				if device==2:
					var pulse := sin(8*seconds+i)*0.19+sin(3*seconds+2*i)*0.13
					markers[i].scale.y = (1.16 if i%3==0 else 0.83)+pulse
					markers[i].rotation.z = 0.18*sin(seconds*4+i)
				else:
					markers[i].scale.y = (0.56+0.22*sin(seconds*12+i))*(2.3 if active_fire else 1.0)
		3:
			for i in markers.size():
				var a := seconds*2.6+i*0.82
				markers[i].position = Vector3(cos(a),sin(a),0)*(0.12+i*0.072)+Vector3.UP*0.95
		4:
			art.position = Vector3(0,0,lerpf(-11,11,minf(1,phase*1.85)))
			art.visible = phase < 0.54
			active_fire = art.visible
			for i in signals.size():
				signals[i].visible = (i%2==0)==(phase < 0.54 or phase > 0.88)
		5:
			for i in markers.size():
				markers[i].position.x = fposmod(seconds*belt_speed+i*1.18,length*1.18)-length*0.59
		_:
			var shift := offset(seconds)
			position = home+shift
			for station in fixtures:
				station.position = fixtures[station]+shift


func area() -> Rect2:
	if device==4:
		return Rect2(Vector2(position.x,position.z+art.position.z)-extent,extent*2)
	return super.area()

# A three-tile masonry hearth sits concentrically on a four-tile island.
# The perimeter counters own collision and offer half a tile of clear ledge.
func _hearth() -> void:
	const SPAN := 3.0 * 1.18
	extent = Vector2.ONE*1.18
	art.box(Vector3.UP*0.44,Vector3(SPAN,0.88,SPAN),"512034")
	art.box(Vector3.UP*0.93,Vector3(SPAN,0.12,SPAN),"b54929")
	art.box(Vector3.UP*1.035,Vector3(2.44,0.11,2.44),"321921")
	for side in [-1,1]:
		for i in 6:
			var t := (i-2.5)*SPAN/6
			var shade: String = ["ab3528","c14b32","9b332e"][i%3]
			art.box(Vector3(t,1.14,side*1.475),Vector3(0.574,0.36,0.57),shade)
			if i in [1,2,3,4]:
				art.box(Vector3(side*1.475,1.14,t),Vector3(0.57,0.36,0.574),shade)
		for sx in [-1,1]:
			var pos := Vector3(sx*1.48,1.34,side*1.48)
			art.box(pos,Vector3(0.36,0.08,0.36),"eaa43e")
	for i in 5:
		art.box(Vector3((i-2)*0.38,1.13,0),Vector3(0.18,0.17,2.12),"65302a")
	for i in 18:
		var at := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*(0.18+0.71*(i%5)/4.0)
		var tip := CylinderMesh.new()
		tip.top_radius = 0.02
		tip.bottom_radius = 0.33
		tip.height = 1.0
		tip.radial_segments = 7
		var shade: String = ["ff5113","ff9f14","ffde4b"][i%3]
		markers.append(art.shape(tip,at+Vector3.UP*1.57,shade,true))
		art.orb(at+Vector3.UP*1.25,Vector3(0.6,0.44,0.6),shade,true)
	art.lamp(Vector3.UP*2.1,"ff6313",5.6).light_energy = 3.2
