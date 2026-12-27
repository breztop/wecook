extends "res://levels/level_15/desert_scenery_base.gd"

const HEADFRAME := preload("res://assets/map/LS_MN_HEADFRAME.glb")
const ENTRANCE := preload("res://assets/map/LS_MN_ENTRANCE.glb")
const CART := preload("res://assets/map/LS_MN_CART.glb")
const SIGN := preload("res://assets/map/LS_MN_SIGN.glb")

func _ready() -> void:
	super._ready()
	# Deep ravine: underlying scene now lies almost three metres below
	# the two cooking ledges, without introducing navigable ground.
	water.position.y=-3.05
	for side in [-1,1]:
		for row in range(5):
			mesa(Vector3(side*(3.30+0.14*sin(row)),-2.90,(row-2)*2.08),3.1,2.57,2.85,70+row*3+side)
			mesa(Vector3(side*6.60,-2.90,(row-2)*2.25),4.3,2.53,3.85,98+row+side)
		for i in 6:
			mesa(Vector3(side*(1.55+.14*sin(i)),-2.88,(i-2.5)*1.65),.65+.18*cos(i),.55+.25*sin(i),1.05,140+i+side)
		gravel(Vector3(side*.95,-2.84,0),12,.38,4.15,91+side)
	# Layered red-rock escarpment, with lower scree at the sides of the station.
	for i in [-5,-4,-3,3,4,5]:
		var x: float = i * 2.55
		mesa(Vector3(x,-0.72,-6.6-0.45*sin(i)),3.3,2.0+0.42*cos(i*1.7),2.5,18+i)
		if i%2==0:
			mesa(Vector3(x+0.75,-0.70,-8.65),3.9,3.1+0.4*sin(i),3.0,45+i)
	for side in [-1,1]:
		for i in range(3):
			mesa(Vector3(side*(10.35+0.4*i),-0.71,-3.1+i*3.05),2.15+0.5*i,1.8+0.3*cos(i),3.25,12+i*3+side)
		for j in range(4):
			tint_prop(ROCK,Vector3(side*(10.1+j*.34),-0.52,4.9+j*.7),0.65+j*.25,Color("d5996c"),j*.8)
		tint_prop(CART,Vector3(side*8.6,-0.2,4.8),2.0,Color("dcb58c"),side*.28)
		bank.prop(BARREL,Vector3(side*7.5,-0.15,4.85),0.89)
		bank.prop(CRATE,Vector3(side*7.0,-0.24,5.6),0.92)
		gravel(Vector3(side*8.6,-0.66,5.6),12,1.6,1.3,36+side)
	# Old narrow-gauge depot frontage: deliberately outside the cooks' deck.
	tint_prop(ENTRANCE,Vector3(-5.8,0.23,-5.95),2.5,Color("d2ad88"))
	tint_prop(HEADFRAME,Vector3(5.7,0.55,-6.25),3.25,Color("e8bb87"),-0.2)
	bank.prop(SIGN,Vector3(-8.3,-0.15,-4.3),1.08,0.14)
	for x in [-5.0,-2.5,2.5,5.0]:
		var at := Vector3(x,-0.15,-5.22)
		bank.box(at,Vector3(0.15,1.05,0.15),"7b4c37")
		bank.box(at+Vector3.UP*0.53,Vector3(0.30,0.11,0.30),"c3965a")
		bank.orb(at+Vector3.UP*0.64,Vector3(0.23,0.25,0.23),"ffd990",true)
		bank.lamp(at+Vector3.UP*0.6,"ffbf73",2.3).light_energy = 0.8
	gravel(Vector3(-5,-0.65,5.8),16,1.9,1.2,57)
	gravel(Vector3(5,-0.65,5.8),16,1.9,1.2,59)

	# The caravan on the far sandstone road is a distinct desert silhouette.
	mesa(Vector3(-5.0,-2.75,-7.15),5.2,2.0,2.25,202)
	for i in 2:
		camel(Vector3(-6.15+i*1.55,-.70,-7.1+.10*sin(i)),.85,-.18)
	# Off-board mine portals open onto the SAME rails. Rock and cedar
	# roof physically conceal the hidden underground transfer, while
	# the arch remains clear of the cooking ledges.
	for side in [-1,1]:
		mine_mouth(side)
	for side in [-1,1]:
		cactus(Vector3(side*10.1,-.22,1.65),2.0,side*.33)
		cactus(Vector3(side*7.25,-.60,5.06),1.40,side*.18)
		cactus(Vector3(side*3.2,-.68,-5.90),1.45,-side*.6)
	bank.batch_details(6.0)

func mine_mouth(side:int)->void:
	var opening_z:=side*6.35
	var roof_z:=side*8.85
	for x in [-2.65,2.65]:
		mesa(Vector3(x,-2.8,side*7.75),1.7,4.0,3.5,217+side+int(x*4))
		mesa(Vector3(x*1.3,-2.85,side*10),2.9,4.3,4.0,236+side+int(x*6))
	# Deep solid top hides the cart at the far end; inside the opening
	# is dark rather than a decorative doorway pasted onto the ground.
	mesa(Vector3(0,.91,roof_z),5.9,1.65,5.8,266+side)
	bank.box(Vector3(0,1.22,roof_z),Vector3(3.98,.66,5.4),"49362b")
	bank.box(Vector3(0,-.83,side*12.0),Vector3(4.0,3.9,.9),"392b26")
	for x in [-2.02,2.02]:
		bank.box(Vector3(x,.44,opening_z),Vector3(.38,2.52,.53),"825b3c")
		bank.box(Vector3(x,-.59,opening_z),Vector3(.59,.48,.70),"614633")
		for y in [-.39,.72,1.47]:
			bank.box(Vector3(x,y,opening_z-side*.28),Vector3(.46,.20,.05),"b89055")
			bank.orb(Vector3(x,y,opening_z-side*.32),Vector3(.12,.12,.08),"3d3028")
	bank.box(Vector3(0,1.73,opening_z),Vector3(4.42,.36,.59),"a17143")
	for x in [-1.76,1.76]:
		bank.beam(Vector3(x,.94,opening_z),Vector3(x*.63,1.55,opening_z),.16,"795135")
		var lamp_at:=Vector3(x,1.52,opening_z-side*.38)
		bank.orb(lamp_at,Vector3(.22,.29,.22),"ffc86f",true)
		bank.lamp(lamp_at,"ffb35f",2.2).light_energy=.7
