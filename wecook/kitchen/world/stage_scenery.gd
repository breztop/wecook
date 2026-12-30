extends "res://kitchen/world/motion_piece.gd"

const Art := preload("res://kitchen/world/stage_art.gd")
@export_enum("Night market","Sky","Rapids","Mine","Keep","Street","Swamp","Flood","Crash") var theme := 0
@export var change_at := 0.0
@export var spread := 10.0
@export var architecture: PackedScene
@export var architecture_scale := Vector3.ONE
@export var architecture_at := Vector3.ZERO
@export var natural_water := false
@export var castle_water_life := false
@export var refined_sky := false
@export var natural_coast: Array[Rect2] = []
@export var boat_at := Vector3(-1.7,-.63,7.55)
@export var fish_at := Vector3(-4.5,-.70,-5.2)
var art := Art.new()
var water: MeshInstance3D
var bank := Art.new()
var sky := Art.new()
var cloud_rows: Array[Node3D] = []
var cloud_field: Node3D
var water_life: Array[Node3D] = []


func _ready() -> void:
	add_child(art)
	add_child(bank)
	add_child(sky)
	var colors := ["352338","7ac8ff","0f969f","321b32","165562","665675","648528","167d91","76bdf9"]
	water = art.box(Vector3(0,-2,0),Vector3(95,0.2,95),colors[theme])
	if natural_water:
		water.material_override = preload("res://levels/shared/coastal_water.gd").material_for(natural_coast)
		water.position.y = -0.82
	elif theme in [2,4,6,7]:
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
uniform vec3 tint : source_color;
uniform float clock;
void fragment(){
	vec2 p = (INV_VIEW_MATRIX * vec4(VERTEX,1.)).xz;
	float ripple = sin(p.x * 3. + sin(p.y * 5. + clock) + clock) + cos(p.y*7. - clock*1.9 + sin(p.x*4.));
	ALBEDO = tint*(0.96 + ripple*0.09) + vec3(0.22)*smoothstep(1.8,2.,ripple);
	ROUGHNESS = 0.42;
}
"""
		var paint := ShaderMaterial.new()
		paint.shader = shader
		paint.set_shader_parameter("tint",Color(colors[theme]))
		water.material_override = paint
		water.position.y = -0.82
	if theme in [0,5,8] and not architecture:
		bank.add_child(preload("res://levels/shared/night_market.tscn").instantiate())
	if theme in [1,8]:
		var district := preload("res://levels/shared/skyline.tscn").instantiate() as Node3D
		sky.add_child(district)
		if refined_sky:
			# Solid blue far below the cloud sea, not a bright plane cutting through it.
			water.position.y = -7.5
			water.material_override = art.paint("7aaed7")
			for part in ["Backdrop", "Foreground", "Silhouette", "Landscape"]:
				district.get_node(part).hide()
			cloud_field=preload("res://assets/shared/sky/cloud_field.tscn").instantiate()
			sky.add_child(cloud_field)
			for side in [-1,1]:
				var distant := sky.prop(preload("res://assets/shared/sky/aerostat_b.tscn"),Vector3(side*5.3,-3.1,-12.5),2.15)
				for mesh:MeshInstance3D in distant.find_children("*","MeshInstance3D",true,false):
					mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			for i in 12:
				var cloud := Art.new()
				sky.add_child(cloud)
				cloud_rows.append(cloud)
				for j in 5:
					cloud.orb(Vector3(j*0.78,sin(j*1.7)*0.27,cos(j*0.8)),Vector3(2.8,1.4,2.2),"e6faff")
		if not refined_sky:
			for side in [-1,1]:
				sky.prop(preload("res://assets/equipment/mechanisms/M_HOT_AIR_BALLOON.glb"),Vector3(side*spread,-0.2,-4.8),4.8)
	if theme in [3,7]:
		bank.add_child(preload("res://levels/shared/ore_mine.tscn").instantiate())
		for i in 19:
			var x: float = (i-9)*1.18
			bank.orb(Vector3(x,-0.3,-6.9),Vector3(2.7,4+sin(i),2.6),"63333a" if i%2 else "8e4840")
		for side in [-1,1]:
			for i in 8:
				var at := Vector3(side*(spread+sin(i)*0.35),-0.4,i*1.6-5.3)
				bank.orb(at,Vector3(2.4,3.6+cos(i),2.6),"71333a" if i%2 else "8a4237")
				if i%3==0:
					bank.prop(preload("res://assets/map/LS_SP_CRYSTAL.glb"),at+Vector3.UP*1.7,1.7)
					bank.lamp(at+Vector3.UP*1.9,"58d6fa")
			var x: float = side*(spread-1.26)
			for j in [-4,0,4]:
				bank.box(Vector3(x,0,j),Vector3(0.32,3.5,0.32),"824224")
				bank.orb(Vector3(x,1.72,j),Vector3(0.34,0.53,0.34),"ff9a24",true)
				bank.lamp(Vector3(x,1.9,j),"ff922e",5.0)
			bank.box(Vector3(x,1.24,0),Vector3(0.42,0.22,10.8),"c38340")
		bank.prop(preload("res://assets/map/LS_MN_ENTRANCE.glb"),Vector3(0,0.5,-6.8),4.3)
	if architecture:
		var courtyard := architecture.instantiate() as Node3D
		courtyard.position = architecture_at
		courtyard.scale = architecture_scale
		bank.add_child(courtyard)
	elif theme == 4:
		for i in range(-8,9):
			var x: float = i*1.18
			bank.box(Vector3(x,0.7,-6.0),Vector3(1.16,3.9,0.72),"5e5074" if i%2 else "514568")
			if i%3==0:
				_arch(x,-5.58)
		for side in [-1,1]:
			for j in range(-5,6,2):
				var x: float = spread * side
				bank.box(Vector3(x,-0.16,j),Vector3(1.1,2.55,1.98),"736288")
				bank.box(Vector3(x,1.18,j),Vector3(1.24,0.23,2),"ad92a7")
				if j%4==1:
					bank.prop(preload("res://assets/map/LS_CASTLE_TOWER.glb"),Vector3(x,1.2,j),3.7)
					bank.lamp(Vector3(x-side,1.65,j),"ff9558")
				bank.lamp(Vector3(x-side*4,-0.14,j),"18ffb3",3.0)
	if theme == 4 and natural_water and castle_water_life:
		_waterlife()
	if theme==2:
		art.add_child(preload("res://levels/shared/rapids.tscn").instantiate())
	if theme in [2,6,7]:
		if theme == 6 and natural_water:
			# A low sculpted reed bank supports the existing trees at the outer
			# edge instead of leaving them floating on the water.
			for side in [-1,1]:
				for i in 3:
					art.orb(Vector3(side*(spread+.38),-.63,-6.0+i*5.6),Vector3(4.1,1.1,6.8),"789084")
			_waterlife()
		for side in [-1,1]:
			for i in 10:
				var at := Vector3(side*(spread+sin(i*4.0)),0.1,i*1.62-7)
				art.prop(preload("res://assets/map/LS_ROCK.glb"),at,2.1)
				art.prop(preload("res://assets/map/LS_PROP_BUSH.glb"),at+Vector3.UP*0.56,2.56)
				if i%3==0:
					art.prop(preload("res://assets/map/LS_PINE.glb"),at+Vector3.UP*1.4,3.35)
			if natural_water:
				for i in 6:
					var at:=Vector3(side*(spread-1.3+0.26*sin(i*3.7)),-0.42,i*2.4-6.0)
					art.prop(preload("res://assets/map/LS_PROP_BUSH.glb"),at,0.72+0.15*(i%3))
			else:
				for i in 24:
					art.orb(Vector3(side*(spread-1.8-0.7*sin(i*3.7)),-0.69,i*0.55-6.7),Vector3(0.52,0.08,0.4),"a0ddd7")
	if theme in [0,5,8] and not architecture:
		for side in [-1,1]:
			for i in 4:
				bank.lamp(Vector3(side*(spread-1.2),1.1,-4.6+i*3.7),"fc5780")
			if theme == 0:
				var wall_x: float = side*9.04
				bank.box(Vector3(wall_x,0.36,0),Vector3(0.32,1.52,11.88),"962739")
				bank.box(Vector3(wall_x,1.16,0),Vector3(0.48,0.13,11.88),"efac54")
				for j in 6:
					var post := Vector3(wall_x,1.15,j*2.25-5.62)
					bank.box(post,Vector3(0.38,0.81,0.38),"532839")
					bank.orb(post+Vector3.UP*0.55,Vector3(0.36,0.56,0.36),"fe4c30",true)
				bank.box(Vector3(side*6.6,0.24,-6.03),Vector3(4.9,1.34,0.32),"8c2832")
				bank.box(Vector3(side*6.6,0.96,-6.03),Vector3(5.1,0.15,0.53),"eca24b")

		if theme==5:
			bank.box(Vector3(0,-0.2,0),Vector3(6.0,0.15,36),"535062")
		elif theme==0:
			bank.prop(preload("res://assets/map/LS_CS_RAMEN_STALL.glb"),Vector3(0,0.4,-6.5),5.6)


func _waterlife() -> void:
	var boat:=preload("res://assets/shared/environment/water_life/boat.tscn").instantiate() as Node3D
	boat.position=boat_at;boat.rotation.y=.55;add_child(boat);water_life.append(boat)
	var school:=preload("res://assets/shared/environment/water_life/fish_school.tscn").instantiate() as Node3D
	school.position=fish_at;add_child(school);water_life.append(school)


func _arch(x: float, z: float) -> void:
	bank.box(Vector3(x,1.8,z),Vector3(0.72,1.65,0.13),"4683c9",true)
	bank.orb(Vector3(x,2.6,z),Vector3(0.74,0.78,0.14),"4683c9",true)
	for dx in [-0.42,0,0.42]:
		bank.box(Vector3(x+dx,1.8,z+0.1),Vector3(0.1,2.2,0.16),"40344c")
	bank.box(Vector3(x,0.95,z),Vector3(1.24,0.22,0.52),"b69a9a")
	bank.lamp(Vector3(x,1.8,z+0.6),"91d7ff")


func seek(seconds: float) -> void:
	if cloud_field:cloud_field.seek(seconds)
	for object in water_life:
		object.seek(seconds)
	if water.material_override is ShaderMaterial and not natural_water:
		water.material_override.set_shader_parameter("clock",seconds)
	if theme==7:
		var flood := smoothstep(change_at-6,change_at,seconds)
		bank.position.z = smoothstep(change_at,change_at+14,seconds)*25
		water.position.y = lerpf(-3.6,-0.8,flood)
	elif theme==8:
		bank.position.y = -8*(1-smoothstep(change_at-4,change_at,seconds))
		bank.visible = seconds >= change_at-4
		sky.visible = seconds < change_at
		water.visible = sky.visible
	for i in cloud_rows.size():
		cloud_rows[i].position = Vector3((i%4-1.5)*6.4+sin(i)*1.3,-3.0 if refined_sky else -1.1,fposmod(i*5.5+seconds*1.8,22)-11)
