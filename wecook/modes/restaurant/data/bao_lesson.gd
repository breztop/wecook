extends "service_guide.gd"
## Last introductory course: one neutral dough can become either
## requested bun. Reserve a waiting order for each already committed
## wrapper/formed/steaming/plated item, not merely the first waiter.
const BaoDemand:=preload("res://kitchen/rules/bao_demand.gd")


static func _committed_dish(item:String,kind:String)->String:
	return Menu.key(BaoDemand.committed_dish(Menu.item_id(item),Cooking.kind_of(kind)))

static func _uncovered(s:Dictionary,waits:Array)->Array:
	return _uncovered_orders(s,_active_hands(s),waits,_committed_dish,
		func(m):return m.kind not in ["table","wall","window","chair","decor"] and not m.get("pickup",false))

# If the passes are full, the original prep board is still a legal
# place for cut filling; keep it rather than demand a nonexistent table.
static func _stage_cut(s:Dictionary,cut:String)->Dictionary:
	var stage:=_stage(s,cut)
	if stage>=0:return _guide(stage,"切肉先放空桌，面皮做好再包馅。")
	var board:=_place(s,["board"],cut)
	return _guide(board,"空桌已满，切肉先放回砧板。") if board>=0 else {}

static func _ready_raw(s:Dictionary,waits:Array,raw_items:Array)->Dictionary:
	for guest in waits:
		for i in s.stations.size():
			var m:Dictionary=s.stations[i]
			if m.kind not in ["bao_form","counter"] or m.item not in raw_items:continue
			if _committed_dish(m.item,m.kind)!=guest.dish:continue
			var take:=Cooking.simulate(s,m,"")
			if take.is_empty() or take.hand!=m.item:continue
			if _place_on(s,"steam",take.hand)>=0:return _guide(i,"成形已完成，取走面点放入蒸笼。")
			if m.kind=="bao_form" and _stage(s,take.hand)>=0:
				return _guide(i,"成形已完成，先取面点放空桌等待蒸制。")
	return {}

static func _choose(s:Dictionary,waits:Array)->Dictionary:
	var hands:=_active_hands(s)
	var free:bool=hands.has("")
	var plate:=Menu.key(I.PLATE)
	var dough:=Menu.key(I.BAO_PROOFED)
	var wrapper:=Menu.key(I.BAO_WRAPPER)
	var cut:=Menu.key(I.CUT_PORK)
	var burnt:=Menu.key(I.BAO_BURNT)
	var pork:=Menu.key(I.PORK_BAO_DISH)
	var raw_items:=[Menu.key(I.RAW_MANTOU),Menu.key(I.RAW_PORK_BAO)]
	var steam_id:=_find(s,["steam"],func(m):return not m.get("fire",false))
	if steam_id<0:return {}
	var steam:Dictionary=s.stations[steam_id]
	var uncovered:=_uncovered(s,waits)
	var wants_pork:bool=not uncovered.is_empty() and uncovered[0].dish==pork
	var form:=_find(s,["bao_form"],func(m):return not m.get("fire",false))
	var staged_plate:=_take(s,["counter","board"],plate) if free else -1
	var rack:=_take(s,["rack"],plate) if free else -1
	# A burnt batch is discarded without losing the held plate.
	if hands.has(burnt):
		var bin:=_find(s,["trash"],func(m):
			var p:=Cooking.simulate(s,m,burnt)
			return not p.is_empty() and p.hand=="")
		if bin>=0:return _guide(bin,"将烧焦面点丢进垃圾桶，再重新制作。")
	if steam.item==burnt:
		if free:
			var take:=Cooking.simulate(s,steam,"")
			if not take.is_empty() and take.hand==burnt:return _guide(steam_id,"蒸笼面点烧焦了，空手取走丢弃。")
		for held in hands:
			if held=="":continue
			var stage:=_stage(s,held)
			if stage>=0:return _guide(stage,"蒸笼面点烧焦了，手中物品先放空桌。")
	var plated:=Cooking.simulate(s,steam,plate)
	var hot:Dictionary={"id":steam_id} if not plated.is_empty() and Menu.item_id(plated.hand) in [I.MANTOU_DISH,I.PORK_BAO_DISH] else {}
	# Keep the existing hot-steamer collection priority for a held plate.
	var swap:=Callable()
	if hot.is_empty():swap=func(_g):return "用净盘交换面点，净盘保留再用。"
	var service:=_service(s,hands,waits,func(g):return "肉包完成，送到已点餐的标记餐桌。" if g.dish==pork else "馒头完成，送到已点餐的标记餐桌。",
		func(_g):return "取交接桌面点，送给对应顾客。",swap,hot,[staged_plate,rack],["手持净盘，面向蒸笼装盘。","面点已蒸熟，取交接桌净盘装盘。","面点已蒸熟，取净盘装盘。"])
	if not service.is_empty():return service
	var care:=_plate_care(s,hands,false)
	if not care.is_empty():return care
	# Formed work comes first. While the only steamer is occupied,
	# use a real empty counter rather than block the forming station.
	for held in hands:
		if held not in raw_items:continue
		if _place_on(s,"steam",held)>=0:return _guide(steam_id,"将成形面点放蒸笼加热。")
		var stage:=_stage(s,held)
		if stage>=0:return _guide(stage,"蒸笼正在使用，成形面点先放空桌。")
	# A committed wrapper and ready filling for the earliest pork order
	# should not lose the only forming station to a later neutral dough.
	# If two hands are occupied, first free the filling hand legally.
	if hands.has(cut):
		var fill:=_place_on(s,"bao_form",cut)
		if fill>=0:return _guide(fill,"将切好的肉加入成形台上的面皮。")
	if not waits.is_empty() and waits[0].dish==pork:
		var wrapper_dest:=_place_on(s,"bao_form",wrapper)
		if wrapper_dest>=0 and (hands.has(cut) or _take(s,["counter","board"],cut)>=0):
			if hands.has(wrapper):return _guide(wrapper_dest,"将擀好的皮放成形台，再加入切好的肉。")
			var source:=_take(s,["counter","bao_roll"],wrapper)
			if source>=0:
				if free:
					var ready:=_ready_raw(s,waits,raw_items)
					if not ready.is_empty():return ready
					return _guide(source,"擀皮完成，取面皮放成形台。" if s.stations[source].kind=="bao_roll" else "先取面皮完成先到肉包订单。")
				if hands.has(cut):
					var stage:=_stage_cut(s,cut)
					if not stage.is_empty():return stage
	# Commit neutral dough to the next uncovered real order, not to
	# the first guest whose item is already in the steamer or pass.
	if hands.has(dough):
		if uncovered.is_empty() and free:
			var ready:=_ready_raw(s,waits,raw_items)
			if not ready.is_empty():return ready
		if not uncovered.is_empty():
			var kind:="bao_roll" if wants_pork else "bao_form"
			var dest:=_place_on(s,kind,dough)
			if dest>=0:return _guide(dest,"发酵面团放擀皮台，长按交互键擀皮。" if wants_pork else "发酵面团放成形台，长按交互键做馒头。")
		var stage:=_stage(s,dough)
		if stage>=0:return _guide(stage,"对应面点正在准备，面团先放空桌。" if uncovered.is_empty() else "成形设备正在使用，面团先放空桌。")
		return _guide(-1,"对应面点正在准备，面团先保留。")
	if hands.has(wrapper):
		var dest:=_place_on(s,"bao_form",wrapper)
		if dest>=0:return _guide(dest,"将擀好的皮放成形台，再加入切好的肉。")
		var stage:=_stage(s,wrapper)
		if stage>=0:return _guide(stage,"成形台正在使用，面皮先放空桌。")
	if hands.has(cut):
		var stage:=_stage_cut(s,cut)
		if not stage.is_empty():return stage
	# A wrapper already reserves its pork order, but the filling is not
	# complete yet. Follow the real held/load/work states before waiting.
	if form>=0 and s.stations[form].item==wrapper and hands.has(Menu.key(I.PORK)):
		var board:=_place(s,["board"],Menu.key(I.PORK))
		if board>=0:return _guide(board,"猪肉放砧板，长按交互键切肉。")
	if free:
		var ready:=_ready_raw(s,waits,raw_items)
		if not ready.is_empty():return ready
		if form>=0:
			var f:Dictionary=s.stations[form]
			if Cooking.work(s,f) and Cooking.processing(s,f)>0.0:
				return _guide(form,"面点还未完成成形，空手长按交互键。")
			if f.item==wrapper:
				var source:=_take(s,["counter","board"],cut)
				if source>=0 and _place_on(s,"bao_form",cut)>=0:
					return _guide(source,"取交接台或砧板上的切肉，加入面皮。")
				var board:=_find(s,["board"],func(m):return m.item==Menu.key(I.PORK) and Cooking.work(s,m))
				if board>=0:return _guide(board,"空手面对砧板，长按交互键切配。")
				if not hands.has(cut) and not hands.has(Menu.key(I.PORK)):
					var raw:=_take(s,["pork"],Menu.key(I.PORK))
					if raw>=0 and _place(s,["board"],Menu.key(I.PORK))>=0:
						return _guide(raw,"面皮已就绪，先切猪肉填馅。")
		# A previously staged neutral dough can be reclaimed for the next
		# uncovered order without starting another flour batch.
		if not uncovered.is_empty():
			var dest:=_place_on(s,"bao_roll" if wants_pork else "bao_form",dough)
			if dest>=0:
				var source:=_take(s,["counter","bao_proof"],dough)
				if source>=0:
					return _guide(source,"发酵完成，取面团去擀皮台。" if wants_pork else "发酵完成，取面团去成形台。")
		var roll_work:=_find(s,["bao_roll"],func(m):return Cooking.work(s,m) and Cooking.processing(s,m)>0.0)
		if roll_work>=0:return _guide(roll_work,"空手长按交互键擀皮。")
		var wrapper_source:=_take(s,["counter","bao_roll"],wrapper)
		if wrapper_source>=0 and _place_on(s,"bao_form",wrapper)>=0:
			return _guide(wrapper_source,"擀皮完成，取面皮放成形台。")
		# Do not waste another rack plate when one is already staged.
		if Cooking.processing(s,steam)>0.0 and not hands.has(plate):
			if staged_plate>=0:return _guide(staged_plate,"蒸制中，先取交接桌净盘准备出笼。")
			if rack>=0:return _guide(rack,"蒸制中，先取净盘准备出笼。")
		var proofing:=_find(s,["bao_proof"],func(m):return m.item==Menu.key(I.BAO_KNEADED))
		if proofing>=0 and wants_pork and not hands.has(cut) and _take(s,["counter","board"],cut)<0 and not hands.has(Menu.key(I.PORK)):
			var source:=_take(s,["pork"],Menu.key(I.PORK))
			if source>=0 and _place(s,["board"],Menu.key(I.PORK))>=0:
				return _guide(source,"发酵时切猪肉，完成后放交接台。" if s.players==1 else "面团正发酵，另一位切肉放交接台。")
	care=_plate_care(s,hands,waits.is_empty() or s.stock<=1)
	if not care.is_empty():return care
	if not waits.is_empty() and uncovered.is_empty():
		if Cooking.processing(s,steam)>0.0:return _guide(-1,"蒸制中，留意进度避免烧焦。")
		# A wrapper or an occupied work surface still needs the ordinary
		# action advice above, but do not recommend another flour batch.
		return _guide(-1,"对应面点正在准备，留意蒸制或洗盘。")
	# Complete basic dough preparation in the same provider as order
	# reservation, rather than asking an older fallback to interpret it.
	if not waits.is_empty():
		for next in [[I.FLOUR,"bao_mix","面粉放和面台，空手长按交互键。"],
			[I.BAO_KNEADED,"bao_proof","将面团放发酵台，发酵会自动完成。"],
			[I.PORK,"board","猪肉放砧板，长按交互键切肉。"]]:
			var item:=Menu.key(next[0])
			if hands.has(item):
				var dest:=_place_on(s,next[1],item)
				if dest>=0:return _guide(dest,next[2])
		if free:
			var mixed:=_take(s,["bao_mix"],Menu.key(I.BAO_KNEADED))
			if mixed>=0 and _place_on(s,"bao_proof",Menu.key(I.BAO_KNEADED))>=0:return _guide(mixed,"和面完成，取面团放发酵台。")
			var mix:=_find(s,["bao_mix"],func(m):return Cooking.work(s,m))
			if mix>=0:return _guide(mix,"空手长按交互键和面。")
			if Cooking.processing(s,steam)>0.0:return _guide(-1,"蒸制中，留意进度避免烧焦。")
			if _find(s,["bao_proof"],func(m):return m.item==Menu.key(I.BAO_KNEADED))>=0:return _guide(-1,"面团发酵中，可先点餐或洗盘。")
			if _place_on(s,"bao_mix",Menu.key(I.FLOUR))>=0:
				var flour:=_take(s,["flour"],Menu.key(I.FLOUR))
				if flour>=0:return _guide(flour,"取面粉放和面台，长按交互键。")
	return {}

static func step(s:Dictionary)->Dictionary:
	if not _active_lesson(s,8):return {}
	var waits:=_ordered(s)
	var extra:Array=waits.map(func(g):return g.table)
	for m in s.stations:
		if m.kind=="bao_form":extra.append(m.time>=Menu.State.BAO_FORM_TIME)
	return _cached_step(s,func():return _choose(s,waits),extra)
