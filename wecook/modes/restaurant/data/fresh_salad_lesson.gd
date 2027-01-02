extends "service_guide.gd"
## Lesson 2 adds two actual recipes and deliberately only guides ambiguity:
## order matching, the alternative tomato-first plate, and split handoffs.
## Basic chopping and the first lesson's full walk-through are not
## repeated. The marker and banner consume one shared choice as in lesson 1.


static func _present(s:Dictionary,item:String)->bool:
	return _active_hands(s).has(item) or _find(s,["counter","board"],func(m):return m.item==item)>=0

static func _choose_fresh(s:Dictionary)->Dictionary:
	var hands:=_active_hands(s)
	var free:bool=hands.has("")
	var waits:Array=s.guests.filter(func(g):return g.state=="wait")
	var base:=Menu.key(I.SALAD_DISH)
	var tomato:=Menu.key(I.TOMATO_SALAD_DISH)
	var cut_tomato:=Menu.key(I.CUT_TOMATO)
	var tomato_plate:=Menu.key(I.TOMATO_DISH)
	var cut_lettuce:=Menu.key(I.CUT_LETTUCE)
	var raw_lettuce:=Menu.key(I.LETTUCE)
	var raw_tomato:=Menu.key(I.TOMATO)
	var plate:=Menu.key(I.PLATE)
	var wants_tomato:bool=waits.any(func(g):return g.dish==tomato)
	# With both dishes unlocked, use the exact waiting guest and identify
	# the completed dish. A partial tomato plate is never a complete order.
	if s.day>=2:
		var service:=_service(s,hands,waits,func(g):return "番茄沙拉完成，送到标记餐桌。" if g.dish==tomato else "生菜沙拉完成，送到标记餐桌。",
			func(g):return "取番茄沙拉，送给对应顾客。" if g.dish==tomato else "取生菜沙拉，送给对应顾客。",
			func(_g):return "用净盘交换沙拉，净盘保留再用。")
		if not service.is_empty():return service
	var plate_step:=_plate_care(s,hands,waits.is_empty() or s.stock<=1)
	if not plate_step.is_empty():return plate_step
	if waits.is_empty():return {}
	# If every active cook holds a clean plate too early, an occupied
	# board needing work and no legal surface action would prevent cutting.
	# Prefer the earlier real dish-service choice and never hide legal plating.
	if hands.has(plate) and hands.all(func(item):return item==plate):
		var board:=_find(s,["board"],func(m):return m.item in [raw_lettuce,raw_tomato] and Cooking.work(s,m))
		if board>=0 and _find(s,["counter","board"],func(m):return not Cooking.simulate(s,m,plate).is_empty())<0:
			var rack:=_return_clean_plate(s)
			if rack>=0:return _guide(rack,"空桌已满，把净盘放回盘架。")
	# The wrong ingredient/dish should not occupy both hands or be thrown
	# away simply because today's accepted order is the other salad.
	if not wants_tomato:
		for extra in [tomato,tomato_plate,cut_tomato,raw_tomato]:
			if not hands.has(extra):continue
			var wrong_stage:=_stage(s,extra)
			if wrong_stage>=0:return _guide(wrong_stage,"顾客点的是生菜沙拉，番茄配料先放空桌。")
		return {}
	var assembly_parts:=[base,cut_tomato,tomato_plate,cut_lettuce]
	var assembly:=_assembly_move(s,hands,assembly_parts,[tomato],Assembly.HELD)
	if not assembly.is_empty():
		var part:String=assembly.part
		var other:String=s.stations[assembly.target].item
		if (part==base and other==tomato_plate) or (part==tomato_plate and other==base):
			return _guide(assembly.target,"两盘可组合，空盘留在台上再用。")
		return _guide(assembly.target,"将番茄盘与切好的生菜组合。" if part in [tomato_plate,cut_lettuce] else "将切好的番茄与生菜沙拉组合。")
	# Two compatible components in two hands cannot combine remotely.
	# Stage one at a real legal counter and let the other cook combine.
	if hands.has(base) and hands.has(cut_tomato):
		var exchange:=_stage(s,cut_tomato)
		if exchange>=0:return _guide(exchange,"先把切好的番茄放空桌，另一人组合。")
		exchange=_stage(s,base)
		if exchange>=0:return _guide(exchange,"先把生菜沙拉放空桌，另一人组合。")
	if hands.has(base) and hands.has(tomato_plate):
		var exchange:=_stage(s,tomato_plate)
		if exchange>=0:return _guide(exchange,"番茄盘先放空桌，与生菜沙拉组合。")
		exchange=_stage(s,base)
		if exchange>=0:return _guide(exchange,"生菜沙拉先放空桌，与番茄盘组合。")
	if hands.has(tomato_plate) and hands.has(cut_lettuce):
		var exchange:=_stage(s,tomato_plate)
		if exchange>=0:return _guide(exchange,"番茄盘先放空桌，另一人加入生菜。")
		exchange=_stage(s,cut_lettuce)
		if exchange>=0:return _guide(exchange,"切好的生菜先放空桌，另一人组合。")
	var retrieve:=_assembly_move(s,hands,assembly_parts,[tomato],Assembly.RETRIEVE)
	if not retrieve.is_empty():
		return _guide(retrieve.target,"取番茄盘，再与切好的生菜组合。" if retrieve.part==tomato_plate else ("取切好的生菜，再与番茄盘组合。" if retrieve.part==cut_lettuce else "取交接台上的配料，组合番茄沙拉。"))
	# Explicitly teach that tomato-first is a partial plate, not a dish
	# that may be served. In solo the plate can be put on a normal counter;
	# in co-op another free cook can actually prepare lettuce in parallel.
	var tomato_staged:=_take(s,["counter","board"],tomato_plate)
	if hands.has(tomato_plate) or tomato_staged>=0:
		if free:
			var board:=_find(s,["board"],func(m):return m.item==raw_lettuce and Cooking.work(s,m))
			if board>=0:return _guide(board,"番茄盘还缺生菜，空手长按交互键切菜。")
			# Reuse an existing raw handoff only when the real board can
			# accept it. Do not suggest another source or a blocked pickup.
			if _place(s,["board"],raw_lettuce)>=0:
				var staged_lettuce:=_take(s,["counter"],raw_lettuce)
				if staged_lettuce>=0:return _guide(staged_lettuce,"番茄盘还缺生菜，取交接桌生菜放砧板。")
				if not _present(s,raw_lettuce) and not _present(s,cut_lettuce):
					var lettuce:=_take(s,["lettuce"],raw_lettuce)
					if lettuce>=0:return _guide(lettuce,"番茄盘还缺生菜，取生菜切配。")
		if hands.has(tomato_plate):
			var stage:=_stage(s,tomato_plate)
			if stage>=0:return _guide(stage,"番茄盘还不是完整沙拉，先放空桌切生菜。")
	# If there is already a real base plate in progress, the old base-first
	# teaching remains appropriate. Otherwise a tomato-only plate is also
	# legal; show that exact intermediate outcome of the hand planner.
	if hands.has(cut_tomato):
		# A second plate is not necessary when another cook is already
		# preparing lettuce. Preserve that pipeline via a real handoff.
		if _present(s,raw_lettuce) or _present(s,cut_lettuce) or _present(s,base):
			var staged:=_stage(s,cut_tomato)
			if staged>=0:return _guide(staged,"切好的番茄先放空桌，等生菜沙拉组合。")
		var rack:=_find(s,["rack"],func(m):
			var p:=Cooking.simulate(s,m,cut_tomato)
			return not p.is_empty() and p.hand==tomato_plate)
		if rack>=0:return _guide(rack,"番茄可先装净盘，还要加入切好的生菜。")
		var stage:=_stage(s,cut_tomato)
		if stage>=0:return _guide(stage,"切好的番茄先放空桌，再准备生菜。")
	if hands.has(plate):
		var part:=_find(s,["board","counter"],func(m):
			var p:=Cooking.simulate(s,m,plate)
			return not p.is_empty() and p.hand==tomato_plate)
		if part>=0:return _guide(part,"先装番茄，这一盘还要加入生菜。")
	# Continue an actual base plate without a second, competing fallback.
	if not _present(s,raw_tomato) and not _present(s,cut_tomato):
		var source:=_take(s,["redfruit"],raw_tomato)
		if free and _take(s,["counter"],base)>=0 and source>=0:
			return _guide(source,"生菜沙拉已放好，取番茄切配。")
		if hands.has(base):
			if s.players==1:
				var stage:=_stage(s,base)
				if stage>=0:return _guide(stage,"先将生菜沙拉放空桌，再切番茄。")
			elif free and source>=0:return _guide(source,"一人拿生菜沙拉，另一人切番茄。")
	return {}

static func step(s:Dictionary)->Dictionary:
	if not _active_lesson(s,2):return {}
	return _cached_step(s,func():return _choose_fresh(s))
