extends Resource
class_name KitRecipe
## 菜谱：要什么料、走哪道工序、装什么容器、出哪几道菜。
##
## 数据源 projects/food/src/food_index.json（recipes[] 32 组 + variants[] 144 条），
## 由 gen_res.py 生成 resources/recipes/*.tres，变体内嵌为 sub_resource。
##
## 配方与模型分离：这里只说「需要 F_TOMATO」，长什么样、四态怎么换由 KitIngredient 管。
## 新增一道菜 = 加一个 variant，不改代码。
##
## 别用 variants[i] 下标取菜（会随重生成错位），用 KitDish.variant(...)：
##     var v := KitDish.variant(KitDish.Dish.saladLettuceTomatoSalad)
## 或本资源的 variant_of("D_...") / variant_by_no(3)。

@export var id: String = ""
@export var no: int = 0
## 配方组中文名，例如 "沙拉"
@export var group: String = ""
@export var en: String = ""
@export var src: String = ""
## P0 核心 / P1 …
@export var pri: String = ""
## 口径可信度：高 / 中 / 低
@export var confidence: String = ""
## 首次出现关卡
@export var first: String = ""
## 必需配料（原文）
@export var must: String = ""
## 可选配料（原文）
@export var optional: String = ""
## 工序原文，例如 "切 → 装盘"
@export var steps: String = ""
## 解析出的工序 id（KitProcess.id，只有 12 道正牌工序）
@export var process_ids: PackedStringArray = PackedStringArray()
## 非标动作（铺料 / 加酱 / 组装 / 浸泡 / 串签），没有对应工序资源，单独留着
@export var extra_steps: PackedStringArray = PackedStringArray()
## 需要哪些工具/容器资产（K_* / M_*）
@export var tool_ids: PackedStringArray = PackedStringArray()
## 容器原文，例如 "盘子"
@export var container_cn: String = ""
## 容器资产（KitCookware.id），例如 K_PLATE
@export var container_id: String = ""
@export var note: String = ""
## 变体列表（KitRecipeVariant）
@export var variants: Array = []


func variant_count() -> int:
	return variants.size()


func variant_of(dish_id: String) -> KitRecipeVariant:
	for v in variants:
		if v is KitRecipeVariant and v.dish_id == dish_id:
			return v
	return null


## 拼装变体（没有独立 dish_id）按序号取，序号在 KitDish.ENTRIES 第 4 项
func variant_by_no(no: int) -> KitRecipeVariant:
	for v in variants:
		if v is KitRecipeVariant and v.no == no:
			return v
	return null


func dish_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for v in variants:
		if v is KitRecipeVariant and v.dish_id != "":
			out.append(v.dish_id)
	return out
