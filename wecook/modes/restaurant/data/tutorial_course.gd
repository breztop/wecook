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

# Display-only suggestions. Dish steps come from the same cookbook plan as
# the kitchen and guide; no additional recipe or processing table.
static func hint(s: Dictionary) -> String:
	if s.phase == "prep":
		if s.moving.any(func(id):return id >= 0):
			return "面向空地按拿放，按旋转调整方向。"
		if s.get("tutorial_placed",false) or s.day > 1:
			return "家具放好后，点击开始营业。"
		return "面向花艺按拿放，面向空地再次按拿放。"
	var dishes := menu(s.chapter)
	if s.hands.any(func(id):return id in dishes):
		return "将料理送到已点餐的顾客面前。"
	if s.stations.any(func(m):return m.kind != "table" and m.item in dishes):
		return "取走做好的料理，送给顾客。"
	var waiting: Array = s.guests.filter(func(g):return g.state == "wait")
	var dirty: bool = s.stations.any(func(m):return m.item == "dirty")
	if "dirty" in s.hands or (dirty and (waiting.is_empty() or s.stock <= 1)):
		return "收走脏盘放水槽，按住工作清洗。"
	if waiting.is_empty():
		return "客人入座后，面向餐桌按拿放点餐。"
	if s.chapter == 1:
		var leaf := Menu.key(I.CUT_LETTUCE)
		if leaf in s.hands or s.stations.any(func(m):return m.item == leaf):
			return "拿净盘，面向切好的菜按拿放装盘。"
		return "拿生菜放砧板，按住工作切菜。"
	var plan := Menu.graph().plan(Menu.item_id(waiting[0].dish))
	# If something is already loaded, guide that operation first.
	for m in s.stations:
		if m.kind not in Menu.Book.KINDS or m.item == "":
			continue
		for step in plan:
			if step.get("kind",-1) != Menu.Book.KINDS[m.kind] or step.get("loaded",-1) != Menu.item_id(m.item):
				continue
			if step.verb == "Chop":
				return "对着砧板按住工作键切菜。"
			if step.seconds > 0:
				return "留意加热进度，食物熟了再取。"
	# Match a held component to its next canonical action, not a second set of
	# restaurant-specific assembly recipes.
	for key in s.hands:
		if key == "":
			continue
		var item := Menu.item_id(key)
		for step in plan:
			if not item in step.inputs:
				continue
			if step.verb == "Chop":
				return "将食材放到砧板，按住工作切菜。"
			if step.verb in ["Deep fry","Pan fry","Boil","Bake"]:
				return "将食材放入对应厨具，留意加热进度。"
			if step.verb in ["Plate","Combine plates"]:
				return "用拿放将食材组合到净盘上。"
			if step.verb == "Combine":
				return "按菜谱组合食材，再继续加工。"
	return LESSONS[s.chapter-1]
