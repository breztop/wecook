extends CPUParticles3D
## Presentation only. The actual station snapshot enables this emitter.
## Three tiny procedural meshes are shared by all instances; no texture asset.
@export_enum("Steam", "Grill heat", "Rinse splash", "Smoke") var effect_type := 0
static var _meshes: Dictionary = {}
static var _soft_mask: GradientTexture2D
var _active := false

func _ready() -> void:
	emitting = false
	visible = false
	if effect_type == 2:
		amount = 8
		lifetime = .38
		emission_shape = EMISSION_SHAPE_SPHERE
		emission_sphere_radius = .021
		direction = Vector3.UP
		spread = 62.0
		gravity = Vector3(0,-2.5,0)
		initial_velocity_min = .26
		initial_velocity_max = .58
		scale_amount_min = .55
		scale_amount_max = 1.0
	elif effect_type == 3:
		amount = 9
		lifetime = 1.55
		emission_shape = EMISSION_SHAPE_BOX
		emission_box_extents = Vector3(.12,.018,.12)
		direction = Vector3.UP
		spread = 17.0
		gravity = Vector3(0,.045,0)
		initial_velocity_min = .42
		initial_velocity_max = .64
		scale_amount_min = .65
		scale_amount_max = 1.25
	else:
		amount = 10 if effect_type == 0 else 7
		lifetime = 1.30 if effect_type == 0 else .94
		emission_shape = EMISSION_SHAPE_BOX
		emission_box_extents = Vector3(.23,.018,.19)
		direction = Vector3.UP
		spread = 16.0 if effect_type == 0 else 22.0
		gravity = Vector3(0,.06,0)
		initial_velocity_min = .24 if effect_type == 0 else .17
		initial_velocity_max = .48 if effect_type == 0 else .37
		scale_amount_min = .52
		scale_amount_max = 1.0
	mesh = _mesh_for(effect_type)
	color_ramp = _fade(effect_type)

func set_active(active: bool) -> void:
	if _active == active:return
	_active = active
	if active:
		show()
		restart()
		emitting = true
	else:
		emitting = false
		hide()

func _fade(kind: int) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0,.15,.65,1])
	if kind == 2:
		g.colors = PackedColorArray([Color(1,1,1,0),Color(.81,.96,1,.9),Color(.68,.92,1,.72),Color(.65,.9,1,0)])
	elif kind == 3:
		g.colors = PackedColorArray([Color(.35,.30,.32,0),Color(.27,.24,.27,.76),Color(.42,.36,.39,.43),Color(.53,.49,.51,0)])
	elif kind == 1:
		g.colors = PackedColorArray([Color(1,.81,.57,0),Color(1,.88,.72,.43),Color(1,.94,.84,.24),Color(1,1,1,0)])
	else:
		g.colors = PackedColorArray([Color(1,1,1,0),Color(.94,.98,1,.63),Color(.88,.94,1,.37),Color(1,1,1,0)])
	return g

func _mesh_for(kind: int) -> Mesh:
	# Smoke uses the exact steam quad and material, with a darker ramp.
	if kind == 3: kind = 0
	if _meshes.has(kind):return _meshes[kind]
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	if kind == 2:
		var bead := SphereMesh.new()
		bead.radius = .014
		bead.height = .028
		bead.radial_segments = 8
		bead.rings = 3
		material.albedo_color = Color(.63,.90,.99,.85)
		bead.material = material
		_meshes[kind] = bead
	else:
		if _soft_mask == null:
			var mask := Gradient.new()
			mask.offsets = PackedFloat32Array([0,.38,.76,1])
			mask.colors = PackedColorArray([Color(1,1,1,.85),Color(1,1,1,.65),Color(1,1,1,.16),Color(1,1,1,0)])
			_soft_mask = GradientTexture2D.new()
			_soft_mask.width=64
			_soft_mask.height=64
			_soft_mask.fill=GradientTexture2D.FILL_RADIAL
			_soft_mask.fill_from=Vector2(.5,.5)
			_soft_mask.fill_to=Vector2(1.0,.5)
			_soft_mask.gradient=mask
		var quad := QuadMesh.new()
		quad.size = Vector2(.39,.39) if kind == 0 else Vector2(.30,.30)
		material.albedo_texture = _soft_mask
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		quad.material = material
		_meshes[kind] = quad
	return _meshes[kind]
