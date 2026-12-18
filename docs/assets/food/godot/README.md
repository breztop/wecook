# Overcooked 复刻 · Godot 工程（299 个资源 + 226 条菜名枚举 + 2 个场景）

> 能直接开的 Godot 4.7 工程。资源库、枚举、场景、脚本全都在，
> **素材（GLB）不在**：资源只引用模型名词，名词到文件的映射只有一处 ——
> `scripts/res/kit_models.gd` 的常量 `DIR`。
> 资源由 `projects/food/scripts/gen_res.py` 生成，**不要手改 `.tres` 和 `kit_dish.gd`**。

## 1. 工程结构

```
godot/
  project.godot
  scenes/
    first_kitchen.tscn   资产接入验收场：盘堆 / 锅三态 / 半成品 / 备料箱
    level_kit.tscn       资源库验收场：读一关 → 摆主题 → 列订单菜品
  scripts/
    first_kitchen.gd     镜头 / 交互 / 自检
    kitchen_builder.gd   按 first_kitchen.json 摆场
    plate_stack.gd       盘堆：容量、pitch、取放
    level_kit.gd         关卡装配 + 资源库自检
    res/                 资源类（手写）：KitDish 之外的 7 个
    res/kit_dish.gd      **生成物**：226 个枚举 + 同序镜像表
  assets/
    meta/                components / catalog / layouts / first_kitchen
    models/              **空**：素材由你后配，文件名 = 模型名词 + .glb
  resources/             299 个 .tres（生成物）
    ingredients/ 69   recipes/ 32（内嵌 144 变体）   processes/ 12
    cookware/ 26      themes/ 21                   levels/ 139
```

## 2. 怎么跑

```sh
GD=$HOME/Code/godot/4.7.2/Godot.app/Contents/MacOS/Godot
$GD --path .            # 打开编辑器，或 F5 直接跑
```

默认场景是 `level_kit`：读一关 → 取主题 → 把订单菜品按枚举解一遍。
素材没就位时它会打印「模型未就位」并跳过几何，其余照常跑通 —— 这是刻意设计，
不是报错。

**接素材**（唯一要改的地方）：

```gdscript
# scripts/res/kit_models.gd
const DIR := ""          # → "res://assets/models" 或你放素材的目录
```

或者不改代码，启动时给：`$GD --path . -- --models=res://你的目录`。
文件名规则：去掉扩展名就是模型名词，大写字母开头、只含 `A–Z / 0–9 / _`。

资源本身的合理性由 `python3 projects/food/scripts/check_tres.py` 保证
（纯 Python 解析，不启动引擎）：语法、段结构、`load_steps`、`SubResource` 引用、
属性名与 `@export` 对齐、类型形态、跨资源引用、枚举同序。

## 3. 资源库怎么用

```gdscript
# 关卡：只给规则，不含布局
var lv: KitLevel = load("res://resources/levels/LV_W6_6_4.tres")
var theme: KitTheme = load(lv.theme_path())          # 21 套整块 5×5 场景
if theme.has_model():
    add_child(theme.model().instantiate())           # 整块 5×5，含地面/背景/道具/招牌

# 订单菜品：枚举 + 落盘用字符串
for raw in lv.dishes:
    var d := KitDish.from_key(String(raw))           # -1 = 不在枚举里
    var key := KitDish.key(d)                        # "D_BURGER_CHEESEBURGER"
    var v := KitDish.variant(d)                      # 无配方时返回 null

# 配料链：菜谱只说「要什么」，模型在食材上
for ing in v.ingredient_ids:
    var k: KitIngredient = load("res://resources/ingredients/%s.tres" % ing)
    var name: String = k.model_name("CUT")           # "F_TOMATO_CUT"，只有名词，没有路径
    var model := k.model("CUT")                      # 模型未就位（DIR 为空）时 null

# 厨具：接哪道工序、能装几件、占几格
var cw: KitCookware = load("res://resources/cookware/K_STOVE.tres")
cw.can_do("FRY")                                     # 12 道正牌工序之一
```

三片范围要分清（`KitDish` 共 226）：

| 片 | 条数 | `variant()` | 场景 |
| --- | ---: | --- | --- |
| 配方 | 91 | 解得出 | 关卡订单 + 完整配料链 |
| 仅资产 | 82 | `null` | 只在订单池出现，`has_recipe()` 先判 |
| 拼装 | 53 | 解得出，无独立模型 | 靠配料组合摆盘 |

资源库全部由 `python3 projects/food/scripts/gen_res.py` 生成，改口径后重跑。
素材就位后 `theme.model()` / `k.model("CUT")` 返回 `PackedScene`，
之前返回 `null`；资源与代码一个字都不用改。

## 4. 键位（first_kitchen）

| 操作 | 效果 |
| --- | --- |
| 左键点盘堆 | 空手时取走顶层一只；手上有盘时放回第 `count` 层 |
| 左键点煎锅 / 汤锅 | 三态循环：生 → 熟 → 焦 |
| 左键点备料箱 | 掀盖 / 合盖（初始按 `lidOpen` 开） |
| 左键点半成品位 | 推进阶段（`H_BURGER_BASE` → `H_BURGER_OPEN`） |
| 左键点空台面 | 手上有盘就放下，没有就拿起来 |
| `1` `2` `3` | 干净盘堆设为 空 / 1 只 / 满 |
| `Q` | 把手里的盘放回原盘堆 |
| `C` | 跑一遍自检并打印 |

拾取不走物理：把屏幕上的一点反投影到台面平面（`y = counterTop`），
取 0.30 m 内最近的站位。所以**不需要给 GLB 加碰撞体**，导入即可用。

## 5. 验收点对照

| 要求 | 工程里的做法 | 自检断言 |
| --- | --- | --- |
| 盘堆空/单只/多只状态清楚 | 三个盘堆并排：0 / 1 / 6 只，标签实时写「空 0 / 6」「1 只 1 / 6」 | 可见盘数 = count；顶层 y = `(count-1)×pitch` |
| 拿取和归还一只后数量、顶层落点、显示同步 | `PlateStack.take()` / `put()` | 取后 count-1 且顶层降一个 pitch；放回后落回第 `count` 层、重新可见 |
| 内容物在锅沿以内 | `contentSocket.innerR / rimZ` 卡尺寸 | 内容物局部包围盒直径 ≤ 2×innerR，顶 ≤ rimZ |
| 移动锅时随锅移动 | 内容物是 `K_PAN_content` / `K_POT_content` 的子节点 | 平移锅 0.25 m，内容物跟着移 0.25 m |
| 三态可区分 | 锅盖默认掀开；三态靠轮廓/颜色/厚度 + 汤面高度 | 三态尺寸与 `surfaceZ` 单调性 |
| 半成品与成品俯视易区分 | 成品（含盘 0.30）与半成品（0.099）并排摆 | 成品轮廓 ≥ 1.8×半成品；半成品高 ≤ 成品高 |

## 6. 踩过的坑

**盘堆 pitch 不能等于盘高。** 盘高 0.035、盘心台面 0.017，用 0.0355 会叠成
一根盘子柱。取 0.022 才对：盘沿咬住下一只盘的外裙，看着是「摞」。

**锅盖和箱盖的铰链在建模的 +Z 侧，也就是镜头这一侧。** 直接掀到 100°，
盖子会竖在锅口和镜头之间，把汤面和箱内全挡住。解法是把 `K_POT` 和
`K_INGREDIENT_CRATE` 整件转 180° 再摆，盖子往远侧翻。开盖方向不写死，
运行时试 ±100° 取包围盒抬得高的那个（`_solve_joint`），换件不用改代码。

**标签长度按格宽卡。** 一格 0.6 m，Label3D 用 `pixel_size = 0.003`、
`font_size = 28` 时每个汉字约 0.084 m，超过 4 个字必然和邻格叠字。
标签一律压到 2–4 字，详细状态写进盘堆的第二行。

**街头主题的地砖是深色石面，只有主光时整片地面接近黑。** 道具再亮也像浮在
虚空里。补一把朝正下方、不投影的 `DirectionalLight3D`（`energy = 0.9`），
只提升水平面，不动立面。

**Godot 4.7 把 Variant 推断当编译错误。** `var s := dict.get(key)` 直接报
`The variable type is being inferred from a Variant value`，必须写成
`var s: Node3D = dict.get(key)`。

**JSON 数字全是 float。** `for i in grid[0]` 会去迭代浮点，`%` 也会报
`Invalid operands 'float' and 'int'`。凡是从 JSON 读出来的行列数都要 `int()`。

**`get_meta(key, default)` 不等于静默。** 键不存在时仍会打一条
`The object does not have any 'meta' values with the key`。先 `has_meta()`。

## 7. 与主库的一处口径差

`meta/components.json` 的 `contract.counter_top` 写的是 **0.39 m**，
但家具 `FU_COUNTER` 实测台面是 **0.36 m**。样例工程按模型实测值 0.36 摆
（否则锅会浮起 3 cm）。如果要统一，改 `FU_COUNTER` 的建模高度或改契约值，
不要两边各留一套。

## 8. 还没做的

- 盘堆的「脏盘回收」流程（现在脏盘堆只是静态摆着，可取可放但不进回收机）；
- 汤的舀出动作（汤装盘走的是整件替换，没有勺子和倾倒动画）；
- 手里的盘会跟着镜头走（挂在 Camera3D 下），没有做 TP 相机下的手部跟随。

这三条都不影响本轮的验收点，等玩法补上来再做。
