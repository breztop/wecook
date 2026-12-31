extends "service_guide.gd"
## Lesson five: distinctive plate economy. A rice plate plus a fish/nori
## plate can legally merge while retaining an empty plate. Also handle
## the two normal assembly directions and the actual waiting guest.


static func _merge(s:Dictionary,h:String)->Dictionary:
	var plan:=_matching_assembly(s,h,[Menu.key(I.FISH_ROLL)])
	if plan.is_empty():return {}
	return _guide(plan.target,"两盘可组合寿司，净盘保留再用。" if plan.spare else "将交接桌配料组合成寿司。")

static func _choose(s:Dictionary,waits:Array)->Dictionary:
	var hands:=_active_hands(s)
	var free:bool=hands.has("")
	var fish:=Menu.key(I.FISH_PLATE)
	var roll:=Menu.key(I.FISH_ROLL)
	var fish_nori:=Menu.key(I.FISH_NORI)
	var fish_rice:=Menu.key(I.FISH_RICE)
	var rice_plate:=Menu.key(I.RICE_PLATE)
	var rice_nori:=Menu.key(I.RICE_NORI)
	var nori_plate:=Menu.key(I.NORI_PLATE)
	var plate:=Menu.key(I.PLATE)
	var cut:=Menu.key(I.CUT_FISH)
	var parts:=[fish_nori,fish_rice,rice_plate,rice_nori,nori_plate,fish,cut]
	var cooker:=_find(s,["stove"],func(m):return not m.get("fire",false))
	if cooker>=0:
		var recovery:=_cookware_recovery(s,hands,cooker,Menu.key(I.POT_BURNT),Menu.key(I.POT),[
			"清理焦锅，保留空锅。","将空锅放回煮饭台。","米饭已烧焦，空手取出焦锅。","米饭已烧焦，手中物品先放空桌。"])
		if not recovery.is_empty():return recovery
	for guest in waits:
		if hands.has(guest.dish):
			return _guide(guest.table,"鱼肉刺身完成，送到已点餐的标记餐桌。" if guest.dish==fish else "鱼肉寿司完成，送到已点餐的标记餐桌。")
	if free:
		for guest in waits:
			var ready:=_take(s,["counter","board"],guest.dish)
			if ready>=0:return _guide(ready,"取交接桌刺身，送给对应顾客。" if guest.dish==fish else "取交接桌寿司，送给对应顾客。")
	# A completed plate can be exchanged directly with a clean plate
	# on its counter. Prefer an empty-handed teammate above, otherwise
	# check the same canonical transfer and retain the spare clean plate.
	if hands.has(plate):
		for guest in waits:
			var exchange:=_find(s,["counter"],func(m):
				if m.item!=guest.dish:return false
				var p:=Cooking.simulate(s,m,plate)
				return p.get("hand","")==guest.dish and p.get("item","")==plate)
			if exchange>=0:
				return _guide(exchange,"用净盘交换刺身，净盘保留再用。" if guest.dish==fish else "用净盘交换寿司，净盘保留再用。")
	var care:=_plate_care(s,hands,false)
	if not care.is_empty():return care
	if waits.is_empty():return _plate_care(s,hands,true)
	# A raw rice pot is movable, and its progress pauses on a counter.
	# With a real roll order, restore the existing pot to the empty
	# range before suggesting another ingredient. Use only legal shared
	# hand plans; neither the guide nor the transfer resets its heat.
	if cooker>=0 and s.stations[cooker].item=="" and waits.any(func(g):return g.dish==roll):
		var raw_pot:=Menu.key(I.POT_RAW)
		var put:=Cooking.simulate(s,s.stations[cooker],raw_pot)
		if not put.is_empty() and put.hand=="" and put.item==raw_pot:
			if hands.has(raw_pot):
				return _guide(cooker,"米饭还没煮熟，放回煮饭台。")
			if free:
				var staged_pot:=_take(s,["counter"],raw_pot)
				if staged_pot>=0:return _guide(staged_pot,"取回未熟米饭锅，放回煮饭台。")
	# A real staged clean plate can be reused to plate fish even if
	# the finite rack has no stock. The same board plan checks this.
	if free:
		var staged_plate:=_take(s,["counter","board"],plate)
		if staged_plate>=0:
			var fish_board:=_find(s,["board"],func(m):
				var p:=Cooking.simulate(s,m,plate)
				return not p.is_empty() and p.hand==fish)
			if fish_board>=0:return _guide(staged_plate,"鱼肉已切好，先取交接桌净盘。")
	if not waits.any(func(g):return g.dish==roll):
		for part in [roll,fish_nori,fish_rice,rice_plate,rice_nori,nori_plate]:
			if not hands.has(part):continue
			var stage:=_place(s,["counter"],part)
			if stage>=0:return _guide(stage,"顾客点刺身，寿司先放空桌。" if part==roll else "顾客点刺身，寿司配料先放空桌。")
		return _plate_care(s,hands,s.stock<=1)
	for part in parts:
		if not hands.has(part):continue
		var merge:=_merge(s,part)
		if not merge.is_empty():return merge
	# Two compatible plated halves in two real hands need an actual
	# counter to merge. Check the canonical hand planner on that
	# candidate state before advising a transfer.
	for part in parts:
		if not hands.has(part):continue
		var stage:=_place(s,["counter"],part)
		if stage<0:continue
		var staged:Dictionary=s.stations[stage].duplicate()
		staged.item=part
		for other in hands:
			if other==part or other=="":continue
			var p:=Cooking.simulate(s,staged,other)
			if not p.is_empty() and (p.hand==roll or p.item==roll):
				return _guide(stage,"一人先将配料盘放空桌，另一人组合寿司。")
	# Retrieve an actual staged half before asking for more ingredients.
	# If the cooked rice can finish that half, don't spend another plate.
	if free:
		for part in parts:
			var source:=_take(s,["counter","board"],part)
			if source<0:continue
			if not _merge(s,part).is_empty():
				return _guide(source,"取交接桌配料盘，再组合寿司。")
			if cooker>=0:
				var p:=Cooking.simulate(s,s.stations[cooker],part)
				if not p.is_empty() and p.hand==roll:
					return _guide(source,"米饭已熟，取鱼肉海苔盘再组合。")
			var nori:=_find(s,["nori"],func(m):
				var p:=Cooking.simulate(s,m,part)
				return not p.is_empty() and p.hand==roll)
			if nori>=0:return _guide(source,"取鱼肉米饭盘，再加海苔。")
	# Preserve the natural two orders in both directions. Confirm that
	# each station really completes the current item (not merely place).
	if cooker>=0 and hands.has(fish_nori):
		var p:=Cooking.simulate(s,s.stations[cooker],fish_nori)
		if not p.is_empty() and p.hand==roll:return _guide(cooker,"米饭已熟，将鱼肉海苔盘与米饭组合。")
	if hands.has(fish_rice):
		var nori:=_find(s,["nori"],func(m):
			var p:=Cooking.simulate(s,m,fish_rice)
			return not p.is_empty() and p.hand==roll)
		if nori>=0:return _guide(nori,"将海苔加入鱼肉米饭盘。")
	if hands.has(fish):
		var nori:=_find(s,["nori"],func(m):
			var p:=Cooking.simulate(s,m,fish)
			return not p.is_empty() and p.hand==fish_nori)
		if nori>=0:return _guide(nori,"鱼肉已装盘，先取海苔，再加熟米饭。")
	# Rice heat and parallel prep use the same real cooker/hand plan.
	if cooker>=0 and s.stations[cooker].item==Menu.key(I.POT_RAW) and Cooking.processing(s,s.stations[cooker])>0.0:
		if hands.has(fish_nori):return _guide(-1,"米饭正在煮，保留鱼肉海苔盘，熟后组合。")
		var raw:=Menu.key(I.FISH)
		var started:=hands.any(func(h):return h in [raw,cut,fish,fish_nori,fish_rice]) or _find(s,["counter","board"],func(m):return m.item in [raw,cut,fish,fish_nori,fish_rice])>=0
		if free and not started and _place(s,["board"],raw)>=0:
			var source:=_take(s,["catch"],raw)
			if source>=0:return _guide(source,"煮饭时切鱼装盘。" if s.players==1 else "一人煮饭，另一人切鱼装盘。")
	return _plate_care(s,hands,s.stock<=1)

static func step(s:Dictionary)->Dictionary:
	if not _active_lesson(s,5):return {}
	var waits:=_ordered(s)
	var extra:Array=waits.map(func(g):return g.table)
	return _cached_step(s,func():return _choose(s,waits),extra)
