@tool
extends Node3D
## Visual-only grouping for exact repeated opaque geometry. Uses the original PackedScene
## mesh (including its imported LODs and materials); no copied meshes, timers or game logic.
## Packing placements keeps source artwork editable and leaves transparent sorting untouched.
@export var source: PackedScene
@export var offsets: PackedVector3Array
@export var orientations: PackedVector3Array
@export var sizes: PackedVector3Array

func _ready() -> void:
	if source == null:
		return
	var count: int = offsets.size()
	if count == 0 or orientations.size() != count or sizes.size() != count:
		push_error("Invalid opaque art batch placement list.")
		return
	var model := source.instantiate()
	var source_meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	# Fallback is the original authored instances. Never batch an unexpected hierarchy,
	# transparent surfaces, custom surface overrides or a non-default shadow setting.
	if not model is Node3D or source_meshes.size() != 1:
		model.free()
		_add_fallback(count)
		return
	var sample := source_meshes[0] as MeshInstance3D
	if sample.get_parent() != model or not _eligible(sample):
		model.free()
		_add_fallback(count)
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = sample.mesh
	multimesh.instance_count = count
	var relative: Transform3D = (model as Node3D).transform * sample.transform
	for i in count:
		multimesh.set_instance_transform(i, _placement(i) * relative)
	var batch := MultiMeshInstance3D.new()
	batch.name = "RepeatedOpaqueGeometry"
	batch.multimesh = multimesh
	# Generated child is not assigned an editor owner, so it is not serialized into TSCN.
	add_child(batch)
	model.free()

func _eligible(sample: MeshInstance3D) -> bool:
	if sample.mesh == null or sample.material_override != null or sample.material_overlay != null:
		return false
	if sample.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
		return false
	for i in sample.mesh.get_surface_count():
		if sample.get_surface_override_material(i) != null:
			return false
		var mat := sample.mesh.surface_get_material(i)
		if not mat is BaseMaterial3D or (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return false
	return true

func _placement(i: int) -> Transform3D:
	# Node3D uses YXZ Euler order and local-axis scaling (same as source TSCN).
	var basis := Basis.from_euler(orientations[i]) * Basis.from_scale(sizes[i])
	return Transform3D(basis, offsets[i])

func _add_fallback(count: int) -> void:
	for i in count:
		var model := source.instantiate() as Node3D
		if model == null:
			return
		model.transform = _placement(i) * model.transform
		add_child(model)
