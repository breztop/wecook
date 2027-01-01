extends Node3D
## Single-player comic reflex game; real spatial hit testing at the end of the
## chop, never an instant random score. No campaign or network state.
signal back_requested

const View := preload("res://kitchen/world/kitchen_item_view.gd")
const BOARD_Y := .584
const REACTION := .23
const RECOVERY := .27
const ROUND_TIME := 120.0
const CUT_WINDOW := 15.0
const MARK_LIMIT := 128
const TAUNTS := ["Not today, chef!","Watch that tail!","Catch me if you can!","Still slippery!"]
const FishVisual := preload("res://modes/entertainment/fish_cut_visual.gd")
const LIMIT := Vector2(1.85, .65)
const DECOR := [
	[["res://assets/ingredients/bulb/F_BULB_TOMATO_RAW.glb","res://assets/ingredients/bulb/F_BULB_TOMATO_CUT.glb"], Vector2(2.90,-2.66), 7.0, .1],
	[["res://assets/ingredients/bulb/F_BULB_TOMATO_RAW.glb","res://assets/ingredients/bulb/F_BULB_TOMATO_CUT.glb"], Vector2(4.12,-2.58), 5.6, .4],
	[["res://assets/ingredients/sweep/F_SWEEP_CUCUMBER_RAW.glb","res://assets/ingredients/sweep/F_SWEEP_CUCUMBER_CUT.glb"], Vector2(-3.76,-2.43), 7.0, -.35],
	[["res://assets/ingredients/leaf/F_LEAF_SPRING_ONION_RAW.glb","res://assets/ingredients/leaf/F_LEAF_SPRING_ONION_CUT.glb"], Vector2(3.73,2.47), 7.4, .65],
	[["res://assets/ingredients/bulb/F_BULB_ONION_RAW.glb","res://assets/ingredients/bulb/F_BULB_ONION_CUT.glb"], Vector2(-3.85,2.37), 6.6, -.2],
]
@onready var fish: Node3D = $Fish
@onready var knife: Node3D = $Knife
@onready var camera: Camera3D = $Camera
@onready var aim: MeshInstance3D = $Aim
@onready var stats: Label = $Hud/UI/Stats/Rows/Text
@onready var reward_panel: Label=$Hud/UI/Stats/Rows/RewardText
@onready var reward_text: Label=reward_panel
@onready var cue: Label = $Hud/UI/Footer/Row/Cue
@onready var start_button: Button = $Hud/UI/Footer/Row/Start
var rng := RandomNumberGenerator.new()
var bag: Array[bool] = []
var garnish: Array[Node3D] = []
var marks: MultiMesh
var marks_count:=0
var mark_cursor:=0
var cursor := Vector2.ZERO
var strike := Vector2.ZERO
var fish_pos := Vector2.ZERO
var from := Vector2.ZERO
var destination := Vector2.ZERO
var yaw := 0.0
var base_yaw := 0.0
var end_yaw:=0.0
var dodge_style:=0
var taunt:=0
var knife_yaw:=0.0
var dodge := false
var hop := 0.0
var elapsed := 0.0
var reaction:=REACTION
var recovery:=RECOVERY
var reward_left:=0.0
var reward_active:=false
var remaining := ROUND_TIME
var strikes := 0
var hits := 0
var visual: FishVisual
var finished_fish := 0
var vegetables := 0
var running := false
var paused := false
var busy := false
var landed := false
var best := 0

func _ready() -> void:
	rng.randomize()
	# Shared board includes a small baked-in knife; the moving knife is the only one here.
	var fixed := $Board.find_child("K_CUTTING_BOARD_knife",true,false)
	if fixed: fixed.free()
	_fit_model($Fish/Model)
	_fit_model($Knife/Model)
	_fit_model($Reward/Model)
	var source:MeshInstance3D=$Fish/Model.find_children("*","MeshInstance3D",true,false)[0]
	visual=FishVisual.new()
	source.get_parent().add_child(visual)
	visual.transform=source.transform
	visual.setup(source)
	visual.ray_up=camera.global_basis.z/camera.global_basis.z.y
	_tint_knife()
	_make_marks()
	_scatter_details()
	$Hud/UI/Back.pressed.connect(request_back)
	start_button.pressed.connect(_start_or_resume)
	_reset()
	_set_cue("Tap the fish to chop")
	start_button.show()

# Center the transformed model on its local origin and keep its bottom on the plane.
func _fit_model(model: Node3D) -> void:
	var bounds := model.transform * View.model_bounds(model)
	model.position -= Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)

# Keep the shared knife geometry; only this minigame uses a warm handle.
func _tint_knife() -> void:
	for mesh: MeshInstance3D in $Knife/Model.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var mat:=mesh.get_active_material(i)
			if mat is StandardMaterial3D:
				var local:=mat.duplicate() as StandardMaterial3D
				var metal:bool=mat.resource_name=="M_Kit_Metal"
				local.albedo_color=Color("#d3d8d7") if metal else Color("#633d25")
				local.metallic=.52 if metal else .06
				local.roughness=.25 if metal else .48
				if metal:
					mesh.set_surface_override_material(i,local)
				else:
					var wood:=ShaderMaterial.new()
					wood.shader=preload("res://modes/entertainment/knife_handle.gdshader")
					mesh.set_surface_override_material(i,wood)
	var ferrule:=MeshInstance3D.new()
	var collar:=CylinderMesh.new()
	collar.top_radius=.016;collar.bottom_radius=.016;collar.height=.008;collar.radial_segments=16
	var brass:=StandardMaterial3D.new()
	brass.albedo_color=Color("#c79b57");brass.metallic=.72;brass.roughness=.25
	collar.material=brass;ferrule.mesh=collar
	$Knife/Model.add_child(ferrule)
	ferrule.position=Vector3(.014,.015,0)
	ferrule.rotation.z=PI*.5

func _spawn_garnish() -> void:
	for child in $Garnish.get_children(): child.free()
	garnish.clear()
	for spec in DECOR:
		var holder := Node3D.new()
		$Garnish.add_child(holder)
		holder.position = _point(spec[1])
		holder.rotation.y = spec[3]
		garnish.append(holder)
		_vegetable(holder,spec,false)

func _vegetable(holder: Node3D, spec: Array, cut: bool) -> void:
	for old in holder.get_children():old.free()
	var source:=load(spec[0][int(cut)]) as PackedScene
	# The existing cut food models already contain cut-face materials.
	# Several smaller clusters are spread independently across the board.
	for i in (4 if cut else 1):
		var model:=source.instantiate() as Node3D
		holder.add_child(model)
		model.scale=Vector3.ONE*float(spec[2])*(.52 if cut else 1.0)
		if cut:model.rotation.y=i*1.63
		_fit_model(model)
		if cut:model.position+=Vector3(cos(i*TAU/4.0)*.57,0,sin(i*TAU/4.0)*.46+(-.27 if spec[1].y>0. else .27))
	holder.set_meta("cut",cut)

func _make_marks() -> void:
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color("#79502d");material.roughness=.92;material.vertex_color_use_as_albedo=true
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(1,.003,1);mesh.material=material
	marks=MultiMesh.new()
	marks.transform_format=MultiMesh.TRANSFORM_3D;marks.use_colors=true;marks.mesh=mesh;marks.instance_count=MARK_LIMIT
	var node:=MultiMeshInstance3D.new()
	node.multimesh=marks
	$Marks.add_child(node)

func _scatter_details() -> void:
	var mesh:=BoxMesh.new()
	mesh.size=Vector3.ONE
	var salt:=StandardMaterial3D.new()
	salt.albedo_color=Color("#e9e2cf");salt.roughness=.69;mesh.material=salt
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=45
	var decoration_rng:=RandomNumberGenerator.new();decoration_rng.seed=94
	for i in mm.instance_count:
		var center:=Vector2(-3.5,1.7) if i<15 else (Vector2(3.7,-1.5) if i<30 else Vector2(2.5,2.8))
		var p:=center+Vector2(decoration_rng.randf_range(-.65,.65),decoration_rng.randf_range(-.45,.45))
		var size:=decoration_rng.randf_range(.025,.055)
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,decoration_rng.randf()*TAU)*Basis.from_scale(Vector3(size,size*.7,size)),_point(p,BOARD_Y+size*.35)))
	var node:=MultiMeshInstance3D.new();node.multimesh=mm;add_child(node)

func _reset() -> void:
	marks_count=0;mark_cursor=0;marks.visible_instance_count=0
	_spawn_garnish()
	bag.clear()
	hits=0; finished_fish=0; strikes=0; vegetables=0; remaining=ROUND_TIME
	reward_left=0.; reward_active=false; knife_yaw=0.
	fish_pos=Vector2.ZERO; cursor=Vector2.ZERO; yaw=0; hop=0
	busy=false; landed=false; dodge=false; paused=false
	fish.visible=true; fish.scale=Vector3.ONE
	visual.reset()
	$Reward.hide()
	_place_objects()
	_update_stats()

func _start_or_resume() -> void:
	if running and not paused:return
	if paused:paused=false
	else:
		_reset()
		running=true
	start_button.hide()
	_cut_cue()

func _next_fish() -> void:
	# One fixed reward window; no accumulating hidden fragments or new rounds.
	reward_active=false;reward_left=0.
	visual.reset()
	fish_pos=Vector2.ZERO;yaw=0.
	_set_cue("Another slippery fish!")

func _point(p: Vector2, height := BOARD_Y) -> Vector3:
	return Vector3(p.x,height,p.y)

func _board_point(screen: Vector2) -> Vector2:
	var ray := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	var hit = Plane(Vector3.UP,BOARD_Y).intersects_ray(ray,dir)
	return Vector2(hit.x,hit.z) if hit != null else Vector2(999,999)

func _inside(p: Vector2) -> bool:
	return absf(p.x)<4.65 and absf(p.y)<3.2

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			request_back()
		elif event.keycode == KEY_SPACE:
			if running: _chop(cursor)
			else: _start_or_resume()
		return
	if event is InputEventMouseMotion and not busy:
		var p := _board_point(event.position)
		if _inside(p): cursor=p
	elif event is InputEventScreenTouch and event.pressed:
		_chop(_board_point(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
		_chop(_board_point(event.position))

func _over_fish(p: Vector2) -> bool:
	return visual.pick(_point(p))>=0

# A shuffled 25-attempt bag: 24 genuine evasions and one sleepy opening.
# Off-target taps do not consume the opening. Exact hit still needs overlap.
func _evades() -> bool:
	if bag.is_empty():
		bag.resize(25)
		bag.fill(true)
		bag[24]=false
		for i in range(bag.size()-1,0,-1):
			var j:=rng.randi_range(0,i)
			var v:=bag[i]; bag[i]=bag[j]; bag[j]=v
	return bag.pop_back()

func _chop(p: Vector2) -> void:
	if not running or paused or busy or not _inside(p): return
	cursor=p;strike=p;strikes+=1
	busy=true;elapsed=0;landed=false
	reaction=.14 if reward_active else REACTION
	recovery=.17 if reward_active else RECOVERY
	from=fish_pos;base_yaw=yaw
	var aimed:=_over_fish(p)
	knife_yaw=visual.cut_yaw() if aimed else 0.
	dodge=not reward_active and aimed and _evades()
	if dodge:
		destination=Vector2(-LIMIT.x if p.x>=0 else LIMIT.x,-LIMIT.y if p.y>=0 else LIMIT.y)
		dodge_style=rng.randi_range(0,3)
		end_yaw=-(p-destination).angle()-PI*.5+rng.randf_range(-.15,.15)
		end_yaw=base_yaw+wrapf(end_yaw-base_yaw,-PI,PI)
		if dodge_style==2:end_yaw+=TAU
		var half_x:=absf(cos(end_yaw))*2.25+absf(sin(end_yaw))*.80
		var half_z:=absf(sin(end_yaw))*2.25+absf(cos(end_yaw))*.80
		destination.x=clampf(destination.x,-maxf(0.,4.4-half_x),maxf(0.,4.4-half_x))
		destination.y=clampf(destination.y,-maxf(0.,2.55-half_z),maxf(0.,2.55-half_z))
		hop=[.32,.90,1.25,.68][dodge_style]
		taunt=rng.randi_range(0,TAUNTS.size()-1)
		_set_cue(TAUNTS[taunt])
	$Effects.play(&"knife")
	_update_stats()

func _process(dt: float) -> void:
	if paused:return
	if running:
		remaining=maxf(0.,remaining-dt)
		if reward_active:reward_left=maxf(0.,reward_left-dt)
		if not busy:
			if remaining<=0.:_finish()
			elif reward_active and reward_left<=0.:_next_fish()
	if busy:
		elapsed+=dt
		if dodge and not landed:
			var t:=clampf(elapsed/reaction,0.,1.)
			fish_pos=from.lerp(destination,smoothstep(0.,1.,t))
			yaw=lerpf(base_yaw,end_yaw,smoothstep(0.,1.,t))
		if not landed and elapsed>=reaction:
			landed=true
			_place_objects()
			_impact()
		if elapsed>=reaction+recovery:
			busy=false;landed=false;dodge=false
			if remaining<=0.:_finish()
			elif reward_active and reward_left<=0.:_next_fish()
	visual.advance(dt)
	_place_objects()
	if running:_update_stats()

func _impact() -> void:
	$Effects.play(&"chop")
	var first:=not reward_active
	if remaining>0. and (first or reward_left>0.) and visual.cut(_point(strike)):
		hits+=1
		if first:
			reward_active=true;reward_left=CUT_WINDOW;finished_fish+=1
		_cut_cue()
		$Effects.play(&"combo")
	else:
		var cut:=false
		for i in garnish.size():
			var holder:=garnish[i]
			var p:=Vector2(holder.position.x,holder.position.z)
			if not holder.get_meta("cut") and strike.distance_to(p)<.62:
				_vegetable(holder,DECOR[i],true)
				vegetables+=1; cut=true
				_set_cue("Chopped a vegetable!")
				break
		if not cut:
			if visual.fragmented(): _cut_cue()
			else: _set_cue(TAUNTS[taunt] if dodge else "That was the board!")
		_cut_mark(strike)
	_update_stats()

func _cut_mark(p: Vector2) -> void:
	# Persistent fine cuts aligned with the actual blade; one batched draw.
	var length:=.44+fmod(strikes*.173,.39)
	var width:=.007+fmod(strikes*.0019,.007)
	var basis:=Basis(Vector3.UP,knife_yaw)*Basis.from_scale(Vector3(width,1,length))
	marks.set_instance_transform(mark_cursor,Transform3D(basis,_point(p,BOARD_Y+.002)))
	marks.set_instance_color(mark_cursor,Color(.78+fmod(strikes*.071,.20),.80,.72))
	mark_cursor=(mark_cursor+1)%MARK_LIMIT
	marks_count=mini(marks_count+1,MARK_LIMIT)
	marks.visible_instance_count=marks_count

func _place_objects() -> void:
	var t:=clampf(elapsed/reaction,0.,1.) if busy else 0.
	var leap:=sin(t*PI) if dodge and busy and not landed else 0.
	var lift:=leap*hop
	fish.position=_point(fish_pos,BOARD_Y+lift)
	fish.rotation.y=yaw
	fish.rotation.x=0. if visual.fragmented() else sin(Time.get_ticks_msec()*.004)*.045 + leap*[.35,1.05,1.2,.55][dodge_style]
	fish.rotation.z=leap*[.25,.4,-.70,1.15][dodge_style]
	var knife_h:=1.78
	if busy:
		knife_h=lerpf(.025,1.78,1.-t*t) if not landed else lerpf(.025,1.78,clampf((elapsed-reaction)/recovery,0.,1.))
	knife.position=_point(strike if busy else cursor,BOARD_Y+knife_h)
	knife.rotation.y=knife_yaw
	knife.rotation.z=lerpf(-.15,0.,t) if busy else -.15
	aim.position=_point(strike if busy else cursor,BOARD_Y+.014)
	aim.visible=running and not paused

func _update_stats() -> void:
	stats.text=tr("Time %d  Fish %d  Cuts %d  Veg %d") % [ceili(remaining),finished_fish,hits,vegetables]
	reward_panel.visible=reward_active and running
	if reward_panel.visible:reward_text.text=tr("Chop window %.1fs") % reward_left

func _cut_cue() -> void:
	if visual.complete():
		_set_cue("Finely chopped! Keep going")
	elif visual.fragmented():
		cue.text=tr("Keep chopping the pieces (%d)") % visual.parts.size()
	else: _set_cue("Tap the fish to chop")

func _set_cue(text: String) -> void:
	cue.text=tr(text)

func _finish() -> void:
	running=false;busy=false;reward_panel.hide()
	best=maxi(best,finished_fish)
	_set_cue("")
	cue.text=tr("Caught %d fish / %d cuts · best %d") % [finished_fish,strikes,best]
	start_button.text=tr("Again")
	start_button.show()
	$Effects.play(&"win")

func request_back() -> void:
	back_requested.emit()

func suspend_for_background() -> void:
	if running:
		paused=true
		start_button.text=tr("Resume")
		start_button.show()
		_set_cue("Paused")

func resume_from_background() -> void:
	pass # Explicit resume keeps the timer fair after backgrounding.
