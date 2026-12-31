extends RefCounted
## Teaching order only. Dish identity, recipes and machines come from Menu.
const Menu = preload("menu.gd")
const I = Menu.I
const Opening := preload("opening_lesson.gd")
const FreshSalad := preload("fresh_salad_lesson.gd")
const FryLesson := preload("fry_lesson.gd")
const BurgerLesson := preload("burger_lesson.gd")
const SushiLesson := preload("sushi_lesson.gd")
const PizzaLesson := preload("pizza_lesson.gd")
const PastaLesson := preload("pasta_lesson.gd")
const BaoLesson := preload("bao_lesson.gd")
const SeafoodLesson := preload("seafood_lesson.gd")
const WrapLesson := preload("wrap_lesson.gd")
const BASE_NAMES = ["Salad Counter","Fresh Salads","Fry Station","Burger Counter","Sushi Counter","Pizza Kitchen"]
const EXTRA_NAMES = ["Pasta Bistro","Steamed Bun Courtyard","Harbour Seafood Counter","Market Wrap Bar"]
const NAMES = BASE_NAMES + EXTRA_NAMES
const LESSONS = ["Place furniture · Chop and plate","Two ingredients · Plate assembly","Fry and watch the heat","Cook beef · Assemble burgers","Boil rice · Roll sushi","Five-day pizza service · Coordinate kitchen and tables","Boil pasta · Three sauces · Share the pass","Knead and proof · Fill buns · Steam and serve","Rinse seafood · Two steamers · Share the pass","Boil rice · Fry fillings · Assemble wraps"]
const FAMILY = [2,2,8,0,5,3,7,10,4,1]
const DISHES = [
	[I.SALAD_DISH],
	[I.SALAD_DISH,I.TOMATO_SALAD_DISH],
	[I.FRIES_DISH],
	[I.BURGER_DISH,I.CHEESEBURGER_DISH],
	[I.FISH_PLATE,I.FISH_ROLL],
	[I.PIZZA_DISH,I.SALAMI_PIZZA_DISH,I.CHICKEN_PIZZA_DISH],
	[I.TOMATO_PASTA_DISH,I.BEEF_PASTA_DISH,I.MUSHROOM_PASTA_DISH],
	[I.MANTOU_DISH,I.PORK_BAO_DISH],
	[I.STEAMED_CRAB_DISH,I.STEAMED_LOBSTER_DISH],
	[I.BEEF_WRAP_DISH,I.MUSHROOM_WRAP_DISH,I.CHICKEN_WRAP_DISH]
]
const CUSTOMERS = [[2,2,2],[3,3,4],[3,4,4],[4,4,5],[4,5,6],[4,5,6,8,10],[4,5,6,7],[3,4,5,6],[4,5,5,6],[4,5,6,6]]
const INTERVAL = [30.0,28.0,28.0,26.0,25.0,24.0,27.0,52.0,42.0,44.0]
const PATIENCE = [150.0,145.0,150.0,155.0,165.0,175.0,165.0,200.0,185.0,190.0]
# Progressive daily lessons use one data shape. Menus refer to canonical
# dish indices; no duplicated recipes, appliances or cooking rules.
const DAILY = {
	1: {"menu":[1,1,1],"interval":[30.0,24.0,18.0],"patience":[150.0,150.0,150.0],
		"prep":[
			"花艺已放好，开始营业。",
			"今天两位客人会更快到店，提前点餐。",
			"最后两位客人可能同时等餐，记得洗盘。"
		]},
	2: {"menu":[1,2,2],"interval":[35.0,31.0,24.0],"patience":[160.0,155.0,150.0],
		"show_before_decor":true,"prep":[
			"切生菜装盘，双人交接上菜。开始营业。",
			"新增番茄沙拉，切好的番茄与生菜组合。开始营业。",
			"两种沙拉混合点餐，及时确认订单。开始营业。"
		]},
	3: {"menu":[1,1,1],"interval":[35.0,29.0,21.0],"patience":[160.0,155.0,145.0],
		"show_before_decor":true,"prep":[
			"切土豆，空桌交接后放入炸锅。开始营业。",
			"油炸期间可以点餐或准备下一份土豆。开始营业。",
			"高峰日：注意炸锅进度，及时装盘和洗盘。开始营业。"
		]},
	4: {"menu":[1,2,2],"interval":[30.0,27.0,24.0],"solo_interval":[30.0,27.0,27.0],"patience":[160.0,160.0,150.0],
		"show_before_decor":true,"prep":[
			"先煎牛肉、装盘夹面包。开始营业。",
			"新增芝士汉堡，煎肉时切芝士，空桌交接。开始营业。",
			"混合两道汉堡，注意煎锅和净盘。开始营业。"
		]},
	5: {"menu":[1,2,2],"interval":[30.0,26.0,22.0],"patience":[165.0,165.0,155.0],
		"show_before_decor":true,"prep":[
			"切鱼装盘，准备好后开始营业。",
			"新增鱼肉寿司，一边煮饭一边切鱼，中央交接。开始营业。",
			"混合两道菜，留意净盘。开始营业。"
		]},
	6: {"menu":[1,2,3,3,3],"interval":[29.0,28.0,27.0,26.0,25.0],"solo_interval":[35.0,42.0,50.0,57.0,62.0],"patience":[175.0,170.0,165.0,155.0,145.0],
		"show_before_decor":true,"prep":[
			"基础披萨，两侧备料，向中间交接。准备好后开始营业。",
			"新增香肠披萨，从中间取食材，可以添置餐桌。",
			"新增鸡肉披萨与外带，烤制期间先接下一单。",
			"家庭客需一起上菜，中间水槽及时回收净盘。",
			"高峰日：预约、家庭、外带混合，两人分开备料，轮流收盘。"
		]},
	7: {"menu":[1,2,3,3],"interval":[34.0,30.0,27.0,25.0],"solo_interval":[44.0,40.0,36.0,34.0],"patience":[170.0,165.0,160.0,155.0],
		"show_before_decor":true,"prep":[
			"先煮意面，另一位切番茄炒酱，中间交接装盘。开始营业。",
			"新增牛肉意面，留意顾客点的菜。",
			"新增蘑菇意面，煮面时准备不同配料。",
			"三种意面混合，及时取餐和洗盘。"
		]},
	8: {"menu":[1,2,2,2],"interval":[55.0,52.0,49.0,46.0],"solo_interval":[65.0,75.0,72.0,70.0],"patience":[220.0,215.0,205.0,200.0],
		"show_before_decor":true,"prep":[
			"先和面发酵，再成形蒸馒头。开始营业。",
			"新增猪肉包，发酵时切肉，擀皮后包馅。",
			"两人分工：面点交接，蒸制时先点下一单。",
			"馒头和猪肉包混合点餐，及时出笼和洗盘。"
		]},
	9: {"menu":[1,2,2,2],"interval":[45.0,43.0,40.0,36.0],"solo_interval":[60.0,58.0,55.0,52.0],"patience":[185.0,180.0,175.0,170.0],
		"show_before_decor":true,"prep":[
			"先清洗螃蟹，再切配蒸熟。开始营业。",
			"新增龙虾，清洗后直接蒸制。",
			"两座蒸笼分开加热，做好交接和装盘。",
			"混合海鲜订单，留意出笼和洗盘。"
		]},
	10: {"menu":[1,2,3,3],"interval":[45.0,43.0,40.0,37.0],"solo_interval":[66.0,64.0,62.0,60.0],"patience":[195.0,190.0,185.0,180.0],
		"show_before_decor":true,"prep":[
			"先煮米饭，另一侧切牛肉煎熟，再用饼皮组合。开始营业。",
			"新增蘑菇卷饼，认准订单再切配。",
			"新增鸡肉卷饼，两侧分工，中间交接米饭卷饼。",
			"三种卷饼混合点餐，及时装盘和洗盘。"
		]}
}

static func daily_value(ch:int,day:int,field:String,default:Variant)->Variant:
	var values:Array=DAILY.get(ch,{}).get(field,[])
	return values[day-1] if day>0 and day<=values.size() else default


static func prep_hint(ch:int,day:int,placed:bool)->String:
	if not placed and day==1 and not DAILY.get(ch,{}).get("show_before_decor",false):return ""
	return str(daily_value(ch,day,"prep",""))


const HEADQUARTERS = 6
const PRACTICE = 7
const DOWNTOWN = 8

static func is_lesson(stop: int) -> bool:
	return stop in range(BASE_NAMES.size()) or stop in range(9,9+EXTRA_NAMES.size())

static func chapter(stop: int) -> int:
	return clampi(stop+1 if stop<9 else stop-2,1,NAMES.size())


static func stop_for_chapter(ch: int) -> int:
	return ch-1 if ch<=BASE_NAMES.size() else ch+2

static func options(stop: int) -> Dictionary:
	if is_lesson(stop):
		return {"mode":"quick","chapter":chapter(stop)}
	return {"mode":"practice" if stop == PRACTICE else "career","layout":5 if stop == DOWNTOWN else 0}

static func ordered_stops() -> Array[int]:
	var stops:Array[int]=[]
	for ch in range(1,NAMES.size()+1):stops.append(stop_for_chapter(ch))
	stops.append_array([HEADQUARTERS,PRACTICE,DOWNTOWN])
	return stops


static func total_customers(ch: int) -> int:
	return CUSTOMERS[ch-1].reduce(func(a,b):return a+b,0)


static func menu(ch: int) -> Array:
	return DISHES[ch-1].map(func(id): return Menu.key(id))

static func brief(stop: int) -> String:
	return LESSONS[chapter(stop)-1] if is_lesson(stop) else ("Practice" if stop == PRACTICE else "Restaurant management")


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


# This lesson introduces multi-component assembly. Recommend a real
# available counter and shared assembly action, not a parallel recipe.
static func _can_stage(s:Dictionary,key:String)->bool:
	return s.stations.any(func(m):
		if m.kind!="counter" or m.item!="":return false
		var plan:=Cooking.simulate(s,m,key)
		return not plan.is_empty() and plan.item==key)


static func _extra_assembly(s:Dictionary,base_id:int,raw_id:int,cut_id:int,dish_id:int,messages:Array,localized:bool)->String:
	var base:=Menu.key(base_id)
	var raw:=Menu.key(raw_id)
	var cut:=Menu.key(cut_id)
	var dish:=Menu.key(dish_id)
	for key in [base,cut]:
		if not s.hands.has(key):continue
		for m in s.stations:
			if not _active_station(m) or m.item not in [base,cut] or m.item==key:continue
			var plan:=Cooking.simulate(s,m,key)
			if not plan.is_empty() and (plan.hand==dish or plan.item==dish):
				return _say(messages[0],[],localized)
	var staged:bool=s.stations.any(func(m):return m.kind=="counter" and m.item==base)
	var extra_started:bool=s.hands.has(raw) or s.hands.has(cut) or s.stations.any(func(m):return m.item in [raw,cut])
	if staged and s.hands.has("") and not extra_started:
		return _say(messages[1],[],localized)
	if s.hands.has(base) and not staged:
		if s.players==1 and _can_stage(s,base):
			return _say(messages[2],[],localized)
		if s.players>1 and s.hands.has("") and not extra_started:
			return _say(messages[3],[],localized)
	return ""


static func _salad_assembly(s: Dictionary, localized: bool) -> String:
	return _extra_assembly(s,I.SALAD_DISH,I.TOMATO,I.CUT_TOMATO,I.TOMATO_SALAD_DISH,[
		"将切好的番茄与生菜沙拉组合。","生菜沙拉已放好，取番茄切配。",
		"先将生菜沙拉放空桌，再切番茄。","一人拿生菜沙拉，另一人切番茄。"],localized)


static func _burger_assembly(s:Dictionary,localized:bool)->String:
	var assembly:=_extra_assembly(s,I.BURGER_DISH,I.CHEESE,I.CUT_CHEESE,I.CHEESEBURGER_DISH,[
		"将切好的芝士与汉堡组合。","汉堡已放好，取芝士切配。",
		"先将汉堡放空桌，再切芝士。","一人拿汉堡，另一人切芝士。"],localized)
	if not assembly.is_empty():return assembly
	var raw:=Menu.key(I.CHEESE)
	var cut:=Menu.key(I.CUT_CHEESE)
	var plate:=Menu.key(I.PLATE)
	var heating:bool=s.stations.any(func(m):
		return m.kind=="grill" and _active_station(m) and Menu.item_id(m.item) in [I.CUT_BEEF,I.PAN_BEEF] and Cooking.processing(s,m)>0.0)
	if not heating:return ""
	if s.hands.has(cut) and _can_stage(s,cut):
		return _say("牛肉加热中，切好的芝士先放空桌。",[],localized)
	if not s.hands.has("") or s.hands.has(raw) or s.hands.has(cut) or s.stations.any(func(m):return m.item in [raw,cut]):return ""
	var source:bool=s.stations.any(func(m):
		if m.kind!="cheese":return false
		var plan:=Cooking.simulate(s,m,"")
		return not plan.is_empty() and plan.hand==raw)
	var board:bool=s.stations.any(func(m):return m.kind=="board" and m.item=="" and not Cooking.simulate(s,m,raw).is_empty())
	var stage:bool=_can_stage(s,cut)
	if not source or not board or not stage:return ""
	if s.players==1:return _say("煎肉时切芝士，先放到空桌。",[],localized)
	if s.hands.has(plate):return _say("一人等牛肉装盘，另一人切芝士。",[],localized)
	var rack:bool=s.stations.any(func(m):
		if m.kind!="rack":return false
		var plan:=Cooking.simulate(s,m,"")
		return not plan.is_empty() and plan.hand==plate)
	return _say("煎肉时一人取净盘，另一人切芝士。",[],localized) if rack else ""


# Sushi combines the actual plate with nori and a ready rice pot. The
# shared hand plan decides whether the next step is possible.
static func _sushi_advice(s:Dictionary,localized:bool)->String:
	var fish_plate:=Menu.key(I.FISH_PLATE)
	var fish_nori:=Menu.key(I.FISH_NORI)
	var fish_rice:=Menu.key(I.FISH_RICE)
	var roll:=Menu.key(I.FISH_ROLL)
	var heating:bool=s.stations.any(func(m):
		return m.kind=="stove" and _active_station(m) and Menu.item_id(m.item)==I.POT_RAW and Cooking.processing(s,m)>0.0)
	for hand in s.hands:
		if hand not in [fish_plate,fish_nori,fish_rice]:continue
		for m in s.stations:
			if not _active_station(m) and m.kind not in Menu.sources:continue
			var plan:=Cooking.simulate(s,m,hand)
			if plan.is_empty():continue
			if plan.hand==roll or plan.item==roll:
				return _say("将海苔加入鱼肉米饭盘。" if m.kind=="nori" else "米饭已熟，将鱼肉海苔盘与米饭组合。",[],localized)
			if hand==fish_plate and m.kind=="nori" and plan.hand==fish_nori:
				return _say("鱼肉已装盘，先取海苔，再加熟米饭。",[],localized)
		if hand==fish_nori and heating:
			return _say("米饭正在煮，保留鱼肉海苔盘，熟后组合。",[],localized)
	if heating and s.hands.has(""):
		var fish:=Menu.key(I.FISH)
		var cut:=Menu.key(I.CUT_FISH)
		if not s.hands.has(fish) and not s.hands.has(cut) and not s.hands.has(fish_plate) and not s.stations.any(func(m):return m.item in [fish,cut,fish_plate,fish_nori,fish_rice]):
			var source:bool=s.stations.any(func(m):
				if m.kind!="catch":return false
				var plan:=Cooking.simulate(s,m,"")
				return not plan.is_empty() and plan.hand==fish)
			var board:bool=s.stations.any(func(m):return m.kind=="board" and m.item=="" and not Cooking.simulate(s,m,fish).is_empty())
			if source and board:
				return _say("煮饭时切鱼装盘。" if s.players==1 else "一人煮饭，另一人切鱼装盘。",[],localized)
	return ""


# Oven advice is derived from the canonical hand plans and actual waiting
# orders. The two ovens can be used in either order; no fixed player/oven
# association, no second pizza or heating implementation.
static func _pizza_advice(s:Dictionary,orders:Dictionary,localized:bool)->String:
	var empty:bool=s.hands.has("")
	var plate:=Menu.key(I.PLATE)
	var burnt:=Menu.key(I.BURNT_TRAY)
	# Prefer any actual finished order over an oven currently heating.
	for m in s.stations:
		if m.kind!="oven" or not _active_station(m):continue
		var served:=Cooking.simulate(s,m,plate)
		if served.is_empty() or not orders.has(served.hand):continue
		if s.hands.has(plate):
			return _say("披萨已熟，用净盘取出。",[],localized)
		if empty and s.stations.any(func(st):
			if st.kind!="rack":return false
			var plan:=Cooking.simulate(s,st,"")
			return not plan.is_empty() and plan.hand==plate):
			return _say("披萨已熟，先取净盘再装盘。",[],localized)
	for m in s.stations:
		if m.kind=="oven" and _active_station(m) and m.item==burnt and empty:
			var recovery:=Cooking.simulate(s,m,"")
			if not recovery.is_empty() and recovery.hand==Menu.key(I.TRAY_0):
				return _say("披萨烧焦，取回空烤盘重新制作。",[],localized)
	for hand in s.hands:
		if Menu.item_id(hand) in Menu.State.TRAYS:
			for oven in s.stations:
				if oven.kind!="oven" or not _active_station(oven):continue
				var plan:=Cooking.simulate(s,oven,hand)
				if not plan.is_empty() and plan.hand=="" and plan.item==hand:
					return _say("配料齐全，放入空烤箱。",[],localized)
	var baking:bool=s.stations.any(func(m):
		return m.kind=="oven" and _active_station(m) and Cooking.processing(s,m)>0.0)
	if baking and empty:
		if s.guests.any(func(g):return g.state=="order"):
			return _say("烤制时先接下一单，留意烤箱。" if s.players==1 else "一人留意烤箱，另一人先接单。",[],localized)
		if s.stock>0 and not s.hands.has(plate):
			return _say("披萨正在烤制，先准备净盘。",[],localized)
	return ""


# The two hot fixtures and the pass use the actual shared hand plans.
# Support either assembly order, not a second list of pasta recipes.
static func _pasta_advice(s:Dictionary,orders:Dictionary,localized:bool)->String:
	var plate:=Menu.key(I.PLATE)
	var pasta:=Menu.key(I.PASTA_DISH)
	var sauces:=[Menu.key(I.SAUCE_DISH),Menu.key(I.BEEF_DISH),Menu.key(I.SAUTEED_MUSHROOM_DISH)]
	var boiling:bool=false
	var frying:bool=false
	for hand in s.hands:
		if Menu.item_id(hand) not in Menu.State.BURNT:continue
		if s.stations.any(func(m):return m.kind=="trash" and not Cooking.simulate(s,m,hand).is_empty()):
			return _say("丢弃烧焦食物，重新制作。",[],localized)
	for hand in s.hands:
		if Menu.item_id(hand) not in [I.SKILLET,I.POT]:continue
		for m in s.stations:
			if m.kind not in ["stove","grill"] or not _active_station(m):continue
			var plan:=Cooking.simulate(s,m,hand)
			if not plan.is_empty() and plan.hand=="" and plan.item==hand:return _say("将空锅放回加热设备。",[],localized)
	for hand in s.hands:
		if hand!=pasta and hand not in sauces:continue
		for m in s.stations:
			if not _active_station(m):continue
			var plan:=Cooking.simulate(s,m,hand)
			if not plan.is_empty() and (orders.has(plan.hand) or orders.has(plan.item)):
				return _say("意面已熟，加入热配料。" if hand==pasta else "配料已熟，加入煮好的意面。",[],localized)
	for m in s.stations:
		if not _active_station(m):continue
		if m.kind=="stove" and Menu.item_id(m.item)==I.PASTA_RAW:boiling=true
		if m.kind=="grill" and Cooking.processing(s,m)>0:
			var predicted:Dictionary=m.duplicate()
			predicted.item=Menu.key(Menu.State.FRYING.get(Menu.item_id(m.item),Menu.item_id(m.item)))
			var finish:=Cooking.simulate(s,predicted,pasta)
			if not finish.is_empty() and orders.has(finish.hand):frying=true
		if m.kind=="stove" and m.item==Menu.key(I.PASTA_READY) and s.hands.has(plate):
			var plan:=Cooking.simulate(s,m,plate)
			if not plan.is_empty() and plan.hand==pasta:return _say("意面已熟，用净盘取出。",[],localized)
	if s.hands.has(""):
		for pass_station in s.stations:
			if pass_station.kind!="counter" or not _active_station(pass_station) or pass_station.item not in [pasta]+sauces:continue
			var take:=Cooking.simulate(s,pass_station,"")
			if take.is_empty():continue
			for dest in s.stations:
				if dest==pass_station or not _active_station(dest):continue
				var plan:=Cooking.simulate(s,dest,take.hand)
				if not plan.is_empty() and (orders.has(plan.hand) or orders.has(plan.item)):
					return _say("取交接桌上的意面盘，加入熟配料。" if take.hand==pasta else "取交接桌上的配料盘，加入熟意面。",[],localized)
		for m in s.stations:
			if m.kind not in ["stove","grill"] or not _active_station(m) or Menu.item_id(m.item) not in Menu.State.BURNT:continue
			if not Cooking.simulate(s,m,"").is_empty():return _say("取出烧焦食物，清理后重做。",[],localized)
	if s.hands.has(pasta) and frying:return _say("保留意面盘，配料熟后组合。",[],localized)
	if s.hands.any(func(h):return h in sauces) and boiling:return _say("意面正在煮，保留配料盘。",[],localized)
	if boiling and frying and s.hands.has("") and s.stock>0 and not s.hands.has(plate):
		return _say("意面和配料同时加热，先取净盘。",[],localized)
	if boiling and not frying and s.hands.has(""):
		var board:bool=s.stations.any(func(m):return m.kind=="board" and m.item=="" and not m.get("fire",false))
		var source:bool=false
		for key in orders:
			var relevant:=_relevant(Menu.item_id(key))
			for m in s.stations:
				if m.kind not in Menu.sources:continue
				var take:=Cooking.simulate(s,m,"")
				if not take.is_empty() and relevant.has(Menu.item_id(take.hand)) and Menu.item_id(take.hand)!=I.PASTA:
					source=true;break
		if source and board:return _say("煮意面时切配料炒制。" if s.players==1 else "一人煮意面，另一人切配料炒制。",[],localized)
	return ""


# Bao work requires holding Work, proofing is automatic, and a wrapper
# alone is not a completed bun. Use the canonical hand planner to distinguish
# these states, including the raw pork bun whose item ID stays the same when
# shaping finishes.
static func _bao_advice(s:Dictionary,waiting:Array,localized:bool)->String:
	var empty:bool=s.hands.has("")
	var steam:Dictionary={}
	var form:Dictionary={}
	var pork_order:bool=waiting.any(func(g):return Menu.item_id(g.dish)==I.PORK_BAO_DISH)
	var first_pork:bool=not waiting.is_empty() and Menu.item_id(waiting[0].dish)==I.PORK_BAO_DISH
	for m in s.stations:
		if not _active_station(m):continue
		if m.kind=="steam":steam=m
		if m.kind=="bao_form":form=m
	if s.hands.has(Menu.key(I.BAO_BURNT)):
		return _say("将烧焦面点丢进垃圾桶，再重新制作。",[],localized)
	if not steam.is_empty():
		if Menu.item_id(steam.item)==I.BAO_BURNT and empty:
			var discard:=Cooking.simulate(s,steam,"")
			if not discard.is_empty():
				return _say("蒸笼面点烧焦了，空手取走丢弃。",[],localized)
		if s.hands.has("plate"):
			var plated:=Cooking.simulate(s,steam,"plate")
			if not plated.is_empty() and waiting.any(func(g):return g.dish==plated.hand):
				return _say("手持净盘，面向蒸笼装盘。",[],localized)
		if Menu.item_id(steam.item) in Menu.State.BAO_HOT and empty and s.stock>0:
			var plated:=Cooking.simulate(s,steam,"plate")
			if not plated.is_empty() and waiting.any(func(g):return g.dish==plated.hand):
				return _say("面点已蒸熟，取净盘装盘。",[],localized)
	if waiting.is_empty():return ""
	# Prefer a valid action for what the cooks already hold. Staged pork
	# filling also tells us that the current dough is intended for a bao.
	var filling_started:bool=s.hands.has(Menu.key(I.CUT_PORK)) or s.stations.any(func(m):return m.item==Menu.key(I.CUT_PORK))
	var wants_pork:=first_pork or (pork_order and filling_started)
	for key in s.hands:
		if key=="":continue
		var held:=Menu.item_id(key)
		var kind:=""
		var tip:=""
		match held:
			I.FLOUR:
				kind="bao_mix";tip="面粉放和面台，空手长按交互键。"
			I.BAO_KNEADED:
				kind="bao_proof";tip="将面团放发酵台，发酵会自动完成。"
			I.BAO_PROOFED:
				kind="bao_roll" if wants_pork else "bao_form"
				tip="发酵面团放擀皮台，长按交互键擀皮。" if wants_pork else "发酵面团放成形台，长按交互键做馒头。"
			I.BAO_WRAPPER:
				kind="bao_form";tip="将擀好的皮放成形台，再加入切好的肉。"
			I.PORK:
				kind="board";tip="猪肉放砧板，长按交互键切肉。"
			I.CUT_PORK:
				kind="bao_form";tip="将切好的肉加入成形台上的面皮。"
			I.RAW_MANTOU,I.RAW_PORK_BAO:
				kind="steam";tip="将成形面点放蒸笼加热。"
		if kind!="":
			for dest in s.stations:
				if dest.kind!=kind or not _active_station(dest):continue
				var place:=Cooking.simulate(s,dest,key)
				if not place.is_empty() and place.hand!=key:
					return _say(tip,[],localized)
	if s.hands.has(Menu.key(I.CUT_PORK)) and _can_stage(s,Menu.key(I.CUT_PORK)):
		return _say("切肉先放空桌，面皮做好再包馅。",[],localized)
	# Ready cooked/formed products are collected before starting new dough.
	if empty:
		for m in s.stations:
			if m.kind not in ["bao_form","counter"] or not _active_station(m):continue
			if Menu.item_id(m.item) not in Menu.State.BAO_RAW:continue
			var take:=Cooking.simulate(s,m,"")
			if not take.is_empty() and not steam.is_empty() and not Cooking.simulate(s,steam,take.hand).is_empty():
				return _say("成形已完成，取走面点放入蒸笼。",[],localized)
		if not form.is_empty() and Menu.item_id(form.item)==I.BAO_WRAPPER and pork_order:
			for m in s.stations:
				if m.kind not in ["counter","board"] or Menu.item_id(m.item)!=I.CUT_PORK:continue
				var filling:=Cooking.simulate(s,m,"")
				if not filling.is_empty() and not Cooking.simulate(s,form,filling.hand).is_empty():
					return _say("取交接台或砧板上的切肉，加入面皮。",[],localized)
			if s.hands.has(Menu.key(I.CUT_PORK)):
				return _say("将切好的肉加入成形台上的面皮。",[],localized)
		for m in s.stations:
			if not _active_station(m):continue
			if m.kind=="bao_form" and Cooking.work(s,m):
				if Cooking.processing(s,m)>0:
					return _say("面点还未完成成形，空手长按交互键。",[],localized)
			if m.kind=="bao_roll" and Menu.item_id(m.item)==I.BAO_WRAPPER:
				var take:=Cooking.simulate(s,m,"")
				if not take.is_empty() and not form.is_empty() and not Cooking.simulate(s,form,take.hand).is_empty():
					return _say("擀皮完成，取面皮放成形台。",[],localized)
			if m.kind=="bao_proof" and Menu.item_id(m.item)==I.BAO_PROOFED:
				var take:=Cooking.simulate(s,m,"")
				var next_kind:="bao_roll" if wants_pork else "bao_form"
				for dest in s.stations:
					if dest.kind==next_kind and _active_station(dest) and not take.is_empty() and not Cooking.simulate(s,dest,take.hand).is_empty():
						return _say("发酵完成，取面团去擀皮台。" if wants_pork else "发酵完成，取面团去成形台。",[],localized)
			if m.kind=="bao_mix" and Menu.item_id(m.item)==I.BAO_KNEADED:
				var take:=Cooking.simulate(s,m,"")
				for dest in s.stations:
					if dest.kind=="bao_proof" and _active_station(dest) and not take.is_empty() and not Cooking.simulate(s,dest,take.hand).is_empty():
						return _say("和面完成，取面团放发酵台。",[],localized)
			if m.kind=="bao_mix" and Cooking.work(s,m):
				return _say("空手长按交互键和面。",[],localized)
			if m.kind=="bao_roll" and Cooking.work(s,m):
				return _say("空手长按交互键擀皮。",[],localized)
		if not steam.is_empty() and Cooking.processing(s,steam)>0.0:
			if s.stock>0 and not s.hands.has("plate"):
				return _say("蒸制中，先取净盘准备出笼。",[],localized)
			return _say("蒸制中，留意进度避免烧焦。",[],localized)
		if s.stations.any(func(m):return m.kind=="bao_proof" and Menu.item_id(m.item)==I.BAO_KNEADED):
			if pork_order and not filling_started and not s.hands.has(Menu.key(I.PORK)) and s.stations.any(func(m):return m.kind=="board" and m.item==""):
				return _say("发酵时切猪肉，完成后放交接台。" if s.players==1 else "面团正发酵，另一位切肉放交接台。",[],localized)
			return _say("面团发酵中，可先点餐或洗盘。",[],localized)
		if not form.is_empty() and Menu.item_id(form.item)==I.BAO_WRAPPER and pork_order:
			return _say("面皮已就绪，先切猪肉填馅。",[],localized)
		if s.stations.any(func(m):return m.kind=="bao_mix" and m.item==""):
			return _say("取面粉放和面台，长按交互键。",[],localized)
	return ""


static func _suggest(s: Dictionary, localized: bool) -> String:
	if s.phase == "prep":
		if s.moving.any(func(id):return id >= 0):
			if s.chapter==1 and s.day==1 and not s.get("tutorial_placed",false) and s.moving.any(func(id):return id>=0 and s.stations[id].kind=="decor"):
				return _say("面向标记或其他空地，按拿放。",[],localized)
			return _say("面向空地按拿放，按旋转调整方向。",[],localized)
		if s.chapter==2 and s.day==1 and s.players==1:
			return _say("先点餐，再切生菜装盘上菜。开始营业。",[],localized)
		if s.chapter==3 and s.day==1 and s.players==1:
			return _say("切土豆放炸锅，加热时取净盘。开始营业。",[],localized)
		if s.chapter==4 and s.day==2 and s.players==1:
			return _say("新增芝士汉堡，煎肉时切芝士放空桌。开始营业。",[],localized)
		if s.chapter==5 and s.day==2 and s.players==1:
			return _say("新增鱼肉寿司，先煮饭再切鱼，装盘加海苔。开始营业。",[],localized)
		if s.chapter==6 and s.players==1:
			var tips:=["选靠近客人的备料区，烤制时准备净盘。开始营业。",
				"新增香肠披萨，从中间取食材。开始营业。",
				"新增鸡肉披萨与外带，烤制时先接下一单。",
				"家庭客一起上菜，及时收盘和清洗。",
				"高峰日有预约、家庭、外带，留意订单和净盘。"]
			return _say(tips[clampi(s.day-1,0,tips.size()-1)],[],localized)
		if s.chapter==7 and s.players==1:
			var tips:=["先煮意面，同时切番茄炒制。开始营业。",
				"新增牛肉意面，先煮面，再炒牛肉。",
				"新增蘑菇意面，留意锅和净盘。",
				"混合三道意面，及时出餐和洗盘。"]
			return _say(tips[clampi(s.day-1,0,tips.size()-1)],[],localized)
		if s.chapter==8 and s.players==1 and s.day==3:
			return _say("发酵时切肉，蒸制时先取净盘。开始营业。",[],localized)
		var daily_hint := prep_hint(s.chapter,s.day,s.get("tutorial_placed",false))
		if not daily_hint.is_empty():return _say(daily_hint,[],localized)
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
	var recovering_held:bool=(s.chapter==7 and s.hands.any(func(h):return Menu.item_id(h) in Menu.State.BURNT or Menu.item_id(h) in [I.SKILLET,I.POT])) or (s.chapter==8 and s.hands.has(Menu.key(I.BAO_BURNT)))
	if "dirty" in s.hands or (dirty and not recovering_held and (waiting.is_empty() or s.stock <= 1)):
		return _say("收走脏盘放水槽，长按交互键清洗。",[],localized)
	if s.chapter==6:
		var pizza:=_pizza_advice(s,orders,localized)
		if not pizza.is_empty():return pizza
	if s.chapter==7:
		var pasta:=_pasta_advice(s,orders,localized)
		if not pasta.is_empty():return pasta
	if s.chapter==8:
		var bao:=_bao_advice(s,waiting,localized)
		if not bao.is_empty():return bao
	if waiting.is_empty():
		return _say("客人入座后，面向餐桌按拿放点餐。",[],localized)
	var dish := Menu.item_id(waiting[0].dish)
	if s.chapter==2 and dish==I.TOMATO_SALAD_DISH:
		var assembly := _salad_assembly(s,localized)
		if not assembly.is_empty():return assembly
	if s.chapter==4 and dish==I.CHEESEBURGER_DISH:
		var assembly:=_burger_assembly(s,localized)
		if not assembly.is_empty():return assembly
	if s.chapter==5 and dish==I.FISH_ROLL:
		var sushi:=_sushi_advice(s,localized)
		if not sushi.is_empty():return sushi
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
				"chop": return _say("将食材放到砧板，长按交互键切菜。",[],localized)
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
					return _say("先将手中物品放到空桌，空手长按交互键。",[],localized)
				return _say("对着砧板长按交互键切菜。",[],localized)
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
				return _say("取%s放砧板，长按交互键。",[_name(step.out)],localized)
			return _say("取%s，按菜谱准备。",[_name(step.out)],localized)
	if s.stock <= 0: return _say("先清洗脏盘，再装盘。",[],localized)
	return _say("取所需配料，按菜谱组合装盘。",[],localized)


static func service_step(s:Dictionary)->Dictionary:
	var opening:=Opening.step(s)
	if not opening.is_empty():return opening
	var fresh:=FreshSalad.step(s)
	if not fresh.is_empty():return fresh
	var fry:=FryLesson.step(s)
	if not fry.is_empty():return fry
	var burger:=BurgerLesson.step(s)
	if not burger.is_empty():return burger
	var sushi:=SushiLesson.step(s)
	if not sushi.is_empty():return sushi
	var pizza:=PizzaLesson.step(s)
	if not pizza.is_empty():return pizza
	var pasta:=PastaLesson.step(s)
	if not pasta.is_empty():return pasta
	var bao:=BaoLesson.step(s)
	if not bao.is_empty():return bao
	var seafood:=SeafoodLesson.step(s)
	return WrapLesson.step(s) if seafood.is_empty() else seafood


static func hint(s: Dictionary, localized := false) -> String:
	var decision:=service_step(s)
	if not decision.is_empty():return _say(decision.message,decision.get("args",[]),localized)
	# Most teaching recipes have item-based processing states. Timer
	# animation and guest countdown don't require a new advice calculation,
	# except the completed Bao form timer, which retains the raw item ID.
	var key := [s.phase,s.chapter,s.family,s.day,s.players,s.stock,s.get("tutorial_placed",false),s.moving.duplicate(),s.hands.duplicate(),localized,TranslationServer.get_locale()]
	for m in s.stations:
		key.append([m.kind,m.item,m.units,m.get("fire",false),m.get("pickup",false),s.chapter==8 and m.kind=="bao_form" and m.time>=Menu.State.BAO_FORM_TIME])
	for g in s.guests:
		key.append([g.state,g.dish])
	if key != _hint_key:
		_hint_key = key
		_hint_value = _suggest(s,localized)
	return _hint_value
