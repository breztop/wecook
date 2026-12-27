extends "res://tests/seafood_flow_base.gd"

const Sync:=preload("res://network/kitchen_sync.gd")
func _wash(source:StringName,dirty:State.Item,clean:State.Item)->void:
	var s:=kitchen.state
	_use(source)
	check(s.held_item(1)==dirty,"captured correct live item")
	check(not s.can_use(1,&"steam") and not s.can_use(1,&"soup") and not s.can_use(1,&"grill"),"dirty food cannot bypass rinsing")
	_use(&"rinse");_use(&"rinse",State.RINSE_TIME);_use(&"rinse")
	check(s.held_item(1)==clean,"washed clean item")
func _heat(appliance:StringName,raw:State.Item,hot:State.Item,dish:State.Item)->void:
	var s:=kitchen.state
	check(s.held_item(1)==raw,"raw item correct")
	_use(appliance)
	check(s.slots[appliance].item==raw and s.held_item(1)==Item.EMPTY,"raw item placed")
	kitchen.advance_work(s.heat_time(s.slots[appliance])+.001,{})
	kitchen.refresh_world()
	check(s.slots[appliance].item==hot,"heated correct food")
	_use(&"plates");_use(appliance)
	check(s.held_item(1)==dish,"plated correct dish")
	# Same-format local snapshot decodes each new verified item ID; no real network test.
	var other:=preload("res://levels/level_23/kitchen.tscn").instantiate() as Kitchen
	root.add_child(other)
	other.set_physics_process(false);other.start_shift(false,false)
	var host:=Sync.new(kitchen);var client:=Sync.new(other)
	var packet:=host.snapshot(1,1)
	check(packet.size()<=1200 and client.apply(packet,1,0)==1 and other.state.held_item(1)==dish,"snapshot carries newest plate")
	other.free()
	_use(&"hatch")
func _run()->void:
	var game:=preload("res://game/game.tscn").instantiate() as Game
	game.campaign_path="";game.audio.silent=true
	root.add_child(game)
	await process_frame
	game._select_level(22);game._start_shift(false)
	kitchen=game.kitchen;kitchen.set_physics_process(false)
	var s:=kitchen.state
	check(Catalog.NAMES[22]=="Harbor Hot Kitchen","catalog level23")
	check(kitchen.scene_file_path=="res://levels/level_23/kitchen.tscn","formal stage selected")
	check(s.rules.duration==180.0 and s.rules.recipes.size()==4,"4 hot dishes; 180s")
	check(Item.SQUID_RAW==240 and Item.GRILLED_SQUID_DISH==250 and State.ITEM_NAMES.size()==State.Item.size(),"append only food IDs")
	check(State.Kind.SOUP==20 and State.Kind.SEAFOOD_GRILL==21,"append appliance kinds")
	check(s.rules.validation_error().is_empty(),"rules validation")
	for key in kitchen.stations:check(_accessible(key),"reachable "+key)
	check(await _walk_bridge(Vector3(-2.8,.025,-.59),-.7),"player physically crosses first bridge")
	check(await _walk_bridge(Vector3(3.05,.025,.59),5.3),"player physically crosses second bridge")
	kitchen.cooks[1].position=kitchen.spawns[1].position
	_wash(&"catch_lobster",Item.DIRTY_LOBSTER,Item.LOBSTER_RAW)
	check(not s.can_use(1,&"soup") and not s.can_use(1,&"grill"),"lobster has matching appliance only")
	_heat(&"steam",Item.LOBSTER_RAW,Item.HOT_STEAMED_LOBSTER,Item.STEAMED_LOBSTER_DISH)
	check(s.served==1,"lobster served")
	kitchen.advance_work(maxf(0,16.01-s.elapsed),{})
	_wash(&"catch_clam",Item.DIRTY_CLAM,Item.CLAM_RAW)
	_heat(&"soup",Item.CLAM_RAW,Item.HOT_CLAM_SOUP,Item.CLAM_SOUP_DISH)
	check(s.served==2,"clam soup served")
	kitchen.advance_work(maxf(0,36.01-s.elapsed),{})
	_use(&"scallop");_heat(&"grill",Item.SCALLOP_RAW,Item.HOT_GARLIC_SCALLOPS,Item.GARLIC_SCALLOPS_DISH)
	check(s.served==3,"garlic scallops served")
	kitchen.advance_work(maxf(0,54.01-s.elapsed),{})
	_use(&"squid");check(not s.can_use(1,&"grill"),"whole squid requires cutting")
	_use(&"prep",s.rules.chop_time);_use(&"prep")
	_heat(&"grill_2",Item.CUT_SQUID,Item.HOT_GRILLED_SQUID,Item.GRILLED_SQUID_DISH)
	check(s.served==4,"squid served")
	kitchen.advance_work(180.0,{})
	check(s.phase==State.Phase.FINISHED,"four dishes completed")
	check(kitchen.motion.support(Vector3(2.95,0,1.77))==null,"missing island tile is real water")
	kitchen.start_shift(false,false)
	kitchen.cooks[1].position=Vector3(2.95,.025,.59)
	for i in 60:
		kitchen.drive_actor(1,Vector2(0,1),1.0/60.0)
		if kitchen.fallen(1):break
	check(kitchen.fallen(1),"walking through real notch falls into sea")
	print("HARBOR_HOT: %d checks, %d failures" %[checks,failures])
	quit(int(failures>0))
