extends "service_guide.gd"
## The fourth lesson has two valid finished orders, a partial meat plate,
## and removable cookware. Resolve real legal hand actions rather than
## assuming every normal burger should be upgraded with cheese.


static func _first(waits:Array,dish:String)->Dictionary:
	var result:Dictionary={}
	for g in waits:
		if g.dish==dish and (result.is_empty() or g.left<result.left):result=g
	return result

static func _choose(s:Dictionary)->Dictionary:
	var hands:=_active_hands(s)
	var free:bool=hands.has("")
	var waits:Array=s.guests.filter(func(g):return g.state=="wait")
	var base:=Menu.key(I.BURGER_DISH)
	var deluxe:=Menu.key(I.CHEESEBURGER_DISH)
	var beef:=Menu.key(I.BEEF_DISH)
	var cut:=Menu.key(I.CUT_CHEESE)
	var raw:=Menu.key(I.CHEESE)
	var plate:=Menu.key(I.PLATE)
	var cheese:=_first(waits,deluxe)
	var grill:=_find(s,["grill"],func(m):return not m.get("fire",false))
	if grill>=0:
		var recovery:=_cookware_recovery(s,hands,grill,Menu.key(I.PAN_BURNT),Menu.key(I.SKILLET),[
			"清理焦锅，保留空锅。","将空锅放回煎锅台。","牛肉已烧焦，空手取出焦锅。","牛肉已烧焦，手中物品先放空桌。"])
		if not recovery.is_empty():return recovery
	# When both cooks hold different complete orders, take the actual
	# shortest waiting deadline. Never suggest adding cheese to a burger
	# which already has a matching customer.
	var target:Dictionary={}
	for g in waits:
		if hands.has(g.dish) and (target.is_empty() or g.left<target.left):target=g
	if not target.is_empty():
		return _guide(target.table,"原味汉堡完成，送到已点餐的标记餐桌。" if target.dish==base else "芝士汉堡完成，送到已点餐的标记餐桌。")
	if free:
		# Only an actually retrievable completed dish is actionable. Compare
		# the earliest accepted guest for each recipe; array arrival order
		# can differ from the real remaining patience after reverse ordering.
		var staged_guest:Dictionary={}
		var staged_id:=-1
		for g:Dictionary in [_first(waits,base),cheese]:
			if g.is_empty() or (not staged_guest.is_empty() and g.left>=staged_guest.left):continue
			var ready:=_take(s,["counter","board"],g.dish)
			if ready>=0:
				staged_guest=g
				staged_id=ready
		if staged_id>=0:
			return _guide(staged_id,"取交接桌的原味汉堡，送到对应餐桌。" if staged_guest.dish==base else "取交接桌的芝士汉堡，送到对应餐桌。")
	var care:=_plate_care(s,hands,waits.is_empty() or s.stock<=1)
	if not care.is_empty():return care
	if waits.is_empty():return {}
	if hands.has(beef):
		var bun:=_find(s,["bun"],func(m):
			var p:=Cooking.simulate(s,m,beef)
			return not p.is_empty() and p.hand==base)
		if bun>=0:return _guide(bun,"牛肉盘还缺面包，取面包组合汉堡。")
	# Complete an actually available cheese order before fetching a spare
	# beef plate. Already matching finished dishes above still come first.
	if not cheese.is_empty():
		for part in [base,cut]:
			if not hands.has(part):continue
			var dest:=_assemble(s,part,I.CHEESEBURGER_DISH)
			if dest>=0:return _guide(dest,"将切好的芝士与汉堡组合。")
		if hands.has(base) and hands.has(cut):
			var stage:=_place(s,["counter"],cut)
			if stage>=0:return _guide(stage,"芝士先放空桌，另一人组合汉堡。")
		if free:
			for part in [base,cut]:
				var source:=_take(s,["counter","board"],part)
				if source>=0 and _assemble(s,part,I.CHEESEBURGER_DISH)>=0:
					return _guide(source,"取交接桌配料，组合芝士汉堡。")
	if free:
		var beef_table:=_take(s,["counter","board"],beef)
		if beef_table>=0:return _guide(beef_table,"取交接桌的牛肉盘，再加面包。")
	if cheese.is_empty():
		for held in [deluxe,cut,raw]:
			if not hands.has(held):continue
			var stage:=_place(s,["counter"],held)
			if stage>=0:return _guide(stage,"顾客点原味汉堡，芝士配料先放空桌。")
	if grill>=0:
		var appliance:Dictionary=s.stations[grill]
		var plan:=Cooking.simulate(s,appliance,plate)
		if not plan.is_empty() and plan.hand==beef:
			if hands.has(plate):return _guide(grill,"牛肉已熟，用净盘取出，再加面包。")
			if free:
				var plated:=_take(s,["counter","board"],plate)
				if plated>=0:return _guide(plated,"牛肉已熟，先取交接桌净盘。")
				var rack:=_take(s,["rack"],plate)
				if rack>=0:return _guide(rack,"牛肉已熟，先取净盘。")
	# One provider owns the actual parallel heat/staging advice.
	if not cheese.is_empty():
		var source:=_take(s,["cheese"],raw)
		var cut_started:=hands.has(cut) or hands.has(raw) or _find(s,["board","counter"],func(m):return m.item in [raw,cut])>=0
		if not cut_started and source>=0:
			if free and _take(s,["counter"],base)>=0:return _guide(source,"汉堡已放好，取芝士切配。")
			if hands.has(base):
				var stage:=_stage(s,base)
				if s.players==1 and stage>=0:return _guide(stage,"先将汉堡放空桌，再切芝士。")
				if free:return _guide(source,"一人拿汉堡，另一人切芝士。")
		if grill>=0 and Cooking.processing(s,s.stations[grill])>0.0:
			var stage:=_stage(s,cut)
			if hands.has(cut) and stage>=0:return _guide(stage,"牛肉加热中，切好的芝士先放空桌。")
			if free and not cut_started and source>=0 and stage>=0 and _place(s,["board"],raw)>=0:
				if s.players==1:return _guide(source,"煎肉时切芝士，先放到空桌。")
				if hands.has(plate):return _guide(source,"一人等牛肉装盘，另一人切芝士。")
				var rack:=_plate_source(s)
				if rack>=0:return _guide(source,"煎肉时一人取净盘，另一人切芝士。")
	return {}

static func step(s:Dictionary)->Dictionary:
	if not _active_lesson(s,4):return {}
	var waits:Array=s.guests.filter(func(g):return g.state=="wait")
	var extra:Array=[]
	for dish in [Menu.key(I.BURGER_DISH),Menu.key(I.CHEESEBURGER_DISH)]:
		extra.append(_first(waits,dish).get("table",-1))
	return _cached_step(s,func():return _choose(s),extra)
