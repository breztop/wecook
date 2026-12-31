extends "res://tests/restaurant/processing_art.gd"
const Fx = preload("res://kitchen/world/service_effects.gd")
const Sound = preload("res://game/sound_stage.gd")
func run():
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.begin(1,{"mode":"practice","family":2,"seed":1})
	game.command("advance")
	await process_frame
	game.set_physics_process(false)
	var other=Fx.new()
	other.external_sampling=true
	root.add_child(other)
	var actual:Array[StringName]=[]
	var canonical:Array[StringName]=[]
	game.room.station_effects.sound.connect(func(c):actual.append(c))
	other.sound.connect(func(c):canonical.append(c))
	var s:Dictionary=game.rules.s
	check(game.effects is Sound and game.effects.effects_only,"restaurant uses canonical sound pool and clip/gain table")
	use("lettuce")
	use("board")
	draw()
	var id:=station("board")
	var slot:=Menu.State.Slot.new(Menu.State.Kind.PREP,Menu.State.Item.EMPTY)
	slot.item=Menu.State.Item.LETTUCE
	slot.working=true
	for step in 12:
		s.elapsed+=.1
		game.rules.workers[0]=id
		game.rules.cook_tick(game.rules.workers,.1)
		game.rules.workers[0]=-1
		draw(.1)
		slot.timer=s.stations[id].time
		other.sample_station(&"board",slot,Vector3.ZERO,0.0,other.begin_external(s.elapsed,false))
		check(is_equal_approx(visual("board").fixture.knife.rotation.z,Fx.knife_angle(slot)),"same shared knife angle")
	check(actual==canonical and &"knife" in actual and &"chop" in actual,"identical canonical chop sound sequence: "+str(actual)+" / "+str(canonical))
	check(game.room.station_effects.particles.size()==other.particles.size() and not other.particles.is_empty(),"identical shared particle count")
	var before:=actual.size()
	s.elapsed+=.4
	draw(.4)
	check(actual.size()==before and is_zero_approx(visual("board").fixture.knife.rotation.z),"released work has no cue and knife stops")
	s.paused=true
	s.elapsed+=1.0
	draw(.1)
	check(actual.size()==before,"pause emits no work sounds")
	print("SHARED SERVICE EFFECTS ",checks," checks ",failures," failures, cues=",actual)
	await capture("shared_chop")
	game.queue_free()
	other.queue_free()
	await process_frame
	quit(int(failures>0))
