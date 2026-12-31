extends "res://tests/restaurant/processing_art.gd"
const Floor = preload("res://kitchen/components/seafood_floor_fixture.gd")
func run():
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	var fixed:= "baseline" not in OS.get_cmdline_user_args()
	var ordinary:=0
	var floor_count:=0
	for family in Menu.Book.FAMILIES.size():
		game.begin(1,{"mode":"practice","family":family,"seed":1})
		game.command("advance")
		await process_frame
		game.set_physics_process(false)
		for i in game.rules.s.stations.size():
			var m:Dictionary=game.rules.s.stations[i]
			var v:Dictionary=game.room.stations[i]
			if m.kind in ["grill","stove","fryer","soup","griddle"]:
				ordinary+=1
				check(is_instance_valid(v.fixture.process_fx)!=fixed,"generic heat emitter mode parity "+m.kind)
			elif m.kind in ["steam","seafood_grill"]:
				floor_count+=1
				check(is_instance_valid(v.fixture.process_fx) and v.fixture.process_fx.scene_file_path=="res://assets/equipment/seafood/effects/seafood_process_effect.tscn","same floor process component")
				check(v.fixture.process_fx.position.is_equal_approx(v.item.position+Vector3.UP*.055),"same floor effect anchor")
			elif game.room.station_art.shared_kind(m.kind,Menu.MACHINES[m.kind][1])!="":
				check(v.root.has_node("Visual"),"canonical visual instantiated "+m.kind)
	check(ordinary>0 and floor_count>0,"both heat fixture categories exercised")
	print("SHARED HEAT ART ",checks," checks ",failures," failures; ordinary=",ordinary," floor=",floor_count," fixed=",fixed)
	game.queue_free()
	await process_frame
	quit(int(failures>0))
