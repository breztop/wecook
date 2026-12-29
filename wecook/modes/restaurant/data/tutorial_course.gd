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
