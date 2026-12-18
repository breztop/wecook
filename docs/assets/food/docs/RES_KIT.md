# 资源库 RES · 299 个 .tres（含 144 条菜谱变体内嵌）

由 `projects/food/scripts/gen_res.py` 从口径数据生成，**不要手改**。

产物全在 `projects/food/godot/`（Godot 工程，**不是交付物**）：
`pack_food.py` 的 `DOCS` 白名单不含本文件，资源本身也不进 `dist/`。

```bash
python3 projects/food/scripts/gen_res.py
```

重跑只覆盖清单里自己写过的文件：删除动作严格按
`godot/resources/.gen_res_manifest.json` 执行，**清单外的文件一律不碰**
（手写的 .tres 不会被删）。

| 资源 | 数量 | 目录 | 类 |
| --- | ---: | --- | --- |
| 食材 KitIngredient | 69 | `resources/ingredients/` | 四态模型链 |
| 菜谱 KitRecipe | 32 | `resources/recipes/` | 内嵌 144 条变体 |
| 工序 KitProcess | 12 | `resources/processes/` | 切/煮/煎/炸/烤/… |
| 厨具 KitCookware | 26 | `resources/cookware/` | 角色 + 容量 + 接的工序 |
| 主题 KitTheme | 21 | `resources/themes/` | 整块 5×5 场景 |
| 关卡 KitLevel | 139 | `resources/levels/` | 规则，**不含布局** |

全是 `res://resources/` 下的普通资源，直接 `preload` 已知路径；
按 id 拼路径只当兜底。

## 菜谱 → 食材 → 模型

配方只说「需要什么」，长什么样、四态怎么换是食材的事。
取某道菜别用下标 `variants[1]`（重生成会错位，也看不出是哪道菜），
用生成的枚举 `KitDish.Dish`（驼峰，144 个，按菜谱分组）：

```gdscript
var v: KitRecipeVariant = KitDish.variant(KitDish.Dish.saladLettuceTomatoSalad)
var recipe: KitRecipe = KitDish.recipe(KitDish.Dish.saladLettuceTomatoSalad)
var alt: KitRecipeVariant = KitDish.variant(KitDish.Dish.friedV36)   # 炸鱼（拼装变体）
for ing_id in v.ingredient_ids:
	var ing: KitIngredient = load("res://resources/ingredients/%s.tres" % ing_id)
	var name := ing.model_name("CUT")                       # "F_TOMATO_CUT"，只是名词
	var model := ing.model("CUT")                             # 模型未就位时返回 null
```

**枚举值只当句柄，绝不写进 .tres / 存档。** 要落盘就用字符串：

```gdscript
var key := KitDish.key(KitDish.Dish.burgerCheeseburger)   # "D_BURGER_CHEESEBURGER"
var d := KitDish.from_key("D_BURGER_CHEESEBURGER")       # 枚举；未知返回 -1
```

理由：枚举和镜像表 `ENTRIES` 由同一份数据同时生成，存成 int 的话换一版数据就静默
错位，且查不出来；字符串 id 稳定。完整对照表见 `docs/RES_DISHES.md`。

## 工序 → 厨具

```gdscript
var cw: KitCookware = preload("res://resources/cookware/K_CUTTING_BOARD.tres")
if cw.can_do("CHOP"):
	start_chopping(cw.capacity)
var p: KitProcess = preload("res://resources/processes/P_BOIL.tres")
hud.set_hint(p.tools)                              # 「汤锅 / Wok」
```

## 关卡 → 主题（布局不在这里）

```gdscript
var lv: KitLevel = preload("res://resources/levels/LV_W1_1_1.tres")
var theme_scene: PackedScene = load(lv.theme_path())
order_pool = lv.dishes                             # D_* 资产 id
# 布局在 tscn 里手搓；KitLevel 不含任何场景路径
```

## 已知假设

- 厨具 `capacity`：盘堆 6（first_kitchen.json 已验），锅碗 4，单件位 1；
  其余没有口径依据，改动只影响 `gen_res.py` 的 `COOKWARE` 表。
- 厨具 `accepts` 按厨具语义给的，`K_SINK` / `K_BIN` / `K_SERVING_COUNTER` 等
  没有对应的 12 道工序，留空。
- `steps` 里的非标动作（铺料 / 加酱 / 组装 / 浸泡 / 串签）没有工序资源，
  落在 `KitRecipe.extra_steps`，与 12 道正牌 `process_ids` 分开，不伪造 id。
- `KitCookware.cells` 是**小数格**（0.28～5.03），格点协议对厨具无效；
  只有整数格的模块（T_ / W_ / C_）吃格点。这也是布局必须手搓的原因之一。
- 关卡只到「规则」层：`theme_id` + `dishes` + `new_text`。
  订单节奏、时限、出餐判定、客人 AI 一律在引擎侧。

## 菜谱 id

共 32 组：

`R_BREAKFAST`、`R_BURGER`、`R_BURRITO`、`R_CAKE`、`R_CAKE_2`、`R_COMBO`、`R_CURRY`、`R_DESSERT`、`R_DONUT`、`R_FLOAT`、`R_FRIED`、`R_FRUIT`、`R_HOTDOG`、`R_HOTDRINK`、`R_HOTDRINK_2`、`R_HOTPOT`、`R_KEBAB`、`R_MILKSHAKE`、`R_PANCAKE`、`R_PASTA`、`R_PIE`、`R_PIZZA`、`R_ROAST`、`R_ROAST_2`、`R_SALAD`、`R_SALAD_2`、`R_SMORE`、`R_SOUP`、`R_STEAM`、`R_STEW`、`R_SUSHI`、`R_SUSHI_2`
