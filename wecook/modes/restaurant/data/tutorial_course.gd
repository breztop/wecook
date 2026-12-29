extends RefCounted
## Teaching order only. Dish identity, recipes and machines come from Menu.
const Menu = preload("menu.gd")
const I = Menu.I
const NAMES = ["Salad Counter","Fresh Salads","Fry Station","Burger Counter","Sushi Counter","Pizza Kitchen"]
const LESSONS = ["Place furniture · Chop and plate","Two ingredients · Plate assembly","Fry and watch the heat","Cook beef · Assemble burgers","Boil rice · Roll sushi","Assemble toppings · Bake pizza"]
const FAMILY = [2,2,8,0,5,3]
const DISHES = [
	[I.SALAD_DISH],
	[I.SALAD_DISH,I.TOMATO_SALAD_DISH],
	[I.FRIES_DISH],
	[I.BURGER_DISH,I.CHEESEBURGER_DISH],
	[I.FISH_PLATE,I.FISH_ROLL],
	[I.PIZZA_DISH,I.SALAMI_PIZZA_DISH]
]
const CUSTOMERS = [[2,2,2],[3,3,4],[3,4,4],[4,4,5],[4,5,6],[5,6,6]]
const INTERVAL = [30.0,28.0,28.0,26.0,25.0,24.0]
const PATIENCE = [150.0,145.0,150.0,155.0,165.0,175.0]
const HEADQUARTERS = 6
const PRACTICE = 7
const DOWNTOWN = 8

static func is_lesson(stop: int) -> bool:
	return stop in range(NAMES.size())

static func chapter(stop: int) -> int:
	return clampi(stop+1,1,NAMES.size())

static func options(stop: int) -> Dictionary:
	if is_lesson(stop):
		return {"mode":"quick","chapter":chapter(stop)}
	return {"mode":"practice" if stop == PRACTICE else "career","layout":5 if stop == DOWNTOWN else 0}

static func menu(ch: int) -> Array:
	return DISHES[ch-1].map(func(id): return Menu.key(id))

static func brief(stop: int) -> String:
	return LESSONS[stop] if is_lesson(stop) else ("Practice" if stop == PRACTICE else "Restaurant management")


# Display-only guidance derived from the shared recipe graph and the same
# hand plans the restaurant actually executes. No second recipe table.
const Cooking := preload("res://modes/restaurant/rules/cooking.gd")
const VESSELS := [I.PLATE,I.SKILLET,I.POT,I.TRAY_0,I.BOWL]
static var _ingredients := {}
static var _hint_key: Array = []
static var _hint_value := ""


static func _relevant(dish: int) -> Dictionary:
	if not _ingredients.has(dish):
		var needed := {dish:true}
		var changed := true
		while changed:
			changed = false
			for edge in Menu.graph().edges:
				if not needed.has(edge.out): continue
				for input in edge.inputs:
					if not needed.has(input):
						needed[input] = true
						changed = true
		_ingredients[dish] = needed
	return _ingredients[dish]


static func _say(pattern: String, values: Array, localized: bool) -> String:
	var message := str(TranslationServer.translate(pattern)) if localized else pattern
	return message % values if not values.is_empty() else message


static func _name(item: int) -> String:
	return Menu.graph().name_of(item)


static func _station_name(m: Dictionary) -> String:
	return str(TranslationServer.translate(Menu.MACHINES[m.kind][0]))


static func _active_station(m: Dictionary) -> bool:
	return m.kind in Menu.Book.KINDS and not m.get("pickup",false) and not m.get("fire",false) and m.kind not in ["trash","sink","washer","return","pass"]


static func _progress(s: Dictionary, m: Dictionary, held: int, relevant: Dictionary) -> String:
	if not _active_station(m) and m.kind not in Menu.sources: return ""
	var result := Cooking.simulate(s,m,Menu.key(held))
	if result.is_empty(): return ""
	var before := Menu.item_id(m.item)
	var hand := Menu.item_id(result.hand)
	var item := Menu.item_id(result.item)
	# Accept a real shared assembly result, not merely a storage action.
	for output in [hand,item]:
		if output != I.EMPTY and output != held and output != before and relevant.has(output):
			return "plate" if output in Menu.State.PLATE_ITEMS else "combine"
	# Loading a station uses the graph's true loaded item, which can itself
	# be a transient pan/pot state not present among the graph input nodes.
	if hand != held:
		for edge in Menu.graph().edges:
			if edge.kind == Cooking.kind_of(m.kind) and edge.loaded == item and relevant.has(edge.out) and held in edge.inputs:
				return "chop" if edge.verb == "Chop" else "heat"
	return ""


static func _suggest(s: Dictionary, localized: bool) -> String:
	if s.phase == "prep":
		if s.moving.any(func(id):return id >= 0):
			return _say("面向空地按拿放，按旋转调整方向。",[],localized)
		if s.get("tutorial_placed",false) or s.day > 1:
			return _say("家具放好后，点击开始营业。",[],localized)
		return _say("面向花艺按拿放，面向空地再次按拿放。",[],localized)
	var waiting: Array = s.guests.filter(func(g):return g.state == "wait")
	var orders := {}
	for g in waiting: orders[g.dish] = true
	if s.hands.any(func(id):return orders.has(id)):
		return _say("将料理送到已点餐的顾客面前。",[],localized)
	if s.stations.any(func(m):return m.kind != "table" and orders.has(m.item)):
		return _say("取走做好的料理，送给顾客。",[],localized)
	var dirty: bool = s.stations.any(func(m):return m.item == "dirty")
	if "dirty" in s.hands or (dirty and (waiting.is_empty() or s.stock <= 1)):
		return _say("收走脏盘放水槽，按住工作清洗。",[],localized)
	if waiting.is_empty():
		return _say("客人入座后，面向餐桌按拿放点餐。",[],localized)
	var dish := Menu.item_id(waiting[0].dish)
	var relevant := _relevant(dish)
	var plan := Menu.graph().plan(dish)
	# A held item may already be able to progress at a real fixture. Prefer
	# that action over asking a player to pick up a second item.
	for key in s.hands:
		if key == "": continue
		var held := Menu.item_id(key)
		for m in s.stations:
			var action := _progress(s,m,held,relevant)
			match action:
				"chop": return _say("将食材放到砧板，按住工作切菜。",[],localized)
				"heat": return _say("放入%s，留意加热进度。",[_station_name(m)],localized)
				"plate": return _say("面向%s按拿放装盘。",[_station_name(m)],localized)
				"combine": return _say("面向%s按拿放组合食材。",[_station_name(m)],localized)
	# If an ingredient is on a working appliance, explain the required
	# action; a completed item uses the next actual hand plan below.
	for m in s.stations:
		if not _active_station(m) or m.item == "": continue
		var item := Menu.item_id(m.item)
		for edge in Menu.graph().edges:
			if edge.kind != Cooking.kind_of(m.kind) or edge.loaded != item or not relevant.has(edge.out):
				continue
			if Cooking.processing(s,m) <= 0.0: continue
			if edge.verb == "Chop":
				if not s.hands.has(""):
					return _say("先将手中物品放到空桌，空手按住工作。",[],localized)
				return _say("对着砧板按住工作键切菜。",[],localized)
			return _say("留意加热进度，食物熟了再取。",[],localized)
	# Find a staged ingredient that can actually be combined or processed.
	# Prefer leaving cooked food at the station and collecting an available
	# clean plate/other component if that is a valid shared hand action.
	for m in s.stations:
		if not _active_station(m) or m.item == "" or Menu.item_id(m.item) in VESSELS: continue
		if not relevant.has(Menu.item_id(m.item)): continue
		if s.hands.has(""):
			for source in s.stations:
				if not _active_station(source) and source.kind not in Menu.sources: continue
				if source == m: continue
				var take := Cooking.simulate(s,source,"")
				if take.is_empty() or take.hand == "": continue
				var held := Menu.item_id(take.hand)
				var progress := _progress(s,m,held,relevant)
				if progress == "plate":
					return _say("取%s，面向%s按拿放装盘。",[_name(held),_station_name(m)],localized)
				if progress == "combine":
					return _say("取%s，面向%s按拿放组合。",[_name(held),_station_name(m)],localized)
			var take := Cooking.simulate(s,m,"")
			if not take.is_empty() and relevant.has(Menu.item_id(take.hand)):
				# Only recommend taking if the ingredient has a real next
				# machine or compatible assembly partner.
				for dest in s.stations:
					if dest == m: continue
					if _progress(s,dest,Menu.item_id(take.hand),relevant) != "":
						return _say("取走%s，继续在%s处理。",[_name(Menu.item_id(take.hand)),_station_name(dest)],localized)
	# A held component with no currently legal destination needs staging,
	# not instructions to pick up more food with full hands.
	if s.hands.any(func(key):return key != ""):
		return _say("先放手中食材到空桌，再取所需配料组合装盘。",[],localized)
	# The graph plan supplies the next raw ingredient. Ignore vessels here:
	# they already have dedicated fixtures or will be collected for plating.
	for step in plan:
		if step.verb != "Take" or step.out in VESSELS: continue
		var key := Menu.key(step.out)
		if not s.stations.any(func(m):return m.kind == key): continue
		# Skip ingredients already represented by a staged shared descendant.
		var present := false
		for m in s.stations:
			if not _active_station(m) or m.item == "": continue
			var id := Menu.item_id(m.item)
			if id == step.out or (relevant.has(id) and _relevant(id).has(step.out)):
				present = true
				break
		if not present:
			if plan.any(func(edge):return edge.verb == "Chop" and step.out in edge.inputs):
				return _say("取%s放砧板，按住工作。",[_name(step.out)],localized)
			return _say("取%s，按菜谱准备。",[_name(step.out)],localized)
	if s.stock <= 0: return _say("先清洗脏盘，再装盘。",[],localized)
	return _say("取所需配料，按菜谱组合装盘。",[],localized)


static func hint(s: Dictionary, localized := false) -> String:
	# All six teaching recipes have item-based processing states. Timer
	# animation and guest countdown don't require a new advice calculation.
	var key := [s.phase,s.chapter,s.family,s.day,s.stock,s.get("tutorial_placed",false),s.moving.duplicate(),s.hands.duplicate(),localized,TranslationServer.get_locale()]
	for m in s.stations:
		key.append([m.kind,m.item,m.units,m.get("fire",false),m.get("pickup",false)])
	for g in s.guests:
		key.append([g.state,g.dish])
	if key != _hint_key:
		_hint_key = key
		_hint_value = _suggest(s,localized)
	return _hint_value
