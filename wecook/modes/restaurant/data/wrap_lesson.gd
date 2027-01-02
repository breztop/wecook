extends "service_guide.gd"
## Course ten: neutral rice-wrap and the actual ordered hot filling.
## Every interaction is a preview of the single authoritative cooking kernel.

static var _inputs:Dictionary={}

static func _raw_for(dish:String)->String:
	if not _inputs.has(dish):
		for edge in Menu.graph().plan(Menu.item_id(dish)):
			if edge.verb=="Chop" and not edge.inputs.is_empty():
				_inputs[dish]=Menu.key(edge.inputs[0]);break
	return _inputs.get(dish,"")

static func _load(s:Dictionary,kind:String,held:String)->int:
	return _find(s,[kind],func(m):
		var p:=Cooking.simulate(s,m,held)
		return not p.is_empty() and p.hand=="" and p.item!=m.item)

static func _choose(s:Dictionary,waits:Array)->Dictionary:
	var hands:=_active_hands(s)
	var free:=hands.has("")
	var plate:=Menu.key(I.PLATE)
	var rice:=Menu.key(I.RICE)
	var rice_plate:=Menu.key(I.RICE_PLATE)
	var base:=Menu.key(I.RICE_WRAP_DISH)
	var wanted:=waits.map(func(g):return g.dish)
	var stove:=_find(s,["stove"],func(m):return not m.get("fire",false))
	var pan:=_find(s,["grill"],func(m):return not m.get("fire",false))
	# Preserve the usual rice-first lesson unless both real plate actions
	# are legal and the filling will burn before the rice.
	var pan_first:=false
	if stove>=0 and pan>=0 and Cooking.simulate(s,s.stations[stove],plate).get("hand","")==rice_plate:
		var filling:=Cooking.simulate(s,s.stations[pan],plate)
		if not filling.is_empty() and filling.hand!=plate:
			var remaining:=_heat_window(s,s.stations[pan])
			pan_first=remaining<=4.0 and remaining<_heat_window(s,s.stations[stove])
	var fire:=_find(s,["stove","grill"],func(m):return m.get("fire",false) and Cooking.work(s,m))
	if fire>=0 and free:return _guide(fire,"设备起火，空手面对设备长按交互键灭火。")
	for f in [[stove,I.POT_BURNT,I.POT],[pan,I.PAN_BURNT,I.SKILLET]]:
		if f[0]<0:continue
		var recovery:=_cookware_recovery(s,hands,f[0],Menu.key(f[1]),Menu.key(f[2]),[
			"丢弃烧焦食物，保留空锅。","将空锅放回加热设备。",
			"取出烧焦食物，清理后重做。","食物已烧焦，手中物品先放空桌。"])
		if not recovery.is_empty():return recovery
	var service:=_service(s,hands,waits,func(_g):return "卷饼完成，送到标记餐桌。",func(_g):return "取交接桌卷饼，送给对应顾客。",func(_g):return "用净盘交换卷饼，净盘保留再用。")
	if not service.is_empty():return service
	var care:=_plate_care(s,hands,false)
	if not care.is_empty():return care
	for held in hands:
		if held=="":continue
		var merge:=_matching_assembly(s,held,wanted,["counter","board","grill"])
		if not merge.is_empty():return _guide(merge.target,"加入当前订单的熟配料，组合卷饼。")
		if held==rice_plate:
			var wrap:=_matching_assembly(s,held,[base],["wrap","counter","board"])
			if not wrap.is_empty():return _guide(wrap.target,"米饭已装盘，加入饼皮。")
		if held in [Menu.key(I.POT_RAW),Menu.key(I.POT_READY)]:
			var dest:=_load(s,"stove",held)
			if dest>=0:return _guide(dest,"将米饭锅放回煮饭台。")
		if held==rice:
			var dest:=_load(s,"stove",held)
			if dest>=0:return _guide(dest,"把米饭放入空锅煮熟。")
		if Menu.State.CHOPPABLE.has(Menu.item_id(held)):
			var board:=_place(s,["board"],held)
			if board>=0:return _guide(board,"把配料放砧板，长按交互键切配。")
		if Menu.item_id(held) in [I.CUT_BEEF,I.CUT_MUSHROOM,I.CUT_CHICKEN]:
			var dest:=_load(s,"grill",held)
			if dest>=0:return _guide(dest,"已切配料放入空煎锅。")
		if held==plate and stove>=0 and not pan_first:
			var p:=Cooking.simulate(s,s.stations[stove],held)
			if p.get("hand","")==rice_plate:return _guide(stove,"米饭已煮熟，用净盘取出。")
		if held==plate and pan>=0:
			var p:=Cooking.simulate(s,s.stations[pan],held)
			if not p.is_empty() and p.hand!=held:return _guide(pan,"配料已煎熟，先装盘暂放。")
		if held in [base,rice_plate] or Menu.State.PLATE_MASK.has(Menu.item_id(held)) or Menu.State.CHOPPABLE.has(Menu.item_id(held)) or Menu.item_id(held) in [I.CUT_BEEF,I.CUT_MUSHROOM,I.CUT_CHICKEN]:
			var stage:=_place(s,["counter"],held)
			if stage>=0:
				# A free partner can continue rice or filling after staging.
				if held!=base or not free:return _guide(stage,"手中配料先放交接桌。")
	if free:
		for pot in [Menu.key(I.POT_RAW),Menu.key(I.POT_READY)]:
			var staged_pot:=_take(s,["counter"],pot)
			if staged_pot>=0 and _load(s,"stove",pot)>=0:return _guide(staged_pot,"取交接桌米饭锅，放回煮饭台。")
		var work:=_find(s,["board"],func(m):return Cooking.work(s,m))
		if work>=0:return _guide(work,"空手面对砧板，长按交互键切配。")
		for item in [Menu.key(I.CUT_BEEF),Menu.key(I.CUT_MUSHROOM),Menu.key(I.CUT_CHICKEN)]:
			var staged:=_take(s,["board","counter"],item)
			if staged>=0 and _load(s,"grill",item)>=0:return _guide(staged,"取切好的配料，放入空煎锅。")
		var staged_base:=_take(s,["counter","board"],base)
		if staged_base>=0 and not _matching_assembly(s,base,wanted,["counter","board","grill"]).is_empty():
			return _guide(staged_base,"取交接桌米饭卷饼，加入熟配料。")
		var staged_rice:=_take(s,["counter","board"],rice_plate)
		if staged_rice>=0 and not _matching_assembly(s,rice_plate,[base],["wrap","counter","board"]).is_empty():
			return _guide(staged_rice,"取交接桌米饭盘，加入饼皮。")
		if stove>=0 and not pan_first and Cooking.simulate(s,s.stations[stove],plate).get("hand","")==rice_plate:
			var source:=_plate_source(s)
			if source>=0:return _guide(source,"米饭已煮熟，先取净盘。")
		if pan>=0:
			var cooked:=Cooking.simulate(s,s.stations[pan],plate)
			if not cooked.is_empty() and cooked.hand!=plate:
				var source:=_plate_source(s)
				if source>=0:return _guide(source,"配料已煎熟，先取净盘。")
		if not waits.is_empty():
			var have_base:=hands.has(base) or hands.has(rice_plate) or staged_base>=0 or staged_rice>=0
			if not have_base and _load(s,"stove",rice)>=0:
				var source:=_take(s,Menu.sources,rice)
				if source>=0:return _guide(source,"取米饭，放入空锅煮熟。")
			if pan>=0 and s.stations[pan].item==Menu.key(I.SKILLET):
				for g in waits:
					var raw:=_raw_for(g.dish)
					if raw=="" or hands.has(raw) or _place(s,["board"],raw)<0:continue
					var staged_raw:=_take(s,["counter","board"],raw)
					if staged_raw>=0:return _guide(staged_raw,"取交接桌配料，继续切配。")
					var source:=_take(s,Menu.sources,raw)
					if source>=0:return _guide(source,"取当前订单的标记配料，准备切配。")
	care=_plate_care(s,hands,waits.is_empty() or s.stock<=1)
	if not care.is_empty():return care
	for g in s.guests:
		if g.state=="order":return _guide(g.table,"客人已入座，面向标记餐桌按拿放点餐。")
	return _guide(-1,"留意米饭和煎锅进度，及时装盘和洗盘。" if not waits.is_empty() else "客人入座后，面向餐桌按拿放点餐。")

static func step(s:Dictionary)->Dictionary:
	if not _active_lesson(s,10):return {}
	var waits:=_ordered(s)
	var extra:Array=waits.map(func(g):return g.table)
	for m in s.stations:
		if m.kind in ["stove","grill"]:extra.append(ceili(_heat_window(s,m)))
	return _cached_step(s,func():return _choose(s,waits),extra)
