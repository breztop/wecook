extends "res://kitchen/world/stage_scenery.gd"

## Original river crossing: scenery stays outside both moving decks' full
## swept rectangle. Static riverbanks use existing assets and are batched;
## two decorative small boats follow only the scene clock, not game state.
const REED := preload("res://assets/shared/environment/vegetation/reed_patch_low.tscn")
const DRIFTWOOD := preload("res://assets/shared/environment/vegetation/driftwood.tscn")
const Batch := preload("res://kitchen/world/static_mesh_batch.gd")
const ROCK := preload("res://assets/map/LS_ROCK.glb")
const PINE := preload("res://assets/map/LS_PINE.glb")
const TREE := preload("res://assets/map/LS_TREE.glb")
const BUSH := preload("res://assets/map/LS_PROP_BUSH.glb")
const FLOWER := preload("res://assets/map/LS_PROP_FLOWER.glb")
const CRATE := preload("res://assets/map/LS_PROP_CRATE.glb")
const HOUSE := preload("res://assets/map/LS_HOUSE_A.glb")
const SHED := preload("res://assets/map/LS_HOUSE_B.glb")
const WATERWHEEL := preload("res://assets/map/LS_MN_WATERWHEEL.glb")
const BENCH := preload("res://assets/map/LS_DL_CMP_BENCH.glb")
const VESSEL_A := preload("res://assets/shared/coastal/fishing_vessel_a.tscn")
const VESSEL_B := preload("res://assets/shared/coastal/fishing_vessel_b.tscn")
var terrain := Art.new()
var foliage := Art.new()
var stream_props := Art.new()
var vessels: Array[Node3D] = []
var vessel_bases: Array[Vector3] = []

func _ready() -> void:
	super._ready()
	# Replace the old repeated side-bank row, not the shared water material.
	for child in art.get_children():
		if child != water:
			child.free()
	add_child(terrain)
	add_child(foliage)
	add_child(stream_props)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17027
	for side in [-1,1]:
		for i in 7:
			var along := -8.6 + i * 2.65
			var edge := Vector3(side*(12.2 + .50*sin(i*1.7+side)), -.78, along)
			terrain.orb(edge+Vector3.UP*.23,Vector3(3.7+rng.randf()*.9,.76,3.4),"91815d")
			terrain.orb(edge+Vector3(side*.26,.50,0),Vector3(3.2,.48,3.0),["789b55","699048","86a460"][i%3])
			foliage.prop(ROCK,edge+Vector3(-side*1.25,.38,.50),1.3+rng.randf()*.4,rng.randf()*TAU)
			if i%2==0:
				foliage.prop(PINE if side<0 else TREE,edge+Vector3(side*.6,1.65,-.25),2.6+rng.randf()*.7,rng.randf()*TAU)
			foliage.prop(BUSH,edge+Vector3(-side*.35,.65,-.42),.85+rng.randf()*.4,rng.randf()*TAU)
			if i%3==1:foliage.prop(FLOWER,edge+Vector3(side*.22,.72,.85),.62)
			if i%2==1: foliage.prop(REED,edge+Vector3(-side*1.12,.45,-.45),.72,i*.9)
			if i==2 or i==5: foliage.prop(DRIFTWOOD,edge+Vector3(-side*.86,.45,.68),1.05,i*.85)
	# Different banks: a sawmill/waterwheel and stone landing on the north-west,
	# a quiet river village on the east, rather than two identical pine rows.
	for i in 6:
		var p := Vector3(-7.8+i*3.1,-.68,-7.75-.35*sin(i))
		terrain.orb(p,Vector3(4.1,.8,3.6),"a48b65")
		terrain.orb(p+Vector3(0,.36,-.12),Vector3(3.6,.38,3.1),"81a058")
		if i%2==0:foliage.prop(ROCK,p+Vector3(.8,.28,1.16),1.35,i*.7)
	for entry in [[HOUSE,Vector3(-6.3,1.02,-8.4),3.4,-.12],[WATERWHEEL,Vector3(-2.65,.95,-7.65),2.9,.18],[SHED,Vector3(2.0,.75,-8.65),2.8,-.12],[HOUSE,Vector3(6.6,1.1,-8.15),3.3,.10]]:
		foliage.prop(entry[0],entry[1],entry[2],entry[3])
	for side in [-1,1]:
		var x:float=side*10.75
		var z:float=3.5 if side<0 else -3.4
		terrain.box(Vector3(x,-.44,z),Vector3(2.20,.26,2.55),"8d6544")
		for j in 6:
			terrain.box(Vector3(x,-.28,z+(j-2.5)*.4),Vector3(2.16,.085,.38),["aa8052","c39c68","b78d5d"][j%3])
		for sx in [-1,1]:
			terrain.box(Vector3(x+sx*.88,-.47,z+1.08),Vector3(.23,.65,.23),"684c32")
		foliage.prop(CRATE,Vector3(x+side*.32,.10,z-.72),.84,.12*side)
		foliage.prop(BENCH,Vector3(x+side*.20,.07,z+.37),.94,1.57*side)
		# Broken white foam along water's non-playable margins.
		for i in 9:
			var a := Vector3(side*(10.5+.23*sin(i*2.4)),-.69,-6.0+i*1.5)
			terrain.orb(a,Vector3(.42,.033,.12+rng.randf()*.28),"a9dfe1")
	terrain.batch_details(4.0)
	Batch.batch_region(foliage,5.0,2,true)
	for i in 2:
		var at:=Vector3(-4.2 if i==0 else 6.4,-.32,6.45 if i==0 else -5.95)
		var holder:=Art.new()
		stream_props.add_child(holder)
		holder.position=at
		holder.prop(VESSEL_A if i==0 else VESSEL_B,Vector3.ZERO,2.9,PI*.5)
		vessels.append(holder);vessel_bases.append(at)

func seek(seconds:float)->void:
	super.seek(seconds)
	for i in vessels.size():
		var boat:=vessels[i]
		boat.position=vessel_bases[i]+Vector3(1.45*sin(seconds*.17+i*2.0),.035*sin(seconds*2.1+i),0)
		boat.rotation.z=.025*sin(seconds*1.4+i)
