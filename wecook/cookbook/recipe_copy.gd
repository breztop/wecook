extends RefCounted
## Read-only presentation text. The canonical assembly graph stays in kitchen rules.
const F := preload("res://kitchen/rules/kitchen_food_catalog.gd")
const DESCRIPTIONS := preload("res://cookbook/data/recipe_descriptions.json")
const STRINGS := preload("res://cookbook/data/display_strings.json")

static func chinese() -> bool:
	return TranslationServer.get_locale().begins_with("zh")

static func text(en: String, zh: String) -> String:
	return zh if chinese() else en

static func action(verb: String) -> String:
	return STRINGS.data.zh_CN.actions.get(verb,verb) if chinese() else verb

static func group(value: String) -> String:
	return STRINGS.data.zh_CN.categories.get(value,value) if chinese() else value

static func food(id: int, fallback: String) -> String:
	return STRINGS.data.zh_CN.food_names.get(str(F.Item.find_key(id)),fallback) if chinese() else fallback

static func method(item: int) -> String:
	var row: Dictionary=DESCRIPTIONS.data.get(str(F.Item.find_key(item)),{})
	var language: String="zh_CN" if chinese() else "en"
	return row.get(language,row.get("en",text("Prepare the ingredients, process and assemble on a plate.","准备食材，依次处理后组合装盘。")))

# Chinese sort keys are generated from the pinyin collation, not item IDs.
# Other locales use their displayed names, with a stable lexical fallback.
static func name_less(a:String,b:String) -> bool:
	var keys:Dictionary=STRINGS.data.zh_CN.get("sort_keys",{})
	var ka:String=keys.get(a,a) if chinese() else a
	var kb:String=keys.get(b,b) if chinese() else b
	var order:=ka.nocasecmp_to(kb)
	return a.naturalnocasecmp_to(b)<0 if order==0 else order<0


static func name_initial(value:String) -> String:
	var initials:Dictionary=STRINGS.data.zh_CN.get("initials",{})
	return initials.get(value,value.left(1).to_upper()) if chinese() else value.left(1).to_upper()
