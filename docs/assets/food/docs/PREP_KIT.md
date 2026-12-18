# PREP_KIT · 锅内状态与可拿取半成品

9 件：锅里显示的 6 件 `PC_*`，盘上能拿的 3 件 `H_*`。
它们不是新食材，是**同一个配方链上玩家看得见的那几个中间态**。

## 1. 清单

| ID | 中文 | 待在哪 | 阶段 | 尺寸 W×H×D | 面数 | 可拿起 |
| --- | --- | --- | --- | --- | ---: | :---: |
| `PC_PATTY_RAW` | 生肉饼（锅内） | `K_PAN_content` | 生 | 0.117×0.017×0.114 | 1,279 | 是 |
| `PC_PATTY_COOKED` | 熟肉饼（锅内） | `K_PAN_content` | 熟 | 0.109×0.015×0.113 | 1,280 | 是 |
| `PC_PATTY_BURNT` | 焦肉饼（锅内） | `K_PAN_content` | 焦 | 0.105×0.013×0.105 | 1,280 | 是 |
| `PC_SOUP_RAW` | 生汤（锅内） | `K_POT_content` | 生 | 0.376×0.184×0.376 | 5,298 | 否 |
| `PC_SOUP_COOKED` | 熟汤（锅内） | `K_POT_content` | 熟 | 0.376×0.180×0.376 | 6,040 | 否 |
| `PC_SOUP_BURNT` | 焦汤（锅内） | `K_POT_content` | 焦 | 0.376×0.130×0.376 | 5,722 | 否 |
| `H_BURGER_BASE` | 汉堡半成品·面包底+肉饼 | 盘上 | 已组合 | 0.099×0.030×0.100 | 2,140 | 是 |
| `H_BURGER_OPEN` | 汉堡半成品·加芝士生菜 | 盘上 | 已组合 | 0.099×0.070×0.100 | 3,548 | 是 |
| `H_SOUP_PREP` | 汤料盘 | 盘上 | 已备料 | 0.300×0.079×0.300 | 3,552 | 是 |

锅内容物默认不可拿（`grabbable = false`）：它是锅的一部分，拿走就该换整只锅。
肉饼是例外，`grabbable = true`，因为玩家要直接把饼夹出来放到面包上。

## 2. 挂点：锅动内容物就动

`K_PAN` / `K_POT` 各带一个空节点，名字写进 meta 的 `contentSocket`：

```json
"contentSocket": {"node": "K_PAN_content", "loc": [0, 0, 0.010],
                  "innerR": 0.130, "rimZ": 0.046}
"contentSocket": {"node": "K_POT_content", "loc": [0, 0, 0.014],
                  "innerR": 0.190, "rimZ": 0.246}
```

接入只要一句：**把内容物实例挂到那个空节点下，局部变换清零。**

```gdscript
var body := load("res://models/K_PAN.glb").instantiate()
var sock := body.find_child("K_PAN_content", true, false)
var patty := load("res://models/PC_PATTY_COOKED.glb").instantiate()
sock.add_child(patty)          # 之后移动/旋转/翻转锅，饼自动跟着
```

不要 `get_parent()` 到台面再每帧同步世界坐标 —— 那样一翻转锅就掉出来。

`innerR` 是锅口内半径，`rimZ` 是锅沿高度。**内容物的水平直径必须 ≤ 2×innerR，
高度必须 ≤ rimZ**，否则会穿出锅壁或高过锅沿。这 6 件都按这两个数卡过：

| 件 | 直径 | 锅口 | 余量 | 高 | 锅沿 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 肉饼三态 | ≤0.117 | 0.260 | ≥0.143 | ≤0.017 | 0.046 |
| 汤三态 | 0.376 | 0.380 | 0.004 | ≤0.184 | 0.246 |

汤是贴着锅壁做的（0.376 vs 0.380，单边 2 mm），换锅必须重新出件。

## 3. 三态怎么区分

**肉饼**：靠饼面本身，不靠颜色滤镜。

- 生：`M_Food_Meat_Raw` 亮红 + `M_Food_Cream` 脂肪点，边缘 5 瓣不规则，厚度 0.017；
- 熟：`M_Food_Meat_Cooked` 深棕 + `FM.spots` 煎斑 + `M_Food_Meat_Char` 细颗粒，9 瓣，厚度 0.015；
- 焦：整体 `C.char_paint(level=0.55, deep=0.30)`，轮廓缩到 0.105，厚度 0.013。

三态在轮廓、颜色、厚度三个维度同时变，正常镜头下不会混。

**汤**：靠汤面高度 + 浮料。

| 态 | 汤面 `surfaceZ` | 浮料数 | 观感 |
| --- | ---: | ---: | --- |
| 生 | 0.158 | 9 | 面高、料整齐 |
| 熟 | 0.154 | 16 | 面略降、气泡多 |
| 焦 | 0.104 | 13 | 面塌 5 cm、料发黑 |

焦态的 `surfaceZ` 掉了 32%，是整个锅里最明显的读法；只改颜色在俯视下看不出来。

## 4. 链条

meta 里每件带 `prev` / `next`，可以直接做状态机：

```
PC_PATTY_RAW → PC_PATTY_COOKED → PC_PATTY_BURNT
                    ↓
              H_BURGER_BASE → H_BURGER_OPEN → D_BURGER_CHEESEBURGER_LETTUCE

H_SOUP_PREP → PC_SOUP_RAW → PC_SOUP_COOKED → D_SOUP_ONION_POTATO_CARROT_SOUP
                                  ↓
                            PC_SOUP_BURNT
```

`PC_PATTY_COOKED` 有两个 `next`（焦掉 / 组装），所以 `next` 只保证指向前进一步，
不要当唯一分支用；完整分支看 `meta/first_kitchen.json` 的 `recipes`。

## 5. 半成品的尺寸口径

半成品比成品小一圈，是刻意的：

| 件 | 俯视轮廓 | 高 |
| --- | ---: | ---: |
| `H_BURGER_BASE` | 0.099 | 0.030 |
| `H_BURGER_OPEN` | 0.099 | 0.070 |
| `D_BURGER_CHEESEBURGER_LETTUCE` | 0.300（含盘） | 0.104 |

半成品只是**食材堆**，成品是**装盘后的整道菜**。俯视时轮廓差 3 倍，
一眼能分出「手上拿的」和「出餐口的」。半成品别做到 0.15 以上，
否则和成品摆一起会读成两道菜。

`H_*` 原点同样在底面中心，直接坐在盘心（`plate` 的 `surfaceZ = 0.035`）上，
不用额外抬。

## 6. 首间厨房的验收场

`meta/first_kitchen.json` 是这 9 件的实摆数据，14 个站位：

- 后排：干净盘堆（6）/ 空盘堆（0）/ 单只盘（1）→ 煎锅 / 汤锅 → 脏盘（3）→ 备料箱；
- 前排：汉堡成品 / 汤成品 → 汉堡半成品 ×2 / 汤料盘 → 切配位 → 空台面。

同文件还带两道首批配方的分步表（`recipes`）与四条链（`chains`），
字段直接可用于引擎侧状态机。

## 7. 重建

```sh
BLENDER_THREADS=8 $BLENDER -b --factory-startup -P projects/food/scripts/build_prep.py
python3 projects/food/scripts/gen_first_kitchen.py     # 布局 + 配方 + 校验引用
python3 projects/food/scripts/check_food.py            # P 组会卡锅口/链条/贴地
```

尺寸、锅口、链条任何一处对不上，`check_food.py` 的 P 组会红，
`gen_first_kitchen.py` 也会在写 JSON 前先校验一遍引用。
