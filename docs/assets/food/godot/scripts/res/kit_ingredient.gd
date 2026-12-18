extends Resource
class_name KitIngredient
## 食材：四态模型链 + 处理属性。
##
## 数据源 projects/food/src/food_index.json（items[]），
## 由 projects/food/scripts/gen_res.py 生成 resources/ingredients/*.tres，**不要手改生成物**。
## 换模型只改 states 里的资产 id（**名词**），不改引擎代码。
## 本类不含任何路径：取名词用 model_name()，要加载走 KitModels。

@export var id: String = ""
@export var cn: String = ""
@export var en: String = ""
@export var sub: String = ""
## 九族之一：BULB / SWEEP / LEAF / SHEET / CHUNK / GRAIN / BOTTLE / COMPOUND / DOUGH
@export var family: String = ""
@export var cookable: bool = false
@export var heavy: bool = false
## 状态 → 资产 id，例如 {"RAW": "F_LEAF_LETTUCE_RAW", "CUT": "..."}
@export var states: Dictionary = {}


func asset_id(state: String = "RAW") -> String:
	return str(states.get(state, "%s_%s" % [id, state]))


## 该状态的模型名词（资产 id）。资源库只存名词，不存路径。
func model_name(state: String = "RAW") -> String:
	return asset_id(state)


## 该状态的模型。模型未就位（KitModels.DIR 为空）时返回 null。
func model(state: String = "RAW") -> PackedScene:
	return KitModels.load_scene(asset_id(state))


func has_model(state: String = "RAW") -> bool:
	return KitModels.has(asset_id(state))


func has_state(state: String) -> bool:
	return states.has(state)
