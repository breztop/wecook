extends RefCounted
## Only opt in explicitly designated, non-interactive visual regions.
## Spatial cells keep culling local, and original nodes remain available for QA.
# Multi-surface is opt-in for the static restaurant street. Existing callers
# retain the same eligibility and single-surface behavior.
static func batch_region(region: Node3D, cell_size := 4.0, minimum := 4, allow_multi := false) -> int:
	if not enabled():
		return 0
	var groups := {}
	var inverse := region.global_transform.affine_inverse()
	_collect(region, region, inverse, cell_size, groups, allow_multi)
	var batches := 0
	for members: Array in groups.values():
		if members.size() < minimum:
			continue
		var first: MeshInstance3D = members[0]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = first.mesh
		multi.instance_count = members.size()
		for i in members.size():
			multi.set_instance_transform(i, inverse * members[i].global_transform)
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multi
		# A multi-surface imported mesh keeps each authored surface material.
		# Only a real original global override may become a global override.
		instance.material_override = first.get_active_material(0) if first.mesh.get_surface_count() == 1 else first.material_override
		instance.cast_shadow = first.cast_shadow
		instance.layers = first.layers
		instance.gi_mode = first.gi_mode
		instance.lod_bias = first.lod_bias
		instance.extra_cull_margin = first.extra_cull_margin
		region.add_child(instance)
		for member in members:
			member.hide()
		batches += 1
	return batches

static func _collect(node: Node, region: Node3D, inverse: Transform3D, cell_size: float, groups: Dictionary, allow_multi: bool) -> void:
	if node != region:
		if node.get_script() != null or node is Skeleton3D or node is CollisionObject3D or node is AnimationPlayer or node is AnimationTree:
			return
		if node is Node3D and not node.visible:
			return
	if node is MeshInstance3D:
		var m: MeshInstance3D = node
		if m.mesh != null and (m.mesh.get_surface_count() == 1 or (allow_multi and m.mesh.get_surface_count() > 1)) and m.material_overlay == null and m.transparency == 0.0 and m.visibility_range_begin == 0.0 and m.visibility_range_end == 0.0 and m.global_transform.basis.determinant() > 0 and m.skin == null:
			var materials: Array[int] = []
			for surface in m.mesh.get_surface_count():
				var mat := m.get_active_material(surface)
				if not mat is StandardMaterial3D or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					materials.clear()
					break
				# MultiMesh cannot represent per-surface overrides. Reject
				# them unless the effective material is already on Mesh.
				if m.mesh.get_surface_count() > 1 and m.material_override == null and mat != m.mesh.surface_get_material(surface):
					materials.clear()
					break
				materials.append(mat.get_rid().get_id())
			if materials.size() == m.mesh.get_surface_count():
				var pos := (inverse * m.global_transform).origin
				var cell := Vector2i(floori(pos.x / cell_size), floori(pos.z / cell_size)) if cell_size > 0.0 else Vector2i.ZERO
				var key := str([m.mesh.get_rid().get_id(), materials, m.cast_shadow, m.layers, m.gi_mode, m.lod_bias, m.extra_cull_margin, cell])
				if not groups.has(key):
					groups[key] = []
				groups[key].append(m)
	for child in node.get_children():
		_collect(child, region, inverse, cell_size, groups, allow_multi)

## Auto enables on real GPUs, disables known slow software adapters.
static func enabled() -> bool:
	if OS.get_environment("WECOOK_DISABLE_STATIC_BATCHING") == "1":
		return false
	if OS.get_environment("WECOOK_ENABLE_STATIC_BATCHING") == "1":
		return true
	var mode := str(ProjectSettings.get_setting("wecook/performance/static_batching", "auto"))
	if mode == "off":
		return false
	if mode == "on":
		return true
	var adapter := RenderingServer.get_video_adapter_name().to_lower()
	for software in ["llvmpipe", "softpipe", "swiftshader", "software rasterizer", "basic render driver"]:
		if software in adapter:
			return false
	return true
