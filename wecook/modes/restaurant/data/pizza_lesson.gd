extends "service_guide.gd"
## Lesson six keeps the single shared recipe/heat system. Coordinate the
## actual two ovens, finite clean plates and table/takeaway destinations.
static var _pizza_key:Array=[]
static var _pizza_result:Dictionary={}

static func _ordered(s:Dictionary)->Array:
	var waits:Array=s.guests.filter(func(g):return g.state=="wait")
	waits.sort_custom(func(a,b):return a.left<b.left)
	return waits

static func _target(g:Dictionary)->int:
	return g.pickup if g.pickup>=0 else g.table

static func _serve_message(g:Dictionary)->String:
	if g.pickup>=0:
		return "披萨外带完成，送到已点餐的外带台。"
	match Menu.item_id(g.dish):
		I.PIZZA_DISH:return "原味披萨完成，送到已点餐的标记餐桌。"
		I.SALAMI_PIZZA_DISH:return "香肠披萨完成，送到已点餐的标记餐桌。"
		_:return "鸡肉披萨完成，送到已点餐的标记餐桌。"

static func _window(s:Dictionary,m:Dictionary)->float:
	if m.kind!="oven" or m.get("fire",false):return -1.0
	var item:=Menu.item_id(m.item)
	if item not in [I.HOT_PIZZA,I.HOT_SALAMI_PIZZA,I.HOT_CHICKEN_PIZZA]:return -1.0
	var rules:=Menu.rules(s.family)
	return maxf(0.0,rules.bake_time+rules.burn_grace-m.time)

# Determine the output of a complete tray through the same catalog heat
# transition and canonical plate plan; the guide never bakes or changes it.
static func _baked_dish(s:Dictionary,oven:Dictionary,raw:int)->String:
	if not Menu.State.TRAYS.has(raw) or not Menu.State.COOKED.has(raw):return ""
	var heated:=oven.duplicate()
	heated.item=Menu.key(Menu.State.COOKED[raw])
	var p:=Cooking.simulate(s,heated,Menu.key(I.PLATE))
	return p.get("hand","")

static func _goal_mask(s:Dictionary,oven:Dictionary,dish:String)->int:
	for raw in Menu.State.COOKED:
		if Menu.State.TRAYS.has(raw) and _baked_dish(s,oven,raw)==dish:return Menu.State.TRAYS[raw]
	return -1

static func _ready(s:Dictionary,waits:Array)->Array:
	var result:Array=[]
	for i in s.stations.size():
		var m:Dictionary=s.stations[i]
		var window:=_window(s,m)
		if window<0.0:continue
		var p:=Cooking.simulate(s,m,Menu.key(I.PLATE))
		if p.is_empty() or p.hand=="":continue
		var due:=INF
		for g in waits:
			if g.dish==p.hand:due=minf(due,g.left)
		result.append({"id":i,"window":window,"due":due})
	# A ready order beats an unrequested item, then rescue the actual
	# most urgent oven; if equal, choose the shorter customer deadline.
	result.sort_custom(func(a,b):
		if is_inf(a.due)!=is_inf(b.due):return not is_inf(a.due)
		return a.due<b.due if is_equal_approx(a.window,b.window) else a.window<b.window)
	return result

static func _nearest_plate(s:Dictionary,oven:int,kinds:Array)->int:
	var result:=-1
	var distance:=INF
	for i in s.stations.size():
		var m:Dictionary=s.stations[i]
		if m.kind not in kinds:continue
		var p:=Cooking.simulate(s,m,"")
		if p.is_empty() or p.hand!=Menu.key(I.PLATE):continue
		var d:float=Vector2(m.cell).distance_squared_to(Vector2(s.stations[oven].cell))
		if d<distance:result=i;distance=d
	return result

static func _ready_step(s:Dictionary,hands:Array,ready:Array)->Dictionary:
	if ready.is_empty():return {}
	var chosen:Dictionary=ready[0]
	var oven:int=chosen.id
	var urgent:bool=chosen.window<=4.0
	var plan:Dictionary={}
	if hands.has(Menu.key(I.PLATE)):
		plan=_guide(oven,"披萨已熟，用净盘取出。")
	elif hands.has(""):
		var staged:=_nearest_plate(s,oven,["counter","board"])
		if staged>=0:plan=_guide(staged,"披萨已熟，先取交接桌净盘。")
		else:
			var rack:=_nearest_plate(s,oven,["rack"])
			if rack>=0:plan=_guide(rack,"披萨已熟，先取净盘再装盘。")
	if not plan.is_empty():plan.urgent=urgent
	return plan

# Completed raw pizzas can be passed on ordinary counters as well as
# held in hands. Only suggest a truly retrievable tray with a legal
# empty oven and a waiting order not already covered by another oven.
static func _staged_tray(s:Dictionary,waits:Array)->Dictionary:
	if waits.is_empty():return {}
	var empty_oven:=_find(s,["oven"],func(m):return m.item=="" and not m.get("fire",false))
	if empty_oven<0:return {}
	var oven:Dictionary=s.stations[empty_oven]
	var staged:Dictionary={}
	for i in s.stations.size():
		var m:Dictionary=s.stations[i]
		if m.kind!="counter":continue
		var raw:=Menu.item_id(m.item)
		if not Menu.State.TRAYS.has(raw) or not Menu.State.COOKED.has(raw):continue
		var take:=Cooking.simulate(s,m,"")
		if take.is_empty() or take.hand!=m.item:continue
		var load:=Cooking.simulate(s,oven,take.hand)
		if load.is_empty() or load.hand!="" or load.item!=take.hand:continue
		var dish:=_baked_dish(s,oven,raw)
		if dish!="" and not staged.has(dish):staged[dish]=i
	if staged.is_empty():return {}
	var covered:Dictionary={}
	for m in s.stations:
		if m.kind!="oven" or m.get("fire",false):continue
		var dish:=_baked_dish(s,m,Menu.item_id(m.item))
		if dish=="" and _window(s,m)>=0.0:
			dish=Cooking.simulate(s,m,Menu.key(I.PLATE)).get("hand","")
		if dish!="":covered[dish]=covered.get(dish,0)+1
	for g in waits:
		if covered.get(g.dish,0)>0:
			covered[g.dish]-=1
			continue
		if staged.has(g.dish):
			return _guide(staged[g.dish],"取交接桌的完整烤盘，放入空烤箱。")
	return {}

static func _choose(s:Dictionary,waits:Array)->Dictionary:
	var hands:=_active_hands(s)
	var free:bool=hands.has("")
	var plate:=Menu.key(I.PLATE)
	var empty_tray:=Menu.key(I.TRAY_0)
	var burnt:=Menu.key(I.BURNT_TRAY)
	var ready:=_ready(s,waits)
	var ready_step:=_ready_step(s,hands,ready)
	# In a genuine two-cook situation another held clean plate can
	# rescue an urgent bake without asking the plated cook to drop it.
	if hands.has(plate) and ready_step.get("urgent",false):return ready_step
	for g in waits:
		if hands.has(g.dish):return _guide(_target(g),_serve_message(g))
	if free:
		for g in waits:
			var staged:=_take(s,["counter","board"],g.dish)
			if staged>=0:return _guide(staged,"取交接桌披萨，送给对应顾客。")
	if not ready_step.is_empty():return ready_step
	var care:=_plate_care(s,hands,false)
	if not care.is_empty():return care
	# An empty tray removed from the oven belongs in an actual empty
	# tray holder; the oven must remain free for the next bake.
	if hands.has(empty_tray):
		var rack:=_place(s,["tray"],empty_tray)
		if rack>=0:return _guide(rack,"将空烤盘放回烤盘台。")
	var oven:=_find(s,["oven"],func(m):return not m.get("fire",false))
	if oven<0:return {}
	# Choose a complete tray only if its actual baked dish is requested.
	# In prep or with no waiting orders, a valid batch may be baked.
	for held in hands:
		var raw:=Menu.item_id(held)
		var dish:=_baked_dish(s,s.stations[oven],raw)
		if dish=="":continue
		if not waits.is_empty() and not waits.any(func(g):return g.dish==dish):
			var holder:=_place(s,["tray"],held)
			if holder>=0:return _guide(holder,"这一盘不匹配当前订单，先放回烤盘台。")
		var target:=_find(s,["oven"],func(m):
			var p:=Cooking.simulate(s,m,held)
			return not p.is_empty() and p.hand=="" and p.item==held)
		if target>=0:return _guide(target,"配料齐全，放入空烤箱。")
	if free:
		var burnt_oven:=_find(s,["oven"],func(m):
			var p:=Cooking.simulate(s,m,"")
			return m.item==burnt and not p.is_empty() and p.hand==empty_tray)
		if burnt_oven>=0:return _guide(burnt_oven,"披萨烧焦，取回空烤盘重新制作。")
		# A ready oven without a usable clean plate still needs the
		# existing wash/recovery path, not a recommendation to start
		# another bake. Keep the usual low-stock care before new work.
		if ready.is_empty():
			var staged_raw:=_staged_tray(s,waits)
			if not staged_raw.is_empty():
				var low_stock_care:=_plate_care(s,hands,s.stock<=2)
				return staged_raw if low_stock_care.is_empty() else low_stock_care
			# Plating leaves the real empty baking tray in the oven, not
			# in its holder. Recover it before advising another batch.
			# Keep existing hot-food, held tray and staged-order priorities.
			if _place(s,["tray"],empty_tray)>=0:
				var spent_oven:=_find(s,["oven"],func(m):
					if m.item!=empty_tray:return false
					var p:=Cooking.simulate(s,m,"")
					return not p.is_empty() and p.hand==empty_tray and p.item=="")
				if spent_oven>=0:return _guide(spent_oven,"烤箱内有空烤盘，取出空烤盘放回烤盘台。")
	# Distinguish the three real tray recipes when a chopped topping
	# could fit two different holders. Only choose legal intermediate
	# masks that still belong to an actual waiting recipe.
	for g in waits:
		var mask:=_goal_mask(s,s.stations[oven],g.dish)
		if mask<0:continue
		for held in hands:
			if held=="" or Menu.State.TRAYS.has(Menu.item_id(held)):continue
			var tray:=_find(s,["tray"],func(m):
				var p:=Cooking.simulate(s,m,held)
				if p.is_empty() or p.hand!="":return false
				var out:=Menu.item_id(p.item)
				if not Menu.State.TRAYS.has(out):return false
				var next:int=Menu.State.TRAYS[out]
				return next!=Menu.State.TRAYS.get(Menu.item_id(m.item),-1) and (next & mask)==next)
			if tray>=0:
				return _guide(tray,"配料放入标记烤盘，按当前订单组合。")
	# If a plated extra doesn't match any active waiter, stage it for
	# later instead of consuming an unrelated table's order.
	if waits.is_empty() or not waits.any(func(g):return hands.has(g.dish)):
		for held in hands:
			if Menu.item_id(held) in [I.PIZZA_DISH,I.SALAMI_PIZZA_DISH,I.CHICKEN_PIZZA_DISH]:
				var stage:=_place(s,["counter"],held)
				if stage>=0:return _guide(stage,"暂时没有对应订单，披萨先放空桌。")
	return _plate_care(s,hands,waits.is_empty() or s.stock<=2)

static func step(s:Dictionary)->Dictionary:
	if s.mode!="quick" or s.chapter!=6 or s.phase!="open" or s.paused:return {}
	var waits:=_ordered(s)
	var key:=_state_key(s)
	for g in waits:key.append([_target(g),g.dish])
	for m in s.stations:
		if m.kind=="oven":key.append(ceili(_window(s,m)))
	if key!=_pizza_key:
		_pizza_key=key
		_pizza_result=_choose(s,waits)
	return _pizza_result
