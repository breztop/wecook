extends Resource
class_name KitRecipeVariant
## 菜谱变体：同组配方的一种配料组合，对应一个成品菜资产。
##
## 144 条变体内嵌在 32 个 KitRecipe 里（作为 sub_resource），
## 不单独出 144 个文件 —— 变体是参数，不是新资源。

@export var no: int = 0
@export var cn: String = ""
@export var en: String = ""
## 成品菜资产 id，例如 D_SALAD_LETTUCE_TOMATO_SALAD
@export var dish_id: String = ""
## 需要的食材（KitIngredient.id，未处理状态）
@export var ingredient_ids: PackedStringArray = PackedStringArray()
@export var ingredient_cn: PackedStringArray = PackedStringArray()
## 组成描述，人话
@export var composition: String = ""
## 装配容器（KitCookware.id），例如 K_PLATE
@export var container_id: String = ""
@export var tools: String = ""
## 纯参数变体（换色/换料，不需要新模型）
@export var param_only: bool = false
## 需要新模型（当前库里没有，靠组合摆出来的标记）
@export var needs_new_model: bool = false
@export var src: String = ""
@export var confidence: String = ""


## 成品菜模型名词（= dish_id）。拼装变体没有独立模型，返回空。
func dish_model_name() -> String:
	return dish_id


func dish_model() -> PackedScene:
	if dish_id == "":
		return null
	return KitModels.load_scene(dish_id)


func has_dish_model() -> bool:
	return dish_id != "" and KitModels.has(dish_id)
