extends "service_guide.gd"
## Lesson seven: the three sauces are not interchangeable. Use actual
## requested output and the canonical plated merge/heat action; avoid
## spending a neutral pasta plate on an unrequested sauce.

static var _ingredient_keys:Dictionary={}

static func _dish_message(dish:String)->String:
	match Menu.item_id(dish):
		I.TOMATO_PASTA_DISH:return "番茄意面完成，送到已点餐的标记餐桌。"
		I.BEEF_PASTA_DISH:return "牛肉意面完成，送到已点餐的标记餐桌。"
		_:return "蘑菇意面完成，送到已点餐的标记餐桌。"

# Ask the canonical merge planner what a plated sauce would produce
# with pasta, rather than hardcoding a second sauce->recipe table.
static func _sauce_dish(s:Dictionary,sauce:String)->String:
	var counter:=_find(s,["counter"],func(m):return not m.get("pickup",false))
	if counter<0:return ""
	var base:Dictionary=s.stations[counter].duplicate()
	base.item=Menu.key(I.PASTA_DISH)
	var p:=Cooking.simulate(s,base,sauce)
	if p.is_empty():return ""
	for out in [p.hand,p.item]:
		if Menu.item_id(out) in [I.TOMATO_PASTA_DISH,I.BEEF_PASTA_DISH,I.MUSHROOM_PASTA_DISH]:return out
	return ""

# Predict the finished order from a legal cut-topping load using the
# same pan transition and plated merge as the cooking kernel.
static func _topping_dish(s:Dictionary,pan:Dictionary,cut:String)->String:
	var load:=Cooking.simulate(s,pan,cut)
	if load.is_empty() or load.hand!="":return ""
	var cooked:int=Menu.State.FRYING.get(Menu.item_id(load.item),I.EMPTY)
	if cooked==I.EMPTY:return ""
	var finished:=pan.duplicate()
	finished.item=Menu.key(cooked)
	var plate:=Cooking.simulate(s,finished,Menu.key(I.PASTA_DISH))
	return plate.get("hand","")

static func _source_for(dish:String)->Array:
	if not _ingredient_keys.has(dish):
		var raw:Array=[]
		for edge in Menu.graph().plan(Menu.item_id(dish)):
			if edge.verb=="Chop":
				for input in edge.inputs:
					if input in Menu.State.CHOPPABLE:raw.append(Menu.key(input))
		_ingredient_keys[dish]=raw
	return _ingredient_keys[dish]

static func _choose(s:Dictionary,waits:Array)->Dictionary:
	var hands:=_active_hands(s)
	var free:bool=hands.has("")
	var pasta:=Menu.key(I.PASTA_DISH)
	var plate:=Menu.key(I.PLATE)
	var sauces:=[Menu.key(I.SAUCE_DISH),Menu.key(I.BEEF_DISH),Menu.key(I.SAUTEED_MUSHROOM_DISH)]
	var parts:=[pasta]+sauces
	var wanted:Array=waits.map(func(g):return g.dish)
	var stove:=_find(s,["stove"],func(m):return not m.get("fire",false))
	var grill:=_find(s,["grill"],func(m):return not m.get("fire",false))
	for fixture in [[stove,I.PASTA_BURNT,I.POT],[grill,I.PAN_BURNT,I.SKILLET]]:
		if fixture[0]<0:continue
		var recover:=_cookware_recovery(s,hands,fixture[0],Menu.key(fixture[1]),Menu.key(fixture[2]),[
			"丢弃烧焦食物，保留空锅。","将空锅放回加热设备。","取出烧焦食物，清理后重做。","食物已烧焦，手中物品先放空桌。"])
		if not recover.is_empty():return recover
	for g in waits:
		if hands.has(g.dish):return _guide(g.table,_dish_message(g.dish))
	if free:
		for g in waits:
			var staged:=_take(s,["counter","board"],g.dish)
			if staged>=0:return _guide(staged,"取交接桌意面，送给对应顾客。")
	var care:=_plate_care(s,hands,false)
	if not care.is_empty():return care
	# Existing half plates can combine in either direction only if the
	# actual final dish is wanted. Preserve the returned clean plate.
	for part in parts:
		if not hands.has(part):continue
		var merge:=_matching_assembly(s,part,wanted)
		if not merge.is_empty():
			return _guide(merge.target,"两盘可组合意面，净盘保留再用。" if merge.spare else "将交接桌配料组合成意面。")
		var hot:=_matching_assembly(s,part,wanted,["stove","grill"])
		if not hot.is_empty():
			return _guide(hot.target,"意面已熟，加入热配料。" if part==pasta else "配料已熟，加入煮好的意面。")
	# The wrong cooked sauce is legal but should not consume the neutral
	# pasta plate for another customer's dish. Keep it as a staged half.
	for sauce in sauces:
		if hands.has(sauce) and not wanted.has(_sauce_dish(s,sauce)):
			var stage:=_place(s,["counter"],sauce)
			if stage>=0:return _guide(stage,"当前订单不需要这份配料，先放空桌。")
			return _guide(-1,"当前订单不需要这份配料，等空桌再放。")
	for held in hands:
		if Menu.item_id(held) in [I.TOMATO_PASTA_DISH,I.BEEF_PASTA_DISH,I.MUSHROOM_PASTA_DISH] and not wanted.has(held):
			var stage:=_place(s,["counter"],held)
			if stage>=0:return _guide(stage,"暂时没有对应订单，意面先放空桌。")
	# Two chefs holding complementary plates must stage one before the
	# other can merge. The prospective station is tested by simulation.
	for part in parts:
		if not hands.has(part):continue
		var stage:=_place(s,["counter"],part)
		if stage<0:continue
		var m:Dictionary=s.stations[stage].duplicate()
		m.item=part
		for other in hands:
			if other==part or other=="":continue
			var p:=Cooking.simulate(s,m,other)
			if not p.is_empty() and (p.hand in wanted or p.item in wanted):
				return _guide(stage,"一人先将配料盘放空桌，另一人组合意面。")
	if free:
		for part in parts:
			var source:=_take(s,["counter","board"],part)
			if source<0:continue
			var merge:=_matching_assembly(s,part,wanted,["counter","board","stove","grill"])
			if not merge.is_empty() and merge.target!=source:
				return _guide(source,"取交接桌上的意面盘，加入熟配料。" if part==pasta else "取交接桌上的配料盘，加入熟意面。")
	# Detect a cooked-but-unrequested sauce in the real pan. Plate and
	# stage it to keep the pan available for the required order.
	if grill>=0 and not waits.is_empty():
		var plated:=Cooking.simulate(s,s.stations[grill],plate)
		if not plated.is_empty() and plated.hand in sauces and not wanted.has(_sauce_dish(s,plated.hand)):
			if hands.has(plate):return _guide(grill,"这份配料不是当前订单所需，先装盘暂放。")
			if free:
				var id:=_plate_source(s)
				if id>=0:return _guide(id,"这份配料不是当前订单所需，先取净盘暂放。")
			if hands.has(pasta):
				var stage:=_place(s,["counter"],pasta)
				if stage>=0:return _guide(stage,"这份配料不是当前订单所需，意面盘先放空桌。")
	if waits.is_empty():return _plate_care(s,hands,true)
	# A partially cooked pasta pot can legally leave the range. Reuse its
	# existing heat instead of stranding the vessel and suggesting new food.
	if stove>=0 and s.stations[stove].item=="":
		var raw_pot:=Menu.key(I.PASTA_RAW)
		var put:=Cooking.simulate(s,s.stations[stove],raw_pot)
		if not put.is_empty() and put.hand=="" and put.item==raw_pot:
			if hands.has(raw_pot):return _guide(stove,"意面还没煮熟，放回煮面台。")
			if free:
				var staged:=_take(s,["counter"],raw_pot)
				if staged>=0:return _guide(staged,"取回未熟意面锅，放回煮面台。")
	if stove>=0 and s.stations[stove].item==Menu.key(I.PASTA_READY):
		var p:=Cooking.simulate(s,s.stations[stove],plate)
		if not p.is_empty() and p.hand==pasta:
			if hands.has(plate):return _guide(stove,"意面已熟，用净盘取出。")
			if free and not hands.has(pasta):
				var id:=_plate_source(s)
				if id>=0:return _guide(id,"意面已熟，先取交接桌净盘。" if s.stations[id].kind!="rack" else "意面已熟，先取净盘。")
	# Prefer a matching already chopped topping to fetching another raw
	# ingredient. Verify both the take and load, then the actual dish that
	# the cooked topping would form. Do not use another order's prep.
	if grill>=0 and s.stations[grill].item==Menu.key(I.SKILLET):
		var pan:Dictionary=s.stations[grill]
		for g in waits:
			if sauces.any(func(part):return _sauce_dish(s,part)==g.dish and (hands.has(part) or _take(s,["counter","board"],part)>=0)):continue
			for held in hands:
				if _topping_dish(s,pan,held)==g.dish:
					return _guide(grill,"已切配料放入空煎锅。")
			if not free:continue
			var staged:=_find(s,["counter","board"],func(m):
				var take:=Cooking.simulate(s,m,"")
				return not take.is_empty() and _topping_dish(s,pan,take.hand)==g.dish)
			if staged>=0:return _guide(staged,"取砧板已切配料，放入空煎锅。" if s.stations[staged].kind=="board" else "取交接桌已切配料，放入空煎锅。")
	# When there isn't already a compatible sauce half or heating pan,
	# lead to the real source that belongs to the next actual order.
	# The recipe graph supplies its raw ingredient; the source and
	# board hand plans verify it is currently usable.
	if free and grill>=0 and s.stations[grill].item==Menu.key(I.SKILLET):
		for g in waits:
			if sauces.any(func(part):return _sauce_dish(s,part)==g.dish and (hands.has(part) or _take(s,["counter","board"],part)>=0)):continue
			for raw in _source_for(g.dish):
				var board:=_place(s,["board"],raw)
				if board<0 or hands.has(raw):continue
				var source:=_take(s,Menu.sources,raw)
				if source<0:continue
				var boiling:bool=stove>=0 and s.stations[stove].item==Menu.key(I.PASTA_RAW)
				if boiling:return _guide(source,"煮意面时切配料，取标记食材。" if s.players==1 else "一人煮意面，另一人切配料，取标记食材。")
				if hands.has(pasta) or _take(s,["counter","board"],pasta)>=0:
					return _guide(source,"意面盘已准备，取当前订单的标记配料。")
	# Advice while the correct two hot inputs are processing.
	var boiling:bool=stove>=0 and s.stations[stove].item==Menu.key(I.PASTA_RAW)
	var frying:=false
	if grill>=0:
		var m:Dictionary=s.stations[grill]
		if Cooking.processing(s,m)>0.0:
			var predicted:=m.duplicate()
			predicted.item=Menu.key(Menu.State.FRYING.get(Menu.item_id(m.item),Menu.item_id(m.item)))
			frying=wanted.has(Cooking.simulate(s,predicted,pasta).get("hand",""))
	if hands.has(pasta) and frying:return _guide(-1,"保留意面盘，配料熟后组合。")
	if hands.any(func(h):return h in sauces) and boiling:return _guide(-1,"意面正在煮，保留配料盘。")
	if boiling and frying and free and not hands.has(plate):
		var rack:=_plate_source(s)
		if rack>=0:return _guide(rack,"意面和配料同时加热，先取净盘。")
	return _plate_care(s,hands,s.stock<=1)

static func step(s:Dictionary)->Dictionary:
	if not _active_lesson(s,7):return {}
	var waits:=_ordered(s)
	var extra:Array=waits.map(func(g):return g.table)
	return _cached_step(s,func():return _choose(s,waits),extra)
