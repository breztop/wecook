# Overcooked 复刻 · 工程资源包（纯文本，不含任何素材文件）

> wecook 已合并原交付包。139 关的主题与菜品统一从[关卡映射](../../../../wecook/assets/scenes/themes/reference.json)读取。以下目录说明保留上游工程背景，当前路径见[素材概览](../../README.md)。

> 这是一个**完整的 Godot 4.7 工程**：299 个资源、226 条菜名枚举、2 个场景、14 个脚本、
> 口径数据、文档全部就位。**唯一缺的是素材文件本身**——因为包内不装 GLB。
>
> 资源只引用「模型名词」（资产 id）。名词到文件的映射集中在
> `godot/scripts/res/kit_models.gd` 的**一行常量 `DIR`** 上。你把素材放好、改这一行，
> 整个资源库就通了，`resources/` 里一个文件都不需要改。融合时按你的目录结构再定。

## 一、包里有什么

```
food_project/
  START_HERE.md          本文件
  docs/                  13 份文档（口径、模块、菜品、资源库、菜名对照表）
  src/gen_res.py         资源库生成器（改口径后重跑，重建 299 个 .tres）
  data/food_index.json   唯一真源：配方 / 变体 / 工序 / 关卡
  data/meta/             components / catalog / layouts / first_kitchen
  godot/                 Godot 4.7 工程，可直接打开
    project.godot
    scenes/level_kit.tscn        资源库装配场景（默认入口）
    scenes/first_kitchen.tscn    资产接入场景（素材就位后才有内容）
    scripts/                     14 个 .gd，含资源类与生成的 KitDish 枚举
      res/kit_models.gd          ← 素材目录只有这里一个常量
      res/kit_dish.gd            ← 226 条菜名枚举（生成物）
    resources/                   299 个 .tres
      ingredients/  69    recipes/  32（内嵌 144 变体）    processes/ 12
      cookware/     26    themes/   21                   levels/    139
    assets/meta/                 工程侧口径 json
```

**没有的东西**：GLB、`.blend`、贴图、`.godot/` 缓存、`.import`。包里 354 个文件全是文本，
2.9 MB。

## 二、缺的那一样东西：素材路径

| 层 | 存什么 | 谁负责 |
| --- | --- | --- |
| `.tres` 资源 | 名词，例如 `F_TOMATO_CUT`、`K_STOVE` | 已生成，不用改 |
| `kit_dish.gd` 枚举 | 名词，例如 `D_BURGER_CHEESEBURGER` | 已生成，不用改 |
| `kit_models.gd` | **唯一**的素材目录常量 `DIR`（现在是空） | **你，一行** |

原来是 `res://assets/models/%s.glb` 硬编码在 5 个地方，换目录要全量重写资源；
现在资源里一个路径都没有。核一下就知道：

```sh
grep -r "assets/models" godot/resources     # 空
grep -r "\.glb" godot/resources             # 空
```

## 三、接素材：两步

**1. 把素材放到任意目录**，文件名 = 模型名词 + `.glb`。

名词规则：大写字母开头，只含 `A–Z / 0–9 / _`。例如
`F_TOMATO_CUT.glb`、`K_STOVE.glb`、`S_CITY_STREET_FOOD.glb`、
`D_BURGER_CHEESEBURGER.glb`。前缀本身就带类别（`F_` 食材 / `K_` 厨具 /
`D_` 菜品 / `S_` 主题 / `M_` 机关 / `T_ W_ C_ P_` 场景组件 / `FU_` 家具）。

**2. 指过去**——改常量，或启动时给参数（两者等价，改常量是长期方案）：

```gdscript
# godot/scripts/res/kit_models.gd
const DIR := ""          # → "res://assets/models" 或你实际的目录
```

```sh
GD --path godot -- --models=res://你的目录
```

没接素材时资源库照常加载、枚举照常可查、菜谱照常解配料链；只是
`model()` / `dish_model()` 返回 `null`，场景不摆几何。调用侧这样写就不会炸：

```gdscript
if theme.has_model():
    add_child(theme.model().instantiate())
```

## 四、资源库怎么用

```gdscript
# 关卡：只给规则，不含布局（布局在 tscn 里手搓）
var lv: KitLevel = load("res://resources/levels/LV_W6_6_4.tres")
var theme: KitTheme = load(lv.theme_path())            # 21 套整块 5×5 场景

# 订单菜品：枚举 + 落盘用字符串
for raw in lv.dishes:
    var d := KitDish.from_key(String(raw))             # -1 = 不在枚举里
    var key := KitDish.key(d)                          # "D_BURGER_CHEESEBURGER"
    var v := KitDish.variant(d)                        # 无配方时 null，用 has_recipe 先判

# 配料链：菜谱只说「要什么」，模型在食材上
for ing in v.ingredient_ids:
    var k: KitIngredient = load("res://resources/ingredients/%s.tres" % ing)
    var name := k.model_name("CUT")                    # "F_TOMATO_CUT"，只有名词
    var ps := k.model("CUT")                           # 素材就位前是 null

# 厨具：接哪道工序、能装几件、占几格
var cw: KitCookware = load("res://resources/cookware/K_STOVE.tres")
cw.can_do("FRY")
```

`KitDish` 共 226 条，三片范围别混：

| 片 | 条数 | `variant()` | 说明 |
| --- | ---: | --- | --- |
| 配方 | 91 | 解得出 | 关卡订单 + 完整配料链 |
| 仅资产 | 82 | `null` | 有模型没配方口径，`has_recipe()` 先判 |
| 拼装 | 53 | 解得出、无独立模型 | 靠配料组合摆盘 |

## 五、改口径 → 重建

```sh
python3 src/gen_res.py        # 只要 python3，无第三方依赖
```

重跑只覆盖它自己写过的文件：删除动作严格按
`godot/resources/.gen_res_manifest.json` 执行，**清单外的手写文件一律不碰**。

## 六、边界

- **不含素材**：这是本包的设定，不是遗漏。
- **不含关卡布局**：`KitLevel` 只有规则（主题、菜品、新菜数），布局在 tscn 里手搓。
- **不含机关动效**：`M_*` 只到几何口径，位移与往复留给引擎侧。
