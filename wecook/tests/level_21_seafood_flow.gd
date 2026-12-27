extends "res://tests/seafood_flow_base.gd"

const Sync := preload("res://network/kitchen_sync.gd")
const Ingredients := preload("res://ui/ingredient_icons.gd")
const OrderCard := preload("res://ui/order_card.gd")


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
func _live_snapshot() -> void:
	var replica: Kitchen = load("res://levels/level_21/kitchen.tscn").instantiate()
	root.add_child(replica)
	replica.start_shift(true, false)
	replica.set_physics_process(false)
	await physics_frame
	var blob := Sync.new(kitchen).snapshot(1, 1)
	check(blob.size() <= 1200 and Sync.new(replica).apply(blob,1,0)==1,"formal level live catch snapshot")
	check(replica.state.slots[&"catch_crab"].item==kitchen.state.slots[&"catch_crab"].item and State.catch_offset(replica.state.slots[&"catch_crab"]).distance_to(State.catch_offset(kitchen.state.slots[&"catch_crab"]))<.002,"same host-controlled capture position")
	replica.free()

func _test_authority() -> void:
	var s:=State.new(Catalog.rules(20))
	for pair in [[&"lobster",Item.DIRTY_LOBSTER],[&"crab",Item.DIRTY_CRAB],[&"clam",Item.DIRTY_CLAM]]:
		check(s.register_station(pair[0],State.Kind.CATCH,pair[1]),"register live source")
	check(s.register_station(&"wash",State.Kind.RINSE,Item.EMPTY),"register rinse")
	check(not s.register_station(&"invalid",State.Kind.CATCH,Item.CRAB),"reject already clean catch stock")
	s.start([1,2])
	var max_span:=0.0
	var seen:Dictionary={}
	var clam_stationary := true
	for i in 140:
		s.advance(.07,{})
		var a:=State.catch_offset(s.slots[&"lobster"])
		var b:=State.catch_offset(s.slots[&"crab"])
		seen[Vector2i(roundi(a.x*10),roundi(a.z*10))]=true
		max_span=maxf(max_span,maxf(a.length(),b.length()))
		clam_stationary = clam_stationary and State.catch_offset(s.slots[&"clam"])==Vector3.ZERO
	check(clam_stationary,"clam stationary throughout sampling")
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
func _run()->void:
	check(Item.CRAB==230 and Item.CUT_CRAB==231 and Item.HOT_STEAMED_CRAB==232 and Item.STEAMED_CRAB_DISH==233,"stable crab IDs")
	check(Item.LOBSTER_RAW==234 and Item.CLAM_RAW==235 and Item.DIRTY_LOBSTER==236 and Item.DIRTY_CRAB==237 and Item.DIRTY_CLAM==238,"stable live seafood IDs")
	check(State.Kind.CATCH==18 and State.Kind.RINSE==19 and State.ITEM_NAMES.size()==State.Item.size(),"stable station IDs and names")
	check(Ingredients.for_item(Item.CRAB)!=null and Ingredients.for_item(Item.CUT_CRAB)!=null and OrderCard.ICONS.has(State.Recipe.STEAMED_CRAB),"crab ingredient and order icons")
	_test_authority()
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
	kitchen.advance_work(1.2,{})
	await _live_snapshot()
	print("MORNING_HARBOR: %d checks, %d failures" %[checks,failures])
	quit(int(failures>0))
