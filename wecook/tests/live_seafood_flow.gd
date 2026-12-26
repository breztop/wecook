extends SceneTree
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := Kitchen.State
const Item := State.Item
const Kind := State.Kind
const Sync := preload("res://network/kitchen_sync.gd")
const Proto := preload("res://tests/fixtures/seafood/live_catch_kitchen.tscn")
const Rules := preload("res://tests/fixtures/seafood/steamed_crab.tres")
var kitchen: Kitchen
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: "+label)
func _use(id:StringName, duration:=0.0) -> void:
	var station:=kitchen.stations.get(id) as Kitchen.Station
	if not station:
		check(false,"No station "+id);return
	var cook:=kitchen.cooks[1]
	for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var at:Vector3=station.position+dir*1.03
		if not kitchen.flight._clear(at):continue
		cook.position=at;cook.face(-dir)
		if kitchen.target_for(cook)!=id:continue
		if kitchen.state.can_use(1,id) and kitchen.try_interact(1,id):
			if duration>0:kitchen.advance_work(duration+0.001,{1:id})
			kitchen.refresh_world()
			check(true,"Use "+id);return
	check(false,"Unreachable/invalid "+id)
func _wash(source:StringName,dirty:State.Item,clean:State.Item) -> void:
	var s:=kitchen.state
	_use(source)
	check(s.held_item(1)==dirty,"catch dirty "+source)
	check(s.slots[source].item==Item.EMPTY,"source consumed")
	check(not s.can_use(1,&"prep"),"dirty rejected by cutting board")
	check(not s.can_use(1,&"steam"),"dirty rejected by steam")
	_use(&"rinse")
	check(s.held_item(1)==Item.EMPTY and s.slots[&"rinse"].item==dirty,"dirty placed in washer")
	_use(&"rinse",1.0)
	check(s.slots[&"rinse"].item==dirty and absf(s.slots[&"rinse"].timer-1.001)<.02,"partial wash continues")
	_use(&"rinse",State.RINSE_TIME-1.0+.05)
	check(s.slots[&"rinse"].item==clean,"clean conversion once")
	_use(&"rinse")
	check(s.held_item(1)==clean and s.slots[&"rinse"].item==Item.EMPTY,"clean food collected")
func _test_authority() -> void:
	var s:=State.new(Rules)
	for pair in [[&"lobster",Item.DIRTY_LOBSTER],[&"crab",Item.DIRTY_CRAB],[&"clam",Item.DIRTY_CLAM]]:
		check(s.register_station(pair[0],Kind.CATCH,pair[1]),"register live source")
	check(s.register_station(&"wash",Kind.RINSE,Item.EMPTY),"register rinse")
	check(not s.register_station(&"invalid",Kind.CATCH,Item.CRAB),"reject already clean catch stock")
	s.start([1,2])
	var max_span:=0.0
	var seen:Dictionary={}
	for i in 140:
		s.advance(.07,{})
		var a:=State.catch_offset(s.slots[&"lobster"])
		var b:=State.catch_offset(s.slots[&"crab"])
		seen[Vector2i(roundi(a.x*10),roundi(a.z*10))]=true
		max_span=maxf(max_span,maxf(a.length(),b.length()))
		check(State.catch_offset(s.slots[&"clam"])==Vector3.ZERO,"clam stationary")
	check(max_span<=State.CATCH_RADIUS+.001 and 2.0*max_span<1.18 and seen.size()>3,"bounded smooth one-tile motion")
	s.interact(1,&"crab");s.interact(2,&"crab")
	check(s.held_item(1)==Item.DIRTY_CRAB and s.held_item(2)==Item.EMPTY,"same-frame capture one winner")
	check(s.slots[&"crab"].item==Item.EMPTY,"caught source remains empty")
	s.advance(State.CATCH_RESPAWN-.1,{})
	check(s.slots[&"crab"].item==Item.EMPTY,"not early respawn")
	s.advance(.11,{})
	check(s.slots[&"crab"].item==Item.DIRTY_CRAB,"source respawns once after cooldown")
	s.interact(1,&"wash")
	s.interact(2,&"lobster")
	check(s.held_item(2)==Item.DIRTY_LOBSTER,"second player takes own animal")
	s.interact(2,&"wash")
	check(s.held_item(2)==Item.DIRTY_LOBSTER and s.slots[&"wash"].item==Item.DIRTY_CRAB,"occupied washer rejects overwrite")
	s.advance(1,{1:&"wash",2:&"wash"})
	check(is_equal_approx(s.slots[&"wash"].timer,1.0),"only empty-handed worker contributes")
	s.advance(State.RINSE_TIME-1+.01,{1:&"wash"})
	check(s.slots[&"wash"].item==Item.CRAB,"exact clean species")
	s.interact(1,&"wash");s.interact(2,&"wash")
	check(s.held_item(1)==Item.CRAB and s.held_item(2)==Item.EMPTY and s.slots[&"wash"].item==Item.DIRTY_LOBSTER,"washing cannot duplicate item; next item permitted")
	s.reset([1,2])
	check(s.slots[&"wash"].item==Item.EMPTY and s.slots[&"wash"].timer==0.0 and s.slots[&"crab"].item==Item.DIRTY_CRAB,"restart fully clears basin and resets source")
func _run() -> void:
	check(Item.LOBSTER_RAW==234 and Item.CLAM_RAW==235 and Item.DIRTY_LOBSTER==236 and Item.DIRTY_CRAB==237 and Item.DIRTY_CLAM==238,"append item IDs only")
	check(Kind.CATCH==18 and Kind.RINSE==19,"append station kinds only")
	check(State.ITEM_NAMES.size()==State.Item.size(),"enum/name table")
	_test_authority()
	kitchen=Proto.instantiate() as Kitchen
	root.add_child(kitchen);await process_frame
	kitchen.set_physics_process(false)
	kitchen.start_shift(false,false)
	check(kitchen.stations.has(&"catch_lobster") and kitchen.stations.has(&"catch_crab") and kitchen.stations.has(&"catch_clam") and kitchen.stations.has(&"rinse"),"all fixtures registered")
	# Same-version local snapshot transfers authoritative timer, capture item and wash state; no protocol fields added.
	var guest:=Proto.instantiate() as Kitchen
	root.add_child(guest);await process_frame
	guest.set_physics_process(false);guest.start_shift(false,false)
	kitchen.advance_work(1.2,{})
	var hs:=Sync.new(kitchen);var gs:=Sync.new(guest)
	var blob:=hs.snapshot(1,1)
	check(blob.size()<=1200 and gs.apply(blob,1,0)==1,"same-format local snapshot decoded")
	check(guest.state.slots[&"catch_crab"].item==kitchen.state.slots[&"catch_crab"].item and State.catch_offset(guest.state.slots[&"catch_crab"]).distance_to(State.catch_offset(kitchen.state.slots[&"catch_crab"]))<.002,"same host-controlled capture position")
	guest.queue_free();await process_frame
	_wash(&"catch_lobster",Item.DIRTY_LOBSTER,Item.LOBSTER_RAW)
	_use(&"bench_2")
	_wash(&"catch_clam",Item.DIRTY_CLAM,Item.CLAM_RAW)
	_use(&"bench_3")
	_wash(&"catch_crab",Item.DIRTY_CRAB,Item.CRAB)
	var s:=kitchen.state
	_use(&"prep",s.rules.chop_time);_use(&"prep")
	check(s.held_item(1)==Item.CUT_CRAB,"clean crab accepted by board")
	_use(&"steam");kitchen.advance_work(s.rules.steam_time+.001,{});kitchen.refresh_world()
	check(s.slots[&"steam"].item==Item.HOT_STEAMED_CRAB,"steam after cleaning")
	_use(&"plates");_use(&"steam");_use(&"hatch")
	check(s.served==1 and s.held_item(1)==Item.EMPTY,"real catch-clean-cook-serve path")
	kitchen.advance_work(s.rules.duration,{})
	check(s.phase==State.Phase.FINISHED,"prototype completed")
	print("LIVE_SEAFOOD_FLOW: %d checks, %d failures" % [checks,failures])
	quit(int(failures>0))
