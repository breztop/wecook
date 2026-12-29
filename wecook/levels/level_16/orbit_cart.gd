extends "res://levels/shared/chapter_deck.gd"

const IRX:=2.80
const IRZ:=2.20
const ORX:=10.18
const ORZ:=9.60
const FONT:=preload("res://assets/ui/fonts/LilitaOne-Regular.ttf")
@export_range(0,2) var phase_index := 0
@export var draw_railway := true
var points: PackedVector3Array = []
var times: PackedFloat32Array = []
var sections:PackedInt32Array=[]
var total:=0.0
var distances:=PackedFloat32Array()
var speeds:=PackedFloat32Array()
var tangents:=PackedVector3Array()
var previous_section:=-1
var track:=Art.new()
var deck_sign:Label3D

func _ready()->void:
	_build_route()
	super._ready()
	for child in art.get_children():child.free()
	art.box(Vector3(0,-.27,0),Vector3(3.54,.34,3.54),"81573d")
	for i in 12:
		art.box(Vector3((i-5.5)*.295,-.04,0),Vector3(.275,.10,3.54),["c9a376","b58d62","d1ad7c"][i%3])
	for x in [-1.47,1.47]:
		for z in [-1.11,1.11]:
			art.ring(Vector3(x,-.26,z),.23,.065,"453b35").rotation.x=PI/2
	for side in [-1,1]:
		for x in [-1.50,1.50]:
			for z in [-1.50,1.50]:
				art.box(Vector3(x,.16,z),Vector3(.13,.32,.13),"b38d59")
		art.box(Vector3(side*1.65,.015,0),Vector3(.16,.03,1.05),"f2c16e")
		art.box(Vector3(0,.015,side*1.65),Vector3(1.05,.03,.16),"f2c16e")
	art.batch_details(0.0)
	deck_sign=Label3D.new();deck_sign.font=FONT;deck_sign.font_size=72;deck_sign.outline_size=10;deck_sign.pixel_size=.006;deck_sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	deck_sign.position=Vector3(0,.34,0);art.add_child(deck_sign)

# The two rings join through open, horizontal switch corridors. The side
# islands are shifted away from these crossings. No rotation, underground
# teleport or collision penetration is needed; preserve the shared clock.
func _build_route()->void:
	var inner_path := _inner_points()
	var outer_path := _outer_points()
	var inner:PackedVector3Array = inner_path.points
	var outer:PackedVector3Array = outer_path.points
	for p in inner:_append(p,0)
	for i in range(1,inner_path.branch+1):_append(inner[i],0)
	# SE: clockwise inner right lane heads south, bends east through the
	# corridor, then joins the outer right lane with a southward tangent.
	var south_in:Vector3=inner[inner_path.branch]
	var south_out:Vector3=outer[0]
	var first:=Vector3(3.74,0,2.28)
	var last:=Vector3(ORX-.95,0,2.28)
	_curve(south_in,south_in+Vector3.BACK*1.30,first-Vector3.RIGHT*1.09,first,0.0,1)
	_line(first,last,1)
	_curve(last,last+Vector3.RIGHT*.55,south_out-Vector3.BACK*.55,south_out,0.0,1)
	for i in range(1,outer.size()):_append(outer[i],2)
	for i in range(1,outer_path.branch+1):_append(outer[i],2)
	# NW: turn from upward motion into the top lane, through the clear gap.
	var north_out:Vector3=outer[outer_path.branch]
	var north_in:Vector3=inner[0]
	var corner:=Vector3(-ORX+.95,0,-IRZ)
	_curve(north_out,north_out+Vector3.FORWARD*.77,corner-Vector3.RIGHT*.82,corner,0.0,3)
	_line(corner,north_in,3)
	# Smooth the speed profile over spatial distance. The exact same curve is
	# evaluated by host and replica against the existing deterministic clock.
	distances.append(0.0)
	for i in range(1,points.size()):
		distances.append(distances[-1]+points[i-1].distance_to(points[i]))
	var circumference:=distances[-1]
	var raw:=PackedFloat32Array()
	for i in points.size():
		var speed:=5.4
		if sections[i] in [1,3]:speed=3.3
		elif _dock_lane(points[i]):speed=2.0
		raw.append(speed)
	for i in points.size():
		var weighted:=0.0
		var weight_sum:=0.0
		for j in range(points.size()-1):
			var delta:=absf(distances[j]-distances[i])
			delta=minf(delta,circumference-delta)
			if delta>2.2:continue
			var w:=1.0-smoothstep(0.0,2.2,delta)
			weighted+=raw[j]*w
			weight_sum+=w
		speeds.append(weighted/maxf(.0001,weight_sum))
		var before:=points[i-1] if i>0 else points[-2]
		var after:=points[i+1] if i<points.size()-1 else points[1]
		tangents.append((after-before).normalized())
	speeds[-1]=speeds[0]
	tangents[-1]=tangents[0]
	times.append(0.0)
	for i in range(1,points.size()):
		total+=(distances[i]-distances[i-1])/maxf(.1,(speeds[i]+speeds[i-1])*.5)
		times.append(total)

func _inner_points()->Dictionary:
	var old_points:=points
	var old_sections:=sections
	points=PackedVector3Array();sections=PackedInt32Array()
	var r:=1.0
	_append(Vector3(-IRX+r,0,-IRZ),0)
	_line(points[-1],Vector3(IRX-r,0,-IRZ),0)
	_arc(IRX-r,-IRZ+r,r,-PI/2,0,0)
	_line(points[-1],Vector3(IRX,0,IRZ-r),0)
	var branch:=points.size()-1
	_arc(IRX-r,IRZ-r,r,0,PI/2,0)
	_line(points[-1],Vector3(-IRX+r,0,IRZ),0)
	_arc(-IRX+r,IRZ-r,r,PI/2,PI,0)
	_line(points[-1],Vector3(-IRX,0,-IRZ+r),0)
	_arc(-IRX+r,-IRZ+r,r,PI,PI*1.5,0)
	var result:=points
	points=old_points;sections=old_sections
	return {"points":result,"branch":branch}

func _outer_points()->Dictionary:
	var old_points:=points
	var old_sections:=sections
	points=PackedVector3Array();sections=PackedInt32Array()
	var r:=3.0
	var south_east_radius:=1.0
	_append(Vector3(ORX,0,3.12),0)
	_line(points[-1],Vector3(ORX,0,ORZ-south_east_radius),0)
	_arc(ORX-south_east_radius,ORZ-south_east_radius,south_east_radius,0,PI/2,0)
	_line(points[-1],Vector3(-ORX+r,0,ORZ),0)
	_arc(-ORX+r,ORZ-r,r,PI/2,PI,0)
	_line(points[-1],Vector3(-ORX,0,-1.30),0)
	var branch:=points.size()-1
	_line(points[-1],Vector3(-ORX,0,-ORZ+r),0)
	_arc(-ORX+r,-ORZ+r,r,PI,PI*1.5,0)
	_line(points[-1],Vector3(ORX-r,0,-ORZ),0)
	_arc(ORX-r,-ORZ+r,r,-PI/2,0,0)
	_line(points[-1],Vector3(ORX,0,3.12),0)
	var result:=points
	points=old_points;sections=old_sections
	return {"points":result,"branch":branch}

func _dock_lane(p:Vector3)->bool:
	var x:float=absf(p.x);var z:float=absf(p.z)
	return ((absf(x-IRX)<.04 or absf(x-ORX)<.04) and absf(p.z)<4.8) or ((absf(z-IRZ)<.04 or absf(z-ORZ)<.04) and absf(p.x)<4.8)

func _append(p:Vector3,section:int)->void:
	if not points.is_empty() and p.distance_to(points[-1])<.001:return
	points.append(p);sections.append(section)

func _line(a:Vector3,b:Vector3,section:int)->void:
	var count:=maxi(1,ceili(a.distance_to(b)/.42))
	for i in count+1:_append(a.lerp(b,float(i)/count),section)

func _arc(cx:float,cz:float,r:float,a:float,b:float,section:int)->void:
	var count:=maxi(5,ceili(absf(b-a)*r/.30))
	for i in count+1:
		var theta:=lerpf(a,b,float(i)/count)
		_append(Vector3(cx+cos(theta)*r,0,cz+sin(theta)*r),section)

func _curve(a:Vector3,b:Vector3,c:Vector3,d:Vector3,height:float,section:int)->void:
	for i in 40:
		var t:=float(i)/39.0
		var p:=a*pow(1-t,3)+b*3*pow(1-t,2)*t+c*3*(1-t)*t*t+d*t*t*t
		p.y=height*pow(sin(t*PI),2)
		_append(p,section)

func sample(seconds:float)->Dictionary:
	var t:=fposmod(maxf(seconds,0)+total*float(phase_index)/3.0,total)
	var lo:=0;var hi:=times.size()-1
	while lo+1<hi:
		var mid: int=(lo+hi)/2
		if times[mid]<=t:lo=mid
		else:hi=mid
	var a:Vector3=points[lo];var b:Vector3=points[lo+1]
	var dt:=maxf(.0001,times[lo+1]-times[lo])
	var u:=clampf((t-times[lo])/dt,0.0,1.0)
	# Hermite interpolation gives continuous movement at speed and curve
	# boundaries without altering rail alignment or the authority clock.
	var u2:=u*u
	var u3:=u2*u
	var pos:=a*(2*u3-3*u2+1)+b*(-2*u3+3*u2)+(tangents[lo]*speeds[lo]*dt)*(u3-2*u2+u)+(tangents[lo+1]*speeds[lo+1]*dt)*(u3-u2)
	return {"position":pos,"section":sections[lo+1],"index":lo}

func offset(seconds:float)->Vector3:
	return (sample(seconds).position as Vector3)-home

func height_at(_point:Vector3)->float:
	return position.y

func bind(stations:Dictionary)->void:
	super.bind(stations)
	if not draw_railway:
		track.free()
		return
	# Railway is static in world space, not a moving child of the cart.
	# Its steel/timber pieces are batched into a handful of draw instances.
	track.name="StaticRailway"
	get_parent().add_child(track)
	track.position=home
	var seen:Dictionary={}
	var distance_since_sleeper:=1.0
	var distance_since_support:=3.0
	var sleeper_number:=0
	for i in range(1,points.size()):
		var a:Vector3=points[i-1]-home;var b:Vector3=points[i]-home
		var key:=str(a.snapped(Vector3.ONE*.002))+":"+str(b.snapped(Vector3.ONE*.002))
		if seen.has(key):continue
		seen[key]=true
		var tangent:Vector3=(b-a).slide(Vector3.UP).normalized()
		var normal:=Vector3(-tangent.z,0,tangent.x)
		var segment:=a.distance_to(b)
		distance_since_sleeper+=segment
		distance_since_support+=segment
		for side in [-1,1]:
			var p:Vector3=normal*side*.70+Vector3.DOWN*.41
			track.beam(a+p-tangent*.025,b+p+tangent*.025,.120,"45454a")
			track.beam(a+p+Vector3.UP*.082-tangent*.025,b+p+Vector3.UP*.082+tangent*.025,.055,"b9c0bd")
			track.beam(a+p+Vector3.DOWN*.13,b+p+Vector3.DOWN*.13,.19,"81583d")
		if distance_since_sleeper>=.48:
			distance_since_sleeper=0.0
			var center:Vector3=(a+b)*.5+Vector3.DOWN*.57
			sleeper_number+=1
			var timber:String=["875b3f","936b50","76513d","a47a54"][sleeper_number%4]
			track.beam(center-normal*1.03,center+normal*1.03,.19,timber)
			# Iron fastening plates on every sleeper plus rivet pair.
			track.beam(center-normal*1.04,center-normal*.80,.045,"a77e59")
			track.beam(center+normal*.80,center+normal*1.04,.045,"a77e59")
			for side in [-1,1]:
				var clip:Vector3=center+normal*side*.70+Vector3.UP*.13
				track.box(clip,Vector3(.25,.055,.20),"685443")
				track.box(clip+tangent*.10,Vector3(.075,.065,.075),"c0a27c")
				track.box(clip-tangent*.10,Vector3(.075,.065,.075),"c0a27c")
				if sleeper_number%5==0:
					# Regular fishplate at steel rail joint, distinct finish.
					track.beam(clip+tangent*.19+Vector3.UP*.10,clip-tangent*.19+Vector3.UP*.10,.065,"788481")
		if distance_since_support>=2.25:
			distance_since_support=0.0
			var p:Vector3=(a+b)*.5
			for side in [-1,1]:
				var foot:Vector3=Vector3(p.x,-2.80,p.z)+normal*side*.84
				var top:Vector3=p+normal*side*.84+Vector3.DOWN*.66
				track.box(foot+Vector3.UP*.13,Vector3(.54,.26,.54),"ac7952")
				track.beam(foot+Vector3.UP*.20,top,.27,"79543e")
				track.beam(foot+Vector3.UP*.36,top-normal*side*.53,.12,"b1835d")
			track.beam(p+normal*1.04+Vector3.DOWN*.70,p-normal*1.04+Vector3.DOWN*.70,.23,"79543e")
			track.beam(p+normal*.80+Vector3.DOWN*.95,p-normal*.80+Vector3.DOWN*.95,.13,"b1835d")
	# Mechanical switch linkages sit below the traffic deck, highlighted in
	# dark steel and brass. Each unit is part of the same static rail batch.
	for i in range(1,points.size()):
		if sections[i] not in [1,3] or sections[i-1]==sections[i]:continue
		_switch_detail(points[i]-home,tangents[i])
	_batch_railway()

func _switch_detail(at:Vector3,tangent:Vector3)->void:
	var across:=Vector3(-tangent.z,0,tangent.x)
	var floor:=at+Vector3.DOWN*.53
	for offset in [-.48,.0,.48]:
		var p:Vector3=floor+tangent*float(offset)
		track.beam(p-across*1.10,p+across*1.10,.17,"76513d")
		track.beam(p-across*.95+Vector3.UP*.07,p+across*.95+Vector3.UP*.07,.055,"788481")
	for side in [-1,1]:
		var rail:Vector3=floor+across*float(side)*.70
		track.beam(rail-tangent*.62+Vector3.UP*.14,rail+tangent*.62+Vector3.UP*.14,.075,"696f72")
		var end:Vector3=floor+across*float(side)*1.08+Vector3.UP*.08
		track.box(end,Vector3(.24,.16,.24),"665344")
		track.box(end+Vector3.UP*.09,Vector3(.18,.035,.18),"c0a27c")
	var case_at:=floor+across*1.18
	track.box(case_at,Vector3(.44,.24,.42),"45454a")
	track.box(case_at+Vector3.UP*.135,Vector3(.32,.045,.28),"b1a28d")
	track.beam(case_at+Vector3.UP*.09,case_at-across*.97+Vector3.UP*.09,.055,"788481")

func _batch_railway()->void:
	var groups:Dictionary={}
	var trim_shadows := preload("res://kitchen/world/static_mesh_batch.gd").enabled()
	for child in track.get_children():
		if not child is MeshInstance3D:continue
		var material:Material=child.material_override
		if not groups.has(material):groups[material]=[]
		groups[material].append(child.transform)
		child.free()
	for material in groups:
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		var mesh:=BoxMesh.new()
		mesh.material=material
		batch.mesh=mesh
		batch.instance_count=groups[material].size()
		for i in batch.instance_count:batch.set_instance_transform(i,groups[material][i])
		var instance:=MultiMeshInstance3D.new()
		instance.multimesh=batch
		# Clips and bolt heads sit on the sleepers. Keep the rail and sleeper shadows.
		if trim_shadows and material in [track.paint("685443"), track.paint("c0a27c")]:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		track.add_child(instance)

func seek(seconds:float)->void:
	super.seek(seconds)
	var section:int=int(sample(seconds).section)
	if section!=previous_section:
		previous_section=section
		deck_sign.text=["IN","EXIT","OUT","ENTRY"][section] + " " + str(phase_index+1)
		deck_sign.modulate=Color("e7c77c") if section in [1,3] else Color("87dfd1")
