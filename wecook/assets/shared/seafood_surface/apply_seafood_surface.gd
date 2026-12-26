@tool
extends EditorScenePostImport
const FINISH = preload("res://assets/shared/seafood_surface/seafood_micro_detail.gdshader")

func _post_import(scene: Node) -> Object:
	var file := get_source_file().get_file()
	var selection: Array[String] = []
	var finish := 0
	var density := 85.0
	var strength := 0.24
	match file:
		"LIVING_CRAB_DIRTY.glb":
			selection.assign(["crab","crab_dark","crab_light"])
		"LIVING_LOBSTER_DIRTY.glb":
			selection.assign(["lobster","lobster_dark","lobster_tail","lobster_light","lobster_joint"])
			density=82.0
		"crisp_fillet_unit.glb":
			selection.assign(["crisp","crumb_dark","crisp_gold"])
			finish=1
			density=115.0
			strength=.32
		"maki_rice_nori_unit.glb":
			selection.assign(["seaweed","rice","cream"])
			finish=2
			density=118.0
			strength=.22
		"K_SEAFOOD_GRILL.glb":
			selection.assign(["metal","iron"])
			finish=3
			density=105.0
			strength=.21
		"K_SEAFOOD_RINSE_STATION.glb":
			selection.assign(["steel","steel_dark"])
			finish=3
			density=105.0
			strength=.21
		_:
			return scene
	var stack: Array[Node] = [scene]
	var visited := {}
	var out := {}
	while not stack.is_empty():
		var current: Node = stack.pop_back()
		for child in current.get_children():
			stack.append(child)
		if not current is MeshInstance3D:
			continue
		var instance := current as MeshInstance3D
		if instance.mesh == null or visited.has(instance.mesh):
			continue
		visited[instance.mesh]=true
		for i in instance.mesh.get_surface_count():
			var old := instance.mesh.surface_get_material(i) as StandardMaterial3D
			if old == null or not selection.has(old.resource_name):
				continue
			var new_mat := out.get(old) as ShaderMaterial
			if new_mat == null:
				new_mat=ShaderMaterial.new()
				new_mat.resource_name=old.resource_name
				new_mat.shader=FINISH
				new_mat.set_shader_parameter("original_color",old.albedo_color)
				new_mat.set_shader_parameter("original_roughness",old.roughness)
				new_mat.set_shader_parameter("original_metallic",old.metallic)
				new_mat.set_shader_parameter("finish",finish)
				new_mat.set_shader_parameter("grain_density",density)
				new_mat.set_shader_parameter("detail_strength",strength)
				out[old]=new_mat
			instance.mesh.surface_set_material(i,new_mat)
	print("SEAFOOD_DETAIL_IMPORT ",file," ",out.size()," materials")
	return scene
