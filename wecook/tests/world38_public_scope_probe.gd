extends "res://tests/red_wall_flow.gd"
const CORNERS := [&"bench",&"bench_7",&"bench_10",&"bench_28",&"bench_32",&"bench_39"]
func _run()->void:
	var old := "--expect-public-old" in OS.get_cmdline_user_args()
	kitchen=load("res://levels/level_35/kitchen.tscn").instantiate()
	root.add_child(kitchen);kitchen.start_shift(true);kitchen.set_physics_process(false)
	await physics_frame
	for actor in [1,2]:
		regions[actor]=reachable(kitchen,kitchen.spawns[actor].position)
		var actual:=targets_for(actor)
		print("SCOPE D38 ",actor," grid=",regions[actor].size()," stations=",actual.size(),"/",kitchen.stations.size())
		check(regions[actor].size()==(115 if old else 129),"actual grid")
		check(actual.size()==(49 if old else 55) and kitchen.stations.size()==55,"actual stations")
		for id in CORNERS:check(actual.has(id)!=old,"historical corner "+str(id))
	check(kitchen.motion.tracks.size()==1 and kitchen.motion.tracks[0].size()==13,"original 13-stop belt retained")
	check(kitchen.motion.support(Vector3.ZERO)==null,"original water retained")
	check(kitchen.state.rules.duration==394 and kitchen.state.rules.order_schedule.size()==16 and kitchen.state.rules.plate_stock==4,"original time, tickets and finite plates preserved")
	check((kitchen.motion.belt_surface_material==null)==old,"historical authored belt animation opt-in")
	if kitchen.motion.belt_surface_material!=null:
		kitchen.motion.seek(.49)
		check(is_equal_approx(kitchen.motion.belt_surface_material.get_shader_parameter("belt_clock"),.49),"live animated shared belt")
	print("PUBLIC SCOPE ",checks," checks ",failures," failures; old=",old)
	kitchen.free();quit(int(failures>0))
