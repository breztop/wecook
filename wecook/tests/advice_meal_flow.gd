extends SceneTree
const Advice:=preload("res://kitchen/rules/kitchen_advice.gd")
const State:=Advice.State
const I:=State.Item
const K:=State.Kind
var checks:=0
var failures:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,name:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(name)

func run()->void:
	var rules:State.Rules=load("res://modes/versus/levels/pizza_arena/rules.tres")
	var state:=State.new(rules)
	state.phase=State.Phase.RUNNING
	state.register_station(&"oven",K.OVEN,I.EMPTY)
	state.register_station(&"oven_2",K.OVEN,I.EMPTY)
	state.register_station(&"counter",K.COUNTER,I.EMPTY)
	state.register_station(&"rack",K.PLATES,I.EMPTY)
	state.register_station(&"pass",K.HATCH,I.EMPTY)
	state.slots[&"oven"].item=I.HOT_PIZZA
	state.slots[&"oven_2"].item=I.HOT_SALAMI_PIZZA
	state.slots[&"oven"].timer=rules.bake_time+rules.burn_grace-8.0
	state.slots[&"oven_2"].timer=rules.bake_time+rules.burn_grace-4.0
	state.slots[&"counter"].item=I.PIZZA_DISH
	state.orders.append(State.Ticket.new(rules.recipes[0],2.0))
	state.orders.append(State.Ticket.new(rules.recipes[1],40.0))
	state.set_actor_inventory(1,I.PLATE)
	var query:=Advice.new(state,1)
	var heat:=query.heat([&"oven",&"oven_2"],K.OVEN,Advice.HeatPriority.ORDER_OR_BURN,[State.HandAction.SPECIAL])
	check(heat.valid and heat.ready.size()==2 and heat.legal.size()==2 and heat.first.id==&"oven","actual matching ticket outranks nearer burn and both plate plans legal")
	var race:=query.race_meal([I.PIZZA_DISH,I.SALAMI_PIZZA_DISH],heat,Advice.MealPriority.EARLIEST)
	check(race.action==Advice.Meal.HOT and race.target==&"oven","same deadline: hot plate remains preferred")
	state.orders[0].expires_at=1.0
	check(state.slots[&"counter"].item==I.PIZZA_DISH and state.held_item(1)==I.PLATE,"queries do not alter actual hand or slot")
	state.slots[&"oven"].timer=rules.bake_time
	state.slots[&"oven"].item=I.HOT_CHICKEN_PIZZA
	query=Advice.new(state,1)
	heat=query.heat([&"oven",&"oven_2"],K.OVEN,Advice.HeatPriority.ORDER_OR_BURN,[State.HandAction.SPECIAL])
	race=query.race_meal([I.PIZZA_DISH,I.SALAMI_PIZZA_DISH,I.CHICKEN_PIZZA_DISH],heat,Advice.MealPriority.EARLIEST)
	check(race.action==Advice.Meal.SWAP and race.target==&"counter" and race.order==0,"earlier actual staged order wins legal swap")
	check(state.resolve_hand(1,&"counter")==State.HandAction.PLATE_SWAP,"swap is the real shared action")
	# Restaurant uses numeric real target IDs and its own urgent policy.
	# A genuinely available partner carrying a clean plate may rescue a
	# near-burning batch before the other cook serves an accepted order.
	var orders:=[{"item":I.PIZZA_DISH,"due":9.0,"target":12},{"item":I.SALAMI_PIZZA_DISH,"due":18.0,"target":13}]
	var hot:={"id":7,"window":3.0,"deadline":3.0}
	var context:=Advice.meal(orders,[I.PLATE,I.PIZZA_DISH],func(_item):return 0,hot,null,Advice.MealPriority.STAGED_FIRST,4,5,false,4.0)
	check(context.action==Advice.Meal.HOT and context.target==7,"urgent guest-mode rescue selects actual appliance")
	context=Advice.meal(orders,[I.PLATE,I.PIZZA_DISH],func(_item):return 0,hot,null,Advice.MealPriority.STAGED_FIRST,4,5,false,2.0)
	check(context.action==Advice.Meal.SERVE and context.target==12,"otherwise actual held matching table first")
	context=Advice.meal(orders,[I.EMPTY],func(item):return 0 if item==I.PIZZA_DISH else null)
	check(context.action==Advice.Meal.STAGED and context.target==0,"zero-index real station is a valid staged source")
	context=Advice.meal(orders,[I.EMPTY],func(_item):return null,hot,null,Advice.MealPriority.STAGED_FIRST,4,5)
	check(context.action==Advice.Meal.STAGED_PLATE and context.target==4,"real staged clean plate preferred")
	context=Advice.meal(orders,[I.EMPTY],func(_item):return null,hot,null,Advice.MealPriority.STAGED_FIRST,null,5)
	check(context.action==Advice.Meal.RACK and context.target==5,"actual fallback rack selected")
	context=Advice.meal(orders,[I.EMPTY],func(_item):return null,hot)
	check(context.is_empty(),"unavailable clean plate is not fabricated")
	state.set_actor_inventory(1,I.PIZZA_DISH)
	query=Advice.new(state,1)
	heat=query.heat([&"oven",&"oven_2"],K.OVEN,Advice.HeatPriority.ORDER_OR_BURN,[State.HandAction.SPECIAL])
	race=query.race_meal([I.PIZZA_DISH],heat,Advice.MealPriority.EARLIEST)
	check(race.action==Advice.Meal.SERVE and race.target==&"pass","same race plan resolves actual legal hatch")
	check(state.resolve_hand(1,&"pass")==State.HandAction.SERVE and state.orders.size()==2,"handoff advice non-mutating")
	print("SHARED MEAL DECISIONS ",checks," checks ",failures," failures")
	quit(int(failures>0))
