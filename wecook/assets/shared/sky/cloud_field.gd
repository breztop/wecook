extends Node3D
## Layered moving cloud banks, one MultiMesh per cluster. Only their transform
## changes with the room clock. No collision, independent of gameplay.
const MATERIAL := preload("res://assets/shared/sky/cloud_volume.gdshader")
static var _mesh: SphereMesh
var rows: Array[Node3D] = []

static func puff_mesh() -> SphereMesh:
	if _mesh == null:
		_mesh = SphereMesh.new()
		_mesh.radial_segments = 16
		_mesh.rings = 8
		var material := ShaderMaterial.new()
		material.shader = MATERIAL
		_mesh.material = material
	return _mesh

func _ready() -> void:
	for i in 16:
		var rng := RandomNumberGenerator.new()
		rng.seed = 48171+i*217
		var group := MultiMeshInstance3D.new()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = puff_mesh()
		batch.instance_count = 10
		for j in 10:
			var lower := j < 6
			var u := (j%6-2.5) if lower else (j-7.5)
			var center := Vector3(u*.94, rng.randf_range(-.23,.21) if lower else .72+rng.randf_range(-.18,.25), rng.randf_range(-.8,.8))
			var size := Vector3(rng.randf_range(2.15,3.2),rng.randf_range(1.35,2.1),rng.randf_range(2.2,3.3))
			batch.set_instance_transform(j,Transform3D(Basis.from_scale(size),center))
		group.multimesh = batch
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(group)
		rows.append(group)
		var depth := .68 if i>=10 else 1.0
		group.scale = Vector3.ONE*depth
		group.rotation.y = rng.randf_range(-.3,.3)
	seek(0.0)

func seek(seconds:float) -> void:
	for i in rows.size():
		var far := i>=10
		var x := (i%5-2.0)*7.4+sin(i*3.2)*1.5
		var z := fposmod(i*7.31 + seconds*(.62 if far else 1.12), 42.0)-21.0
		rows[i].position = Vector3(x+sin(seconds*.24+i)*.45,-5.8 if far else -3.8,z)
