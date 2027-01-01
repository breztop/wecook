extends SceneTree

const District := preload("res://ui/district.gd")
const Route := preload("res://ui/route_map.gd")
const Terrain := preload("res://ui/map_terrain.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, why: String) -> void:
	if not condition:
		failures += 1
		push_error(why)


func _run() -> void:
	# The district-specific terrain/foam cache must never replace the co-op
	# mesh and texture. Exercise a round-trip between all three worlds.
	var world := Terrain.new()
	world.generate_island()
	var main_land := world.build()
	var main_mesh := main_land.mesh
	main_land.free()
	var ocean := ShaderMaterial.new()
	ocean.shader = preload("res://assets/shaders/map_sea.gdshader")
	world.bind_coast(ocean)
	var main_coast: Texture2D = ocean.get_shader_parameter("coast")
	var meshes: Array[Mesh] = []
	var coasts: Array[Texture2D] = []
	for id in [&"restaurant",&"arena",&"restaurant",&"arena"]:
		var route := Route.new()
		route.district = id
		check(route.prepare_next(), "district prebuilt off-tree")
		root.add_child(route)
		var terrain = route.vehicle.terrain
		check(route.vehicle.limit.is_equal_approx(District.ARENA_EXTENT if id == &"arena" else Vector3(17,0,33)), "district vehicle limit")
		print("DISTRICT OBSTACLES ",id," ",route.vehicle.obstacles.size())
		# Old restaurant stops 0..11 each reserve one storefront and tree;
		# appended stops 12 and 13 each add one storefront and one tree.
		# The tenth wrap arena adds two more matching storefront reservations.
		check(route.vehicle.obstacles.size() == (53 if id == &"arena" else 28), "authored obstacle count")
		check(route.details.instances.is_empty(), "shared detail batches flushed")
		check(route.has_node("Meadow") and route.has_node("Scree"), "coastal decoration")
		check(is_equal_approx(route.camera.environment.ambient_light_energy, .235 * .86), "co-op ambient lighting")
		var ocean_material: ShaderMaterial
		var land: MeshInstance3D
		for child in route.get_children():
			if child is MeshInstance3D:
				if child.material_override is ShaderMaterial and child.material_override.shader == ocean.shader:
					ocean_material = child.material_override
				if child.mesh == terrain.district_surfaces[id]:
					land = child
		check(land != null and land.mesh != main_mesh, "own hex terrain")
		check(ocean_material != null and ocean_material.get_shader_parameter("coast") != main_coast, "own coastal distance")
		check(terrain.surface == main_mesh and terrain.coast_map == main_coast, "campaign cached surface preserved")
		if meshes.size() >= 2:
			check(meshes[meshes.size()-2] == land.mesh, "district mesh reused")
			check(coasts[coasts.size()-2] == ocean_material.get_shader_parameter("coast"), "district foam reused")
		meshes.append(land.mesh)
		coasts.append(ocean_material.get_shader_parameter("coast"))
		for i in (District.ARENA_STOPS.size() if id == &"arena" else District.SHOPS.size()):
			var p := route.stop(i)
			check(p == (District.arena_stop(i) if id == &"arena" else District.stop(i)), "configured stop positions")
			check(route.vehicle.clear_at(p,0), "reachable parking")
			check(terrain.floor_at(p) == 0, "terrain under parking")
		if id == &"arena":
			check(route.has_node("Streets") and route.get_node("Landing").multimesh.instance_count == District.ARENA_STOPS.size(), "all arena landings and connected street network")
			check(route.flags.size() == District.ARENA_STOPS.size() and route.labels.size() == District.ARENA_STOPS.size(), "all arena stop markers")
			for index in route.labels.size():check(route.labels[index].text=="%02d"%(index+1),"numbered flags")
			for sample in range(-8,9):
				check(route.vehicle.clear_at(Vector3(sample,0,0),0), "clear arena through road")
				check(route.vehicle.clear_at(Vector3(sample,0,7.4),0), "clear arena loop")
			for x in [-8,0,8]:
				for z in 8:
					check(route.vehicle.clear_at(Vector3(x,0,z),0), "clear arena loop cross road")
			for z in range(8,15):
				check(route.vehicle.clear_at(Vector3(8,0,z),0), "clear southeast arena spur")
				check(route.vehicle.clear_at(Vector3(-8,0,z),0), "clear southwest arena spur")
			for x in [-1.62,1.62]:
				check(is_equal_approx(route.vehicle.obstacles.get(Vector3(0,0,17.2)+Vector3(0,0,3.55)+Vector3(x,0,.12),-1.0),1.32*1.32),"authored ninth arena storefront reservation")
			for x in range(8,15):
				check(route.vehicle.clear_at(Vector3(x,0,14),0), "clear tenth arena east spur")
			for z in [-1.62,1.62]:
				check(is_equal_approx(route.vehicle.obstacles.get(Vector3(14,0,14)+Vector3(3.55,0,0)+Vector3(.12,0,z),-1.0),1.32*1.32),"authored tenth arena storefront reservation")
			var crowd := 0
			var batches := 0
			for child in route.get_children():
				if child is MultiMeshInstance3D and str(child.name).begins_with("StandCrowd_"):
					batches += 1
					crowd += child.multimesh.instance_count
			check(batches == 4 and crowd == 144,"arena audience batched")
		else:
			check(route.has_node("Streets") and route.get_node("Landing").multimesh.instance_count == District.SHOPS.size(), "restaurant street network")
			# Freeze the historic parking coordinates and their
			# authored obstacles; stop13 is the new venue.
			var stable := [Vector3(-10,0,-9),Vector3(0,0,-9),Vector3(10,0,-9),
				Vector3(-10,0,0),Vector3(0,0,0),Vector3(10,0,0),
				Vector3(-10,0,9),Vector3(0,0,9),Vector3(10,0,9),
				Vector3(-10,0,18),Vector3(0,0,18),Vector3(10,0,18),Vector3(-10,0,27),Vector3(0,0,27)]
			check(District.SHOPS.size()==stable.size(),"exact thirteen old stops plus new stop13")
			for i in stable.size():
				var p:Vector3=stable[i]
				check(route.stop(i)==p,"stable restaurant parking "+str(i))
				check(is_equal_approx(route.vehicle.obstacles.get(p+Vector3(0,0,-4.3),-1.0),2.7*2.7),"unchanged shop reservation "+str(i))
				check(is_equal_approx(route.vehicle.obstacles.get(p+Vector3(3,0,-4.5),-1.0),1.14*1.14),"unchanged tree reservation "+str(i))
			for z in range(9,28):
				check(route.vehicle.clear_at(Vector3(-5,0,z),0),"clear existing-to-new southern road")
			for x in range(-10,1):
				check(route.vehicle.clear_at(Vector3(x,0,27),0),"clear approach to new stop13")
		route.queue_free()
		await process_frame
	check(meshes[0] != meshes[1] and coasts[0] != coasts[1], "district caches independent")
	print("District visual checks: %d failures" % failures)
	quit(int(failures > 0))
