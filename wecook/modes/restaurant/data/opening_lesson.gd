extends "service_guide.gd"
## The starter lesson's next useful action, driven by the real hand plan and
## guest state. A single result feeds both the banner and the world marker.
## Display-only: never instruct the authority to perform an action.
static var _key:Array=[]
static var _result:Dictionary={}

static func _choose(s:Dictionary)->Dictionary:
	var hands:=_active_hands(s)
	var free:bool=hands.has("")
	var wait:Dictionary={}
	var order:Dictionary={}
	for guest in s.guests:
		if guest.state=="wait" and wait.is_empty():wait=guest
		if guest.state=="order" and order.is_empty():order=guest
	var dish:=Menu.key(I.SALAD_DISH)
	var raw:=Menu.key(I.LETTUCE)
	var cut:=Menu.key(I.CUT_LETTUCE)
	var plate:=Menu.key(I.PLATE)
	var counter_kinds:=["counter"]
	var board_kinds:=["board"]
	# Match the real table state; the displayed target is not a guessed
	# destination or the last guest that happened to enter.
	if not wait.is_empty():
		if hands.has(dish):
			return _guide(wait.table,"面向已点餐的顾客餐桌，按拿放上菜。")
		var ready:=_take(s,counter_kinds+["board"],dish) if free else -1
		if ready>=0:
			return _guide(ready,"取走做好的沙拉，再送给顾客。")
	# The shared helper distinguishes actual plate collection, loading
	# and washing, with the existing first-lesson priority.
	var plate_step:=_plate_care(s,hands,wait.is_empty() or s.stock<=0)
	if not plate_step.is_empty():return plate_step
	# With no accepted order, highlight only a seated guest actually ready
	# to order. While a guest walks, eats, or leaves, nothing flashes.
	if wait.is_empty():
		if not order.is_empty():
			return _guide(order.table,"顾客已入座，面向餐桌按拿放点餐。")
		if s.guests.any(func(g):return g.state in ["eat","ready"]):
			return _guide(-1,"顾客正在用餐，请等待收盘。")
		if s.guests.any(func(g):return g.state in ["enter","queue"]):
			return _guide(-1,"顾客正在入座，请等待。")
		if s.spawned>=s.total:
			return _guide(-1,"今日客人已接待，等待结算。")
		return _guide(-1,"等待下一位顾客到店。")
	# Both ingredient orders are legal in the core: a held plate can
	# collect cut lettuce, or held lettuce can combine onto a staged plate.
	for item in [plate,cut]:
		if not hands.has(item):continue
		var assembly:=_assemble(s,item)
		if assembly>=0:return _guide(assembly,"面向标记处，按拿放装盘。")
	# The board itself can accept already chopped lettuce. If every
	# counter is full, this legal return preserves the ingredient and
	# frees a hand for the clean plate (also useful to a second cook).
	if hands.has(cut) and _place(s,counter_kinds,cut)<0:
		var return_board:=_place(s,board_kinds,cut)
		if return_board>=0:return _guide(return_board,"空桌已满，把切好的生菜放回砧板，再用净盘装盘。")
	if hands.has(raw):
		var board:=_place(s,board_kinds,raw)
		if board>=0:return _guide(board,"将食材放到砧板，长按交互键切菜。")
	if free:
		var work_board:=_find(s,board_kinds,func(m):return m.item==raw and Cooking.work(s,m))
		if work_board>=0:return _guide(work_board,"对着砧板长按交互键切菜。")
		if _assemble(s,plate)>=0:
			var staged_plate:=_take(s,counter_kinds,plate)
			if staged_plate>=0:return _guide(staged_plate,"取回空桌净盘，再去装盘。")
			var rack:=_take(s,["rack"],plate)
			if rack>=0:return _guide(rack,"生菜已切好，取净盘再装盘。")
		if _assemble(s,cut)>=0:
			var lettuce:=_take(s,board_kinds+counter_kinds,cut)
			if lettuce>=0:return _guide(lettuce,"取走切好的生菜，与净盘组合。")
		var staged_raw:=_take(s,counter_kinds,raw)
		if staged_raw>=0:return _guide(staged_raw,"取回空桌生菜，再放砧板。")
		# Do not suggest another raw ingredient if a cook is already
		# holding it or a chopped ingredient is waiting to be plated.
		if not hands.has(raw) and not hands.has(cut) and _find(s,board_kinds+counter_kinds,func(m):return m.item in [raw,cut])<0:
			var source:=_take(s,["lettuce"],raw)
			if source>=0:return _guide(source,"取生菜，放砧板后长按交互键。")
	# Recover from taking a clean plate or chopped lettuce too early.
	# For co-op, another free cook can prep the lettuce instead; this
	# branch is reached only after any useful free-hand action above.
	for item in hands:
		if item in ["",dish,"dirty"]:continue
		var stage:=_place(s,counter_kinds,item)
		if stage>=0:
			if item==cut:return _guide(stage,"切好的生菜先放空桌，取净盘再装盘。")
			if item==plate:return _guide(stage,"净盘先放空桌，切好生菜再装盘。")
			return _guide(stage,"先将手中物品放空桌，再继续加工。")
	# A beginner can legitimately fill every counter and hold the last
	# clean plate. No guest has eaten yet, so a wash instruction is
	# impossible. The canonical rack accepts a clean plate back.
	if hands.has(plate):
		var rack:=_find(s,["rack"],func(m):
			var plan:=Cooking.simulate(s,m,plate)
			return not plan.is_empty() and plan.hand=="" and plan.stock==s.stock+1)
		if rack>=0:return _guide(rack,"空桌已满，把净盘放回盘架，再取生菜。")
	var fallback_care:=_plate_care(s,hands,true)
	if not fallback_care.is_empty():return fallback_care
	if s.stock<=0:return _guide(-1,"等客人用餐后收盘，再清洗净盘。")
	return _guide(-1,"查看手中食材与顾客订单，再继续加工。")

static func step(s:Dictionary)->Dictionary:
	if s.mode!="quick" or s.chapter!=1 or s.phase!="open" or s.paused:return {}
	# Cache the next target; countdown ticks, animation and chef movement
	# cannot change the next useful station. Include all guest ownership
	# and plate states, so leaving, washing and cross-day transitions do.
	var key:=_state_key(s)
	if key!=_key:
		_key=key
		_result=_choose(s)
	return _result
