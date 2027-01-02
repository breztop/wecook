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
const EXTRA_NAMES = ["Pasta Bistro","Steamed Bun Courtyard","Harbour Seafood Counter","Market Wrap Bar","Twin Fry Café","Harbour Soup & Grill"]
const NAMES = BASE_NAMES + EXTRA_NAMES
const LESSONS = ["Place furniture · Chop and plate","Two ingredients · Plate assembly","Fry and watch the heat","Cook beef · Assemble burgers","Boil rice · Roll sushi","Five-day pizza service · Coordinate kitchen and tables","Boil pasta · Three sauces · Share the pass","Knead and proof · Fill buns · Steam and serve","Rinse seafood · Two steamers · Share the pass","Boil rice · Fry fillings · Assemble wraps","Two fryers · Fries and nuggets · Combo plates","Rinse clams · Soup pot · Seafood grill"]
const FAMILY = [2,2,8,0,5,3,7,10,4,1,8,4]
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
	[I.BEEF_WRAP_DISH,I.MUSHROOM_WRAP_DISH,I.CHICKEN_WRAP_DISH],
	[I.FRIES_DISH,I.NUGGETS_DISH,I.COMBO_DISH],
	[I.CLAM_SOUP_DISH,I.GARLIC_SCALLOPS_DISH,I.GRILLED_SQUID_DISH]
]
const CUSTOMERS = [[2,2,2],[3,3,4],[3,4,4],[4,4,5],[4,5,6],[4,5,6,8,10],[4,5,6,7],[3,4,5,6],[4,5,5,6],[4,5,6,6],[5,6,7,8],[4,5,6,7]]
const INTERVAL = [30.0,28.0,28.0,26.0,25.0,24.0,27.0,52.0,42.0,44.0,20.0,30.0]
const PATIENCE = [150.0,145.0,150.0,155.0,165.0,175.0,165.0,200.0,185.0,190.0,165.0,190.0]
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
		]},
	11: {"menu":[1,2,3,3],"interval":[19.0,17.0,15.0,13.0],"solo_interval":[37.0,40.0,43.0,42.0],"patience":[180.0,180.0,175.0,170.0],
		"show_before_decor":true,"prep":[
			"双炸锅分开油炸土豆，高峰时及时装盘。开始营业。",
			"新增鸡块，切鸡肉后放另一座炸锅。",
			"新增双拼，把薯条和鸡块组合到同一盘。",
			"高峰日三种炸物混合点餐，及时洗盘。"
		]},
	12: {"menu":[1,2,3,3],"interval":[34.0,31.0,28.0,25.0],"solo_interval":[48.0,45.0,44.0,42.0],"patience":[190.0,185.0,180.0,175.0],
		"show_before_decor":true,"prep":[
			"清洗蛤蜊后放入汤锅，准备净盘。开始营业。",
			"新增蒜蓉扇贝，汤锅和烤炉可同时使用。",
			"新增烤鱿鱼，先切配再烤。",
			"三种海鲜混合点餐，及时出餐和洗盘。"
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
				return "rinse" if edge.verb == "Rinse" else "chop" if edge.verb == "Chop" else "heat"
	return ""


# This lesson introduces multi-component assembly. Recommend a real
# available counter and shared assembly action, not a parallel recipe.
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
				"chop": return _say("将食材放到砧板，长按交互键切菜。",[],localized)
				"rinse": return _say("将食材放到清洗台，长按交互键清洗。",[],localized)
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
			if edge.verb == "Rinse": return _say("对着清洗台长按交互键清洗。",[],localized)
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


const LessonProviders := [Opening,FreshSalad,FryLesson,BurgerLesson,SushiLesson,PizzaLesson,PastaLesson,BaoLesson,SeafoodLesson,WrapLesson]

static func service_step(s:Dictionary)->Dictionary:
	if s.mode!="quick" or s.chapter<1 or s.chapter>LessonProviders.size():return {}
	return LessonProviders[s.chapter-1].step(s)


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
