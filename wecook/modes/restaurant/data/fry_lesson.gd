extends "service_guide.gd"
## Lesson 3: actual timed oil state, staged plates and urgent service.
## A single read-only decision feeds the existing shared marker/banner;
## the ordinary potato prep continues to use the shared tutorial graph.


static func remaining(s:Dictionary,m:Dictionary)->float:
	if s.mode!="quick" or s.chapter not in [3,11] or s.phase!="open" or s.paused:return -1.0
	if m.kind!="fryer" or Menu.item_id(m.item) not in Menu.State.FRY_FOOD.values():return -1.0
	return _heat_window(s,m)

static func _deadline_guest(s:Dictionary)->Dictionary:
	var first:Dictionary={}
	for g in s.guests:
		if g.state=="wait" and (first.is_empty() or g.left<first.left):first=g
	return first

static func _timed(target:int,message:String,seconds:int)->Dictionary:
	var plan:=_guide(target,message)
	plan.args=[seconds]
	plan.urgent=seconds<=4
	return plan

static func _choose_fry(s:Dictionary)->Dictionary:
	var hands:=_active_hands(s)
	var free:bool=hands.has("")
	var waits:Array=s.guests.filter(func(g):return g.state=="wait")
	var first:=_deadline_guest(s)
	var plate:=Menu.key(I.PLATE)
	var cut:=Menu.key(I.CUT_POTATO)
	var raw:=Menu.key(I.POTATO)
	var fries:=Menu.key(I.FRIES_DISH)
	var fryer:=_find(s,["fryer"],func(m):return not m.get("fire",false))
	if fryer<0:return {}
	var appliance:Dictionary=s.stations[fryer]
	var item:=Menu.item_id(appliance.item)
	var window:=remaining(s,appliance)
	var seconds:=maxi(1,ceili(window))
	# If one cook already has a plated dish and another can rescue
	# a nearly burnt batch, show the urgent rescue first. Otherwise
	# assign the real least-time-remaining guest without guessing.
	if not first.is_empty() and hands.has(fries) and not (window>=0.0 and seconds<=4 and hands.has(plate)):
		return _guide(first.table,"薯条已装盘，先送剩余时间最少的顾客。" if waits.size()>1 else "薯条已装盘，送到标记餐桌。")
	# Reuse the shared legal plate exchange when no cook is empty-handed.
	if not free and hands.has(plate) and not (window>=0.0 and seconds<=4):
		var swap:=_service(s,hands,waits,func(_g):return "薯条已装盘，送到标记餐桌。",func(_g):return "取已装盘薯条，送剩余时间最少的顾客。",func(_g):return "用净盘交换薯条，净盘保留再用。")
		if not swap.is_empty():return swap
	# A fully plated batch on a real surface is ready to serve just
	# like a held dish. In this quick lesson an already burnt fryer
	# cannot catch fire; clear it after serving the waiting customer.
	# Preserve the ordinary hot-oil countdown and rescue decisions.
	if item in Menu.State.BURNT and free and not first.is_empty():
		var ready_before_cleanup:=_take(s,["counter","board"],fries)
		if ready_before_cleanup>=0:
			return _guide(ready_before_cleanup,"先取已装盘薯条上菜，再清理烧焦炸锅。")
	for held in hands:
		if Menu.item_id(held) in Menu.State.BURNT:
			var bin:=_find(s,["trash"],func(m):
				var p:=Cooking.simulate(s,m,held)
				return not p.is_empty() and p.hand=="")
			if bin>=0:return _guide(bin,"将焦糊食物丢进垃圾桶，重新切土豆。")
	if item in Menu.State.BURNT:
		if free:
			var pickup:=Cooking.simulate(s,appliance,"")
			if not pickup.is_empty() and pickup.hand==appliance.item:
				return _guide(fryer,"炸锅已烧焦，空手取出后丢弃。")
		for held in [plate,cut,raw]:
			if not hands.has(held):continue
			var stage:=_stage(s,held)
			if stage>=0:
				return _guide(stage,"炸锅已烧焦，净盘先放空桌，再空手取出。" if held==plate else "炸锅已烧焦，土豆先放空桌，再空手取出。")
		if hands.has(plate):
			var return_rack:=_return_clean_plate(s)
			if return_rack>=0:return _guide(return_rack,"空桌已满，把净盘放回盘架。")
	# Prefer an existing staged plate, not the rack. Useful even when
	# the rack is exhausted; both are the same canonical hand action.
	var staged_plate:=_take(s,["counter"],plate) if free else -1
	if free and staged_plate<0:staged_plate=_take(s,["board"],plate)
	var rack:=_take(s,["rack"],plate) if free else -1
	if window>=0.0:
		var finished:=Cooking.simulate(s,appliance,plate)
		if not finished.is_empty() and finished.hand==fries:
			if hands.has(plate):
				return _timed(fryer,"薯条已炸好，%d秒内拿盘装盘。",seconds)
			if staged_plate>=0:
				return _timed(staged_plate,"薯条已炸好，%d秒内取砧板上的净盘。" if s.stations[staged_plate].kind=="board" else "薯条已炸好，%d秒内取空桌净盘。",seconds)
			if rack>=0:
				return _timed(rack,"薯条已炸好，%d秒内立即取净盘。",seconds)
			for held in [cut,raw]:
				if hands.has(held):
					var stage:=_stage(s,held)
					if stage>=0:return _timed(stage,"薯条已炸好，%d秒内装盘，土豆先放空桌。",seconds)
					# A full pass is not a legal destination. Return this spare
					# portion to an available board without losing its chop state.
					var board_stage:=_place(s,["board"],held)
					if board_stage>=0:return _timed(board_stage,"薯条已炸好，%d秒内装盘，土豆先放砧板。",seconds)
			var hot_care:=_plate_care(s,hands,true)
			if not hot_care.is_empty():return hot_care
	if free and not first.is_empty():
		var plated:=_take(s,["counter","board"],fries)
		if plated>=0:return _guide(plated,"取已装盘薯条，送剩余时间最少的顾客。")
	if first.is_empty() and hands.has(fries) and (s.spawned<s.total or s.guests.any(func(g):return g.state in ["order","enter","queue"])):
		var stage:=_stage(s,fries)
		if stage>=0:return _guide(stage,"薯条先放空桌，等顾客点餐。")
	if item==I.CUT_POTATO and Cooking.processing(s,appliance)>0.0 and not waits.is_empty():
		# Retain the proven pipeline advice, but take a real staged plate
		# rather than duplicating it and using another from the rack.
		if hands.has(cut):
			var stage:=_stage(s,cut)
			if stage>=0:return _guide(-1,"炸锅正在加热，下一份切好的土豆先放空桌。")
		if not hands.has(plate):
			if staged_plate>=0:return _guide(staged_plate,"油炸中，先取砧板上的净盘，熟了立即装盘。" if s.stations[staged_plate].kind=="board" else "油炸中，先取空桌净盘，熟了立即装盘。")
			if rack>=0:return _guide(-1,"油炸中，先取净盘，熟了立即装盘。")
		if s.players>1 and hands.has(plate) and free and (waits.size()>1 or s.guests.any(func(g):return g.state=="order")):
			if not hands.has(raw) and not hands.has(cut) and not s.stations.any(func(m):return m!=appliance and m.item in [raw,cut]):
				var source:=_take(s,["potato"],raw)
				var board:=_place(s,["board"],raw)
				if source>=0 and board>=0:return _guide(-1,"一人等薯条装盘，另一人先切下一份土豆。")
	# Exact shared wash states, as in the prior two lessons.
	return _plate_care(s,hands,waits.is_empty() or s.stock<=1)

static func step(s:Dictionary)->Dictionary:
	if not _active_lesson(s,3):return {}
	var extra:Array=[_deadline_guest(s).get("table",-1)]
	for m in s.stations:
		if m.kind=="fryer":extra.append(ceili(remaining(s,m)))
	return _cached_step(s,func():return _choose_fry(s),extra)
