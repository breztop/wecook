extends SceneTree
const Kitchen=preload("res://kitchen/world/kitchen.gd")
const State=Kitchen.State
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:failures+=1;push_error(why)
func run():
	for n in [5,9,17,18,31]:
		var room:Kitchen=load("res://levels/level_%02d/kitchen.tscn"%n).instantiate()
		root.add_child(room);room.start_shift(true);room.set_physics_process(false)
		var sink=room.stations[&"sink"]
		var drain=room.stations[&"drain"]
		var expected:Vector3=drain.position-sink.position
		var rider=room.motion.decks.filter(func(d):return d.riders.has(&"sink"))
		check(rider.size()==1,"one sink deck L%d"%n)
		if rider.is_empty():room.free();continue
		check(rider[0].riders.count(&"drain")==1,"one drain rider L%d"%n)
		room.state.slots[&"drain"].stack=1 # isolate the rendered output from cooking flow
		room.refresh_world()
		for t in [0.0,2.5,5.0,7.5,10.0,15.0,24.0,40.0]:
			room.motion.seek(t)
			check((drain.position-sink.position-expected).length()<.002,"L%d t%.1f wash unit stays assembled"%[n,t])
			check(rider[0].fixtures.has(drain),"drain collider shares fixture mover")
		room.free()
	print("WASH UNITS ",checks," checks ",failures," failures")
	quit(int(failures>0))
