extends RefCounted

const OrderCard := preload("res://ui/order_card.gd")
const Ingredients := preload("res://ui/ingredient_icons.gd")
const State := preload("res://kitchen/rules/kitchen_state.gd")
const Record := preload("res://game/kitchen_record.gd")
const Coach := preload("res://ui/kitchen_coach.gd")
const HUD := preload("res://ui/kitchen_hud.gd")
const BaoDemand := preload("res://kitchen/rules/bao_demand.gd")

const SHIFT_GUIDE := "Take ingredients   →   Chop   →   Roast   →   Plate   →   Serve   →   Wash"

var _coach := Coach.new()


func hud_view(state: State, focused: Dictionary[int, StringName], paused: bool, co_op: bool, local_player := 0, race_feedback := false) -> HUD.View:
	var view := HUD.View.new()
	view.missed = state.missed
	view.served = state.served
	view.elapsed = state.elapsed
	view.streak = state.streak
	view.finished = state.phase == State.Phase.FINISHED
	var remaining := maxi(0, ceili(state.rules.duration - state.elapsed))
	view.clock = "∞" if state.practice else "%02d:%02d" % [floori(remaining / 60.0), remaining % 60]
	view.clock_urgent = not state.practice and remaining <= 15
	view.score = "" if state.practice else str(state.score)
	view.stars = "" if state.practice else _stars(state.stars())
	view.empty_orders = "Service complete" if state.phase == State.Phase.FINISHED else "Waiting for orders"

	var held_one := state.held_item(1)
	var held_two := state.held_item(2)
	var match_one := state.matching_order(held_one)
	var match_two := state.matching_order(held_two) if co_op else -1
	for index in state.orders.size():
		var order := state.orders[index]
		var ticket := HUD.TicketView.new()
		ticket.key = roundi(order.expires_at * 1000) if not state.practice else -1
		ticket.timed = not state.practice
		ticket.title = tr(order.recipe.title)
		ticket.components = order.recipe.components
		ticket.ingredients = tr(order.recipe.ingredients).replace(" on one plate", "")
		if ticket.timed:
			var time_left := order.expires_at - state.elapsed
			ticket.remaining = tr("%ds") % ceili(time_left)
			ticket.urgent = time_left <= 8
			ticket.fraction = time_left / state.rules.ticket_lifetime
		ticket.can_serve = match_one == index or match_two == index
		view.tickets.append(ticket)

	if not state.practice:
		var plates := maxi(0, state.rules.minimum_deliveries - state.served)
		var points := maxi(0, state.rules.star_scores.x - state.score)
		view.goals = tr("Goal reached") if plates + points == 0 else (
			tr("Dishes left: %d") % plates + "\n" + tr("Points left: %d") % points)
	var actor := maxi(1, local_player)
	if race_feedback:
		if not state.rules.auto_plates:
			view.race_status = race_plate_status(state,actor)
			view.race_urgent = state.clean_plates == 0
			if _heat_race(state):
				var heat := race_heat_status(state,actor)
				view.race_status = heat.text
				view.race_urgent = view.race_urgent or heat.urgent
				view.race_font_max = 28
			elif state.rules.recipes.size()==3 and state.rules.recipes.all(func(r):return r.components in [State.PLATE_MASK[State.Item.PIZZA_DISH],State.PLATE_MASK[State.Item.SALAMI_PIZZA_DISH],State.PLATE_MASK[State.Item.CHICKEN_PIZZA_DISH]]):
				var pizza:=race_pizza_status(state,actor)
				view.race_status=pizza.text
				view.race_urgent=view.race_urgent or pizza.urgent
				view.race_font_max=28
			elif state.rules.recipes.size()==3 and state.rules.recipes.all(func(r):return r.components in [State.PLATE_MASK[State.Item.BURGER_DISH],State.PLATE_MASK[State.Item.CHEESEBURGER_DISH],State.PLATE_MASK[State.Item.GREEN_BURGER_DISH]]):
				var burger:=race_burger_status(state,actor)
				view.race_status=burger.text
				view.race_urgent=view.race_urgent or burger.urgent
				view.race_font_max=28
			elif state.rules.recipes.size()==2 and state.rules.recipes.all(func(r):return r.components in [State.Recipe.STEAMED_CRAB,State.Recipe.STEAMED_LOBSTER]):
				var seafood:=race_seafood_status(state,actor)
				view.race_status=seafood.text
				view.race_urgent=view.race_urgent or seafood.urgent
				view.race_font_max=28
		elif state.rules.recipes.any(func(recipe):return recipe.components==State.Recipe.COMBO):
			var feedback := race_fryer_status(state,actor)
			view.race_status=feedback.text
			view.race_urgent=feedback.urgent
			view.race_font_max=28
		elif _bao_race(state):
			var feedback:=race_bao_status(state,actor)
			view.race_status=feedback.text
			view.race_urgent=feedback.urgent
			view.race_font_max=28
		elif _sashimi_race(state):
			var advice:=race_sashimi_status(state,actor)
			view.race_status=advice.text
			view.race_font_max=28
			view.race_urgent=advice.urgent
	view.coach = SHIFT_GUIDE if paused and state.rules.recipes[0].components < State.Recipe.FISH else _coach.guidance(state, actor)
	for id in range(1, 3 if co_op else 2):
		var held := state.held_item(id)
		var slot: State.Slot = state.slots.get(focused.get(id, &""))
		var preview := held == State.Item.EMPTY and slot != null and slot.kind == State.Kind.CRATE
		var icon := Ingredients.for_item(slot.stock if preview else held)
		if held in State.PLATE_MASK:
			icon = OrderCard.ICONS.get(State.PLATE_MASK[held])
		var shown := slot.item if not held and slot != null else held
		var ingredients := Ingredients.components_for(shown)
		view.ingredients.append(ingredients)
		view.icons.append(icon if ingredients.is_empty() else null)
		var display_item := shown if not ingredients.is_empty() else held
		var label := tr("Pizza tray" if State.on_tray(display_item) else State.ITEM_NAMES[display_item]).to_upper()
		if held == State.Item.DIRTY_PLATES:
			label += " ×%d" % state.dirty_hands[id]
		view.held.append(label)
		view.preview_icons.append(preview)
		var hint := _actor_hint(state, focused, id)
		if hint == "Check the toppings" and State.on_tray(held):
			var missing := PackedStringArray()
			for bit in [1, 2, 4]:
				if not (State.TRAYS[held] & bit):
					missing.append(tr(State.ITEM_NAMES[State.INPUTS.find_key(bit)]))
			if not missing.is_empty():
				hint = tr("Missing: %s") % ", ".join(missing)
		if state.elapsed < 7 and focused.get(id, &"") == &"" and state.notice_for(id).is_empty():
			if co_op and local_player == 0:
				hint = "WASD   E Use   Shift Dash   Q Throw" if id == 1 else "Arrows   / Use   RShift Dash   . Throw"
			elif local_player == 0 or local_player == id:
				hint = "WASD   E Use   Shift Dash   Q Throw"
		view.hints.append(hint)
	return view


# Only the independent two-dish sashimi race uses this decision aid.
# Actual current streak, award and deadline are already local rule state.
func _sashimi_race(state:State)->bool:
	return state.rules.recipes.size()==2 and state.rules.recipes.all(func(r):return r.components in [State.Recipe.FISH,State.Recipe.SHRIMP])


# A staged dish is already processed and belongs to the shared countertop
# inventory. Only propose taking or swapping it if the actual hand plan
# allows it. Never count raw/cut fish, inaccessible hands or empty plates.
func _staged_order(state:State,actor:int,items:Array)->int:
	var best:=-1
	for id in state.slots:
		var slot:State.Slot=state.slots[id]
		if slot.kind!=State.Kind.COUNTER or slot.item not in items:continue
		best=_staged_candidate(state,actor,id,slot.item,best)
		if best==0:break
	return best


func _staged_candidate(state:State,actor:int,id:StringName,item:int,best:int)->int:
	var index:=state.matching_order(item)
	if index<0 or (best>=0 and index>=best):return best
	return index if state.resolve_hand(actor,id) in [State.HandAction.SURFACE_TAKE,State.HandAction.PLATE_SWAP] else best


# Reuse the shared legal hand plan, never reserve a second virtual plate
# or treat a cut ingredient as a finished dish. Scan only work surfaces;
# the rack count does not include the real clean plates sitting on them.
func _sashimi_recovery(state:State,actor:int,held:int,wanted_cut:int,cut_requested:bool)->Dictionary:
	var staged:=-1
	var blank:=false
	var cut:=false
	var partial:=false
	var plate_cut:=false
	var plate_surface:=false
	var stage_plate:=false
	var raw:=State.Item.FISH if wanted_cut==State.Item.CUT_FISH else State.Item.SHRIMP
	# The cut-in-hand case needs only one legal blank; avoid repeatedly
	# walking every empty counter or validating unrelated hand plans.
	if held==State.Item.CUT_FISH or held==State.Item.CUT_SHRIMP:
		for id in state.slots:
			var slot:State.Slot=state.slots[id]
			if slot.kind!=State.Kind.COUNTER:continue
			if cut_requested and slot.item==State.Item.PLATE:
				var plan:=state.resolve_hand_plan(actor,id)
				if plan.x==State.HandAction.COMBINE and plan.y==State.FoodOp.COMBINE_SURFACE:
					plate_surface=true;break
			elif not cut_requested and slot.item==State.Item.EMPTY and state.resolve_hand(actor,id)==State.HandAction.SURFACE_PLACE:
				stage_plate=true;break
	elif held==State.Item.EMPTY or held==State.Item.PLATE:
		for id in state.slots:
			var slot:State.Slot=state.slots[id]
			var item:int=slot.item
			if item==State.Item.EMPTY:
				if held==State.Item.PLATE and slot.kind==State.Kind.COUNTER and not stage_plate:
					stage_plate=state.resolve_hand(actor,id)==State.HandAction.SURFACE_PLACE
				continue
			if item==wanted_cut and (slot.kind==State.Kind.COUNTER or slot.kind==State.Kind.PREP):
				if held==State.Item.EMPTY and not cut:
					var plan:=state.resolve_hand(actor,id)
					cut=plan==State.HandAction.SURFACE_TAKE or plan==State.HandAction.PREP_TRANSFER
				elif held==State.Item.PLATE and not plate_cut:
					var plan:=state.resolve_hand_plan(actor,id)
					plate_cut=plan.x==State.HandAction.COMBINE and plan.y==State.FoodOp.COMBINE_HAND
			elif item==State.Item.PLATE and slot.kind==State.Kind.COUNTER and held==State.Item.EMPTY and not blank:
				blank=state.resolve_hand(actor,id)==State.HandAction.SURFACE_TAKE
			elif item==raw and slot.kind==State.Kind.PREP and held==State.Item.EMPTY and not partial:
				partial=state.resolve_hand(actor,id)==State.HandAction.HOLD
			elif (item==State.Item.FISH_PLATE or item==State.Item.SHRIMP_PLATE) and slot.kind==State.Kind.COUNTER and staged!=0:
				staged=_staged_candidate(state,actor,id,item,staged)
				if staged==0:break
	return {"staged":staged,"blank":blank,"cut":cut,"partial":partial,"plate_cut":plate_cut,"plate_surface":plate_surface,"stage_plate":stage_plate}


func race_sashimi_status(state:State,actor:int)->Dictionary:
	var out:={"text":"","urgent":false}
	if state.phase!=State.Phase.RUNNING:return out
	var held:=state.held_item(actor)
	var combo:=tr("Streak %d")%state.streak
	var plated:=held in [State.Item.FISH_PLATE,State.Item.SHRIMP_PLATE]
	var held_cut:=held==State.Item.CUT_FISH or held==State.Item.CUT_SHRIMP
	if state.orders.is_empty():
		out.text=combo+" · "+tr("Waiting for orders")
		if plated or (held_cut and _sashimi_recovery(state,actor,held,held,false).stage_plate):
			out.text+="\n"+tr("No matching order · stage it")
		return out
	# A dish already in hand still comes first. Otherwise read the actual
	# staged inventory rather than asking the player to cook it twice.
	var match_idx:=state.matching_order(held)
	var oldest:=state.orders[0]
	var seconds:=maxi(0,ceili(oldest.expires_at-state.elapsed))
	out.urgent=seconds<=8
	var want_fish:bool=oldest.recipe.components==State.Recipe.FISH
	var wanted_cut:=State.Item.CUT_FISH if want_fish else State.Item.CUT_SHRIMP
	var recovery:Dictionary={}
	var staged:=-1
	# A real staged finished plate already covers one live same-species
	# ticket. Do not occupy the second finite plate to duplicate it.
	var cut_needed:=0
	var cut_covered:=0
	if held_cut:
		var key:int=State.PLATE_PARTS[held]
		for ticket in state.orders:
			if ticket.recipe.components==key:cut_needed+=1
		if cut_needed>0:
			for slot:State.Slot in state.slots.values():
				if slot.kind==State.Kind.COUNTER and int(State.PLATE_MASK.get(slot.item,0))==key:
					cut_covered+=1
					if cut_covered>=cut_needed:break
	var cut_requested:=held_cut and cut_needed>cut_covered
	if match_idx<0 and not plated:
		recovery=_sashimi_recovery(state,actor,held,wanted_cut,cut_requested)
		staged=recovery.staged
		# A real staged blank or a blank already in hand can rescue the
		# oldest cut ingredient even if the rack reports zero clean plates.
		# Only suppress a later prepared meal when that actual option exists.
		var early_plate:bool=(held==State.Item.EMPTY and recovery.blank and recovery.cut) or (held==State.Item.PLATE and recovery.plate_cut)
		if staged>0 and out.urgent and (state.clean_plates>0 or early_plate):staged=-1
	var order:=state.orders[maxi(0,maxi(match_idx,staged))]
	var award:=state.rules.award(order.recipe.points,state.streak)
	var header:=combo+" · "+tr("Next +%d")%award
	var action:=""
	if match_idx>=0:
		action=tr("Serve the finished dish")
	elif plated:
		action=tr("No matching order · stage it")
	elif staged>=0:
		action=tr("Take staged %s")%tr(order.recipe.title)
	elif held_cut and not cut_requested and recovery.stage_plate:
		action=tr("Order covered · stage cut") if cut_needed>0 else tr("No matching order · stage it")
	elif held==State.Item.PLATE and recovery.plate_cut:
		action=tr("Plate sliced fish" if want_fish else "Plate sliced shrimp")
	elif held==State.Item.PLATE and recovery.stage_plate:
		action=tr("Stage empty plate")
	elif held in [State.Item.CUT_FISH,State.Item.CUT_SHRIMP] and recovery.plate_surface:
		action=tr("Use staged clean plate")
	elif cut_requested and state.clean_plates>0 and state.resolve_hand_plan(actor,&"plates").y in [State.FoodOp.COMBINE_HAND,State.FoodOp.COMBINE_SURFACE]:
		# The hand may contain a requested later species while the
		# oldest ticket is different. Describe the actual legal plate.
		action=tr("Plate sliced fish" if held==State.Item.CUT_FISH else "Plate sliced shrimp")
	elif held==State.Item.EMPTY and recovery.blank and recovery.cut and state.clean_plates==0:
		action=tr("Take staged clean plate")
	elif held==State.Item.EMPTY and recovery.cut and (state.clean_plates>0 or recovery.blank):
		action=tr("Take sliced fish" if want_fish else "Take sliced shrimp")
	elif held==State.Item.EMPTY and recovery.partial:
		action=tr("Finish slicing fish" if want_fish else "Finish slicing shrimp")
	elif held==State.Item.EMPTY and recovery.blank:
		# A blank on the counter is available for the next cut; keep
		# hands free to fetch/chop instead of carrying it prematurely.
		action=tr("Slice fish first" if want_fish else "Slice shrimp first")
	elif state.clean_plates==0 and held!=State.Item.PLATE:
		action=tr("No clean plate · free one")
	else:
		action=tr(oldest.recipe.title)+" · "+(tr("%ds")%seconds)
	out.text=header+"\n"+action
	return out


# The ledger is presentation only: rack/drain/returns/sink values are the
# shared kernel's live inventory, including existing LAN snapshots.
func race_plate_status(state: State, actor: int) -> String:
	if state.rules.auto_plates or state.rules.plate_stock<=0 or state.phase==State.Phase.FINISHED:
		return ""
	var status := tr("Clean %d/%d · Return %d · Sink %d") % [state.clean_plates,state.rules.plate_stock,state.awaiting_pickup,state.in_sink]
	var held:=state.held_item(actor)
	var next := ""
	if state.matching_order(held)>=0:
		next=tr("Serve the finished dish")
	elif held==State.Item.DIRTY_PLATES:
		next=tr("Bring dirty plates to the sink")
	elif held==State.Item.PLATE or held in State.PLATE_MASK:
		next=tr("Use your plate to finish the dish")
	elif state.clean_plates==0:
		if held!=State.Item.EMPTY and (state.awaiting_pickup>0 or state.in_sink>0):
			next=tr("Free your hands to wash")
		elif state.in_sink>0:
			next=tr("Wash a plate at the sink")
		elif state.awaiting_pickup>0:
			next=tr("Collect dirty plates at the return")
		else:next=tr("All plates are in use")
	elif state.drained_plates==state.clean_plates and held==State.Item.EMPTY:
		next=tr("Take a plate beside the sink")
	return status if next.is_empty() else status+"\n"+next


# Same finite plate ledger as before, with real rice-pot clock/activity
# added only to the alternating fish sashimi and fish sushi venue.
func _heat_race(state: State) -> bool:
	return state.rules.recipes.size()==2 and state.rules.recipes.any(func(r):return r.components==State.Recipe.FISH) and state.rules.recipes.any(func(r):return r.components==State.Recipe.FISH_ROLL)


func race_heat_status(state: State, actor: int) -> Dictionary:
	var result := {"text":"", "urgent":false}
	var ledger := race_plate_status(state,actor)
	if ledger.is_empty():return result
	var ids := [&"stove",&"stove_2",&"stove_3"]
	var names := [tr("N pot"),tr("W pot"),tr("E pot")]
	var statuses := PackedStringArray()
	var ready: Array[StringName] = []
	var burnt: Array[StringName] = []
	var legal_hot:Array[StringName]=[]
	var first_hot:=-1
	var first_deadline:=INF
	var hot_urgent:=false
	var filling := false
	var cooking := false
	for i in ids.size():
		var id: StringName=ids[i]
		var slot: State.Slot=state.slots.get(id)
		if not slot or slot.kind!=State.Kind.RANGE:
			result.text=ledger
			return result
		var description: String
		match slot.item:
			State.Item.POT:
				description=tr("idle")
				filling = filling or state.can_use(actor,id)
			State.Item.POT_RAW:
				description=tr("cook %ds")%maxi(0,ceili(state.heat_time(slot)-slot.timer))
				cooking=true
			State.Item.POT_READY:
				var deadline:=state.heat_time(slot)+state.rules.burn_grace-slot.timer
				var remaining:=maxi(0,ceili(deadline))
				description=tr("hot %ds")%remaining
				ready.append(id)
				hot_urgent=hot_urgent or remaining<=3
				result.urgent=result.urgent or remaining<=3
				if state.resolve_hand(actor,id)==State.HandAction.COMBINE:
					legal_hot.append(id)
					if deadline<first_deadline:
						first_deadline=deadline
						first_hot=i
			State.Item.POT_BURNT:
				description=tr("burnt")
				burnt.append(id)
				result.urgent=true
			_:
				description=tr("off")
		statuses.append(names[i]+" "+description)
	# The stove timers describe only on-heat vessels. Read actual counter
	# inventory separately: a saved rice pot is safe off heat, and a
	# half-built plate still occupies one of this venue's two real plates.
	var held:=state.held_item(actor)
	var action:=ledger.get_slice("\n",1) if "\n" in ledger else ""
	var can_stage:=false
	var saved:Array[StringName]=[]
	var staged_pot:=false
	var staged_base:=false
	var pour_into_base:=false
	var staged_blank:=false
	var sliced_fish:=false
	var plate_cut:=false
	var plate_surface:=false
	for id in state.slots:
		var slot:State.Slot=state.slots[id]
		# Recover actual fish and finite plates on either canonical prep
		# board or counter; the rack's count excludes these same plates.
		if slot.kind in [State.Kind.COUNTER,State.Kind.PREP] and slot.item==State.Item.CUT_FISH:
			if held==State.Item.EMPTY:
				sliced_fish=sliced_fish or state.can_use(actor,id)
			elif held==State.Item.PLATE:
				var fish_plan:=state.resolve_hand_plan(actor,id)
				plate_cut=plate_cut or (fish_plan.x==State.HandAction.COMBINE and fish_plan.y==State.FoodOp.COMBINE_HAND)
		if slot.kind!=State.Kind.COUNTER:continue
		if slot.item==State.Item.PLATE:
			if held==State.Item.EMPTY:
				staged_blank=staged_blank or state.resolve_hand(actor,id)==State.HandAction.SURFACE_TAKE
			elif held==State.Item.CUT_FISH:
				var blank_plan:=state.resolve_hand_plan(actor,id)
				plate_surface=plate_surface or (blank_plan.x==State.HandAction.COMBINE and blank_plan.y==State.FoodOp.COMBINE_SURFACE)
		if slot.item==State.Item.EMPTY:
			can_stage=can_stage or state.can_use(actor,id)
			continue
		if slot.item==State.Item.POT_READY:
			saved.append(id)
			continue
		if slot.item==State.Item.POT:
			staged_pot=staged_pot or (held==State.Item.EMPTY and state.resolve_hand(actor,id)==State.HandAction.SURFACE_TAKE)
			continue
		var mask:int=State.PLATE_MASK.get(slot.item,-1)
		if mask>0 and mask!=State.Recipe.FISH_ROLL and (mask & State.Recipe.FISH_ROLL)==mask:
			if held==State.Item.EMPTY:
				staged_base=staged_base or state.resolve_hand(actor,id)==State.HandAction.SURFACE_TAKE
			elif held==State.Item.POT_READY:
				var plan:=state.resolve_hand_plan(actor,id)
				pour_into_base=pour_into_base or (plan.x==State.HandAction.COMBINE and plan.y==State.FoodOp.COMBINE_SURFACE)
	var sushi_waiting:=state.orders.any(func(order):return order.recipe.components==State.Recipe.FISH_ROLL)
	var staged_match:=-1
	if held in [State.Item.EMPTY,State.Item.PLATE]:
		staged_match=_staged_order(state,actor,[State.Item.FISH_PLATE,State.Item.FISH_ROLL])
	# A burnt pot keeps the warning color but is no longer a live
	# deadline. It must not make a fresh pot pre-empt a matched dish.
	if state.matching_order(held)>=0:
		action=tr("Serve the finished dish")
	elif held==State.Item.POT_BURNT:
		action=tr("Empty burnt pot at waste")
	elif held==State.Item.POT and ids.any(func(id):return state.slots[id].item==State.Item.EMPTY and state.can_use(actor,id)):
		action=tr("Return the empty pot")
	elif held==State.Item.POT_READY and pour_into_base:
		action=tr("Pour rice into staged plate")
	elif held==State.Item.POT_READY and can_stage:
		action=tr("Stage rice pot off heat")
	elif held==State.Item.RICE and filling:
		action=tr("Fill an empty rice pot")
	elif not legal_hot.is_empty():
		action=tr("Add rice · %s first")%names[first_hot] if legal_hot.size()>1 else tr("Add rice to this plate")
	elif held==State.Item.EMPTY and hot_urgent:
		action=tr("Lift hot rice off heat")
	elif staged_match>=0:
		action=tr("Take staged %s")%tr(state.orders[staged_match].recipe.title)
	elif saved.any(func(id):return state.resolve_hand(actor,id)==State.HandAction.COMBINE):
		action=tr("Add rice from staged pot")
	elif held in [State.Item.FISH_ROLL,State.Item.FISH_PLATE] and not (held==State.Item.FISH_PLATE and sushi_waiting) and can_stage:
		action=tr("No matching order · stage it")
	elif held==State.Item.EMPTY and sushi_waiting and staged_base and (not saved.is_empty() or not ready.is_empty()):
		action=tr("Take staged sushi base")
	elif held==State.Item.CUT_FISH and plate_surface:
		action=tr("Use staged clean plate")
	elif held==State.Item.PLATE and plate_cut:
		action=tr("Plate sliced fish")
	elif held==State.Item.EMPTY and staged_blank and (sliced_fish or not ready.is_empty() or (sushi_waiting and not saved.is_empty())):
		action=tr("Take staged clean plate")
	elif held==State.Item.EMPTY and staged_blank and not state.orders.is_empty() and state.clean_plates==0:
		action=tr("Slice fish first")
	elif held==State.Item.EMPTY and not ready.is_empty() and state.clean_plates==0:
		action=tr("Lift hot rice off heat")
	elif held==State.Item.EMPTY and not burnt.is_empty():
		action=tr("Take the burnt rice pot")
	elif held==State.Item.EMPTY and not ready.is_empty() and state.clean_plates>0 and action.is_empty():
		action=tr("Take plate · collect rice")
	elif held==State.Item.EMPTY and not saved.is_empty() and sushi_waiting and state.clean_plates>0 and action.is_empty():
		action=tr("Take plate for saved rice")
	elif held==State.Item.EMPTY and staged_pot and ids.any(func(id):return state.slots[id].item==State.Item.EMPTY) and action.is_empty():
		action=tr("Return pot from counter")
	elif held==State.Item.EMPTY and cooking and sushi_waiting and state.clean_plates>0 and action.is_empty():
		action=tr("Slice fish while rice cooks")
	result.text=ledger.get_slice("\n",0)+"\n"+" · ".join(statuses)
	if not action.is_empty():
		result.text+="\n"+action
	return result


# Pizza uses the existing finite-plate inventory, tray assembly and oven
# hand plans. Show actual bake/burn windows and the real reusable tray return.
# Resolve the actual baked item's plated components through the shared food
# catalog; do not invent a second pizza recipe table or mutate the ticket ledger.
func _pizza_components(item:int)->int:
	return int(State.PLATE_MASK.get(item,State.PLATE_PARTS.get(State.COOKED.get(item,item),0)))


func race_pizza_status(state:State,actor:int)->Dictionary:
	var result:={"text":"","urgent":false}
	var ledger:=race_plate_status(state,actor)
	if ledger.is_empty():return result
	var ovens:=[&"oven",&"oven_2"]
	var trays:=[&"tray",&"tray_2"]
	var dishes:=[State.Item.PIZZA_DISH,State.Item.SALAMI_PIZZA_DISH,State.Item.CHICKEN_PIZZA_DISH]
	var status:=PackedStringArray()
	var hot:Array[StringName]=[]
	var hot_legal:Array[StringName]=[]
	var hot_first:=-1
	var hot_limit:=INF
	var hot_burn:=INF
	var emptied:=false
	var burnt:=false
	var baking:=false
	var held:=state.held_item(actor)
	var reserved:Dictionary={}
	for id in ovens:
		var slot:State.Slot=state.slots.get(id)
		if not slot or slot.kind!=State.Kind.OVEN:
			result.text=ledger
			return result
		var components:=_pizza_components(slot.item)
		if components>0:
			reserved[components]=int(reserved.get(components,0))+1
		if slot.item==State.Item.EMPTY:status.append(tr("idle"))
		elif slot.item==State.Item.TRAY_0:
			emptied=true
			status.append(tr("tray inside"))
		elif slot.item==State.Item.BURNT_TRAY:
			burnt=true;result.urgent=true;status.append(tr("burnt"))
		elif slot.item in State.COOKED and State.APPLIANCE.get(slot.item)==State.Kind.OVEN:
			baking=true
			status.append(tr("bake %ds")%maxi(0,ceili(state.heat_time(slot)-slot.timer)))
		elif slot.item in [State.Item.HOT_PIZZA,State.Item.HOT_SALAMI_PIZZA,State.Item.HOT_CHICKEN_PIZZA]:
			hot.append(id)
			var burn:=state.heat_time(slot)+state.rules.burn_grace-slot.timer
			var limit:=burn
			var dish=State.PLATE_MASK.find_key(components)
			var order:=state.matching_order(dish) if dish!=null else -1
			if order>=0:limit=minf(limit,state.orders[order].expires_at-state.elapsed)
			if state.resolve_hand(actor,id)==State.HandAction.SPECIAL:hot_legal.append(id)
			if limit<hot_limit or (is_equal_approx(limit,hot_limit) and burn<hot_burn):
				hot_first=ovens.find(id);hot_burn=burn;hot_limit=limit
			var left:=maxi(0,ceili(burn))
			result.urgent=result.urgent or left<=3
			status.append(tr("ready %ds left")%left)
		else:status.append(tr(State.ITEM_NAMES[slot.item]))
	# Count genuinely baked/in-oven and plated foods, not the base tray that
	# may still accept another topping. Only an actual legal hand plan is
	# eligible for the recovery/swap suggestions below.
	var staged_plate:=false
	var staged_empty_tray:=false
	var can_stage:=false
	var add_on_tray:=false
	var hand_tray_results:Array[int]=[]
	var staged_toppings:Array[State.Item]=[]
	for id in state.slots:
		var candidate:State.Slot=state.slots[id]
		if candidate.kind in [State.Kind.COUNTER,State.Kind.PREP,State.Kind.PIZZA_TRAY]:
			if State.on_tray(candidate.item) and held in State.INPUTS:
				var add_plan:=state.resolve_hand_plan(actor,id)
				add_on_tray=add_on_tray or (add_plan.x==State.HandAction.SPECIAL and add_plan.y==State.FoodOp.JOIN_SLOT)
			elif State.on_tray(held) and candidate.item in State.INPUTS:
				var hand_plan:=state.resolve_hand_plan(actor,id)
				if hand_plan.x==State.HandAction.SPECIAL and hand_plan.y==State.FoodOp.JOIN_HAND:
					hand_tray_results.append(int(State.TRAYS.get(hand_plan.z,0)))
			elif held==State.Item.EMPTY and candidate.item in State.INPUTS and state.can_use(actor,id):
				staged_toppings.append(candidate.item)
	for id in state.slots:
		var slot:State.Slot=state.slots[id]
		if slot.kind!=State.Kind.COUNTER:continue
		if slot.item in dishes:
			var key:=_pizza_components(slot.item)
			reserved[key]=int(reserved.get(key,0))+1
		var plan:=state.resolve_hand(actor,id)
		if plan==State.HandAction.SURFACE_TAKE:
			staged_plate=staged_plate or slot.item==State.Item.PLATE
			staged_empty_tray=staged_empty_tray or slot.item==State.Item.TRAY_0
		can_stage=can_stage or (slot.item==State.Item.EMPTY and state.can_use(actor,id))
	var uncovered:=-1
	for i in state.orders.size():
		var key:int=state.orders[i].recipe.components
		if int(reserved.get(key,0))>0:reserved[key]-=1
		elif uncovered<0:uncovered=i
	var tray_target:=false
	var ready_tray:=false
	var ready_counter:=false
	var hand_add_needed:=false
	var staged_topping_needed:=false
	if uncovered>=0:
		var formula=State.FORMULAS.find_key(state.orders[uncovered].recipe.components)
		if formula!=null:
			# A complete plain tray can still become an ordered meat pizza.
			# Only an actual legal JOIN_HAND that advances the target qualifies.
			hand_add_needed=State.on_tray(held) and State.TRAYS.get(held,0)!=int(formula) and hand_tray_results.any(func(mask):return mask>0 and (mask & int(formula))==mask)
			for id in state.slots:
				var slot:State.Slot=state.slots[id]
				if slot.kind not in [State.Kind.COUNTER,State.Kind.PIZZA_TRAY] or not State.on_tray(slot.item):continue
				var mask:int=State.TRAYS[slot.item]
				tray_target=tray_target or (mask & int(formula))==mask
				if (mask & int(formula))==mask:
					for item in staged_toppings:
						var assembled:=state.assemble(slot.item,item)
						var joined:int=State.TRAYS.get(assembled,0)
						if assembled!=State.Item.EMPTY and (joined & int(formula))==joined:
							staged_topping_needed=true
							break
				if mask==int(formula) and state.can_use(actor,id):
					ready_tray=ready_tray or slot.kind==State.Kind.PIZZA_TRAY
					ready_counter=ready_counter or slot.kind==State.Kind.COUNTER
	var staged:=-1
	if held in [State.Item.EMPTY,State.Item.PLATE]:staged=_staged_order(state,actor,dishes)
	var can_collect_hot:=not hot_legal.is_empty() or (held==State.Item.EMPTY and (state.clean_plates>0 or staged_plate) and not hot.is_empty())
	var staged_before_hot:=staged>=0 and (not can_collect_hot or state.orders[staged].expires_at-state.elapsed<hot_limit)
	var action:=ledger.get_slice("\n",1) if "\n" in ledger else ""
	if state.matching_order(held)>=0:
		action=tr("Serve the finished dish")
	elif held in dishes and can_stage:
		action=tr("No matching order · stage it")
	elif held==State.Item.TRAY_0 and trays.any(func(id):return state.can_use(actor,id)):
		action=tr("Return the empty tray")
	elif staged_before_hot:
		action=tr("Swap for a staged meal") if held==State.Item.PLATE else tr("Take staged %s")%tr(state.orders[staged].recipe.title)
	elif held==State.Item.PLATE and not hot_legal.is_empty():
		action=tr("Plate oven %d first")%(hot_first+1) if hot_legal.size()>1 else tr("Plate the baked pizza")
	elif held==State.Item.EMPTY and not hot.is_empty() and staged_plate:
		action=tr("Take staged clean plate")
	elif held==State.Item.EMPTY and not hot.is_empty() and state.clean_plates>0:
		action=tr("Take a plate beside the sink" if state.drained_plates==state.clean_plates else "Take plate for hot pizza")
	elif held==State.Item.DIRTY_PLATES or (state.clean_plates==0 and held==State.Item.EMPTY and (state.awaiting_pickup>0 or state.in_sink>0)):
		pass # retain the shared physical washing guidance
	elif held==State.Item.EMPTY and burnt:
		action=tr("Recover burnt tray")
	elif held==State.Item.EMPTY and emptied:
		action=tr("Take empty tray from oven")
	elif held==State.Item.EMPTY and staged_empty_tray and trays.any(func(id):return state.slots[id].item==State.Item.EMPTY):
		action=tr("Return tray from counter")
	elif hand_add_needed or add_on_tray:
		action=tr("Add topping to tray")
	elif held in [State.Item.BASE_7,State.Item.BASE_15,State.Item.BASE_23] and ovens.any(func(id):return state.can_use(actor,id)):
		action=tr("Load a complete pizza tray")
	elif held in State.CHOPPED and can_stage:
		action=tr("Stage topping · free hands")
	elif held==State.Item.EMPTY and ready_counter and ovens.any(func(id):return state.slots[id].item==State.Item.EMPTY):
		action=tr("Take staged pizza tray")
	elif held==State.Item.EMPTY and ready_tray and ovens.any(func(id):return state.slots[id].item==State.Item.EMPTY):
		action=tr("Complete tray · take to oven")
	elif held==State.Item.EMPTY and staged_topping_needed:
		action=tr("Take staged topping")
	elif held==State.Item.EMPTY and baking and tray_target and state.clean_plates>0:
		action=tr("Next tray: %s")%tr(state.orders[uncovered].recipe.title)
	elif held==State.Item.EMPTY and baking and state.clean_plates>0 and action.is_empty():
		action=tr("Prepare a clean plate")
	elif held==State.Item.EMPTY and tray_target and action.is_empty():
		action=tr("Next tray: %s")%tr(state.orders[uncovered].recipe.title)
	elif held==State.Item.EMPTY and action.is_empty() and uncovered<0 and not state.orders.is_empty():
		action=tr("Orders already in prep")
	elif held==State.Item.EMPTY and action.is_empty() and state.orders.size()>0 and trays.any(func(id):return State.on_tray(state.slots[id].item)):
		action=tr("Prepare toppings on a tray")
	result.text=ledger.get_slice("\n",0)+"\n"+(tr("Oven 1 %s · 2 %s")%[status[0],status[1]])
	if not action.is_empty():result.text+="\n"+action
	return result


# Twin-pan burger race: observe canonical skillet items and real hand plans.
# This is presentation only; shared recipes, timers and inventory stay in State.
func race_burger_status(state:State,actor:int)->Dictionary:
	var result:={"text":"","urgent":false}
	var ledger:=race_plate_status(state,actor)
	if ledger.is_empty():return result
	var ids:=[&"pan",&"pan_2"]
	var desc:=PackedStringArray()
	var ready:Array[StringName]=[]
	var first:=-1
	var limit:=INF
	var cooking:=false
	var burnt:=false
	for i in ids.size():
		var slot:State.Slot=state.slots.get(ids[i])
		if not slot or slot.kind!=State.Kind.PAN:
			result.text=ledger;return result
		match slot.item:
			State.Item.SKILLET:desc.append(tr("idle"))
			State.Item.PAN_BEEF:
				cooking=true
				desc.append(tr("cook %ds")%maxi(0,ceili(state.heat_time(slot)-slot.timer)))
			State.Item.HOT_BEEF:
				var left:=state.heat_time(slot)+state.rules.burn_grace-slot.timer
				desc.append(tr("ready %ds left")%maxi(0,ceili(left)))
				ready.append(ids[i])
				result.urgent=result.urgent or left<=3
				if left<limit:first=i;limit=left
			State.Item.PAN_BURNT:
				burnt=true;result.urgent=true;desc.append(tr("burnt"))
			State.Item.EMPTY:desc.append(tr("idle"))
			_:desc.append(tr(State.ITEM_NAMES[slot.item]))
	var held:=state.held_item(actor)
	var staged_plate:=false
	for id in state.slots:
		var slot:State.Slot=state.slots[id]
		if slot.kind==State.Kind.COUNTER and slot.item==State.Item.PLATE:
			staged_plate=staged_plate or state.resolve_hand(actor,id)==State.HandAction.SURFACE_TAKE
	var staged_order:=-1
	if held in [State.Item.EMPTY,State.Item.PLATE]:
		staged_order=_staged_order(state,actor,[State.Item.BURGER_DISH,State.Item.CHEESEBURGER_DISH,State.Item.GREEN_BURGER_DISH])
	var action:=ledger.get_slice("\n",1) if "\n" in ledger else ""
	if state.matching_order(held)>=0:action=tr("Serve the finished dish")
	elif staged_order>=0 and (held==State.Item.EMPTY or ready.is_empty()):
		action=tr("Swap for a staged meal") if held==State.Item.PLATE else tr("Take staged %s")%tr(state.orders[staged_order].recipe.title)
	elif held==State.Item.CUT_BEEF and ids.any(func(id):return state.can_use(actor,id)):
		action=tr("Cook the cut beef")
	elif held==State.Item.PLATE and not ready.is_empty():
		var legal:=ready.filter(func(id):return state.can_use(actor,id))
		if not legal.is_empty():action=tr("Plate pan %d first")%(first+1) if legal.size()>1 else tr("Plate the hot beef")
	elif held==State.Item.EMPTY and not ready.is_empty() and staged_plate:
		action=tr("Take staged clean plate")
	elif held==State.Item.EMPTY and not ready.is_empty() and state.clean_plates>0:
		action=tr("Take a plate beside the sink") if state.drained_plates==state.clean_plates else tr("Take plate for hot beef")
	elif held==State.Item.EMPTY and burnt:
		action=tr("Clear the burnt pan")
	elif held==State.Item.PAN_BURNT:
		action=tr("Clear the burnt pan")
	elif held==State.Item.SKILLET and ids.any(func(id):return state.can_use(actor,id)):
		action=tr("Return empty pan")
	elif held==State.Item.EMPTY and cooking and state.clean_plates>0:
		action=tr("Prepare a clean plate")
	result.text=ledger.get_slice("\n",0)+"\n"+tr("Pan 1 %s · 2 %s")%[desc[0],desc[1]]
	if not action.is_empty():result.text+="\n"+action
	return result


# The seafood arena uses the same capture, rinse, timed steam and finite
# plate ledger as co-op. Read its real appliance slots and legal hand plans.
func race_seafood_status(state:State,actor:int)->Dictionary:
	var result:={"text":"","urgent":false}
	var ledger:=race_plate_status(state,actor)
	if ledger.is_empty():return result
	var ids:=[&"steam",&"steam_2"]
	var desc:=PackedStringArray()
	var hot:Array[StringName]=[]
	var first:=-1
	var limit:=INF
	var burnt:=false
	var cooking:=false
	var held:=state.held_item(actor)
	var dishes:=[State.Item.STEAMED_CRAB_DISH,State.Item.STEAMED_LOBSTER_DISH]
	var prepared:=[State.Item.CUT_CRAB,State.Item.LOBSTER_RAW]
	var done:=[State.Item.HOT_STEAMED_CRAB,State.Item.HOT_STEAMED_LOBSTER]
	for i in ids.size():
		var slot:State.Slot=state.slots.get(ids[i])
		if not slot or slot.kind!=State.Kind.STEAM:
			result.text=ledger;return result
		if slot.item==State.Item.EMPTY:desc.append(tr("idle"))
		elif slot.item in prepared:
			cooking=true
			desc.append(tr("steam %ds")%maxi(0,ceili(state.heat_time(slot)-slot.timer)))
		elif slot.item in done:
			var left:float=state.heat_time(slot)+state.rules.burn_grace-slot.timer
			desc.append(tr("ready %ds left")%maxi(0,ceili(left)))
			result.urgent=result.urgent or left<=3
			hot.append(ids[i])
			var dish=State.PLATE_MASK.find_key(State.PLATE_PARTS[slot.item])
			var order:=state.matching_order(dish) if dish!=null else -1
			var due:=minf(left,state.orders[order].expires_at-state.elapsed) if order>=0 else left
			if due<limit:first=i;limit=due
		elif slot.item==State.Item.BURNT:
			burnt=true;result.urgent=true;desc.append(tr("burnt"))
		else:desc.append(tr(State.ITEM_NAMES[slot.item]))
	var rinse:State.Slot=state.slots.get(&"rinse")
	var board:State.Slot=state.slots.get(&"prep")
	var board_action:=state.resolve_hand(actor,&"prep")
	var action:=ledger.get_slice("\n",1) if "\n" in ledger else ""
	var legal_hot:=hot.filter(func(id):return state.resolve_hand(actor,id)==State.HandAction.SPECIAL)
	var staged:=-1
	if held in [State.Item.EMPTY,State.Item.PLATE]:staged=_staged_order(state,actor,dishes)
	var free_counter:=false
	var staged_plate:=false
	var staged_seafood:=false
	var committed:Dictionary={}
	# The shared cooked/plate catalog defines dish identity; an actual
	# rinsed/dirty staged seafood still belongs to its own species only.
	for id in state.slots:
		var slot:State.Slot=state.slots[id]
		if slot.kind in [State.Kind.STEAM,State.Kind.RINSE,State.Kind.PREP,State.Kind.COUNTER]:
			var food:int=slot.item
			food=State.RINSE_MAP.get(food,food)
			if food==State.Item.CRAB:food=State.Item.CUT_CRAB
			var key:=int(State.PLATE_MASK.get(food,State.PLATE_PARTS.get(State.COOKED.get(food,food),0)))
			if key in [State.Recipe.STEAMED_CRAB,State.Recipe.STEAMED_LOBSTER]:committed[key]=int(committed.get(key,0))+1
		if slot.kind==State.Kind.COUNTER:
			free_counter=free_counter or (slot.item==State.Item.EMPTY and state.can_use(actor,id))
			staged_plate=staged_plate or (slot.item==State.Item.PLATE and state.can_use(actor,id))
			staged_seafood=staged_seafood or ((slot.item in State.RINSE_MAP or slot.item==State.Item.CRAB or slot.item in prepared) and state.can_use(actor,id))
	var next:=0
	for order in state.orders:
		var key:int=order.recipe.components
		if int(committed.get(key,0))>0:committed[key]-=1
		else:
			next=key;break
	if state.matching_order(held)>=0:action=tr("Serve the finished dish")
	elif held in dishes and free_counter:action=tr("No matching order · stage it")
	elif held==State.Item.DIRTY_PLATES:pass
	elif held in State.RINSE_MAP:
		if rinse and state.resolve_hand(actor,&"rinse")==State.HandAction.RINSE_PLACE:
			action=tr("Rinse seafood")
		elif free_counter:
			action=tr("Rinse occupied · stage seafood")
		else:
			action=tr("No storage · may discard" if state.resolve_hand(actor,&"waste")==State.HandAction.DISCARD else "Counter occupied")
	elif held==State.Item.CRAB:
		if board_action==State.HandAction.PREP_TRANSFER:
			action=tr("Chop the clean crab")
		elif board and board.item!=State.Item.EMPTY:
			action=tr("Board occupied · stage crab") if free_counter else tr("Board occupied")
	elif held in prepared:
		if ids.any(func(id):return state.can_use(actor,id)):
			action=tr("Steam the prepared seafood")
		elif free_counter or (board and board.item==State.Item.EMPTY and board_action==State.HandAction.PREP_TRANSFER):
			action=tr("Both steamers busy · stage seafood")
		else:
			# Independent chefs cannot clear a full surface with full hands;
			# offer the real waste action only when it is legal, never force it.
			action=tr("No storage · may discard" if state.resolve_hand(actor,&"waste")==State.HandAction.DISCARD else "Counter occupied")
	elif held==State.Item.BURNT:action=tr("Clear burnt seafood · reuse steamer")
	elif staged>=0 and (legal_hot.is_empty() or state.orders[staged].expires_at-state.elapsed<limit):
		action=tr("Swap for a staged meal") if held==State.Item.PLATE else tr("Take staged %s")%tr(state.orders[staged].recipe.title)
	elif held==State.Item.PLATE and not legal_hot.is_empty():
		action=tr("Plate steamer %d first")%(first+1) if legal_hot.size()>1 else tr("Plate the hot seafood")
	elif held==State.Item.EMPTY and not hot.is_empty() and staged_plate:
		action=tr("Take staged clean plate")
	elif held==State.Item.EMPTY and not hot.is_empty() and state.clean_plates>0:
		action=tr("Take a plate beside the sink") if state.drained_plates==state.clean_plates else tr("Take plate for hot seafood")
	elif held==State.Item.EMPTY and state.clean_plates==0:pass
	elif held==State.Item.EMPTY and burnt:action=tr("Clear burnt seafood · reuse steamer")
	elif held==State.Item.EMPTY and rinse and rinse.item!=State.Item.EMPTY:
		# Rinsing is manual HOLD work: waiting never advances it.
		var rinse_action:=state.resolve_hand(actor,&"rinse")
		if rinse_action==State.HandAction.HOLD:action=tr("Hold to rinse")
		elif rinse_action==State.HandAction.RINSE_TAKE:action=tr("Take rinsed seafood")
	elif held==State.Item.EMPTY and board and board.item==State.Item.CRAB and board_action==State.HandAction.HOLD:
		action=tr("Finish chopping crab")
	elif held==State.Item.EMPTY and board and board.item==State.Item.CUT_CRAB and board_action==State.HandAction.PREP_TRANSFER:
		action=tr("Take chopped crab")
	elif held==State.Item.EMPTY and staged_seafood:
		action=tr("Take staged seafood")
	elif held==State.Item.EMPTY and next!=0 and ids.any(func(id):return state.slots[id].item==State.Item.EMPTY):
		action=tr("Catch crab · rinse · chop · steam") if next==State.Recipe.STEAMED_CRAB else tr("Catch lobster · rinse · steam")
	elif held==State.Item.EMPTY and cooking:
		action=tr("Prepare a clean plate")
	result.text=ledger.get_slice("\n",0)+"\n"+tr("Steam 1 %s · 2 %s")%[desc[0],desc[1]]
	if not action.is_empty():result.text+="\n"+action
	return result


# The two-bun venue's feedback reads the existing shared slot timers and
# canonical hand actions. Risen dough has NO expiry; cooked buns can burn.
func _bao_race(state: State) -> bool:
	return state.rules.recipes.size()==2 and state.rules.recipes.any(func(r):return r.components==State.Recipe.MANTOU) and state.rules.recipes.any(func(r):return r.components==State.Recipe.PORK_BAO)


func race_bao_status(state: State, actor: int) -> Dictionary:
	var result:={"text":"","urgent":false}
	if state.phase!=State.Phase.RUNNING:return result
	var proof_ids:=[&"proof1",&"proof2"]
	var steam_ids:=[&"steam",&"steam_2"]
	var proof_text:=PackedStringArray()
	var steam_text:=PackedStringArray()
	var proofed:=false
	var proofing:=false
	var hot:Array[StringName]=[]
	var burnt:=false
	var steaming:=false
	var empty_steam:=false
	for id in proof_ids:
		var slot:State.Slot=state.slots.get(id)
		if not slot or slot.kind!=State.Kind.BAO_PROOF:return result
		match slot.item:
			State.Item.BAO_KNEADED:
				proofing=true
				proof_text.append(tr("proof %ds")%maxi(0,ceili(State.BAO_PROOF_TIME-slot.timer)))
			State.Item.BAO_PROOFED:
				proofed=true
				proof_text.append(tr("risen"))
			_:proof_text.append(tr("idle"))
	for id in steam_ids:
		var slot:State.Slot=state.slots.get(id)
		if not slot or slot.kind!=State.Kind.STEAM:return result
		if slot.item==State.Item.EMPTY:
			empty_steam=true
			steam_text.append(tr("idle"))
		elif slot.item in State.BAO_RAW:
			steaming=true
			steam_text.append(tr("steam %ds")%maxi(0,ceili(state.heat_time(slot)-slot.timer)))
		elif slot.item in State.BAO_HOT:
			hot.append(id)
			var left:=maxi(0,ceili(state.heat_time(slot)+state.rules.burn_grace-slot.timer))
			result.urgent=result.urgent or left<=3
			steam_text.append(tr("ready %ds left")%left)
		elif slot.item in State.BURNT:
			burnt=true
			result.urgent=true
			steam_text.append(tr("burnt"))
		else:steam_text.append(tr(State.ITEM_NAMES[slot.item]))
	var form:State.Slot=state.slots.get(&"form")
	var mix:State.Slot=state.slots.get(&"mix")
	var roll:State.Slot=state.slots.get(&"roll")
	var prep:State.Slot=state.slots.get(&"prep")
	if not form or not mix or not roll or not prep:return result
	var held:=state.held_item(actor)
	var uncovered:=BaoDemand.uncovered(state.orders,BaoDemand.counts(state.slots,[state.held_item(actor)]))
	var pork_waiting:=uncovered.any(func(order):return order.recipe.components==State.Recipe.PORK_BAO)
	var wants_pork:bool=not uncovered.is_empty() and uncovered[0].recipe.components==State.Recipe.PORK_BAO
	# Preserve the prepared-filling shortcut except when the older
	# uncovered mantou needs the actual shape+steam window and travel.
	var urgent_mantou:bool=not uncovered.is_empty() and uncovered[0].recipe.components==State.Recipe.MANTOU and uncovered[0].expires_at-state.elapsed<=State.BAO_FORM_TIME+state.rules.steam_time+8.0
	var filling_ready:=prep.item==State.Item.CUT_PORK
	var staged_filling:=false
	var staged_risen:=false
	var staged_kneaded:=false
	var staged_wrapper:=false
	var staged_bun:=false
	var staged_plate:=false
	var can_stage:=false
	for id in state.slots:
		var slot:State.Slot=state.slots[id]
		if slot.kind!=State.Kind.COUNTER:continue
		# Only relevant counters need the canonical interaction query.
		if slot.item==State.Item.CUT_PORK:
			filling_ready=true
			staged_filling=staged_filling or (held==State.Item.EMPTY and state.can_use(actor,id))
		elif held==State.Item.EMPTY and slot.item==State.Item.BAO_PROOFED and state.resolve_hand(actor,id)==State.HandAction.SURFACE_TAKE:
			staged_risen=true
		elif held==State.Item.EMPTY and slot.item==State.Item.BAO_KNEADED and state.resolve_hand(actor,id)==State.HandAction.SURFACE_TAKE:
			staged_kneaded=true
		elif held==State.Item.EMPTY and slot.item==State.Item.BAO_WRAPPER and state.resolve_hand(actor,id)==State.HandAction.SURFACE_TAKE:
			staged_wrapper=true
		elif held==State.Item.EMPTY and slot.item in State.BAO_RAW and state.can_use(actor,id):
			staged_bun=true
		elif held==State.Item.EMPTY and slot.item==State.Item.PLATE and state.can_use(actor,id):
			staged_plate=true
		elif held!=State.Item.EMPTY and slot.item==State.Item.EMPTY:
			can_stage=can_stage or state.resolve_hand(actor,id)==State.HandAction.SURFACE_PLACE
	wants_pork=wants_pork or (pork_waiting and filling_ready and not urgent_mantou)
	var destination:=&"roll" if wants_pork else &"form"
	var staged_match:=-1
	if held in [State.Item.EMPTY,State.Item.PLATE]:
		staged_match=_staged_order(state,actor,[State.Item.MANTOU_DISH,State.Item.PORK_BAO_DISH])
	var staged_deadline:float=state.orders[staged_match].expires_at if staged_match>=0 else INF
	# Actual time to either spoilage or a matching order, not an
	# arbitrary steamer index. Only a legal plating plan can be chosen.
	var first_hot:StringName=&""
	var first_deadline:=INF
	var first_burn:=INF
	var legal_hot:=0
	for id in hot:
		if held==State.Item.PLATE and state.resolve_hand(actor,id)!=State.HandAction.SPECIAL:continue
		var slot:State.Slot=state.slots[id]
		var burn:=state.elapsed+maxf(0,state.heat_time(slot)+state.rules.burn_grace-slot.timer)
		var dish:=State.Item.MANTOU_DISH if slot.item==State.Item.HOT_MANTOU else State.Item.PORK_BAO_DISH
		var match_idx:=state.matching_order(dish)
		var deadline:float=minf(burn,state.orders[match_idx].expires_at) if match_idx>=0 else burn
		legal_hot+=1
		if deadline<first_deadline or (is_equal_approx(deadline,first_deadline) and burn<first_burn):
			first_hot=id;first_deadline=deadline;first_burn=burn
	var next:=""
	if state.matching_order(held)>=0:
		next=tr("Serve the finished dish")
	elif held in State.BURNT or (held==State.Item.EMPTY and burnt and hot.is_empty() and staged_match<0):
		next=tr("Discard burnt food · try again")
	elif held in [State.Item.MANTOU_DISH,State.Item.PORK_BAO_DISH] and can_stage:
		next=tr("No matching order · stage it")
	elif held==State.Item.PLATE and staged_match>=0 and staged_deadline<first_deadline:
		next=tr("Swap for a staged meal")
	elif held==State.Item.PLATE and first_hot!=&"":
		next=tr("Plate steamer 1 first" if first_hot==&"steam" else "Plate steamer 2 first") if legal_hot>1 else tr("Plate the hot bun")
	elif held==State.Item.PLATE and steaming:
		next=tr("Steaming · keep plate ready")
	elif held==State.Item.FLOUR and state.can_use(actor,&"mix"):
		next=tr("Load flour at mixer")
	elif held==State.Item.BAO_KNEADED and proof_ids.any(func(id):return state.can_use(actor,id)):
		next=tr("Add kneaded dough")
	elif held==State.Item.BAO_PROOFED and state.orders.is_empty() and state.can_use(actor,&"roll") and state.can_use(actor,&"form"):
		next=tr("Roll wrapper or form mantou")
	elif held==State.Item.BAO_PROOFED and not state.orders.is_empty() and uncovered.is_empty():
		next=tr("Stage risen dough · wait" if can_stage else "Wait for a matching ticket")
	elif held==State.Item.BAO_PROOFED and state.can_use(actor,destination):
		next=tr("Roll wrapper for pork" if wants_pork else "Form mantou from dough")
	elif held==State.Item.BAO_WRAPPER and state.can_use(actor,&"form"):
		next=tr("Add wrapper")
	elif held==State.Item.PORK and state.can_use(actor,&"prep"):
		next=tr("Chop pork on board")
	elif held==State.Item.CUT_PORK and state.can_use(actor,&"form"):
		next=tr("Fill wrapper with pork")
	elif held in State.BAO_RAW and steam_ids.any(func(id):return state.can_use(actor,id)):
		next=tr("Load an empty steamer")
	elif held!=State.Item.EMPTY and can_stage:
		next=tr("Stage item · free hands")
	elif held==State.Item.EMPTY:
		if staged_match>=0 and staged_deadline<first_deadline:
			next=tr("Collect a staged meal")
		elif not hot.is_empty() and state.clean_plates>0:
			next=tr("Take plate for hot bun")
		elif not hot.is_empty() and staged_plate:
			next=tr("Collect a clean plate from a counter")
		elif staged_match>=0:
			next=tr("Collect a staged meal")
		elif staged_bun and empty_steam:
			next=tr("Take a formed bun to steam")
		elif state.resolve_hand(actor,&"form")==State.HandAction.HOLD:
			# RAW_PORK_BAO is already present before shaping ends; only
			# the existing HOLD/action and timer distinguish ready from raw.
			next=tr("Hold to form %ds")%maxi(0,ceili(State.BAO_FORM_TIME-form.timer))
		elif form.item in State.BAO_RAW and state.resolve_hand(actor,&"form")==State.HandAction.BAO_TRANSFER and empty_steam:
			next=tr("Shaped bun ready · take it")
		elif form.item==State.Item.BAO_WRAPPER:
			if staged_filling or (prep.item==State.Item.CUT_PORK and state.can_use(actor,&"prep")):
				next=tr("Take prepared pork")
			elif prep.item==State.Item.PORK and state.resolve_hand(actor,&"prep")==State.HandAction.HOLD:
				next=tr("Hold to chop")
			elif prep.item==State.Item.EMPTY:next=tr("Chop pork for wrapper")
		elif state.resolve_hand(actor,&"roll")==State.HandAction.HOLD:
			next=tr("Hold to roll %ds")%maxi(0,ceili(State.BAO_ROLL_TIME-roll.timer))
		elif roll.item==State.Item.BAO_WRAPPER and form.item==State.Item.EMPTY and state.resolve_hand(actor,&"roll")==State.HandAction.BAO_TRANSFER:
			next=tr("Take wrapper to form")
		elif state.resolve_hand(actor,&"mix")==State.HandAction.HOLD:
			next=tr("Hold to knead %ds")%maxi(0,ceili(state.rules.mix_time-mix.timer))
		elif mix.item==State.Item.BAO_KNEADED and state.resolve_hand(actor,&"mix")==State.HandAction.BAO_TRANSFER and proof_ids.any(func(id):return state.bao_can_use(state.slots[id],State.Item.BAO_KNEADED)):
			next=tr("Take dough to proof")
		elif staged_wrapper and state.bao_can_use(form,State.Item.BAO_WRAPPER):
			next=tr("Take staged wrapper")
		elif staged_kneaded and proof_ids.any(func(id):return state.bao_can_use(state.slots[id],State.Item.BAO_KNEADED)):
			next=tr("Take staged dough to proof")
		elif staged_risen and (not uncovered.is_empty() or state.orders.is_empty()) and state.bao_can_use(state.slots[destination],State.Item.BAO_PROOFED):
			next=tr("Take staged risen dough")
		elif proofed and state.orders.is_empty() and state.bao_can_use(roll,State.Item.BAO_PROOFED) and state.bao_can_use(form,State.Item.BAO_PROOFED):
			next=tr("Take risen dough · choose bun")
		elif proofed and not uncovered.is_empty() and state.bao_can_use(state.slots[destination],State.Item.BAO_PROOFED):
			next=tr("Roll risen dough" if wants_pork else "Take risen dough for mantou")
		elif steaming and state.clean_plates>0:
			next=tr("Prepare a clean plate")
		elif proofing:
			if pork_waiting and prep.item==State.Item.PORK and state.resolve_hand(actor,&"prep")==State.HandAction.HOLD:
				next=tr("Hold to chop")
			else:next=tr("Proofing · chop pork" if pork_waiting and not filling_ready and prep.item==State.Item.EMPTY else "Proofing is automatic")
		elif state.orders.is_empty():
			next=tr("Waiting for orders")
		elif uncovered.is_empty():
			next=tr("Orders already in prep")
		elif mix.item==State.Item.EMPTY and proof_ids.any(func(id):return state.slots[id].item==State.Item.EMPTY):
			next=tr("Take flour · knead dough")
	result.text=(tr("Proof 1 %s · 2 %s")%[proof_text[0],proof_text[1]])+"\n"+(tr("Steam 1 %s · 2 %s")%[steam_text[0],steam_text[1]])
	if not next.is_empty():result.text+="\n"+next
	return result


# Report real contents of both fryer slots, including when the player uses
# them in reverse order. Ready/burn transitions come from the shared kernel.
func race_fryer_status(state: State, actor: int) -> Dictionary:
	var result := {"text":"","urgent":false}
	if state.phase==State.Phase.FINISHED:return result
	var statuses:=PackedStringArray()
	var ready:Array[StringName]=[]
	var hot_left:Dictionary={}
	var heating:=false
	var burnt:=false
	var ids:=state.slots.keys()
	var fryer_ids:Array[StringName]=[]
	for id in ids:
		if state.slots[id].kind==State.Kind.FRYER:fryer_ids.append(id)
	if fryer_ids.size()!=2:return result
	# Known physical north/south stations, not StringName's internal
	# order and not the kind of food currently in each appliance.
	var named:=&"fryer" in fryer_ids and &"fryer_2" in fryer_ids
	if named:fryer_ids.assign([&"fryer",&"fryer_2"])
	else:fryer_ids.sort_custom(func(a,b):return String(a)<String(b))
	var labels:Dictionary={}
	for i in fryer_ids.size():
		var id:=fryer_ids[i]
		var slot:State.Slot=state.slots[id]
		var name:=tr("N fryer" if i==0 else "S fryer") if named else tr("Fryer %d")%(i+1)
		labels[id]=name
		var status:=""
		match slot.item:
			State.Item.EMPTY:status=tr("Empty fryer")
			State.Item.CUT_POTATO,State.Item.CUT_CHICKEN:
				var remaining:=maxi(0,ceili(state.heat_time(slot)-slot.timer))
				status=tr("Potato cooking" if slot.item==State.Item.CUT_POTATO else "Chicken cooking")+" "+(tr("%ds")%remaining)
				heating=true
			State.Item.HOT_POTATO,State.Item.HOT_CHICKEN:
				var remaining:=maxf(0.0,state.heat_time(slot)+state.rules.burn_grace-slot.timer)
				status=tr("Fries ready" if slot.item==State.Item.HOT_POTATO else "Nuggets ready")+" "+(tr("%ds left")%ceili(remaining))
				ready.append(id)
				hot_left[id]=remaining
				if remaining<=3.0:status+=" !";result.urgent=true
			_:
				if slot.item in State.BURNT:
					status=tr("Burnt food");burnt=true
				else:status=tr(State.ITEM_NAMES[slot.item])
		statuses.append(name+" "+status)
	result.urgent=result.urgent or burnt
	# Prioritise genuine tickets and the canonical hand plan. A completed
	# side is not a free hand: the player must stage it before fetching
	# raw ingredients, or combine with a legally available cooked side.
	var held:=state.held_item(actor)
	var match_idx:=state.matching_order(held)
	var combo_deadline:=INF
	for order in state.orders:
		if order.recipe.components==State.Recipe.COMBO:
			combo_deadline=minf(combo_deadline,order.expires_at)
	var combo_waiting:=combo_deadline<INF
	var combo_earlier:=combo_waiting and match_idx>=0 and combo_deadline<state.orders[match_idx].expires_at
	var staged:Array[State.Item]=[]
	var can_stage:=false
	var can_merge_stage:=false
	var empty_plate_available:=false
	var staged_match_deadline:=INF
	var chopped_ready:Array[State.Item]=[]
	var chopped_held:=held in [State.Item.CUT_POTATO,State.Item.CUT_CHICKEN]
	var empty_fryers:Array[StringName]=[]
	for id in fryer_ids:
		if state.slots[id].item==State.Item.EMPTY:empty_fryers.append(id)
	for id in ids:
		var slot:State.Slot=state.slots[id]
		if held==State.Item.EMPTY and slot.item in [State.Item.CUT_POTATO,State.Item.CUT_CHICKEN] and (slot.kind==State.Kind.COUNTER or slot.kind==State.Kind.PREP) and state.can_use(actor,id):
			chopped_ready.append(slot.item)
		if slot.kind!=State.Kind.COUNTER:continue
		if slot.item==State.Item.EMPTY and not chopped_held and held not in [State.Item.FRIES_DISH,State.Item.NUGGETS_DISH,State.Item.COMBO_DISH]:continue
		if slot.item not in [State.Item.EMPTY,State.Item.PLATE,State.Item.FRIES_DISH,State.Item.NUGGETS_DISH,State.Item.COMBO_DISH]:continue
		var plan:=state.resolve_hand_plan(actor,id)
		if plan.x==State.HandAction.REJECT:continue
		if slot.item==State.Item.EMPTY and plan.x==State.HandAction.SURFACE_PLACE:
			can_stage=true
		elif slot.item==State.Item.PLATE:
			empty_plate_available=true
		elif slot.item in [State.Item.FRIES_DISH,State.Item.NUGGETS_DISH,State.Item.COMBO_DISH]:
			staged.append(slot.item)
			can_merge_stage=can_merge_stage or (plan.x==State.HandAction.MERGE_PLATES and plan.z==State.Item.COMBO_DISH)
			var staged_match:=state.matching_order(slot.item)
			if staged_match>=0:
				staged_match_deadline=minf(staged_match_deadline,state.orders[staged_match].expires_at)
	var is_side:=held in [State.Item.FRIES_DISH,State.Item.NUGGETS_DISH]
	var missing:=State.Item.HOT_CHICKEN if held==State.Item.FRIES_DISH else State.Item.HOT_POTATO
	var can_add_ready:=is_side and ready.any(func(id):
		var plan:=state.resolve_hand_plan(actor,id)
		return state.slots[id].item==missing and plan.x==State.HandAction.COMBINE and plan.z==State.Item.COMBO_DISH)
	var missing_cooking:=is_side and ids.any(func(id):
		return state.slots[id].kind==State.Kind.FRYER and state.slots[id].item==(State.Item.CUT_CHICKEN if held==State.Item.FRIES_DISH else State.Item.CUT_POTATO))
	# An empty hand or clean plate may also retrieve a staged side rather
	# than taking a second plate. Both cooked/staged routes reuse the rules.
	var staged_combo:=combo_waiting and staged.any(func(item):
		if item not in [State.Item.FRIES_DISH,State.Item.NUGGETS_DISH]:return false
		var opposite:=State.Item.NUGGETS_DISH if item==State.Item.FRIES_DISH else State.Item.FRIES_DISH
		var hot:=State.Item.HOT_CHICKEN if item==State.Item.FRIES_DISH else State.Item.HOT_POTATO
		return opposite in staged and state.merge_plates(item,opposite)==State.Item.COMBO_DISH or ready.any(func(id):return state.slots[id].item==hot))
	# Only a genuine legal collection qualifies. Its deadline is the
	# earlier of that batch burning or the actual matching single ticket.
	# Both sides of a combo still share their original hot-life priority.
	var first_ready:StringName=&""
	var burn_left:=INF
	var first_deadline:=INF
	var ready_count:=0
	if held==State.Item.PLATE:
		for id in ready:
			var plan:=state.resolve_hand_plan(actor,id)
			if plan.x==State.HandAction.REJECT:continue
			ready_count+=1
			var left:=float(hot_left[id])
			var match_order:=state.matching_order(plan.z)
			var deadline:=minf(left,state.orders[match_order].expires_at-state.elapsed) if match_order>=0 else left
			if deadline<first_deadline or (is_equal_approx(deadline,first_deadline) and left<burn_left):
				first_ready=id;burn_left=left;first_deadline=deadline
	var collect_first:=""
	if first_ready!=&"":
		if named:collect_first=tr("Collect north fryer first" if first_ready==&"fryer" else "Collect south fryer first")
		else:collect_first=tr("Collect %s first")%labels[first_ready]
	# A safe staged meal can wait for a near-burning legal batch, but
	# not when its real order (or ready staged combo) expires even sooner.
	var stage_deadline:=minf(staged_match_deadline,combo_deadline if staged_combo else INF)
	var critical_pick:=first_ready!=&"" and first_deadline<=3.0 and stage_deadline-state.elapsed>first_deadline
	var load_target:StringName=&""
	var loadable:=0
	if chopped_held:
		for id in empty_fryers:
			if state.can_use(actor,id):
				load_target=id;loadable+=1
	# Choose a prepared ingredient from the real board/counter only for
	# a still-active single/combined ticket and a genuinely empty fryer.
	var next_chopped:=State.Item.EMPTY
	if not empty_fryers.is_empty():
		for order in state.orders:
			for item in chopped_ready:
				var component:int=State.PLATE_PARTS.get(State.FRY_FOOD.get(item,item),0)
				if component>0 and (order.recipe.components & component)==component:
					next_chopped=item;break
			if next_chopped!=State.Item.EMPTY:break
	var next:=""
	if is_side and combo_waiting and (match_idx<0 or combo_earlier) and (can_merge_stage or can_add_ready):
		if can_merge_stage:
			next=tr("Earlier combo · merge staged plate" if combo_earlier else "Merge the staged plate")
		else:next=tr("Earlier combo · add ready side" if combo_earlier else "Add the other batch to this plate")
	elif match_idx>=0:
		next=tr("Serve the finished dish")
	elif held in State.BURNT:
		next=tr("Discard burnt food · try again")
	elif chopped_held:
		if load_target!=&"":
			next=tr("Load an empty fryer") if loadable>1 else tr("Load %s")%labels[load_target]
		else:
			next=tr("Both fryers busy · stage chopped food" if can_stage else "Both fryers busy · wait")
	elif is_side and combo_waiting:
		if missing_cooking:
			next=tr("Other batch cooking · wait")
		elif can_stage:
			next=tr("Stage plate · free hands to cook")
		else:next=tr("Wait for a matching ticket")
	elif held in [State.Item.FRIES_DISH,State.Item.NUGGETS_DISH,State.Item.COMBO_DISH]:
		next=tr("No matching order · stage it" if can_stage else "Wait for a matching ticket")
	elif critical_pick:
		next=collect_first
	elif held in [State.Item.EMPTY,State.Item.PLATE] and staged_combo and combo_deadline<staged_match_deadline:
		next=tr("Swap for a staged side" if held==State.Item.PLATE else "Collect staged side for combo")
	elif held in [State.Item.EMPTY,State.Item.PLATE] and staged_match_deadline<INF:
		next=tr("Swap for a staged meal" if held==State.Item.PLATE else "Collect a staged meal")
	elif first_ready!=&"":
		next=collect_first if ready_count>1 else tr("Collect the ready batch")
	# A burnt batch has no remaining heat deadline. With empty hands,
	# recover a matching staged meal or a still-live batch/actual plate
	# first; do not ignore the dead fryer when no such rescue is possible.
	elif held==State.Item.EMPTY and burnt and (ready.is_empty() or (state.clean_plates==0 and not empty_plate_available)):
		next=tr("Discard burnt food · try again")
	elif held==State.Item.EMPTY and state.clean_plates==0 and empty_plate_available:
		next=tr("Collect a clean plate from a counter")
	elif held==State.Item.EMPTY and state.clean_plates==0 and not staged.is_empty():
		next=tr("Plates in use · retrieve a staged plate")
	elif held==State.Item.EMPTY and (heating or not ready.is_empty()) and state.clean_plates>0:
		next=tr("Take a plate · collect ready food")
	elif held==State.Item.EMPTY and next_chopped!=State.Item.EMPTY:
		next=tr("Take chopped potato" if next_chopped==State.Item.CUT_POTATO else "Take chopped chicken")
	elif combo_waiting and held==State.Item.EMPTY:
		next=tr("Prepare both for the combo")
	result.text="\n".join(statuses) if next.is_empty() else "\n".join(statuses)+"\n"+next
	return result


# The plate workshop uses actual station and ledger state, not a timed
# tutorial-only script. The same prompt is shared by local and LAN cooks.
func plate_lesson_tip(state: State) -> String:
	if state.served >= 2 or state.phase == State.Phase.FINISHED:
		return ""
	if state.served == 0:
		return "1/2  " + tr("Chop shrimp · plate · serve")
	if state.in_sink > 0:
		return "2/2  " + tr("Wash a plate at the sink")
	if state.drained_plates > 0:
		return "2/2  " + tr("Take a plate beside the sink")
	if state.plates_washed == 0:
		return "2/2  " + tr("Bring dirty plates to the sink")
	return "2/2  " + tr("Chop shrimp · plate · serve")


# Read the shared stove, pan and plate state; do not advance a scripted lesson.
func pasta_lesson_tip(state: State, co_op: bool) -> String:
	if state.served >= 2 or state.phase == State.Phase.FINISHED:
		return ""
	var prefix := "%d/2  " % (state.served + 1)
	var items := [state.held_item(1), state.held_item(2), state.slots[&"handoff"].item]
	if State.Item.TOMATO_PASTA_DISH in items:
		return prefix + tr("Serve the finished pasta")
	if State.Item.PASTA_DISH in items:
		return prefix + tr("Pass the pasta plate · add sauce" if co_op else "Add tomato sauce to the pasta plate")
	var pasta := state.slots[&"stove"].item
	var sauce := state.slots[&"pan"].item
	if pasta in State.BURNT or sauce in State.BURNT:
		return prefix + tr("Discard burnt food · try again")
	if pasta == State.Item.PASTA_READY and sauce == State.Item.HOT_TOMATO:
		return prefix + tr("Take a plate · collect pasta and sauce")
	if pasta in [State.Item.PASTA_RAW, State.Item.PASTA_READY]:
		if sauce not in [State.Item.CUT_TOMATO, State.Item.HOT_TOMATO]:
			return prefix + tr("Pasta heating · chop and fry tomato")
		return prefix + tr("Watch both pots · take a plate")
	if sauce in [State.Item.CUT_TOMATO, State.Item.HOT_TOMATO]:
		return prefix + tr("Sauce heating · boil pasta")
	return prefix + tr("Boil pasta · chop and fry tomato · combine")


# The fryer tutorial follows actual shared work, not elapsed tutorial steps.
func fryer_lesson_tip(state: State, co_op: bool) -> String:
	if state.served >= 2 or state.phase == State.Phase.FINISHED:
		return ""
	var prefix := "%d/2  " % (state.served + 1)
	var hands := [state.held_item(1), state.held_item(2)]
	var fryer := state.slots[&"fryer"].item
	var board := state.slots[&"prep"].item
	var pass_item := state.slots[&"handoff"].item
	if State.Item.FRIES_DISH in hands or pass_item == State.Item.FRIES_DISH:
		return prefix + tr("Serve the finished fries")
	if fryer in State.BURNT or hands.any(func(item):return item in State.BURNT):
		return prefix + tr("Discard burnt food · try again")
	if fryer == State.Item.HOT_POTATO:
		return prefix + tr("Collect fries with a plate" if State.Item.PLATE in hands else "Take a plate · collect fries")
	if fryer == State.Item.CUT_POTATO:
		return prefix + tr("Fries cooking · prepare a plate")
	if pass_item == State.Item.CUT_POTATO:
		return prefix + tr("Collect chopped potato · load fryer")
	if State.Item.CUT_POTATO in hands:
		return prefix + tr("Pass potato to fryer cook" if co_op and state.held_item(1) == State.Item.CUT_POTATO else "Load chopped potato into fryer")
	if board in [State.Item.POTATO,State.Item.CUT_POTATO]:
		return prefix + tr("Finish chopping · take potato")
	if State.Item.POTATO in hands:
		return prefix + tr("Put potato on chopping board")
	return prefix + tr("Chop potato · pass to fryer · plate and serve" if co_op else "Chop potato · fry · plate · serve")


func briefing(rules: State.Rules) -> String:
	return tr("Serve %d dishes   •   Earn %d pts   •   %d seconds") % [
		rules.minimum_deliveries, rules.star_scores.x, int(rules.duration)]


func best_scores(records: Record) -> String:
	return tr("BEST     Solo  %d %s     Local  %d %s     LAN  %d %s") % [
		records.score(false), _stars(records.stars(false)), records.score(true), _stars(records.stars(true)),
		records.score(true, true), _stars(records.stars(true, true)),
	]


func shift_title(state: State) -> String:
	return "Shift cleared" if state.stars() > 0 else "Target missed"


func shift_summary(state: State, best_score: int) -> String:
	var recipes: Array[String] = []
	for recipe in state.rules.recipes:
		recipes.append("%s ×%d" % [tr(recipe.title), state.served_by_recipe.get(recipe, 0)])
	return (tr("%s    %d points     Best: %d\n") % [_stars(state.stars()), state.score, best_score]
		+ tr("%d served  /  %d expired  /  %d open at bell\n") % [state.served, state.missed, state.unserved]
		+ "   •   ".join(recipes) + "\n"
		+ tr("%d washed  /  %d burnt  /  %d discarded  /  −%d late penalty\n") % [
			state.plates_washed, state.food_burned, state.food_discarded, state.late_deductions,
		] + tr("Best streak: %d     Star targets:  %d / %d / %d") % [
			state.best_streak, state.rules.star_scores.x, state.rules.star_scores.y, state.rules.star_scores.z,
		])


func _actor_hint(state: State, focused: Dictionary[int, StringName], actor_id: int) -> String:
	var notice := state.notice_for(actor_id)
	if not notice.is_empty():
		if notice.begins_with("Order served  +"):
			return tr("Order served  +%d") % notice.get_slice("+", 1).to_int()
		return notice
	var contextual := state.action_hint(actor_id, focused.get(actor_id, &""))
	return (contextual if not contextual.is_empty() else "Move toward a work station")


func _stars(count: int) -> String:
	return "★".repeat(count) + "☆".repeat(3 - count)
