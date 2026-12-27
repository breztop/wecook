extends "res://tests/seafood_flow_base.gd"

func _serve(steam:StringName,raw:State.Item,hot:State.Item,dish:State.Item,actor:=1)->void:
	var s:=kitchen.state
	check(s.held_item(actor)==raw,"prepared raw item")
	_use(steam,0.0,actor)
	kitchen.advance_work(s.rules.steam_time+.001,{})
	kitchen.refresh_world()
	check(s.slots[steam].item==hot,"steam complete")
	_use(&"plates",0.0,actor);_use(steam,0.0,actor)
	check(s.held_item(actor)==dish,"plate cooked food")
	_use(&"hatch",0.0,actor)
func _run()->void:
	var game:=preload("res://game/game.tscn").instantiate() as Game
	game.campaign_path="";game.audio.silent=true
	root.add_child(game)
	await process_frame
	game._select_level(20);game._start_shift(false)
	kitchen=game.kitchen
	kitchen.set_physics_process(false)
	check(Catalog.NAMES[20]=="Morning Harbor","catalog level21")
	check(kitchen.scene_file_path=="res://levels/level_21/kitchen.tscn","real selection creates formal stage")
	check(kitchen.state.rules.duration==180.0 and kitchen.level_rules.recipes.size()==2,"180s and exactly 2 menu recipes")
	check(kitchen.level_rules.validation_error().is_empty(),"rules validation")
	for prop in ["CargoCrate","FishingBasket"]:
		var blocker:=kitchen.get_node("World/Stations/"+prop) as StaticBody3D
		check(blocker!=null and blocker.is_in_group("food_blocker") and not blocker.has_node("ItemAnchor"),"occupied decorative table lacks placement anchor")
		check(not kitchen.flight._clear(blocker.position) and kitchen.flight._clear(kitchen.flight._floor(blocker.position)),"throw landing avoids occupied decorative table")
	for key in kitchen.stations:check(_accessible(key),"reachable tile path "+key)
	var s:=kitchen.state
	_use(&"catch_crab")
	check(s.held_item(1)==Item.DIRTY_CRAB,"capture live crab")
	check(not s.can_use(1,&"prep") and not s.can_use(1,&"steam"),"dirty crab cannot bypass wash")
	_use(&"rinse");_use(&"rinse",State.RINSE_TIME);_use(&"rinse")
	check(s.held_item(1)==Item.CRAB,"clean crab")
	_use(&"prep",s.rules.chop_time);_use(&"prep")
	_serve(&"steam",Item.CUT_CRAB,Item.HOT_STEAMED_CRAB,Item.STEAMED_CRAB_DISH)
	check(s.served==1,"crab completed")
	# Wait only for the second ticket; do not speed up recipe/station rules.
	kitchen.advance_work(maxf(0,20.01-s.elapsed),{})
	_use(&"catch_lobster")
	check(s.held_item(1)==Item.DIRTY_LOBSTER,"capture lobster")
	check(not s.can_use(1,&"steam_2"),"dirty lobster cannot be steamed")
	_use(&"rinse");_use(&"rinse",State.RINSE_TIME);_use(&"rinse")
	_serve(&"steam_2",Item.LOBSTER_RAW,Item.HOT_STEAMED_LOBSTER,Item.STEAMED_LOBSTER_DISH)
	check(s.served==2,"lobster and crab both sold")
	# Complete shift early through the authentic timer, no scoring assertions.
	kitchen.advance_work(180.0,{})
	check(s.phase==State.Phase.FINISHED,"single player completes shift")
	game._restart()
	kitchen.set_physics_process(false)
	kitchen.start_shift(true,false)
	check(kitchen.actor_ids.size()==2 and kitchen.motion.support(kitchen.cooks[2].position)!=null,"2P spawn supported")
	_use(&"catch_crab",0.0,2)
	check(kitchen.state.held_item(2)==Item.DIRTY_CRAB,"player 2 can capture")
	print("MORNING_HARBOR: %d checks, %d failures" %[checks,failures])
	quit(int(failures>0))
