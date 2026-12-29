extends "res://kitchen/world/stage_scenery.gd"

# Decorative city blocks are entirely outside the playable raised decks.
# Keep the road/gates/traffic as the original chapter deck and controller.
const PLANTER := preload("res://assets/shared/environment/urban/planter_box.tscn")
const SHOP_A := preload("res://assets/map/LS_CS_SHOP_A.glb")
const SHOP_B := preload("res://assets/map/LS_CS_SHOP_B.glb")
const CART := preload("res://assets/map/LS_CS_SUSHI_CART.glb")
const STALL := preload("res://assets/map/LS_CS_RAMEN_STALL.glb")
const LANTERNS := preload("res://assets/map/LS_CS_LANTERN_STRING.glb")
const TREE := preload("res://assets/map/LS_CS_BLOSSOM_TREE.glb")
const LAMP := preload("res://assets/map/LS_PROP_LAMP.glb")
const FLOWER := preload("res://assets/map/LS_PROP_FLOWER.glb")
const BUSH := preload("res://assets/map/LS_PROP_BUSH.glb")
const BENCH := preload("res://assets/map/LS_DL_CMP_BENCH.glb")
const Batch := preload("res://kitchen/world/static_mesh_batch.gd")
const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")

var street := Art.new()
var dress := Art.new()


func _ready() -> void:
	# The generic Street theme was instantiated and then hidden by
	# shift_motion._dress(). Do not allocate that unused market assembly.
	add_child(art)
	add_child(bank)
	add_child(sky)
	water = art.box(Vector3(0,-2,0),Vector3(95,0.2,95),"463735")
	add_child(street)
	add_child(dress)
	_build_roads()
	_build_shops()
	_build_promenade()
	# The small storefront set is one rigid region. Multi-surface GLB
	# meshes are safe to instance when authored surface materials match.
	Batch.batch_region(street, 0.0, 2, true)
	Batch.batch_region(dress, 0.0, 2, true)


func _pavers() -> ShaderMaterial:
	# A single planar material replaces hundreds of separate paving bricks.
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
varying vec2 world_xz;
void vertex() { world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 uv = world_xz / vec2(0.68,0.50);
	uv.x += 0.5*mod(floor(uv.y),2.0);
	vec2 cell = floor(uv);
	vec2 edge = min(fract(uv),1.0-fract(uv));
	vec2 aa = max(fwidth(uv),vec2(0.001));
	float grout = 1.0-smoothstep(0.025,0.025+aa.x,edge.x)*smoothstep(0.025,0.025+aa.y,edge.y);
	float tint = fract(sin(dot(cell,vec2(127.1,311.7))) * 43758.5453);
	ALBEDO = mix(mix(vec3(0.46,0.40,0.37),vec3(0.55,0.47,0.42),tint),vec3(0.30,0.28,0.29),grout*0.46);
	ROUGHNESS = 0.82;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


func _build_roads() -> void:
	var paving := _pavers()
	# Sidewalk framing is below the original kitchen tiles (y=0).
	# It is a visual apron only; it does not add a traversable floor.
	for side in [-1,1]:
		var apron := street.box(Vector3(side*9.40,-0.62,0),Vector3(12.9,0.39,31),"b09786")
		apron.material_override = paving
		apron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var kerb := street.box(Vector3(side*3.04,-0.34,0),Vector3(0.22,0.23,31),"b4947a")
		kerb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for z in [-10.0,10.0]:
			var curb_end := street.box(Vector3(side*9.50,-0.39,z),Vector3(12.4,0.13,0.18),"7c6e69")
			curb_end.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Subtle edge under the raised deck front/back, as a stone urban plinth.
		for z in [-4.86,4.86]:
			street.box(Vector3(side*6.49,-0.20,z),Vector3(7.08,0.30,0.22),"81726c")
	for side in [-1,1]:
		# Match the road deck's width, paint, and line frequency beyond the
		# visible crosswalk. Slope gently down at the noninteractive edge.
		var base := street.box(Vector3(0,-0.30,side*10.8),Vector3(5.90,0.18,12.04),"535062")
		base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for j in range(4):
			var z: float = side*(5.9+j*1.45)
			street.box(Vector3(0,-0.199,z),Vector3(0.11,0.013,0.86),"f9e8d2").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for x in [-2.78,2.78]:
			street.box(Vector3(x,-0.198,side*10.8),Vector3(0.08,0.013,12.04),"ffbe41").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# A small service curb/step makes the boundary read as raised.
		street.box(Vector3(0,-0.13,side*4.79),Vector3(5.90,0.20,0.15),"343643")


func _place(scene: PackedScene, at: Vector3, span: float, yaw := 0.0) -> Node3D:
	var node := dress.prop(scene,at,span,yaw)
	var bounds := ItemView.model_bounds(node)
	# prop() centers models. Anchor their actual lower face to the pavement.
	node.position.y += at.y - (node.position.y + bounds.position.y*node.scale.y)
	if span <= 2.1:
		for mesh in node.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _build_shops() -> void:
	# Two outer stalls from the normal chapter dressing sit at ±11.71.
	# Fill the rear city frontage, leaving the middle road open.
	for side in [-1,1]:
		for column in range(2):
			var x: float = side*(4.75+column*3.35)
			_place(SHOP_A if (column + int(side>0))%2 == 0 else SHOP_B,
				Vector3(x,-0.39,-7.10),2.94,PI)
		_place(LANTERNS,Vector3(side*6.75,-0.37,-6.52),4.5)
		_place(CART if side < 0 else STALL,Vector3(side*11.15,-0.39,-3.0),2.0,side*PI/2)
		_place(TREE,Vector3(side*12.10,-0.40,1.95),3.10,side*0.42)


func _build_promenade() -> void:
	for side in [-1,1]:
		# Keep the foreground low so the camera never masks a station or chef.
		for x in [4.08,8.76,12.06]:
			var at := Vector3(side*x,-0.42,6.47)
			_place(PLANTER,at,0.90)
			_place(FLOWER,at+Vector3.UP*0.32,0.74,side*0.30)
		_place(BENCH,Vector3(side*6.50,-0.39,7.48),1.62,side*0.06)
		for z in [-5.95,5.92]:
			_place(LAMP,Vector3(side*3.85,-0.39,z),1.72)
		for z in [-4.85,-0.93,3.98]:
			_place(PLANTER,Vector3(side*11.0,-0.42,z),.82)
			_place(BUSH,Vector3(side*11.0,-0.18,z),0.84,z*0.31)
