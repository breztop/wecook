extends "service_guide.gd"
## Course nine: real catching/rinsing, crab chopping, whole lobster,
## two shared steamers, finite plates. The canonical recipe graph and
## actual Cooking.simulate decide every legal station action.
const DISHES:=[I.STEAMED_CRAB_DISH,I.STEAMED_LOBSTER_DISH]
static var _components:Dictionary={}
static var _seafood_key:Array=[]
static var _seafood_result:Dictionary={}

static func _component(item:String)->String:
	if _components.is_empty():
		for dish in DISHES:
			for edge in Menu.graph().plan(dish):
				if edge.out!=I.PLATE:_components[Menu.key(edge.out)]=Menu.key(dish)
	return _components.get(item,"")

static func _ordered(s:Dictionary)->Array:
	var waits:Array=s.guests.filter(func(g):return g.state=="wait")
	waits.sort_custom(func(a,b):return a.left<b.left)
	return waits

static func _uncovered(s:Dictionary,hands:Array,waits:Array)->Array:
	var count:Dictionary={}
	for held in hands:
		var dish:=_component(held)
		if dish!="":count[dish]=count.get(dish,0)+1
	for m in s.stations:
		if m.kind in Menu.sources or m.kind=="table" or m.get("pickup",false):continue
		var dish:=_component(m.item)
		if dish!="":count[dish]=count.get(dish,0)+1
	var result:Array=[]
	for g in waits:
		if count.get(g.dish,0)>0:count[g.dish]-=1
		else:result.append(g)
	return result

static func _load(s:Dictionary,kind:String,held:String)->int:
	return _find(s,[kind],func(m):
		var p:=Cooking.simulate(s,m,held)
		return not p.is_empty() and p.hand!=held)

static func _raw_source(s:Dictionary,dish:String)->int:
	return _find(s,Menu.sources,func(m):
		var p:=Cooking.simulate(s,m,"")
		return not p.is_empty() and Menu.State.RINSE_MAP.has(Menu.item_id(p.hand)) and _component(p.hand)==dish)

static func _window(s:Dictionary,m:Dictionary)->float:
	if m.kind!="steam" or m.get("fire",false):return -1.0
	if Menu.item_id(m.item) not in [I.HOT_STEAMED_CRAB,I.HOT_STEAMED_LOBSTER]:return -1.0
	var rules:=Menu.rules(s.family)
	return maxf(0.0,rules.steam_time+rules.burn_grace-m.time)

static func _ready(s:Dictionary,waits:Array)->Array:
	var result:Array=[]
	for i in s.stations.size():
		var m:Dictionary=s.stations[i]
		var window:=_window(s,m)
		if window<0.0:continue
		var p:=Cooking.simulate(s,m,Menu.key(I.PLATE))
		if p.is_empty():continue
		var due:=INF
		for g in waits:
			if g.dish==p.hand:due=minf(due,g.left)
		result.append({"id":i,"window":window,"due":due})
	result.sort_custom(func(a,b):
		if is_inf(a.due)!=is_inf(b.due):return not is_inf(a.due)
		return a.due<b.due if is_equal_approx(a.window,b.window) else a.window<b.window)
	return result

static func _choose(s:Dictionary,waits:Array)->Dictionary:
	var hands:=_active_hands(s)
	var free:bool=hands.has("")
	var plate:=Menu.key(I.PLATE)
	var burnt:=Menu.key(I.BURNT)
	var crab:=Menu.key(I.CRAB)
	var lobster:=Menu.key(I.LOBSTER_RAW)
	var cut_crab:=Menu.key(I.CUT_CRAB)
	var ready:=_ready(s,waits)
	var staged_plate:=_take(s,["counter","board"],plate) if free else -1
	var rack:=_take(s,["rack"],plate) if free else -1
	for item in hands:
		if item!=burnt:continue
		var trash:=_find(s,["trash"],func(m):
			var p:=Cooking.simulate(s,m,item)
			return not p.is_empty() and p.hand=="")
		if trash>=0:return _guide(trash,"将烧焦海鲜丢进垃圾桶，重新制作。")
	if hands.has(plate) and not ready.is_empty() and ready[0].window<=4.0:
		var urgent:=_guide(ready[0].id,"海鲜已蒸熟，用净盘取出。");urgent.urgent=true
		return urgent
	for guest in waits:
		if hands.has(guest.dish):
			return _guide(guest.table,"清蒸螃蟹完成，送到标记餐桌。" if guest.dish==Menu.key(I.STEAMED_CRAB_DISH) else "清蒸龙虾完成，送到标记餐桌。")
	if free:
		for guest in waits:
			var staged:=_take(s,["counter","board"],guest.dish)
			if staged>=0:return _guide(staged,"取交接桌海鲜，送给对应顾客。")
	if not ready.is_empty():
		var plan:Dictionary={}
		if hands.has(plate):plan=_guide(ready[0].id,"海鲜已蒸熟，用净盘取出。")
		elif staged_plate>=0:plan=_guide(staged_plate,"海鲜已蒸熟，取交接桌净盘。")
		elif rack>=0:plan=_guide(rack,"海鲜已蒸熟，先取净盘。")
		if not plan.is_empty():plan.urgent=ready[0].window<=4.0;return plan
	var burn:=_find(s,["steam"],func(m):return m.item==burnt and not m.get("fire",false))
	if burn>=0:
		if free and not Cooking.simulate(s,s.stations[burn],"").is_empty():return _guide(burn,"蒸笼海鲜烧焦了，空手取走丢弃。")
		for held in hands:
			if held=="":continue
			var stage:=_place(s,["counter"],held)
			if stage>=0:return _guide(stage,"蒸笼海鲜烧焦了，手中物品先放空桌。")
	var care:=_plate_care(s,hands,false)
	if not care.is_empty():return care
	for held in hands:
		var id:=Menu.item_id(held)
		var kind:=""
		var msg:=""
		if Menu.State.RINSE_MAP.has(id):
			kind="rinse";msg="把待洗海鲜放清洗台，不能放洗盘水槽。"
		elif held==crab:
			kind="board";msg="螃蟹已洗净，放砧板切配。"
		elif held==lobster:
			kind="steam";msg="龙虾已洗净，直接放空蒸笼。"
		elif held==cut_crab:
			kind="steam";msg="螃蟹已切好，放空蒸笼加热。"
		if kind=="":continue
		var dest:=_load(s,kind,held)
		if dest>=0:return _guide(dest,msg)
		var stage:=_place(s,["counter"],held)
		if stage>=0:return _guide(stage,"设备正在使用，海鲜先放交接桌。")
	if free:
		var rinse_work:=_find(s,["rinse"],func(m):return Cooking.work(s,m))
		if rinse_work>=0:return _guide(rinse_work,"空手面对清洗台，长按交互键清洗海鲜。")
		# A washed ingredient is only useful if it can move to a legal
		# downstream device. Clear the occupied prep board first.
		var blocked_rinse:=-1
		var blocked_item:=""
		for item in [crab,lobster]:
			var rinse:=_take(s,["rinse"],item)
			if rinse<0:continue
			if _load(s,"board" if item==crab else "steam",item)>=0:
				return _guide(rinse,"海鲜已洗净，取走再切配。" if item==crab else "龙虾已洗净，取走直接蒸制。")
			blocked_rinse=rinse;blocked_item=item
		var board:=_find(s,["board"],func(m):return m.item==crab and Cooking.work(s,m))
		if board>=0:return _guide(board,"空手面对砧板，长按交互键切螃蟹。")
		# A staged raw ingredient or chopped crab should go to the actual
		# currently free device, before catching another seafood item.
		for guest in waits:
			for item in [cut_crab,lobster,crab,Menu.key(I.DIRTY_CRAB),Menu.key(I.DIRTY_LOBSTER)]:
				if _component(item)!=guest.dish:continue
				var stage:=_take(s,["counter","board"],item)
				if stage<0:continue
				var kind:="steam" if item in [cut_crab,lobster] else "board" if item==crab else "rinse"
				if _load(s,kind,item)>=0:
					return _guide(stage,"砧板螃蟹已切好，先取走蒸制。" if s.stations[stage].kind=="board" and item==cut_crab else "取交接桌海鲜，继续当前订单。")
		if blocked_rinse>=0 and _place(s,["counter"],blocked_item)>=0:
			return _guide(blocked_rinse,"设备正在使用，取洗净海鲜先放交接桌。")
		var uncovered:=_uncovered(s,hands,waits)
		if not uncovered.is_empty():
			var source:=_raw_source(s,uncovered[0].dish)
			if source>=0:
				var take:=Cooking.simulate(s,s.stations[source],"")
				if not take.is_empty() and _load(s,"rinse",take.hand)>=0:
					return _guide(source,"取待洗螃蟹，先清洗再切配。" if uncovered[0].dish==Menu.key(I.STEAMED_CRAB_DISH) else "取待洗龙虾，先清洗再蒸制。")
		var heat:=_find(s,["steam"],func(m):return Cooking.processing(s,m)>0.0)
		if heat>=0 and not hands.has(plate):
			if staged_plate>=0:return _guide(staged_plate,"蒸制中，先取交接桌净盘。")
			if rack>=0:return _guide(rack,"蒸制中，先取净盘。")
	care=_plate_care(s,hands,waits.is_empty() or s.stock<=1)
	if not care.is_empty():return care
	if waits.is_empty():
		for g in s.guests:
			if g.state=="order":return _guide(g.table,"客人已入座，面向标记餐桌按拿放点餐。")
	return _guide(-1,"留意海鲜蒸制进度，收盘和洗盘。" if not waits.is_empty() else "客人入座后，面向餐桌按拿放点餐。")

static func step(s:Dictionary)->Dictionary:
	if s.mode!="quick" or s.chapter!=9 or s.phase!="open" or s.paused:return {}
	var waits:=_ordered(s)
	var key:=_state_key(s)
	for g in waits:key.append(g.table)
	for m in s.stations:
		if m.kind=="steam":key.append(ceili(_window(s,m)))
	if key!=_seafood_key:
		_seafood_key=key
		_seafood_result=_choose(s,waits)
	return _seafood_result
