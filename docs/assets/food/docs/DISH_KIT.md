# 成品菜库 DISH · 173 件

菜品不是新造型，是**拼装**：一件菜 = 1 个容器 + N 个已经建好的食材零件。
几何、材质、四态全部复用 `food_kit`，这里只解决「怎么摆」。

| | food_kit | dish_kit（本库） |
| --- | --- | --- |
| 是什么 | 单个食材，四态各一份 | 一盘成品，单态 |
| 件数 | 69 件 × 4 态 = 276 GLB | 173 件 |
| 用途 | 案板上的原料、锅里正在炒的东西 | 上菜口的成品、菜单图标、成就图 |
| 摆位 | 由玩家/物理决定 | 本库算好，落位即对齐 |
| 面数 | 918,473 | 399,413（43%） |

173 件里 108 件来自 `data/food_index.json` 的菜谱，12 件是补缺原型（RAVIOLI ×3 / NUGGETS ×2 / PUDDING / MINCE PIE / TACO / PIE / STEW / DESSERT / CURRY），
另 53 件是原先没有同名 GLB 的配方变体（`D_V_*`，meta 带 `variantOf` / `recipeCn`）。
173 = 108 + 12 + 53：12 件补缺原型里，4 件填资产表缺口，8 件填逐关配方缺口
（意式饺 ×3 / 炸鸡块 ×2 / 圣诞布丁 / 肉馅饼 / 塔可）。

## 1. 六条约定

1. **容器只有五档**。盘 Ø0.30、碗 Ø0.22、杯 Ø0.130、锅 Ø0.46、
   方托盘 0.34×0.24。这几档和厨具侧的 `K_PLATE`/`K_BOWL`/`K_CUP`/`K_POT`
   是同一套尺寸，菜品端上去不会和餐具打架。
2. **原点在底面中心**。落位 y=0 就是桌面（台面 0.39 + 盘底 0.017 = 0.425 的落物面）。
   glTF 轴序 Y 向上，+X 正面。
3. **两个命名节点，不多不少**：`<ID>_container` 与 `<ID>_content`。
   换皮只替换 container 的网格、换料只替换 content 的子节点，互不牵连。
   逐节点包围盒写在 `meta.nodeBox`，程序化摆盘可以直接读。
4. **内容物不出内圈**。可用半径 = 容器内半径 − 件自身半对角线；摆位后再逐件夹紧一次
   （`d > avail − r` 就整体往中心缩）。旋转后的角会探出去，只按半宽算是不够的。
5. **面数按容器分档**：盘 1800–6000、碗 900–3200、杯 500–2400、锅 1200–4000、托盘 2200–8000。
   容器本身有底有沿，占掉大头；内容物是食材零件的低模版。
6. **单态**。菜品没有 RAW/CUT/COOK/BURN —— 已经做完了，没有下一态。
   需要「切好的」就换一件 CUT 的食材零件重拼，见第 4 节。

## 2. 容器表

| 容器 | 形状 | 外径 × 高 (m) | 占格 | 底厚 (m) | 可用内半径 (m) | 面数档 | 件数 |
| --- | --- | --- | ---: | ---: | ---: | --- | ---: |
| `plate` | 圆盘 | Ø0.300 × 0.035 | 0.50 格 | 0.017 | 0.112 | 1800–6000 | 120 |
| `tray` | 方托盘 | 0.34 × 0.24 × 0.020 | 0.57 × 0.40 格 | 0.016 | 0.15 × 0.10（矩形） | 2200–8000 | 16 |
| `bowl` | 碗 | Ø0.220 × 0.090 | 0.37 格 | 0.012 | 0.085 | 900–3200 | 17 |
| `cup` | 杯 | Ø0.130 × 0.145 | 0.22 格 | 0.010 | 0.058 | 500–2400 | 20 |
| `pot` | 锅 | Ø0.460 × 0.130 | 0.77 格 | 0.014 | 0.200 | 1200–4000 | 0 |

`可用内半径` 是内容物的硬边界。盘壁 0.017、碗腔 0.012、杯底 0.010 ——
低于这个高度摆东西会穿底。

**杯装是特例：杯里必须有液面。** 配方给的是「口味来源」，不是固体块——只摆 3 cm 的料
会得到一只空杯子（实测只填到杯高的 11%）。所以杯装先补一根液柱到杯口下沿
（半径 = 内径 × 0.96，留 1 mm 壁厚），固体件再浮在液面上、上半截露出杯口。
修完 20 件杯装菜的装填率落在 **90–127%**（>100% 是浮在上面的料冒出杯口）。

## 3. 摆位

摆位由 `layout` 字段驱动：8 个通用摆位 + 10 个 `_arch_*` 专用原型，都在 `scripts/dish_kit.py`，不是运行时解析中文菜名。
件数、件宽、可用半径一进来，位置就定了。

| layout | 中文 | 规则 | 件数 | 典型菜 |
| --- | --- | --- | ---: | --- |
| `pile` | 堆心 | 零件堆在盘心，中心略高，外圈留白 | 53 | 圣诞甜点、圣诞布丁 |
| `ring` | 围环 | 沿内圈均布，中心留空放主件（披萨/派/甜甜圈） | 3 | 巧克力甜甜圈、蜂蜜甜甜圈 |
| `stack` | 叠高 | 沿 Y 叠，每层先竖向压扁 45%，接触面再重叠 12%（面包/汉堡） | 5 | 基础汉堡、芝士汉堡 |
| `row` | 横排 | 一字横排，按件宽累加再整排居中（早餐/烤串） | 10 | 培根鸡蛋早餐、培根鸡蛋香肠早餐 |
| `wedge` | 扇形角度 | 扇形切件按角度均布，围成整圆（水果盘/甜点） | 13 | 胡萝卜蛋糕、樱桃蛋糕 |
| `grid` | 整齐阵 | 矩形阵列（水果拼盘） | 5 | 切块水果拼盘、三色水果拼盘 |
| `bowl_fill` | 填碗 | 填进碗腔，半径按碗内径收敛（汤/炖/咖喱） | 21 | 咖喱、牛肉火锅 |
| `cup_fill` | 插杯 | 插进杯腔，只露出上半（奶昔/圣代/热饮） | 20 | 巧克力奶昔樱桃冰淇淋、巧克力奶昔橙冰淇淋 |
| `pancake` | 叠饼 | 四张薄圆片错位叠放，边缘起伏，配料只摆最上面 | 5 | 蓝莓薄煎饼、巧克力薄煎饼 |
| `hotdog` | 热狗 | 面包托底 + 香肠卧进中缝 + 酱沿弧面走 + 蔬菜切片 | 7 | 基础热狗、番茄酱热狗 |
| `wrap` | 卷筒 | 薄饼卷成筒 + 螺旋折痕 + 两端露出米饭和肉 | 3 | 牛肉卷饼、鸡肉卷饼 |
| `sushi` | 握寿司 | 三贯饭团 + 鱼/黄瓜盖片 + 海苔带 | 7 | 什锦寿司、黄瓜寿司 |
| `smore` | 斯慕 | 饼干方片 + 棉花糖柱 + 巧克力片 + 额外水果 | 5 | 香蕉斯慕、基础斯慕 |
| `combo` | 套餐 | 托盘上汉堡 + 薯条 + 饮料三段 | 16 | 芝士汉堡薯条、芝士汉堡洋葱 |

四条补充规则：

- **溢出夹紧**：摆完再逐件夹一次，`r` 取半对角线而不是半宽，否则转 45° 的方件会露边。
- **件多就压尺寸**：`row` 布局按 `avail * 1.9 / n` 压，四件早餐不会摊出盘外。
- **酱料摊片**：12 个瓶装/流质件（`F_BOTTLE_*` 11 个 + 打发奶油）不进菜，
  改画一摊扁圆片压在盘面 —— 整瓶塞进汉堡会让整件高到 0.16 m。
- **摆位救不了的走原型**：煎饼、热狗、卷饼、寿司、套餐、斯慕、派、炖菜、甜点、咖喱
  共 10 类用 `_arch_*` 专用几何；原型件按容器内径整体收边，方托盘按 x/y 分别收，
  不能只按短边收（会把汉堡、薯条、饮料压成一条）。

## 4. 第五态：cut × cooked

现有四态是互斥的：CUT 就是生的切件，COOK 就是整块熟的。菜品需要第五种组合
——**切开且熟了**（炒饭里的胡萝卜丁、披萨上的熟培根）。

`food_kit.build_part(iid, cut=True, cooked=True)` 就是这条路：先 `build_cut` 出切件，
再 `swap_state_mats(o, 'COOK')` 换熟色，最后 `_finalize_to` 收面。
106 件用到这个组合，不额外产 GLB —— 只在拼装时算。

## 4b. 配方变体 53 件

配方表 144 条变体里有 53 条原先没有同名 GLB，只靠「原型 + 参数」复用。现在每条
无同名资产的变体都出一件 `D_V_<英文名>`：配料表、容器、摆位按变体自己的
`ingredientIds` / `container` 生成，meta 写 `variantOf`（原型 ID）与 `recipeCn`。
`check_food` 的 `O5/O5b` 按 `recipeCn` 对齐 53 条，缺一件就红。

## 5. 菜品总表

| 组 | 件数 | 主要容器 | 说明 |
| --- | ---: | --- | --- |
| COMBO | 16 | tray×16 | 芝士汉堡薯条 |
| SALAD | 14 | plate×14 | 生菜沙拉 |
| ROAST | 11 | plate×11 | 烤鸡配土豆胡萝卜 |
| FLOAT | 8 | cup×8 | 巧克力奶昔樱桃冰淇淋 |
| FRIED | 8 | plate×8 | 炸鸡 |
| CAKE | 7 | plate×7 | 胡萝卜蛋糕 |
| HOTDOG | 7 | plate×7 | 基础热狗 |
| HOTPOT | 7 | bowl×7 | 牛肉火锅 |
| SUSHI | 7 | plate×7 | 鱼肉刺身 |
| HOTDRINK | 6 | cup×6 | 热巧克力 |
| MILKSHAKE | 6 | cup×6 | 香蕉奶昔 |
| PIE | 6 | plate×6 | 水果派 |
| PIZZA | 6 | plate×6 | 鸡肉披萨 |
| BREAKFAST | 5 | plate×5 | 培根鸡蛋早餐 |
| BURGER | 5 | plate×5 | 芝士汉堡 |
| FRUIT | 5 | plate×5 | 切块水果拼盘 |
| KEBAB | 5 | plate×5 | 菠萝蘑菇牛肉串 |
| PANCAKE | 5 | plate×5 | 蓝莓薄煎饼 |
| PASTA | 5 | plate×5 | 牛肉意面 |
| SMORE | 5 | plate×5 | 香蕉斯慕 |
| STEW | 5 | bowl×5 | 炖菜 |
| DESSERT | 4 | plate×4 | 圣诞甜点 |
| STEAM | 4 | plate×4 | 牛肉蒸饺 |
| BURRITO | 3 | plate×3 | 牛肉卷饼 |
| DONUT | 3 | plate×3 | 巧克力甜甜圈 |
| RAVIOLI | 3 | plate×3 | 牛肉意式饺 |
| SOUP | 3 | bowl×3 | 洋葱土豆胡萝卜汤 |
| CURRY | 2 | bowl×2 | 咖喱 |
| OC1 | 1 | plate×1 | 火鸡大餐 |
| TACO | 1 | plate×1 | 塔可 |

逐件：

| 菜品 | 中文 | 组 | 容器 | 摆位 | 件数 | 配料（食材零件） | 面数 | KB | 置信 |
| --- | --- | --- | --- | --- | ---: | --- | ---: | ---: | --- |
| `D_COMBO_BURGER_CHEESE_FRIES` | 芝士汉堡薯条 | COMBO | tray | combo | 74 | `F_CHUNK_CHEESE`、`F_BULB_POTATO`、`F_DOUGH_BUN` | 3524 | 112 | high |
| `D_COMBO_BURGER_CHEESE_ONION` | 芝士汉堡洋葱 | COMBO | tray | combo | 90 | `F_BULB_ONION`、`F_CHUNK_CHEESE`、`F_DOUGH_BUN`、`F_BULB_POTATO` | 3822 | 122 | high |
| `D_COMBO_BURGER_CHEESE_YELLOW_SODA` | 芝士汉堡黄汽水 | COMBO | tray | combo | 76 | `F_CHUNK_CHEESE`、`F_BOTTLE_YELLOW_SODA`、`F_DOUGH_BUN`、`F_BULB_POTATO` | 3860 | 119 | high |
| `D_COMBO_BURGER_FRIES` | 汉堡薯条 | COMBO | tray | combo | 67 | `F_CHUNK_BEEF`、`F_BULB_POTATO`、`F_DOUGH_BUN` | 3590 | 110 | high |
| `D_COMBO_BURGER_FRIES_GREEN_SODA` | 汉堡薯条绿汽水 | COMBO | tray | combo | 68 | `F_BOTTLE_GREEN_SODA`、`F_BULB_POTATO`、`F_DOUGH_BUN` | 3528 | 108 | high |
| `D_COMBO_BURGER_ONION` | 汉堡洋葱 | COMBO | tray | combo | 83 | `F_CHUNK_BEEF`、`F_BULB_ONION`、`F_DOUGH_BUN`、`F_BULB_POTATO` | 3888 | 121 | high |
| `D_COMBO_BURGER_ONION_RED_SODA` | 汉堡洋葱红汽水 | COMBO | tray | combo | 84 | `F_BULB_ONION`、`F_BOTTLE_RED_SODA`、`F_DOUGH_BUN`、`F_BULB_POTATO` | 3826 | 119 | high |
| `D_COMBO_BURGER_RED_SODA` | 汉堡红汽水 | COMBO | tray | combo | 69 | `F_CHUNK_BEEF`、`F_BOTTLE_RED_SODA`、`F_DOUGH_BUN`、`F_BULB_POTATO` | 3926 | 118 | high |
| `D_COMBO_CHICKEN_BURGER_CHEESE` | 鸡肉汉堡芝士 | COMBO | tray | combo | 75 | `F_CHUNK_CHICKEN`、`F_CHUNK_CHEESE`、`F_DOUGH_BUN`、`F_BULB_POTATO` | 3922 | 121 | high |
| `D_COMBO_CHICKEN_BURGER_CHEESE_FRIES` | 鸡肉汉堡芝士薯条 | COMBO | tray | combo | 75 | `F_CHUNK_CHICKEN`、`F_CHUNK_CHEESE`、`F_BULB_POTATO`、`F_DOUGH_BUN` | 3922 | 121 | high |
| `D_COMBO_CHICKEN_BURGER_FRIES_GREEN_SODA` | 鸡肉汉堡薯条绿汽水 | COMBO | tray | combo | 69 | `F_CHUNK_CHICKEN`、`F_BOTTLE_GREEN_SODA`、`F_BULB_POTATO`、`F_DOUGH_BUN` | 3926 | 117 | high |
| `D_COMBO_CHICKEN_BURGER_ONION` | 鸡肉汉堡洋葱 | COMBO | tray | combo | 83 | `F_CHUNK_CHICKEN`、`F_BULB_ONION`、`F_DOUGH_BUN`、`F_BULB_POTATO` | 3888 | 119 | high |
| `D_COMBO_CHICKEN_BURGER_ONION_FRIES` | 鸡肉汉堡洋葱薯条 | COMBO | tray | combo | 83 | `F_CHUNK_CHICKEN`、`F_BULB_ONION`、`F_BULB_POTATO`、`F_DOUGH_BUN` | 3888 | 119 | high |
| `D_COMBO_CHICKEN_BURGER_YELLOW_SODA` | 鸡肉汉堡黄汽水 | COMBO | tray | combo | 69 | `F_CHUNK_CHICKEN`、`F_BOTTLE_YELLOW_SODA`、`F_DOUGH_BUN`、`F_BULB_POTATO` | 3926 | 116 | high |
| `D_V_CHICKEN_BURGER_WITH_CHEESE_AND_GREEN_SODA` | 鸡肉汉堡芝士绿汽水 | COMBO | tray | combo | 77 | `F_CHUNK_CHICKEN`、`F_CHUNK_CHEESE`、`F_BOTTLE_GREEN_SODA`、`F_DOUGH_BUN`、`F_BULB_POTATO` | 4258 | 128 | high |
| `D_V_CHICKEN_BURGER_WITH_ONION_AND_RED_SODA` | 鸡肉汉堡洋葱红汽水 | COMBO | tray | combo | 85 | `F_CHUNK_CHICKEN`、`F_BULB_ONION`、`F_BOTTLE_RED_SODA`、`F_DOUGH_BUN`、`F_BULB_POTATO` | 4224 | 127 | high |
| `D_SALAD_LETTUCE_CORN_ONION_SALAD` | 生菜玉米洋葱沙拉 | SALAD | plate | pile | 37 | `F_LEAF_LETTUCE`、`F_COMPOUND_CORN`、`F_BULB_ONION` | 2853 | 78 | high |
| `D_SALAD_LETTUCE_CUCUMBER_ONION_SALAD` | 生菜黄瓜洋葱沙拉 | SALAD | plate | pile | 40 | `F_LEAF_LETTUCE`、`F_SWEEP_CUCUMBER`、`F_BULB_ONION` | 2854 | 79 | high |
| `D_SALAD_LETTUCE_SALAD` | 生菜沙拉 | SALAD | plate | pile | 15 | `F_LEAF_LETTUCE` | 1530 | 41 | high |
| `D_SALAD_LETTUCE_TOMATO_CUCUMBER_ONION_SALAD` | 生菜番茄黄瓜洋葱沙拉 | SALAD | plate | pile | 56 | `F_LEAF_LETTUCE`、`F_SWEEP_CUCUMBER`、`F_BULB_TOMATO`、`F_BULB_ONION` | 3520 | 100 | high |
| `D_SALAD_LETTUCE_TOMATO_CUCUMBER_SALAD` | 生菜番茄黄瓜沙拉 | SALAD | plate | pile | 40 | `F_LEAF_LETTUCE`、`F_SWEEP_CUCUMBER`、`F_BULB_TOMATO` | 2862 | 82 | high |
| `D_SALAD_LETTUCE_TOMATO_ONION_SALAD` | 生菜番茄洋葱沙拉 | SALAD | plate | pile | 47 | `F_LEAF_LETTUCE`、`F_BULB_TOMATO`、`F_BULB_ONION` | 2854 | 81 | high |
| `D_SALAD_LETTUCE_TOMATO_SALAD` | 生菜番茄沙拉 | SALAD | plate | pile | 31 | `F_LEAF_LETTUCE`、`F_BULB_TOMATO` | 2196 | 63 | high |
| `D_SALAD_TOMATO_CORN_ONION_SALAD` | 番茄玉米洋葱沙拉 | SALAD | plate | pile | 39 | `F_COMPOUND_CORN`、`F_BULB_TOMATO`、`F_BULB_ONION` | 2853 | 74 | high |
| `D_SALAD_TOMATO_CUCUMBER_ONION_SALAD` | 番茄黄瓜洋葱沙拉 | SALAD | plate | pile | 42 | `F_SWEEP_CUCUMBER`、`F_BULB_TOMATO`、`F_BULB_ONION` | 2854 | 76 | high |
| `D_V_ONION_AND_CORN_SALAD` | 洋葱玉米沙拉 | SALAD | plate | pile | 23 | `F_COMPOUND_CORN`、`F_BULB_ONION` | 2187 | 54 | high |
| `D_V_ONION_AND_CUCUMBER_SALAD` | 洋葱黄瓜沙拉 | SALAD | plate | pile | 26 | `F_SWEEP_CUCUMBER`、`F_BULB_ONION` | 2188 | 55 | high |
| `D_V_ONION_AND_LETTUCE_SALAD` | 洋葱生菜沙拉 | SALAD | plate | pile | 31 | `F_LEAF_LETTUCE`、`F_BULB_ONION` | 2188 | 60 | high |
| `D_V_ONION_AND_TOMATO_SALAD` | 洋葱番茄沙拉 | SALAD | plate | pile | 33 | `F_BULB_TOMATO`、`F_BULB_ONION` | 2188 | 56 | high |
| `D_V_SUMMER_SALAD` | 全料夏日沙拉 | SALAD | plate | pile | 62 | `F_LEAF_LETTUCE`、`F_SWEEP_CUCUMBER`、`F_COMPOUND_CORN`、`F_BULB_TOMATO`、`F_BULB_ONION` | 4185 | 117 | high |
| `D_ROAST_ROASTED_CHICKEN_POTATO_CARROT` | 烤鸡配土豆胡萝卜 | ROAST | plate | pile | 29 | `F_SWEEP_CARROT`、`F_CHUNK_CHICKEN`、`F_BULB_POTATO` | 2862 | 78 | high |
| `D_ROAST_ROASTED_CHICKEN_POTATO_CARROT_BROCCOLI` | 烤鸡配土豆胡萝卜西兰花 | ROAST | plate | pile | 11 | `F_BULB_POTATO`、`F_SWEEP_CARROT`、`F_COMPOUND_BROCCOLI` | 2346 | 62 | high |
| `D_ROAST_ROASTED_PORK_POTATO_CARROT` | 烤猪肉配土豆胡萝卜 | ROAST | plate | pile | 5 | `F_BULB_POTATO`、`F_SWEEP_CARROT`、`F_CHUNK_PORK` | 2346 | 53 | high |
| `D_ROAST_ROASTED_PORK_POTATO_CARROT_BROCCOLI` | 烤猪肉配土豆胡萝卜西兰花 | ROAST | plate | pile | 12 | `F_BULB_POTATO`、`F_SWEEP_CARROT`、`F_COMPOUND_BROCCOLI`、`F_CHUNK_PORK` | 2840 | 72 | high |
| `D_V_ROASTED_CHICKEN_WITH_POTATO_CARROT_AND_BROCC` | 烤鸡加西兰花 | ROAST | plate | pile | 40 | `F_COMPOUND_BROCCOLI`、`F_SWEEP_CARROT`、`F_CHUNK_CHICKEN`、`F_BULB_POTATO` | 3523 | 106 | high |
| `D_V_ROASTED_PORK_WITH_POTATO_AND_CARROT` | 烤牛肉配土豆胡萝卜 | ROAST | plate | pile | 33 | `F_SWEEP_CARROT`、`F_CHUNK_BEEF`、`F_BULB_POTATO` | 2862 | 76 | high |
| `D_V_ROASTED_PORK_WITH_POTATO_CARROT_AND_BROCCOLI` | 烤牛肉加西兰花 | ROAST | plate | pile | 44 | `F_COMPOUND_BROCCOLI`、`F_SWEEP_CARROT`、`F_CHUNK_BEEF`、`F_BULB_POTATO` | 3523 | 105 | high |
| `D_V_ROAST_TURKEY` | 烤火鸡 | ROAST | plate | pile | 2 | `F_CHUNK_CHICKEN` | 1358 | 27 | high |
| `D_V_TURKEY_DINNER` | 火鸡全餐 | ROAST | plate | pile | 29 | `F_SWEEP_CARROT`、`F_BULB_POTATO`、`F_CHUNK_CHICKEN` | 2862 | 78 | high |
| `D_V_TURKEY_WITH_CARROT` | 火鸡配胡萝卜 | ROAST | plate | pile | 11 | `F_SWEEP_CARROT`、`F_CHUNK_CHICKEN` | 2196 | 54 | high |
| `D_V_TURKEY_WITH_POTATO` | 火鸡配土豆 | ROAST | plate | pile | 21 | `F_BULB_POTATO`、`F_CHUNK_CHICKEN` | 2196 | 57 | high |
| `D_FLOAT_CHOCOLATE_MILKSHAKE_CHERRY_ICE_CREAM` | 巧克力奶昔樱桃冰淇淋 | FLOAT | cup | cup_fill | 237 | `F_SHEET_CHOCOLATE`、`F_GRAIN_ICE_CREAM_FLOAT_TOPPINGS`、`F_BULB_CHERRY` | 1592 | 47 | high |
| `D_FLOAT_CHOCOLATE_MILKSHAKE_ORANGE_ICE_CREAM` | 巧克力奶昔橙冰淇淋 | FLOAT | cup | cup_fill | 236 | `F_SHEET_CHOCOLATE`、`F_GRAIN_ICE_CREAM_FLOAT_TOPPINGS`、`F_BULB_ORANGE` | 1592 | 47 | high |
| `D_FLOAT_VANILLA_MILKSHAKE_CHERRY_ICE_CREAM` | 香草奶昔樱桃冰淇淋 | FLOAT | cup | cup_fill | 237 | `F_GRAIN_ICE_CREAM_FLOAT_TOPPINGS`、`F_BULB_CHERRY`、`F_SWEEP_VANILLA` | 1592 | 46 | high |
| `D_FLOAT_VANILLA_MILKSHAKE_ORANGE_ICE_CREAM` | 香草奶昔橙冰淇淋 | FLOAT | cup | cup_fill | 236 | `F_GRAIN_ICE_CREAM_FLOAT_TOPPINGS`、`F_BULB_ORANGE`、`F_SWEEP_VANILLA` | 1592 | 45 | high |
| `D_V_CHOCOLATE_MILKSHAKE_WITH_CHERRY_ICE_CREAM` | 巧克力樱桃苏打 | FLOAT | cup | cup_fill | 9 | `F_BOTTLE_CHERRY_SODA`、`F_SHEET_CHOCOLATE`、`F_BOTTLE_MILK`、`F_CHUNK_ICE`、`F_BULB_CHERRY` | 1876 | 44 | high |
| `D_V_CHOCOLATE_MILKSHAKE_WITH_ORANGE_ICE_CREAM` | 巧克力橙味苏打 | FLOAT | cup | cup_fill | 7 | `F_SHEET_CHOCOLATE`、`F_BOTTLE_MILK`、`F_CHUNK_ICE`、`F_BULB_ORANGE` | 1756 | 41 | high |
| `D_V_VANILLA_MILKSHAKE_WITH_CHERRY_ICE_CREAM` | 香草樱桃苏打 | FLOAT | cup | cup_fill | 9 | `F_BOTTLE_CHERRY_SODA`、`F_BOTTLE_MILK`、`F_SWEEP_VANILLA`、`F_CHUNK_ICE`、`F_BULB_CHERRY` | 1876 | 43 | high |
| `D_V_VANILLA_MILKSHAKE_WITH_ORANGE_ICE_CREAM` | 香草橙味苏打 | FLOAT | cup | cup_fill | 7 | `F_BOTTLE_MILK`、`F_SWEEP_VANILLA`、`F_CHUNK_ICE`、`F_BULB_ORANGE` | 1756 | 39 | high |
| `D_FRIED_FRIED_CHICKEN` | 炸鸡 | FRIED | plate | pile | 3 | `F_CHUNK_CHICKEN` | 1530 | 33 | high |
| `D_FRIED_FRIED_CHICKEN_FRIES` | 炸鸡薯条 | FRIED | plate | pile | 21 | `F_CHUNK_CHICKEN`、`F_BULB_POTATO` | 2196 | 57 | high |
| `D_FRIED_FRIES` | 薯条 | FRIED | plate | pile | 19 | `F_BULB_POTATO` | 1530 | 41 | high |
| `D_FRIED_NUGGETS` | 炸鸡块 | FRIED | plate | pile | 7 | `F_CHUNK_CHICKEN` | 1344 | 27 | high |
| `D_FRIED_NUGGETS_FRIES` | 炸鸡块薯条 | FRIED | plate | pile | 16 | `F_CHUNK_CHICKEN`、`F_BULB_POTATO` | 1744 | 35 | high |
| `D_FRIED_ONION_RINGS` | 洋葱圈 | FRIED | plate | pile | 17 | `F_BULB_ONION` | 1522 | 36 | high |
| `D_V_FISH_AND_CHIPS` | 炸鱼薯条 | FRIED | plate | pile | 28 | `F_BULB_POTATO`、`F_SWEEP_FISH` | 2196 | 62 | high |
| `D_V_FRIED_FISH` | 炸鱼 | FRIED | plate | pile | 10 | `F_SWEEP_FISH` | 1530 | 38 | high |
| `D_CAKE_CARROT_CAKE` | 胡萝卜蛋糕 | CAKE | plate | wedge | 252 | `F_SWEEP_CARROT`、`F_BULB_EGG`、`F_GRAIN_FLOUR`、`F_BOTTLE_HONEY` | 2809 | 82 | high |
| `D_CAKE_CHERRY_CAKE` | 樱桃蛋糕 | CAKE | plate | wedge | 248 | `F_BULB_EGG`、`F_BULB_CHERRY`、`F_GRAIN_FLOUR`、`F_BOTTLE_HONEY` | 2809 | 79 | high |
| `D_CAKE_CHOCOLATE_CAKE` | 巧克力蛋糕 | CAKE | plate | wedge | 245 | `F_SHEET_CHOCOLATE`、`F_BULB_EGG`、`F_GRAIN_FLOUR`、`F_BOTTLE_HONEY` | 2637 | 74 | high |
| `D_CAKE_HONEY_CAKE` | 蜂蜜蛋糕 | CAKE | plate | wedge | 244 | `F_BULB_EGG`、`F_GRAIN_FLOUR`、`F_BOTTLE_HONEY` | 2143 | 62 | high |
| `D_V_CHOCOLATE_MOONCAKE` | 巧克力月饼 | CAKE | plate | wedge | 244 | `F_SHEET_CHOCOLATE`、`F_BULB_EGG`、`F_GRAIN_FLOUR` | 2517 | 71 | high |
| `D_V_STRAWBERRY_MOONCAKE` | 草莓月饼 | CAKE | plate | wedge | 247 | `F_BULB_EGG`、`F_BULB_STRAWBERRY`、`F_GRAIN_FLOUR` | 2689 | 84 | high |
| `D_V_WATERMELON_MOONCAKE` | 西瓜月饼 | CAKE | plate | wedge | 253 | `F_BULB_EGG`、`F_BULB_WATERMELON`、`F_GRAIN_FLOUR` | 2689 | 84 | high |
| `D_HOTDOG_BASIC_HOT_DOG` | 基础热狗 | HOTDOG | plate | hotdog | 3 | `F_DOUGH_HOT_DOG_BUN`、`F_SWEEP_SAUSAGE` | 1834 | 38 | high |
| `D_HOTDOG_HOT_DOG_KETCHUP` | 番茄酱热狗 | HOTDOG | plate | hotdog | 20 | `F_DOUGH_HOT_DOG_BUN`、`F_BOTTLE_KETCHUP`、`F_SWEEP_SAUSAGE`、`F_BULB_TOMATO` | 2242 | 52 | high |
| `D_HOTDOG_HOT_DOG_KETCHUP_MUSTARD` | 双酱热狗 | HOTDOG | plate | hotdog | 5 | `F_DOUGH_HOT_DOG_BUN`、`F_BOTTLE_KETCHUP`、`F_SWEEP_SAUSAGE`、`F_BOTTLE_MUSTARD` | 1898 | 40 | high |
| `D_HOTDOG_HOT_DOG_MUSTARD` | 芥末热狗 | HOTDOG | plate | hotdog | 4 | `F_DOUGH_HOT_DOG_BUN`、`F_SWEEP_SAUSAGE`、`F_BOTTLE_MUSTARD` | 1866 | 39 | high |
| `D_HOTDOG_HOT_DOG_ONION` | 洋葱热狗 | HOTDOG | plate | hotdog | 19 | `F_DOUGH_HOT_DOG_BUN`、`F_SWEEP_SAUSAGE`、`F_BULB_ONION` | 2210 | 50 | high |
| `D_HOTDOG_HOT_DOG_ONION_KETCHUP` | 洋葱番茄酱热狗 | HOTDOG | plate | hotdog | 36 | `F_DOUGH_HOT_DOG_BUN`、`F_BOTTLE_KETCHUP`、`F_SWEEP_SAUSAGE`、`F_BULB_ONION`、`F_BULB_TOMATO` | 2618 | 64 | high |
| `D_HOTDOG_HOT_DOG_ONION_MUSTARD` | 洋葱芥末热狗 | HOTDOG | plate | hotdog | 20 | `F_DOUGH_HOT_DOG_BUN`、`F_SWEEP_SAUSAGE`、`F_BULB_ONION`、`F_BOTTLE_MUSTARD` | 2242 | 52 | high |
| `D_HOTPOT_BEEF_HOT_POT` | 牛肉火锅 | HOTPOT | bowl | bowl_fill | 28 | `F_LEAF_BOK_CHOY`、`F_CHUNK_BEEF`、`F_DOUGH_NOODLES` | 2331 | 64 | high |
| `D_HOTPOT_DOUBLE_BEEF_HOT_POT` | 双牛肉火锅 | HOTPOT | bowl | bowl_fill | 2 | `F_CHUNK_BEEF` | 1156 | 25 | high |
| `D_HOTPOT_DOUBLE_SHRIMP_HOT_POT` | 双虾火锅 | HOTPOT | bowl | bowl_fill | 2 | `F_SWEEP_SHRIMP` | 1180 | 25 | high |
| `D_HOTPOT_MIXED_HOT_POT` | 什锦火锅 | HOTPOT | bowl | bowl_fill | 30 | `F_LEAF_BOK_CHOY`、`F_CHUNK_BEEF`、`F_DOUGH_NOODLES`、`F_SWEEP_SHRIMP` | 2947 | 78 | high |
| `D_HOTPOT_SHRIMP_HOT_POT` | 虾火锅 | HOTPOT | bowl | bowl_fill | 2 | `F_SWEEP_SHRIMP` | 1180 | 25 | high |
| `D_V_BASIC_HOT_POT` | 基础火锅 | HOTPOT | bowl | bowl_fill | 22 | `F_LEAF_BOK_CHOY`、`F_DOUGH_NOODLES` | 1743 | 50 | high |
| `D_V_SHRIMP_HOT_POT` | 虾肉火锅 | HOTPOT | bowl | bowl_fill | 24 | `F_LEAF_BOK_CHOY`、`F_DOUGH_NOODLES`、`F_SWEEP_SHRIMP` | 2359 | 65 | high |
| `D_SUSHI_ASSORTED_SUSHI` | 什锦寿司 | SUSHI | plate | sushi | 10 | `F_SHEET_NORI_SEAWEED`、`F_GRAIN_RICE`、`F_SWEEP_FISH` | 2280 | 44 | high |
| `D_SUSHI_CUCUMBER_SUSHI` | 黄瓜寿司 | SUSHI | plate | sushi | 10 | `F_SWEEP_CUCUMBER`、`F_SHEET_NORI_SEAWEED`、`F_GRAIN_RICE` | 2280 | 44 | high |
| `D_SUSHI_FISH_SASHIMI` | 鱼肉刺身 | SUSHI | plate | sushi | 10 | `F_SWEEP_FISH` | 2280 | 44 | high |
| `D_SUSHI_FISH_SUSHI` | 鱼肉寿司 | SUSHI | plate | sushi | 10 | `F_SHEET_NORI_SEAWEED`、`F_SWEEP_FISH`、`F_GRAIN_RICE` | 2280 | 44 | high |
| `D_SUSHI_SHRIMP_SASHIMI` | 虾肉刺身 | SUSHI | plate | sushi | 10 | `F_SWEEP_SHRIMP` | 2280 | 44 | high |
| `D_V_FISH_AND_CUCUMBER_SUSHI` | 黄瓜鱼肉什锦寿司 | SUSHI | plate | sushi | 10 | `F_SWEEP_CUCUMBER`、`F_SHEET_NORI_SEAWEED`、`F_SWEEP_FISH`、`F_GRAIN_RICE` | 2280 | 45 | high |
| `D_V_PRAWN_SUSHI` | 虾肉寿司 | SUSHI | plate | sushi | 10 | `F_SHEET_NORI_SEAWEED`、`F_SWEEP_SHRIMP`、`F_GRAIN_RICE` | 2280 | 44 | high |
| `D_HOTDRINK_HOT_CHOCOLATE` | 热巧克力 | HOTDRINK | cup | cup_fill | 4 | `F_SHEET_CHOCOLATE` | 1068 | 24 | high |
| `D_V_HOT_CHOCOLATE` | 基础热巧克力 | HOTDRINK | cup | cup_fill | 5 | `F_SHEET_CHOCOLATE`、`F_BOTTLE_MILK` | 1188 | 27 | high |
| `D_V_HOT_CHOCOLATE_WITH_CREAM_AND_MARSHMALLOW` | 全料热巧克力 | HOTDRINK | cup | cup_fill | 7 | `F_SHEET_CHOCOLATE`、`F_DOUGH_MARSHMALLOW`、`F_BOTTLE_MILK`、`F_BOTTLE_CREAM` | 1592 | 35 | high |
| `D_V_HOT_CHOCOLATE_WITH_MARSHMALLOW` | 棉花糖热巧克力 | HOTDRINK | cup | cup_fill | 6 | `F_SHEET_CHOCOLATE`、`F_DOUGH_MARSHMALLOW`、`F_BOTTLE_MILK` | 1472 | 33 | high |
| `D_V_HOT_CHOCOLATE_WITH_WHIPPED_CREAM` | 奶油热巧克力 | HOTDRINK | cup | cup_fill | 7 | `F_SHEET_CHOCOLATE`、`F_BOTTLE_MILK`、`F_BOTTLE_CREAM`、`F_DOUGH_WHIPPED_CREAM` | 1428 | 31 | high |
| `D_V_TEA` | 热茶 | HOTDRINK | cup | cup_fill | 274 | `F_BOTTLE_HOT_WATER`、`F_GRAIN_TEA_LEAVES` | 1144 | 34 | high |
| `D_MILKSHAKE_BANANA_SMOOTHIE` | 香蕉奶昔 | MILKSHAKE | cup | cup_fill | 4 | `F_SWEEP_BANANA` | 1068 | 23 | high |
| `D_MILKSHAKE_PINEAPPLE_SMOOTHIE` | 菠萝奶昔 | MILKSHAKE | cup | cup_fill | 9 | `F_COMPOUND_PINEAPPLE` | 1068 | 26 | high |
| `D_MILKSHAKE_STRAWBERRY_SMOOTHIE` | 草莓奶昔 | MILKSHAKE | cup | cup_fill | 5 | `F_BULB_STRAWBERRY` | 1068 | 28 | high |
| `D_MILKSHAKE_WATERMELON_SMOOTHIE` | 西瓜奶昔 | MILKSHAKE | cup | cup_fill | 4 | `F_BULB_WATERMELON` | 1068 | 31 | high |
| `D_V_PINEAPPLE_AND_BANANA_SMOOTHIE` | 香蕉菠萝奶昔 | MILKSHAKE | cup | cup_fill | 10 | `F_SWEEP_BANANA`、`F_COMPOUND_PINEAPPLE` | 1352 | 33 | high |
| `D_V_TROPICAL_SMOOTHIE` | 热带水果奶昔 | MILKSHAKE | cup | cup_fill | 13 | `F_BULB_WATERMELON`、`F_SWEEP_BANANA`、`F_COMPOUND_PINEAPPLE`、`F_BULB_STRAWBERRY` | 1920 | 58 | high |
| `D_PIE_FRUIT_PIE` | 水果派 | PIE | plate | wedge | 11 | `F_DOUGH_DOUGH`、`F_BULB_APPLE` | 1976 | 38 | high |
| `D_PIE_MINCE_PIE` | 肉馅饼 | PIE | plate | wedge | 8 | `F_DOUGH_DOUGH`、`F_CHUNK_BEEF`、`F_SHEET_DRIED_FRUIT` | 1372 | 30 | high |
| `D_V_APPLE_PIE` | 苹果派 | PIE | plate | wedge | 11 | `F_BULB_EGG`、`F_BULB_APPLE`、`F_GRAIN_FLOUR` | 1976 | 38 | high |
| `D_V_BLACKBERRY_PIE` | 黑莓派 | PIE | plate | wedge | 11 | `F_BULB_EGG`、`F_COMPOUND_BLACKBERRY`、`F_GRAIN_FLOUR` | 1976 | 38 | high |
| `D_V_CHERRY_PIE` | 樱桃派 | PIE | plate | wedge | 11 | `F_BULB_EGG`、`F_BULB_CHERRY`、`F_GRAIN_FLOUR` | 1976 | 38 | high |
| `D_V_MIXED_FRUIT_PIE` | 双果派 | PIE | plate | wedge | 11 | `F_BULB_EGG`、`F_GRAIN_FLOUR`、`F_BULB_APPLE` | 1976 | 38 | high |
| `D_PIZZA_CHICKEN_PIZZA` | 鸡肉披萨 | PIZZA | plate | pile | 31 | `F_BOTTLE_KETCHUP`、`F_CHUNK_CHEESE`、`F_CHUNK_CHICKEN`、`F_DOUGH_DOUGH` | 3104 | 84 | high |
| `D_PIZZA_MARGHERITA_PIZZA` | 玛格丽特披萨 | PIZZA | plate | pile | 22 | `F_DOUGH_DOUGH`、`F_CHUNK_CHEESE`、`F_BOTTLE_KETCHUP` | 2290 | 62 | high |
| `D_PIZZA_OLIVE_PIZZA` | 橄榄披萨 | PIZZA | plate | pile | 31 | `F_BOTTLE_KETCHUP`、`F_CHUNK_CHEESE`、`F_BULB_OLIVES`、`F_DOUGH_DOUGH` | 3104 | 83 | high |
| `D_PIZZA_PEPPERONI_PIZZA` | 辣肠披萨 | PIZZA | plate | pile | 38 | `F_BOTTLE_KETCHUP`、`F_CHUNK_CHEESE`、`F_DOUGH_DOUGH`、`F_SWEEP_PEPPERONI` | 3104 | 89 | high |
| `D_V_MARGHERITA_PIZZA` | 基础披萨 | PIZZA | plate | pile | 29 | `F_BOTTLE_KETCHUP`、`F_CHUNK_CHEESE`、`F_DOUGH_DOUGH` | 2438 | 68 | high |
| `D_V_MUSHROOM_PIZZA` | 蘑菇披萨 | PIZZA | plate | pile | 31 | `F_BOTTLE_KETCHUP`、`F_CHUNK_CHEESE`、`F_COMPOUND_MUSHROOM`、`F_DOUGH_DOUGH` | 2718 | 76 | high |
| `D_BREAKFAST_BACON_EGG_BREAKFAST` | 培根鸡蛋早餐 | BREAKFAST | plate | row | 4 | `F_SHEET_BACON`、`F_BULB_EGG` | 2024 | 43 | high |
| `D_BREAKFAST_BACON_EGG_SAUSAGE_BREAKFAST` | 培根鸡蛋香肠早餐 | BREAKFAST | plate | row | 237 | `F_SWEEP_SAUSAGE`、`F_SHEET_BACON`、`F_BULB_EGG`、`F_GRAIN_BEANS` | 3133 | 89 | high |
| `D_BREAKFAST_BEANS_EGG_SAUSAGE_BREAKFAST` | 豆子鸡蛋香肠早餐 | BREAKFAST | plate | row | 236 | `F_SWEEP_SAUSAGE`、`F_BULB_EGG`、`F_GRAIN_BEANS` | 2639 | 78 | high |
| `D_BREAKFAST_BEANS_SAUSAGE_BREAKFAST` | 豆子香肠早餐 | BREAKFAST | plate | row | 234 | `F_SWEEP_SAUSAGE`、`F_GRAIN_BEANS` | 1973 | 65 | high |
| `D_BREAKFAST_COMPLETE_BREAKFAST` | 全套早餐 | BREAKFAST | plate | row | 237 | `F_SWEEP_SAUSAGE`、`F_SHEET_BACON`、`F_BULB_EGG`、`F_GRAIN_BEANS` | 3133 | 89 | high |
| `D_BURGER_BASIC_BURGER` | 基础汉堡 | BURGER | plate | stack | 56 | `F_DOUGH_BUN`、`F_CHUNK_BEEF` | 2346 | 82 | high |
| `D_BURGER_CHEESEBURGER` | 芝士汉堡 | BURGER | plate | stack | 64 | `F_DOUGH_BUN`、`F_CHUNK_BEEF`、`F_CHUNK_CHEESE` | 2986 | 102 | high |
| `D_BURGER_CHEESEBURGER_LETTUCE` | 芝士生菜汉堡 | BURGER | plate | stack | 78 | `F_DOUGH_BUN`、`F_CHUNK_BEEF`、`F_CHUNK_CHEESE`、`F_LEAF_LETTUCE` | 3652 | 126 | high |
| `D_BURGER_COMPLETE_BURGER` | 全套汉堡 | BURGER | plate | stack | 86 | `F_DOUGH_BUN`、`F_CHUNK_BEEF`、`F_LEAF_LETTUCE`、`F_BULB_TOMATO` | 3678 | 127 | high |
| `D_BURGER_DOUBLE_PATTY_PINEAPPLE_BURGER` | 双层菠萝肉饼汉堡 | BURGER | plate | stack | 64 | `F_DOUGH_BUN`、`F_CHUNK_BEEF`、`F_CHUNK_BEEF`、`F_COMPOUND_PINEAPPLE` | 3506 | 116 | high |
| `D_FRUIT_FRUIT_PLATTER` | 切块水果拼盘 | FRUIT | plate | grid | 7 | `F_COMPOUND_CHOPPED_FRUIT` | 1358 | 29 | high |
| `D_V_FRUIT_PLATTER` | 三色水果拼盘 | FRUIT | plate | grid | 31 | `F_BULB_PEACH`、`F_BULB_ORANGE`、`F_COMPOUND_GRAPES` | 2862 | 70 | high |
| `D_V_ORANGE_AND_GRAPE_PLATTER` | 橙葡拼盘 | FRUIT | plate | grid | 23 | `F_BULB_ORANGE`、`F_COMPOUND_GRAPES` | 2196 | 52 | high |
| `D_V_ORANGE_AND_PEACH_PLATTER` | 橙桃拼盘 | FRUIT | plate | grid | 15 | `F_BULB_PEACH`、`F_BULB_ORANGE` | 2196 | 52 | high |
| `D_V_PEACH_AND_GRAPE_PLATTER` | 桃葡拼盘 | FRUIT | plate | grid | 25 | `F_BULB_PEACH`、`F_COMPOUND_GRAPES` | 2196 | 54 | high |
| `D_KEBAB_PINEAPPLE_MUSHROOM_BEEF_KEBAB` | 菠萝蘑菇牛肉串 | KEBAB | plate | row | 16 | `F_CHUNK_BEEF`、`F_COMPOUND_MUSHROOM`、`F_COMPOUND_PINEAPPLE` | 2476 | 63 | high |
| `D_KEBAB_PINEAPPLE_MUSHROOM_TOMATO_KEBAB` | 菠萝蘑菇番茄串 | KEBAB | plate | row | 26 | `F_BULB_TOMATO`、`F_COMPOUND_MUSHROOM`、`F_COMPOUND_PINEAPPLE` | 2476 | 68 | high |
| `D_KEBAB_TOMATO_CHICKEN_BEEF_KEBAB` | 番茄鸡肉牛肉串 | KEBAB | plate | row | 25 | `F_CHUNK_BEEF`、`F_CHUNK_CHICKEN`、`F_BULB_TOMATO` | 2862 | 69 | high |
| `D_KEBAB_TOMATO_CHICKEN_KEBAB` | 番茄鸡肉串 | KEBAB | plate | row | 19 | `F_CHUNK_CHICKEN`、`F_BULB_TOMATO` | 2196 | 54 | high |
| `D_V_BEEF_MUSHROOM_AND_TOMATO_KEBAB` | 牛肉蘑菇番茄串 | KEBAB | plate | row | 25 | `F_CHUNK_BEEF`、`F_BULB_TOMATO`、`F_COMPOUND_MUSHROOM` | 2476 | 61 | high |
| `D_PANCAKE_BLUEBERRY_PANCAKE` | 蓝莓薄煎饼 | PANCAKE | plate | pancake | 8 | `F_BULB_EGG`、`F_BULB_BLUEBERRY`、`F_GRAIN_FLOUR` | 3044 | 59 | high |
| `D_PANCAKE_CHOCOLATE_PANCAKE` | 巧克力薄煎饼 | PANCAKE | plate | pancake | 15 | `F_SHEET_CHOCOLATE`、`F_BULB_EGG`、`F_GRAIN_FLOUR` | 2528 | 54 | high |
| `D_PANCAKE_HONEY_PANCAKE` | 蜂蜜薄煎饼 | PANCAKE | plate | pancake | 6 | `F_BULB_EGG`、`F_GRAIN_FLOUR`、`F_BOTTLE_HONEY` | 2312 | 45 | high |
| `D_PANCAKE_PANCAKE` | 薄煎饼 | PANCAKE | plate | pancake | 5 | `F_BULB_EGG`、`F_GRAIN_FLOUR` | 2144 | 39 | high |
| `D_PANCAKE_STRAWBERRY_PANCAKE` | 草莓薄煎饼 | PANCAKE | plate | pancake | 11 | `F_BULB_EGG`、`F_BULB_STRAWBERRY`、`F_GRAIN_FLOUR` | 2996 | 70 | high |
| `D_PASTA_BEEF_PASTA` | 牛肉意面 | PASTA | plate | pile | 23 | `F_CHUNK_BEEF`、`F_DOUGH_PASTA` | 2024 | 52 | high |
| `D_PASTA_MUSHROOM_PASTA` | 蘑菇意面 | PASTA | plate | pile | 19 | `F_COMPOUND_MUSHROOM`、`F_DOUGH_PASTA` | 1638 | 46 | high |
| `D_PASTA_SEAFOOD_PASTA` | 海鲜意面 | PASTA | plate | pile | 17 | `F_DOUGH_PASTA` | 1358 | 36 | high |
| `D_PASTA_TOMATO_PASTA` | 番茄意面 | PASTA | plate | pile | 33 | `F_BULB_TOMATO`、`F_DOUGH_PASTA` | 2024 | 58 | high |
| `D_V_FISH_AND_PRAWN_PASTA` | 鱼肉虾肉意面 | PASTA | plate | pile | 28 | `F_DOUGH_PASTA`、`F_SWEEP_FISH`、`F_SWEEP_SHRIMP` | 2640 | 73 | high |
| `D_SMOOTHIE_BANANA_S_MORE` | 香蕉斯慕 | SMORE | plate | smore | 10 | `F_SHEET_GRAHAM_CRACKER`、`F_DOUGH_MARSHMALLOW`、`F_SWEEP_BANANA` | 1696 | 41 | high |
| `D_SMOOTHIE_BASIC_S_MORE` | 基础斯慕 | SMORE | plate | smore | 3 | `F_SHEET_GRAHAM_CRACKER`、`F_DOUGH_MARSHMALLOW` | 1312 | 26 | high |
| `D_SMOOTHIE_CHOCOLATE_S_MORE` | 巧克力斯慕 | SMORE | plate | smore | 4 | `F_SHEET_GRAHAM_CRACKER`、`F_SHEET_CHOCOLATE`、`F_DOUGH_MARSHMALLOW` | 1432 | 29 | high |
| `D_SMOOTHIE_FRUIT_S_MORE` | 水果斯慕 | SMORE | plate | smore | 3 | `F_SHEET_GRAHAM_CRACKER`、`F_DOUGH_MARSHMALLOW` | 1312 | 26 | high |
| `D_SMOOTHIE_STRAWBERRY_S_MORE` | 草莓斯慕 | SMORE | plate | smore | 7 | `F_SHEET_GRAHAM_CRACKER`、`F_DOUGH_MARSHMALLOW`、`F_BULB_STRAWBERRY` | 1700 | 43 | high |
| `D_STEW_VEGETABLE_STEW` | 炖菜 | STEW | bowl | bowl_fill | 6 | `F_BULB_POTATO`、`F_CHUNK_BEEF` | 1312 | 26 | high |
| `D_V_BEEF_STEW` | 土豆炖牛肉 | STEW | bowl | bowl_fill | 6 | `F_CHUNK_BEEF`、`F_BULB_POTATO` | 1312 | 26 | high |
| `D_V_MIXED_STEW` | 什锦炖菜 | STEW | bowl | bowl_fill | 6 | `F_SWEEP_CARROT`、`F_CHUNK_BEEF`、`F_BULB_POTATO`、`F_BULB_ONION` | 1312 | 26 | high |
| `D_V_POTATO_AND_CARROT_STEW` | 土豆胡萝卜炖菜 | STEW | bowl | bowl_fill | 6 | `F_SWEEP_CARROT`、`F_BULB_POTATO` | 1312 | 26 | high |
| `D_V_POTATO_AND_ONION_STEW` | 土豆洋葱炖菜 | STEW | bowl | bowl_fill | 6 | `F_BULB_POTATO`、`F_BULB_ONION` | 1312 | 26 | high |
| `D_DESSERT_CHRISTMAS_DESSERT` | 圣诞甜点 | DESSERT | plate | pile | 10 | `F_SHEET_DRIED_FRUIT` | 1682 | 34 | high |
| `D_DESSERT_CHRISTMAS_PUDDING` | 圣诞布丁 | DESSERT | plate | pile | 9 | `F_SHEET_DRIED_FRUIT`、`F_BOTTLE_CREAM` | 2300 | 45 | high |
| `D_V_CHRISTMAS_DESSERT` | 果干圣诞甜点 | DESSERT | plate | pile | 10 | `F_BULB_EGG`、`F_SHEET_DRIED_FRUIT`、`F_GRAIN_FLOUR` | 1682 | 34 | high |
| `D_V_CHRISTMAS_DESSERT_WITH_ORANGE` | 香橙果干甜点 | DESSERT | plate | pile | 10 | `F_BULB_EGG`、`F_BULB_ORANGE`、`F_SHEET_DRIED_FRUIT`、`F_GRAIN_FLOUR` | 1682 | 34 | high |
| `D_STEAM_BEEF_DUMPLINGS` | 牛肉蒸饺 | STEAM | plate | bowl_fill | 247 | `F_CHUNK_BEEF`、`F_GRAIN_FLOUR` | 2023 | 61 | high |
| `D_STEAM_CARROT_DUMPLINGS` | 胡萝卜蒸饺 | STEAM | plate | bowl_fill | 249 | `F_SWEEP_CARROT`、`F_GRAIN_FLOUR` | 2023 | 67 | high |
| `D_STEAM_SHRIMP_DUMPLINGS` | 虾肉蒸饺 | STEAM | plate | bowl_fill | 243 | `F_GRAIN_FLOUR`、`F_SWEEP_SHRIMP` | 1973 | 61 | high |
| `D_STEAM_STEAMED_FISH` | 清蒸鱼 | STEAM | plate | bowl_fill | 10 | `F_SWEEP_FISH` | 1530 | 38 | high |
| `D_BURRITO_BEEF_BURRITO` | 牛肉卷饼 | BURRITO | plate | wrap | 9 | `F_CHUNK_BEEF`、`F_GRAIN_RICE`、`F_SHEET_FAJITA` | 1668 | 32 | high |
| `D_BURRITO_CHICKEN_BURRITO` | 鸡肉卷饼 | BURRITO | plate | wrap | 9 | `F_CHUNK_CHICKEN`、`F_GRAIN_RICE`、`F_SHEET_FAJITA` | 1668 | 32 | high |
| `D_BURRITO_MUSHROOM_BURRITO` | 蘑菇卷饼 | BURRITO | plate | wrap | 9 | `F_COMPOUND_MUSHROOM`、`F_GRAIN_RICE`、`F_SHEET_FAJITA` | 1668 | 32 | high |
| `D_DONUT_CHOCOLATE_DONUT` | 巧克力甜甜圈 | DONUT | plate | ring | 244 | `F_SHEET_CHOCOLATE`、`F_BULB_EGG`、`F_GRAIN_FLOUR` | 2517 | 71 | high |
| `D_DONUT_HONEY_DONUT` | 蜂蜜甜甜圈 | DONUT | plate | ring | 244 | `F_BULB_EGG`、`F_GRAIN_FLOUR`、`F_BOTTLE_HONEY` | 2143 | 62 | high |
| `D_DONUT_RASPBERRY_DONUT` | 树莓甜甜圈 | DONUT | plate | ring | 278 | `F_BULB_EGG`、`F_COMPOUND_RASPBERRY`、`F_GRAIN_FLOUR` | 2689 | 90 | high |
| `D_RAVIOLI_BEEF_RAVIOLI` | 牛肉意式饺 | RAVIOLI | plate | pile | 18 | `F_DOUGH_PASTA`、`F_CHUNK_BEEF`、`F_BULB_TOMATO` | 3104 | 61 | high |
| `D_RAVIOLI_CARROT_RAVIOLI` | 胡萝卜意式饺 | RAVIOLI | plate | pile | 18 | `F_DOUGH_PASTA`、`F_SWEEP_CARROT`、`F_CHUNK_CHEESE` | 3104 | 61 | high |
| `D_RAVIOLI_SHRIMP_RAVIOLI` | 虾肉意式饺 | RAVIOLI | plate | pile | 18 | `F_DOUGH_PASTA`、`F_SWEEP_SHRIMP`、`F_BULB_TOMATO` | 3104 | 61 | high |
| `D_SOUP_ONION_BROCCOLI_CHEESE_SOUP` | 洋葱西兰花奶酪汤 | SOUP | bowl | bowl_fill | 36 | `F_COMPOUND_BROCCOLI`、`F_CHUNK_CHEESE`、`F_BULB_ONION` | 2502 | 73 | high |
| `D_SOUP_ONION_POTATO_CARROT_SOUP` | 洋葱土豆胡萝卜汤 | SOUP | bowl | bowl_fill | 43 | `F_SWEEP_CARROT`、`F_BULB_POTATO`、`F_BULB_ONION` | 2476 | 73 | high |
| `D_SOUP_ONION_POTATO_LEEK_SOUP` | 洋葱土豆韭葱汤 | SOUP | bowl | bowl_fill | 38 | `F_BULB_POTATO`、`F_SWEEP_LEEK`、`F_BULB_ONION` | 2476 | 74 | high |
| `D_CURRY_CURRY` | 咖喱 | CURRY | bowl | bowl_fill | 5 | `F_GRAIN_RICE`、`F_CHUNK_BEEF` | 1296 | 27 | low |
| `D_V_CURRY` | 咖喱 | CURRY | bowl | bowl_fill | 5 | `F_GRAIN_RICE`、`F_CHUNK_BEEF` | 1296 | 27 | low |
| `D_OC1_TURKEY_DINNER` | 火鸡大餐 | OC1 | plate | pile | 2 | `F_CHUNK_CHICKEN` | 1358 | 27 | high |
| `D_TACO_TACO` | 塔可 | TACO | plate | pile | 8 | `F_DOUGH_DOUGH`、`F_CHUNK_BEEF`、`F_LEAF_LETTUCE`、`F_CHUNK_CHEESE`、`F_BULB_TOMATO` | 1492 | 31 | high |

## 6. 预算

- 173 件合计 **399,413 面 / 10.22 MB**，平均 2.8 个零件/件
- 最大 `D_V_CHICKEN_BURGER_WITH_CHEESE_AND_GREEN_SODA` 4258 面，最小 `D_MILKSHAKE_BANANA_SMOOTHIE` 1068 面
- 面数档上限 8000，实际最大 4258，离上限还有余量；加配料不会爆
- 容器几何是共享的（同一套 builder 现建），GLB 里是实打实的网格，不吃实例化

置信度 `low` 的 2 件：`D_CURRY_CURRY`、`D_V_CURRY` —— 清单里只有名字没有配料，
按菜名关键词兜底拼的，颜色和件数可能和原作有出入。

## 7. 复现

```bash
BLENDER=/Applications/Blender.app/Contents/MacOS/Blender
python3 tools/gen_dish_spec.py                            # 生成 dish_spec_table.py（173 条）
DRACO=0 $BLENDER -b --factory-startup -P scripts/build_dish.py   # 173 件 + meta
python3 scripts/check_food.py --require-full              # K/L 组断言（菜品）
python3 scripts/doc_dish.py                               # 重写本文档
```

依赖顺序：`build_food.py`（食材四态）必须先跑完 —— 菜品拼的是食材零件，
零件没建出来就拼不出东西。
