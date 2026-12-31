extends SceneTree
const Rules=preload("res://modes/restaurant/rules/restaurant.gd")
const Game=preload("res://modes/restaurant/game/game.tscn")
const Language=preload("res://modes/restaurant/ui/language.gd")
const Map=Rules.Map
const A=Rules.Automation
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:failures+=1;push_error(why)
func fixture(s:Dictionary,rot:int,alternate:=false):
	var split:=Rules.Layout.machine("split",Vector2i.ZERO,rot)
	split.level=3
	var directions:=A.outputs(split)
	var used:Vector2i=directions[1 if alternate else 0]
	var offset:Vector2i=Map.DIRECTIONS[(rot+2)%4]
	var anchor:=used+offset
	var sink_rot:=(Map.DIRECTIONS.find(-offset)+3)%4
	var sink:=Rules.Layout.machine("sink",anchor,sink_rot)
	var counter:=Rules.Layout.machine("counter",directions[0 if alternate else 1],0)
	if alternate:counter.item="lettuce"
	s.stations=[split,sink,counter]
	split.item="dirty";split.units=1
	return [split,sink,counter,used]

func run():
	var r=Rules.new(2,"practice",2)
	var s:Dictionary=r.s
	s.phase="open"
	for rot in 4:
		for alternate in [false,true]:
			var f=fixture(s,rot,alternate)
			var split:Dictionary=f[0];var sink:Dictionary=f[1];var counter:Dictionary=f[2]
			var used:Vector2i=f[3]
			var before=s.duplicate(true)
			check(Map.blocks(sink)[1]==used and sink.cell!=used,"receiver non-anchor tile")
			check(A.splitter_feedback(s,0,Map.occupied(s.stations))==("fallback" if alternate else "ready"),"read-only plan matches real port")
			check(s==before,"status does not mutate state")
			r.kitchen.rebuild_slots(s)
			var stock:int=s.stock
			A.step(s,r.kitchen)
			check(split.item=="" and sink.item=="dirty" and sink.units==1 and s.stock==stock,"actual dirty plate delivered once")
			check(A.outputs(split)[0]==-used,"preference becomes opposite actual secondary-cell output")
			if not alternate:
				split.item="dirty";split.units=1
				r.kitchen.rebuild_slots(s)
				A.step(s,r.kitchen)
				check(counter.item=="dirty" and counter.units==1 and sink.units==1,"next plate uses other outlet, no starvation")
				check(A.outputs(split)[0]==used,"alternate cycles back to actual sink inlet")
	# Live room and HUD: one splitter, two existing directional meshes.
	var g=Game.instantiate()
	root.add_child(g);g.begin(2,{"mode":"practice","family":2});g.set_physics_process(false)
	s=g.rules.s;s.phase="open"
	var f=fixture(s,1,false)
	var split:Dictionary=f[0];var sink:Dictionary=f[1];var counter:Dictionary=f[2]
	s.revision+=1;g.room.rebuild(s);Language.install("en");g.refresh_screen()
	var room=g.room
	room.chefs[0].position=Map.world(Vector2i(-1,0))
	room.chefs[0].face(Vector3.RIGHT)
	room.chefs[1].position=Map.world(Vector2i(3,2))
	check(room.aim(0,s).id==0,"actual focus selects split")
	room.draw(s,0);g.ui.update(s,g.contexts())
	var ports:Array=room.stations[0].ports
	check(ports.size()==2 and ports[0].visible and ports[1].visible,"focused live splitter shows both existing arrows")
	check(ports[0].material_override==room.station_art._port_material and ports[1].material_override==room.station_art._port_alternate_material,"yellow actual first blue alternate")
	check(g.context(0).hint=="Yellow port ready","ready status from real route")
	A.step(s,g.rules.kitchen);split.item="dirty";split.units=1
	counter.item="lettuce"
	g.rules.kitchen.rebuild_slots(s)
	room.draw(s,0);g.ui.update(s,g.contexts())
	check(ports[1].material_override==room.station_art._port_material and ports[0].material_override==room.station_art._port_alternate_material,"colors swap on actual route not stale mesh order")
	check(g.context(0).hint=="Yellow blocked · blue available","fallback status from actual blocked first outlet")
	A.step(s,g.rules.kitchen)
	check(sink.units==2 and split.item=="","fallback second-cell sink preserves dirty plates")
	split.item="lettuce";split.units=0
	g.rules.kitchen.rebuild_slots(s)
	room.draw(s,0)
	check(g.context(0).hint=="Outputs blocked · clear next station","blocked outputs explained")
	var frozen=s.duplicate(true)
	var evaluations:int=room.splitter_plan_evaluations
	for frame in 120:g.context(0)
	check(s==frozen,"repeated HUD checks never advance logistics")
	check(room.splitter_plan_evaluations==evaluations,"120 unchanged focus queries reuse the actual plan")
	Language.install("zh_CN")
	check(g.context(0).hint=="出口受阻 · 清空下游","Chinese route hint")
	room.chefs[0].face(Vector3.LEFT)
	room.draw(s,0)
	check(not ports[0].visible and not ports[1].visible,"unfocused no extra arrow clutter")
	g.queue_free();await process_frame
	print("Restaurant splitter secondary ports: ",checks," checks, ",failures," failures")
	quit(int(failures>0))
