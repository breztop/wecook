# 物品索引 CATALOG · 558 件 GLB 逐件表

> 本文件是交付包的**总索引**：每个 GLB 是什么、多大、多少面、给谁用。
> 机读版是同目录的 `meta/catalog.json`，一条记录对应一个 GLB。
> 包内路径：`models/<ID>.glb`；下文 `out/…` 指源码树的中间产物。

## 0. 怎么读

| 项 | 约定 |
| --- | --- |
| 单位 | 米。格距 `cell = 0.6`，台面高 `0.39`，地面顶面 `z = 0` |
| 轴向 | 交付 glTF 为 **Y 上**；源 Blender 为 Z 上，导出时换算 |
| 原点 | 一律 **底面中心**；`bbox` 的最小 Y 为 0，可直接落地 |
| 尺寸 | 宽 × 高 × 深（X × Y × Z），不是 W×D×H |
| 面数 | 三角面；单件上限见 README 的面数预算表 |
| 压缩 | 全部 `DRACO = 0`，Godot 4.x 可直接读 |
| 状态 | 食材四态 `RAW / CUT / COOK / BURN`；文件名后缀即状态 |

ID 前缀决定类别：`F_` 食材、`K_` 厨具与容器、`D_` 成品菜、
`S_` 主题、`M_` 机关、`T_/W_/C_/P_` 场景模块、`FU_` 家具。
`D_V_` 是由配方变体单独出件的菜，meta 里带 `variantOf` 指回原型。
每件在 `source/blend/<ID>.blend` 有一份同名 Blender 源文件，
由 GLB 导入生成，节点层级与对象名和交付件一致。

## 1. 总览

| 类别 | 件数 | 面数 | 体积 | 章节 |
| --- | ---: | ---: | ---: | --- |
| 食材 | 276 | 918,473 | 19.59 MB | [2-食材](#2-食材) |
| 成品菜 | 173 | 399,413 | 10.22 MB | [3-成品菜](#3-成品菜) |
| 厨具/容器 | 26 | 39,400 | 0.85 MB | [4-厨具与容器](#4-厨具与容器) |
| 锅内状态/半成品 | 9 | 30,139 | 0.94 MB | [5-锅内状态与半成品](#5-锅内状态与半成品) |
| 关卡主题 | 21 | 34,252 | 1.04 MB | [6-关卡主题](#6-关卡主题) |
| 机关装置 | 19 | 17,190 | 0.40 MB | [7-机关](#7-机关) |
| 场景模块 | 21 | 1,996 | 0.17 MB | [8-场景模块](#8-场景模块) |
| 家具 | 13 | 5,500 | 0.17 MB | [9-家具](#9-家具) |
| **合计** | **558** | **1,446,363** | **33.37 MB** | |

另有 **139 关**关卡清单（[关卡映射](../../../../wecook/assets/scenes/themes/reference.json)）与 **3 套**可拼装厨房（`meta/layouts.json`），见第 10、11 节。

## 2. 食材 69 件 / 276 GLB

每件食材四个状态各一个 GLB：`<ID>_RAW.glb` / `_CUT` / `_COOK` / `_BURN`。
表里面数按 `RAW / CUT / COOK / BURN` 顺序；不可煮的件四态共享同一几何。
`切件 / 熟制` 两列看的是**菜品配方里实际有没有这样用**，不是能不能。

| ID | 中文 | 英文 | 族 | 尺寸 W×H×D（RAW） | 面数 生/切/熟/焦 | 菜品里切件 | 菜品里熟制 | 用于菜品 |
| --- | --- | --- | --- | --- | ---: | :---: | :---: | ---: |
| `F_BULB_APPLE` | 苹果 | Apple | 球果类 | 0.128 × 0.116 × 0.127 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 3 |
| `F_BULB_BLUEBERRY` | 蓝莓 | Blueberry | 球果类 | 0.050 × 0.046 × 0.051 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 1 |
| `F_BULB_CHERRY` | 樱桃 | Cherry | 球果类 | 0.046 × 0.098 × 0.047 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 6 |
| `F_BULB_EGG` | 鸡蛋 | Egg | 球果类 | 0.046 × 0.062 × 0.046 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 25 |
| `F_BULB_OLIVES` | 橄榄 | Olives | 球果类 | 0.056 × 0.051 × 0.049 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 1 |
| `F_BULB_ONION` | 洋葱 | Onion | 球果类 | 0.106 × 0.132 × 0.106 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 26 |
| `F_BULB_ORANGE` | 橙子 | Orange | 球果类 | 0.124 × 0.123 × 0.126 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 8 |
| `F_BULB_PEACH` | 桃子 | Peach | 球果类 | 0.114 × 0.108 × 0.116 | 3,990/5,386/3,990/3,990 | ✓ | — | 3 |
| `F_BULB_POTATO` | 土豆 | Potato | 球果类 | 0.138 × 0.092 × 0.108 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 36 |
| `F_BULB_STRAWBERRY` | 草莓 | Strawberry | 球果类 | 0.076 × 0.095 × 0.070 | 3,988/5,386/3,988/3,988 | ✓ | ✓ | 5 |
| `F_BULB_TOMATO` | 番茄 | Tomato | 球果类 | 0.138 × 0.124 × 0.137 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 19 |
| `F_BULB_WATERMELON` | 西瓜 | Watermelon | 球果类 | 0.237 × 0.212 × 0.234 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 3 |
| `F_SWEEP_BANANA` | 香蕉 | Banana | 条状类 | 0.154 × 0.041 × 0.062 | 4,274/6,074/4,274/4,274 | ✓ | ✓ | 4 |
| `F_SWEEP_CARROT` | 胡萝卜 | Carrot | 条状类 | 0.155 × 0.068 × 0.051 | 4,274/5,770/4,274/4,274 | ✓ | ✓ | 15 |
| `F_SWEEP_CUCUMBER` | 黄瓜 | Cucumber | 条状类 | 0.150 × 0.048 × 0.049 | 4,274/5,770/4,274/4,274 | ✓ | ✓ | 8 |
| `F_SWEEP_FISH` | 鱼 | Fish | 条状类 | 0.154 × 0.061 × 0.070 | 4,500/5,476/4,500/4,500 | ✓ | ✓ | 8 |
| `F_SWEEP_LEEK` | 韭葱 | Leek | 条状类 | 0.146 × 0.079 × 0.040 | 4,274/5,770/4,274/4,274 | ✓ | ✓ | 1 |
| `F_SWEEP_PEPPERONI` | 意大利辣香肠 | Pepperoni | 条状类 | 0.111 × 0.037 × 0.037 | 4,274/5,770/4,274/4,274 | ✓ | ✓ | 1 |
| `F_SWEEP_SAUSAGE` | 香肠 | Sausage | 条状类 | 0.138 × 0.045 × 0.045 | 4,274/5,770/4,274/4,274 | ✓ | ✓ | 11 |
| `F_SWEEP_SHRIMP` | 虾 | Shrimp / Prawn | 条状类 | 0.109 × 0.032 × 0.063 | 4,274/5,770/4,274/4,274 | ✓ | ✓ | 9 |
| `F_SWEEP_VANILLA` | 香草 | Vanilla | 条状类 | 0.144 × 0.012 × 0.015 | 4,274/5,770/4,274/4,274 | — | — | 4 |
| `F_LEAF_BOK_CHOY` | 小白菜 | Bok Choy | 叶菜类 | 0.136 × 0.100 × 0.149 | 6,000/7,947/6,000/6,000 | ✓ | ✓ | 4 |
| `F_LEAF_LETTUCE` | 生菜 | Lettuce | 叶菜类 | 0.158 × 0.047 × 0.158 | 5,890/7,950/5,890/5,890 | ✓ | ✓ | 12 |
| `F_LEAF_SPRING_ONION` | 葱 | Spring Onion | 叶菜类 | 0.094 × 0.126 × 0.099 | 5,890/7,950/5,890/5,890 | — | — | — |
| `F_CHUNK_BEEF` | 牛肉 | Beef | 块状类 | 0.104 × 0.055 × 0.084 | 2,720/3,846/2,696/2,704 | ✓ | ✓ | 28 |
| `F_CHUNK_BEEF_JOINT` | 大块牛肉 | Beef Joint | 块状类 | 0.217 × 0.140 × 0.158 | 2,712/3,912/2,712/2,712 | — | — | — |
| `F_CHUNK_CHEESE` | 奶酪 | Cheese | 块状类 | 0.065 × 0.095 × 0.112 | 2,850/3,846/2,850/2,850 | ✓ | ✓ | 17 |
| `F_CHUNK_CHICKEN` | 鸡肉 | Chicken | 块状类 | 0.188 × 0.120 × 0.138 | 2,648/3,660/2,648/2,632 | ✓ | ✓ | 23 |
| `F_CHUNK_ICE` | 冰块 | Ice | 块状类 | 0.069 × 0.052 × 0.061 | 2,850/3,268/2,850/2,850 | — | — | 4 |
| `F_CHUNK_PORK` | 猪肉 | Pork | 块状类 | 0.094 × 0.050 × 0.084 | 2,704/3,846/2,680/2,672 | — | — | 2 |
| `F_GRAIN_BEANS` | 豆子 | Beans | 谷物类 | 0.144 × 0.044 × 0.144 | 2,682/2,602/2,410/2,682 | — | ✓ | 4 |
| `F_GRAIN_FLOUR` | 面粉 | Flour | 谷物类 | 0.140 × 0.043 × 0.140 | 2,702/2,626/2,702/2,702 | — | ✓ | 24 |
| `F_GRAIN_ICE_CREAM_FLOAT_TOPPINGS` | 冰淇淋苏打配料 | Ice Cream Float Toppings | 谷物类 | 0.144 × 0.057 × 0.144 | 2,686/2,598/2,686/2,686 | — | — | 4 |
| `F_GRAIN_RICE` | 大米 | Rice | 谷物类 | 0.136 × 0.035 × 0.136 | 2,714/2,610/2,714/2,714 | — | ✓ | 10 |
| `F_GRAIN_SPICES` | 香料 | Spices | 谷物类 | 0.140 × 0.033 × 0.140 | 2,706/2,602/2,706/2,706 | — | — | — |
| `F_GRAIN_TEA_LEAVES` | 茶叶 | Tea Leaves | 谷物类 | 0.140 × 0.033 × 0.140 | 2,772/2,622/2,772/2,772 | — | ✓ | 1 |
| `F_DOUGH_BUN` | 汉堡面包 | Bun | 面团类 | 0.108 × 0.065 × 0.110 | 3,800/4,792/3,800/3,800 | — | ✓ | 21 |
| `F_DOUGH_DOUGH` | 面团 | Dough | 面团类 | 0.101 × 0.049 × 0.104 | 3,512/5,130/3,512/3,512 | — | ✓ | 9 |
| `F_DOUGH_HOT_DOG_BUN` | 热狗面包 | Hot Dog Bun | 面团类 | 0.133 × 0.046 × 0.054 | 3,800/5,120/3,800/3,800 | — | ✓ | 7 |
| `F_DOUGH_MARSHMALLOW` | 棉花糖 | Marshmallow | 面团类 | 0.053 × 0.042 × 0.053 | 4,000/4,192/4,000/4,000 | — | ✓ | 7 |
| `F_DOUGH_NOODLES` | 面条 | Noodles | 面团类 | 0.151 × 0.026 × 0.043 | 4,000/5,376/4,000/4,000 | — | ✓ | 4 |
| `F_DOUGH_PASTA` | 意面 | Pasta | 面团类 | 0.148 × 0.021 × 0.038 | 3,800/5,130/3,800/3,800 | — | ✓ | 8 |
| `F_DOUGH_WHIPPED_CREAM` | 打发奶油 | Whipped Cream | 面团类 | 0.064 × 0.079 × 0.062 | 3,872/4,580/3,872/3,872 | — | — | 1 |
| `F_SHEET_BACON` | 培根 | Bacon | 片状类 | 0.153 × 0.022 × 0.054 | 984/1,146/984/984 | — | ✓ | 3 |
| `F_SHEET_CHOCOLATE` | 巧克力 | Chocolate | 片状类 | 0.115 × 0.018 × 0.058 | 744/908/744/744 | — | ✓ | 14 |
| `F_SHEET_DRIED_FRUIT` | 果干 | Dried Fruit | 片状类 | 0.118 × 0.022 × 0.081 | 880/884/880/880 | — | ✓ | 5 |
| `F_SHEET_FAJITA` | 墨西哥薄饼 | Fajita / Tortilla | 片状类 | 0.150 × 0.106 × 0.150 | 1,152/1,216/1,152/1,152 | — | ✓ | 3 |
| `F_SHEET_GRAHAM_CRACKER` | 全麦饼干 | Graham Cracker | 片状类 | 0.111 × 0.022 × 0.090 | 776/772/776/776 | — | ✓ | 5 |
| `F_SHEET_NORI_SEAWEED` | 海苔 | Nori Seaweed | 片状类 | 0.148 × 0.017 × 0.153 | 896/2,760/896/896 | — | ✓ | 5 |
| `F_SHEET_SLICED_BUN` | 切片面包 | Sliced Bun | 片状类 | 0.119 × 0.043 × 0.113 | 2,032/2,208/2,032/2,032 | — | — | — |
| `F_COMPOUND_BLACKBERRY` | 黑莓 | Blackberry | 复合类 | 0.057 × 0.053 × 0.057 | 2,400/2,400/2,080/2,400 | ✓ | ✓ | 1 |
| `F_COMPOUND_BROCCOLI` | 西兰花 | Broccoli | 复合类 | 0.162 × 0.160 × 0.167 | 5,510/7,438/5,510/5,510 | ✓ | ✓ | 5 |
| `F_COMPOUND_CHOPPED_FRUIT` | 切块水果 | Chopped Fruit | 复合类 | 0.117 × 0.061 × 0.092 | 5,510/7,438/5,510/5,510 | — | — | 1 |
| `F_COMPOUND_CORN` | 玉米 | Corn | 复合类 | 0.152 × 0.050 × 0.078 | 5,800/6,762/5,800/5,800 | ✓ | — | 4 |
| `F_COMPOUND_GRAPES` | 葡萄 | Grapes | 复合类 | 0.096 × 0.110 × 0.096 | 4,832/4,832/4,192/4,832 | ✓ | — | 3 |
| `F_COMPOUND_MUSHROOM` | 蘑菇 | Mushroom | 复合类 | 0.081 × 0.087 × 0.081 | 4,608/4,896/4,608/4,608 | ✓ | ✓ | 6 |
| `F_COMPOUND_PINEAPPLE` | 菠萝 | Pineapple | 复合类 | 0.145 × 0.245 × 0.146 | 5,510/7,438/5,510/5,510 | ✓ | ✓ | 6 |
| `F_COMPOUND_RASPBERRY` | 树莓 | Raspberry | 复合类 | 0.062 × 0.061 × 0.063 | 2,760/2,760/2,440/2,760 | ✓ | ✓ | 1 |
| `F_BOTTLE_CHERRY_SODA` | 樱桃汽水 | Cherry Soda | 瓶装类 | 0.060 × 0.149 × 0.060 | 692/692/692/692 | — | — | 2 |
| `F_BOTTLE_CREAM` | 奶油 | Cream | 瓶装类 | 0.056 × 0.131 × 0.056 | 570/570/570/570 | — | — | 3 |
| `F_BOTTLE_GREEN_SODA` | 绿色汽水 | Green Soda | 瓶装类 | 0.060 × 0.149 × 0.060 | 692/692/692/692 | — | — | 3 |
| `F_BOTTLE_HONEY` | 蜂蜜 | Honey | 瓶装类 | 0.106 × 0.120 × 0.060 | 698/698/698/698 | — | — | 6 |
| `F_BOTTLE_HOT_WATER` | 热水 | Hot Water | 瓶装类 | 0.060 × 0.149 × 0.060 | 692/692/692/692 | — | — | 1 |
| `F_BOTTLE_KETCHUP` | 番茄酱 | Ketchup | 瓶装类 | 0.052 × 0.149 × 0.052 | 570/570/570/570 | — | — | 9 |
| `F_BOTTLE_MILK` | 牛奶 | Milk | 瓶装类 | 0.062 × 0.149 × 0.062 | 610/610/610/610 | — | — | 8 |
| `F_BOTTLE_MUSTARD` | 芥末酱 | Mustard | 瓶装类 | 0.052 × 0.149 × 0.052 | 570/570/570/570 | — | — | 3 |
| `F_BOTTLE_ORANGE_SODA` | 橙色汽水 | Orange Soda | 瓶装类 | 0.060 × 0.149 × 0.060 | 692/692/692/692 | — | — | — |
| `F_BOTTLE_RED_SODA` | 红色汽水 | Red Soda | 瓶装类 | 0.060 × 0.149 × 0.060 | 692/692/692/692 | — | — | 3 |
| `F_BOTTLE_YELLOW_SODA` | 黄色汽水 | Yellow Soda | 瓶装类 | 0.060 × 0.149 × 0.060 | 692/692/692/692 | — | — | 2 |

> 四态差异：`CUT` 是切件（片/丁/条按族），`COOK` 是熟制配色，
> `BURN` 是焦化配色；切过的件再煮仍是 `CUT` 几何 + 熟色，不另出文件。

## 3. 成品菜 173 件

一件菜 = 1 个容器 + N 个已建食材零件；容器节点名 `<ID>_container`，
内容节点名 `<ID>_content`，摆位由 `layout` 字段驱动。

| ID | 中文 | 英文 | 组 | 容器/摆位 | 配料 | 面数 | 关卡 | 备注 |
| --- | --- | --- | --- | --- | --- | ---: | ---: | --- |
| `D_BREAKFAST_COMPLETE_BREAKFAST` | 全套早餐 | Complete Breakfast | 英式早餐 | 盘 / 横排 | 香肠、培根、鸡蛋、豆子 | 3,133 | 4 | — |
| `D_BREAKFAST_BACON_EGG_BREAKFAST` | 培根鸡蛋早餐 | Bacon and Egg Breakfast | 英式早餐 | 盘 / 横排 | 培根、鸡蛋 | 2,024 | — | — |
| `D_BREAKFAST_BACON_EGG_SAUSAGE_BREAKFAST` | 培根鸡蛋香肠早餐 | Bacon, Egg and Sausage Breakfast | 英式早餐 | 盘 / 横排 | 香肠、培根、鸡蛋、豆子 | 3,133 | — | — |
| `D_BREAKFAST_BEANS_SAUSAGE_BREAKFAST` | 豆子香肠早餐 | Beans and Sausage Breakfast | 英式早餐 | 盘 / 横排 | 香肠、豆子 | 1,973 | — | — |
| `D_BREAKFAST_BEANS_EGG_SAUSAGE_BREAKFAST` | 豆子鸡蛋香肠早餐 | Beans, Egg and Sausage Breakfast | 英式早餐 | 盘 / 横排 | 香肠、鸡蛋、豆子 | 2,639 | — | — |
| `D_BURGER_COMPLETE_BURGER` | 全套汉堡 | Complete Burger | 汉堡 | 盘 / 叠高 | 汉堡面包、牛肉、生菜、番茄 | 3,678 | 4 | — |
| `D_BURGER_DOUBLE_PATTY_PINEAPPLE_BURGER` | 双层菠萝肉饼汉堡 | Double Patty with Pineapple Burger | 汉堡 | 盘 / 叠高 | 汉堡面包、牛肉、牛肉、菠萝 | 3,506 | — | — |
| `D_BURGER_BASIC_BURGER` | 基础汉堡 | Basic Burger | 汉堡 | 盘 / 叠高 | 汉堡面包、牛肉 | 2,346 | 14 | — |
| `D_BURGER_CHEESEBURGER` | 芝士汉堡 | Cheeseburger | 汉堡 | 盘 / 叠高 | 汉堡面包、牛肉、奶酪 | 2,986 | 8 | — |
| `D_BURGER_CHEESEBURGER_LETTUCE` | 芝士生菜汉堡 | Cheeseburger with Lettuce | 汉堡 | 盘 / 叠高 | 汉堡面包、牛肉、奶酪、生菜 | 3,652 | — | — |
| `D_BURRITO_BEEF_BURRITO` | 牛肉卷饼 | Beef Burrito | 卷饼 | 盘 / 卷筒 | 牛肉、大米、墨西哥薄饼 | 1,668 | 6 | — |
| `D_BURRITO_MUSHROOM_BURRITO` | 蘑菇卷饼 | Mushroom Burrito | 卷饼 | 盘 / 卷筒 | 蘑菇、大米、墨西哥薄饼 | 1,668 | 4 | — |
| `D_BURRITO_CHICKEN_BURRITO` | 鸡肉卷饼 | Chicken Burrito | 卷饼 | 盘 / 卷筒 | 鸡肉、大米、墨西哥薄饼 | 1,668 | 4 | — |
| `D_V_CHOCOLATE_MOONCAKE` | 巧克力月饼 | Chocolate Mooncake | 蛋糕 | 盘 / 扇形 | 巧克力、鸡蛋、面粉 | 2,517 | 5 | 变体 ← 胡萝卜蛋糕 |
| `D_CAKE_CHOCOLATE_CAKE` | 巧克力蛋糕 | Chocolate Cake | 蛋糕 | 盘 / 扇形 | 巧克力、鸡蛋、面粉、蜂蜜 | 2,637 | 4 | — |
| `D_CAKE_CHERRY_CAKE` | 樱桃蛋糕 | Cherry Cake | 蛋糕 | 盘 / 扇形 | 鸡蛋、樱桃、面粉、蜂蜜 | 2,809 | — | — |
| `D_CAKE_CARROT_CAKE` | 胡萝卜蛋糕 | Carrot Cake | 蛋糕 | 盘 / 扇形 | 胡萝卜、鸡蛋、面粉、蜂蜜 | 2,809 | 5 | — |
| `D_V_STRAWBERRY_MOONCAKE` | 草莓月饼 | Strawberry Mooncake | 蛋糕 | 盘 / 扇形 | 鸡蛋、草莓、面粉 | 2,689 | — | 变体 ← 胡萝卜蛋糕 |
| `D_CAKE_HONEY_CAKE` | 蜂蜜蛋糕 | Honey Cake | 蛋糕 | 盘 / 扇形 | 鸡蛋、面粉、蜂蜜 | 2,143 | 3 | — |
| `D_V_WATERMELON_MOONCAKE` | 西瓜月饼 | Watermelon Mooncake | 蛋糕 | 盘 / 扇形 | 鸡蛋、西瓜、面粉 | 2,689 | — | 变体 ← 胡萝卜蛋糕 |
| `D_COMBO_BURGER_ONION` | 汉堡洋葱 | Burger with Onion | 套餐拼盘 | 托盘 / 套餐 | 牛肉、洋葱、汉堡面包、土豆 | 3,888 | — | — |
| `D_COMBO_BURGER_ONION_RED_SODA` | 汉堡洋葱红汽水 | Burger with Onion and Red Soda | 套餐拼盘 | 托盘 / 套餐 | 洋葱、红色汽水、汉堡面包、土豆 | 3,826 | — | — |
| `D_COMBO_BURGER_RED_SODA` | 汉堡红汽水 | Burger with Red Soda | 套餐拼盘 | 托盘 / 套餐 | 牛肉、红色汽水、汉堡面包、土豆 | 3,926 | — | — |
| `D_COMBO_BURGER_FRIES` | 汉堡薯条 | Burger with Fries | 套餐拼盘 | 托盘 / 套餐 | 牛肉、土豆、汉堡面包 | 3,590 | 1 | — |
| `D_COMBO_BURGER_FRIES_GREEN_SODA` | 汉堡薯条绿汽水 | Burger with Fries and Green Soda | 套餐拼盘 | 托盘 / 套餐 | 绿色汽水、土豆、汉堡面包 | 3,528 | 1 | — |
| `D_COMBO_BURGER_CHEESE_ONION` | 芝士汉堡洋葱 | Burger with Cheese and Onion | 套餐拼盘 | 托盘 / 套餐 | 洋葱、奶酪、汉堡面包、土豆 | 3,822 | — | — |
| `D_COMBO_BURGER_CHEESE_FRIES` | 芝士汉堡薯条 | Burger with Cheese and Fries | 套餐拼盘 | 托盘 / 套餐 | 奶酪、土豆、汉堡面包 | 3,524 | — | — |
| `D_COMBO_BURGER_CHEESE_YELLOW_SODA` | 芝士汉堡黄汽水 | Burger with Cheese and Yellow Soda | 套餐拼盘 | 托盘 / 套餐 | 奶酪、黄色汽水、汉堡面包、土豆 | 3,860 | — | — |
| `D_COMBO_CHICKEN_BURGER_ONION` | 鸡肉汉堡洋葱 | Chicken Burger with Onion | 套餐拼盘 | 托盘 / 套餐 | 鸡肉、洋葱、汉堡面包、土豆 | 3,888 | — | — |
| `D_V_CHICKEN_BURGER_WITH_ONION_AND_RED_SODA` | 鸡肉汉堡洋葱红汽水 | Chicken Burger with Onion and Red Soda | 套餐拼盘 | 托盘 / 套餐 | 鸡肉、洋葱、红色汽水、汉堡面包、土豆 | 4,224 | — | 变体 ← 汉堡薯条 |
| `D_COMBO_CHICKEN_BURGER_ONION_FRIES` | 鸡肉汉堡洋葱薯条 | Chicken Burger with Onion and Fries | 套餐拼盘 | 托盘 / 套餐 | 鸡肉、洋葱、土豆、汉堡面包 | 3,888 | 1 | — |
| `D_COMBO_CHICKEN_BURGER_CHEESE` | 鸡肉汉堡芝士 | Chicken Burger with Cheese | 套餐拼盘 | 托盘 / 套餐 | 鸡肉、奶酪、汉堡面包、土豆 | 3,922 | — | — |
| `D_V_CHICKEN_BURGER_WITH_CHEESE_AND_GREEN_SODA` | 鸡肉汉堡芝士绿汽水 | Chicken Burger with Cheese and Green Soda | 套餐拼盘 | 托盘 / 套餐 | 鸡肉、奶酪、绿色汽水、汉堡面包、土豆 | 4,258 | — | 变体 ← 汉堡薯条 |
| `D_COMBO_CHICKEN_BURGER_CHEESE_FRIES` | 鸡肉汉堡芝士薯条 | Chicken Burger with Cheese and Fries | 套餐拼盘 | 托盘 / 套餐 | 鸡肉、奶酪、土豆、汉堡面包 | 3,922 | — | — |
| `D_COMBO_CHICKEN_BURGER_FRIES_GREEN_SODA` | 鸡肉汉堡薯条绿汽水 | Chicken Burger with Fries and Green Soda | 套餐拼盘 | 托盘 / 套餐 | 鸡肉、绿色汽水、土豆、汉堡面包 | 3,926 | 1 | — |
| `D_COMBO_CHICKEN_BURGER_YELLOW_SODA` | 鸡肉汉堡黄汽水 | Chicken Burger with Yellow Soda | 套餐拼盘 | 托盘 / 套餐 | 鸡肉、黄色汽水、汉堡面包、土豆 | 3,926 | — | — |
| `D_CURRY_CURRY` | 咖喱 | Curry | 咖喱 | 碗 / 填碗 | 大米、牛肉 | 1,296 | — | 补缺原型 低置信 |
| `D_V_CURRY` | 咖喱 | Curry | 咖喱 | 碗 / 填碗 | 大米、牛肉 | 1,296 | — | 变体 ← 咖喱 低置信 |
| `D_DESSERT_CHRISTMAS_PUDDING` | 圣诞布丁 | Christmas Pudding | 甜点 | 盘 / 堆心 | 果干、奶油 | 2,300 | 5 | 补缺原型 |
| `D_DESSERT_CHRISTMAS_DESSERT` | 圣诞甜点 | Christmas Dessert | 甜点 | 盘 / 堆心 | 果干 | 1,682 | — | 补缺原型 |
| `D_V_CHRISTMAS_DESSERT` | 果干圣诞甜点 | Christmas Dessert | 甜点 | 盘 / 堆心 | 鸡蛋、果干、面粉 | 1,682 | — | 变体 ← 圣诞甜点 |
| `D_V_CHRISTMAS_DESSERT_WITH_ORANGE` | 香橙果干甜点 | Christmas Dessert with Orange | 甜点 | 盘 / 堆心 | 鸡蛋、橙子、果干、面粉 | 1,682 | — | 变体 ← 圣诞甜点 |
| `D_DONUT_CHOCOLATE_DONUT` | 巧克力甜甜圈 | Chocolate Donut | 甜甜圈 | 盘 / 围环 | 巧克力、鸡蛋、面粉 | 2,517 | — | — |
| `D_DONUT_RASPBERRY_DONUT` | 树莓甜甜圈 | Raspberry Donut | 甜甜圈 | 盘 / 围环 | 鸡蛋、树莓、面粉 | 2,689 | 2 | — |
| `D_DONUT_HONEY_DONUT` | 蜂蜜甜甜圈 | Honey Donut | 甜甜圈 | 盘 / 围环 | 鸡蛋、面粉、蜂蜜 | 2,143 | 2 | — |
| `D_FLOAT_CHOCOLATE_MILKSHAKE_CHERRY_ICE_CREAM` | 巧克力奶昔樱桃冰淇淋 | Chocolate Milkshake with Cherry Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 巧克力、冰淇淋苏打配料、樱桃 | 1,592 | — | — |
| `D_FLOAT_CHOCOLATE_MILKSHAKE_ORANGE_ICE_CREAM` | 巧克力奶昔橙冰淇淋 | Chocolate Milkshake with Orange Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 巧克力、冰淇淋苏打配料、橙子 | 1,592 | 5 | — |
| `D_V_CHOCOLATE_MILKSHAKE_WITH_CHERRY_ICE_CREAM` | 巧克力樱桃苏打 | Chocolate Milkshake with Cherry Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 樱桃汽水、巧克力、牛奶、冰块、樱桃 | 1,876 | — | 变体 ← 巧克力奶昔橙冰淇淋 |
| `D_V_CHOCOLATE_MILKSHAKE_WITH_ORANGE_ICE_CREAM` | 巧克力橙味苏打 | Chocolate Milkshake with Orange Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 巧克力、牛奶、冰块、橙子 | 1,756 | — | 变体 ← 巧克力奶昔橙冰淇淋 |
| `D_FLOAT_VANILLA_MILKSHAKE_CHERRY_ICE_CREAM` | 香草奶昔樱桃冰淇淋 | Vanilla Milkshake with Cherry Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 冰淇淋苏打配料、樱桃、香草 | 1,592 | — | — |
| `D_FLOAT_VANILLA_MILKSHAKE_ORANGE_ICE_CREAM` | 香草奶昔橙冰淇淋 | Vanilla Milkshake with Orange Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 冰淇淋苏打配料、橙子、香草 | 1,592 | — | — |
| `D_V_VANILLA_MILKSHAKE_WITH_CHERRY_ICE_CREAM` | 香草樱桃苏打 | Vanilla Milkshake with Cherry Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 樱桃汽水、牛奶、香草、冰块、樱桃 | 1,876 | — | 变体 ← 巧克力奶昔橙冰淇淋 |
| `D_V_VANILLA_MILKSHAKE_WITH_ORANGE_ICE_CREAM` | 香草橙味苏打 | Vanilla Milkshake with Orange Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 牛奶、香草、冰块、橙子 | 1,756 | — | 变体 ← 巧克力奶昔橙冰淇淋 |
| `D_FRIED_ONION_RINGS` | 洋葱圈 | Onion Rings | 炸物 | 盘 / 堆心 | 洋葱 | 1,522 | — | — |
| `D_V_FRIED_FISH` | 炸鱼 | Fried Fish | 炸物 | 盘 / 堆心 | 鱼 | 1,530 | — | 变体 ← 薯条 |
| `D_V_FISH_AND_CHIPS` | 炸鱼薯条 | Fish and Chips | 炸物 | 盘 / 堆心 | 土豆、鱼 | 2,196 | — | 变体 ← 薯条 |
| `D_FRIED_FRIED_CHICKEN` | 炸鸡 | Fried Chicken | 炸物 | 盘 / 堆心 | 鸡肉 | 1,530 | — | — |
| `D_FRIED_NUGGETS` | 炸鸡块 | Nuggets | 炸物 | 盘 / 堆心 | 鸡肉 | 1,344 | 5 | 补缺原型 |
| `D_FRIED_NUGGETS_FRIES` | 炸鸡块薯条 | Nuggets & Fries | 炸物 | 盘 / 堆心 | 鸡肉、土豆 | 1,744 | 5 | 补缺原型 |
| `D_FRIED_FRIED_CHICKEN_FRIES` | 炸鸡薯条 | Fried Chicken with Fries | 炸物 | 盘 / 堆心 | 鸡肉、土豆 | 2,196 | — | — |
| `D_FRIED_FRIES` | 薯条 | Fries | 炸物 | 盘 / 堆心 | 土豆 | 1,530 | 4 | — |
| `D_V_FRUIT_PLATTER` | 三色水果拼盘 | Fruit Platter | 水果拼盘 | 盘 / 阵列 | 桃子、橙子、葡萄 | 2,862 | — | 变体 ← 切块水果拼盘 |
| `D_FRUIT_FRUIT_PLATTER` | 切块水果拼盘 | Fruit Platter | 水果拼盘 | 盘 / 阵列 | 切块水果 | 1,358 | 7 | — |
| `D_V_PEACH_AND_GRAPE_PLATTER` | 桃葡拼盘 | Peach and Grape Platter | 水果拼盘 | 盘 / 阵列 | 桃子、葡萄 | 2,196 | — | 变体 ← 切块水果拼盘 |
| `D_V_ORANGE_AND_PEACH_PLATTER` | 橙桃拼盘 | Orange and Peach Platter | 水果拼盘 | 盘 / 阵列 | 桃子、橙子 | 2,196 | — | 变体 ← 切块水果拼盘 |
| `D_V_ORANGE_AND_GRAPE_PLATTER` | 橙葡拼盘 | Orange and Grape Platter | 水果拼盘 | 盘 / 阵列 | 橙子、葡萄 | 2,196 | — | 变体 ← 切块水果拼盘 |
| `D_HOTDOG_HOT_DOG_KETCHUP_MUSTARD` | 双酱热狗 | Hot Dog with Ketchup and Mustard | 热狗 | 盘 / 热狗 | 热狗面包、番茄酱、香肠、芥末酱 | 1,898 | 1 | — |
| `D_HOTDOG_BASIC_HOT_DOG` | 基础热狗 | Basic Hot Dog | 热狗 | 盘 / 热狗 | 热狗面包、香肠 | 1,834 | 3 | — |
| `D_HOTDOG_HOT_DOG_ONION` | 洋葱热狗 | Hot Dog with Onion | 热狗 | 盘 / 热狗 | 热狗面包、香肠、洋葱 | 2,210 | — | — |
| `D_HOTDOG_HOT_DOG_ONION_KETCHUP` | 洋葱番茄酱热狗 | Hot Dog with Onion and Ketchup | 热狗 | 盘 / 热狗 | 热狗面包、番茄酱、香肠、洋葱、番茄 | 2,618 | — | — |
| `D_HOTDOG_HOT_DOG_ONION_MUSTARD` | 洋葱芥末热狗 | Hot Dog with Onion and Mustard | 热狗 | 盘 / 热狗 | 热狗面包、香肠、洋葱、芥末酱 | 2,242 | — | — |
| `D_HOTDOG_HOT_DOG_KETCHUP` | 番茄酱热狗 | Hot Dog with Ketchup | 热狗 | 盘 / 热狗 | 热狗面包、番茄酱、香肠、番茄 | 2,242 | — | — |
| `D_HOTDOG_HOT_DOG_MUSTARD` | 芥末热狗 | Hot Dog with Mustard | 热狗 | 盘 / 热狗 | 热狗面包、香肠、芥末酱 | 1,866 | — | — |
| `D_V_HOT_CHOCOLATE_WITH_CREAM_AND_MARSHMALLOW` | 全料热巧克力 | Hot Chocolate with Cream and Marshmallow | 热饮 | 杯 / 插杯 | 巧克力、棉花糖、牛奶、奶油 | 1,592 | — | 变体 ← 热巧克力 |
| `D_V_HOT_CHOCOLATE` | 基础热巧克力 | Hot Chocolate | 热饮 | 杯 / 插杯 | 巧克力、牛奶 | 1,188 | — | 变体 ← 热巧克力 |
| `D_V_HOT_CHOCOLATE_WITH_WHIPPED_CREAM` | 奶油热巧克力 | Hot Chocolate with Whipped Cream | 热饮 | 杯 / 插杯 | 巧克力、牛奶、奶油、打发奶油 | 1,428 | — | 变体 ← 热巧克力 |
| `D_V_HOT_CHOCOLATE_WITH_MARSHMALLOW` | 棉花糖热巧克力 | Hot Chocolate with Marshmallow | 热饮 | 杯 / 插杯 | 巧克力、棉花糖、牛奶 | 1,472 | — | 变体 ← 热巧克力 |
| `D_HOTDRINK_HOT_CHOCOLATE` | 热巧克力 | Hot Chocolate | 热饮 | 杯 / 插杯 | 巧克力 | 1,068 | 15 | — |
| `D_V_TEA` | 热茶 | Tea | 热饮 | 杯 / 插杯 | 热水、茶叶 | 1,144 | — | 变体 ← 热巧克力 |
| `D_HOTPOT_MIXED_HOT_POT` | 什锦火锅 | Mixed Hot Pot | 火锅 | 碗 / 填碗 | 小白菜、牛肉、面条、虾 | 2,947 | 7 | — |
| `D_HOTPOT_DOUBLE_BEEF_HOT_POT` | 双牛肉火锅 | Double Beef Hot Pot | 火锅 | 碗 / 填碗 | 牛肉 | 1,156 | — | — |
| `D_HOTPOT_DOUBLE_SHRIMP_HOT_POT` | 双虾火锅 | Double Shrimp Hot Pot | 火锅 | 碗 / 填碗 | 虾 | 1,180 | — | — |
| `D_V_BASIC_HOT_POT` | 基础火锅 | Basic Hot Pot | 火锅 | 碗 / 填碗 | 小白菜、面条 | 1,743 | — | 变体 ← 虾火锅 |
| `D_HOTPOT_BEEF_HOT_POT` | 牛肉火锅 | Beef Hot Pot | 火锅 | 碗 / 填碗 | 小白菜、牛肉、面条 | 2,331 | — | — |
| `D_HOTPOT_SHRIMP_HOT_POT` | 虾火锅 | Shrimp Hot Pot | 火锅 | 碗 / 填碗 | 虾 | 1,180 | — | — |
| `D_V_SHRIMP_HOT_POT` | 虾肉火锅 | Shrimp Hot Pot | 火锅 | 碗 / 填碗 | 小白菜、面条、虾 | 2,359 | — | 变体 ← 虾火锅 |
| `D_V_BEEF_MUSHROOM_AND_TOMATO_KEBAB` | 牛肉蘑菇番茄串 | Beef, Mushroom and Tomato Kebab | 烤串 | 盘 / 横排 | 牛肉、番茄、蘑菇 | 2,476 | — | 变体 ← 菠萝蘑菇番茄串 |
| `D_KEBAB_TOMATO_CHICKEN_KEBAB` | 番茄鸡肉串 | Tomato and Chicken Kebab | 烤串 | 盘 / 横排 | 鸡肉、番茄 | 2,196 | — | — |
| `D_KEBAB_TOMATO_CHICKEN_BEEF_KEBAB` | 番茄鸡肉牛肉串 | Tomato, Chicken and Beef Kebab | 烤串 | 盘 / 横排 | 牛肉、鸡肉、番茄 | 2,862 | — | — |
| `D_KEBAB_PINEAPPLE_MUSHROOM_BEEF_KEBAB` | 菠萝蘑菇牛肉串 | Pineapple, Mushroom and Beef Kebab | 烤串 | 盘 / 横排 | 牛肉、蘑菇、菠萝 | 2,476 | 5 | — |
| `D_KEBAB_PINEAPPLE_MUSHROOM_TOMATO_KEBAB` | 菠萝蘑菇番茄串 | Pineapple, Mushroom and Tomato Kebab | 烤串 | 盘 / 横排 | 番茄、蘑菇、菠萝 | 2,476 | — | — |
| `D_V_TROPICAL_SMOOTHIE` | 热带水果奶昔 | Tropical Smoothie | 奶昔 | 杯 / 插杯 | 西瓜、香蕉、菠萝、草莓 | 1,920 | 1 | 变体 ← 香蕉奶昔 |
| `D_MILKSHAKE_STRAWBERRY_SMOOTHIE` | 草莓奶昔 | Strawberry Smoothie | 奶昔 | 杯 / 插杯 | 草莓 | 1,068 | 1 | — |
| `D_MILKSHAKE_PINEAPPLE_SMOOTHIE` | 菠萝奶昔 | Pineapple Smoothie | 奶昔 | 杯 / 插杯 | 菠萝 | 1,068 | 1 | — |
| `D_MILKSHAKE_WATERMELON_SMOOTHIE` | 西瓜奶昔 | Watermelon Smoothie | 奶昔 | 杯 / 插杯 | 西瓜 | 1,068 | 1 | — |
| `D_MILKSHAKE_BANANA_SMOOTHIE` | 香蕉奶昔 | Banana Smoothie | 奶昔 | 杯 / 插杯 | 香蕉 | 1,068 | 5 | — |
| `D_V_PINEAPPLE_AND_BANANA_SMOOTHIE` | 香蕉菠萝奶昔 | Pineapple and Banana Smoothie | 奶昔 | 杯 / 插杯 | 香蕉、菠萝 | 1,352 | — | 变体 ← 香蕉奶昔 |
| `D_OC1_TURKEY_DINNER` | 火鸡大餐 | Turkey Dinner | OC1专属 | 盘 / 堆心 | 鸡肉 | 1,358 | — | — |
| `D_PANCAKE_CHOCOLATE_PANCAKE` | 巧克力薄煎饼 | Chocolate Pancake | 煎饼 | 盘 / 叠饼 | 巧克力、鸡蛋、面粉 | 2,528 | 5 | — |
| `D_PANCAKE_STRAWBERRY_PANCAKE` | 草莓薄煎饼 | Strawberry Pancake | 煎饼 | 盘 / 叠饼 | 鸡蛋、草莓、面粉 | 2,996 | — | — |
| `D_PANCAKE_BLUEBERRY_PANCAKE` | 蓝莓薄煎饼 | Blueberry Pancake | 煎饼 | 盘 / 叠饼 | 鸡蛋、蓝莓、面粉 | 3,044 | — | — |
| `D_PANCAKE_PANCAKE` | 薄煎饼 | Pancake | 煎饼 | 盘 / 叠饼 | 鸡蛋、面粉 | 2,144 | 17 | — |
| `D_PANCAKE_HONEY_PANCAKE` | 蜂蜜薄煎饼 | Honey Pancake | 煎饼 | 盘 / 叠饼 | 鸡蛋、面粉、蜂蜜 | 2,312 | 1 | — |
| `D_PASTA_SEAFOOD_PASTA` | 海鲜意面 | Seafood Pasta | 意面 | 盘 / 堆心 | 意面 | 1,358 | 3 | — |
| `D_PASTA_BEEF_PASTA` | 牛肉意面 | Beef Pasta | 意面 | 盘 / 堆心 | 牛肉、意面 | 2,024 | 4 | — |
| `D_PASTA_TOMATO_PASTA` | 番茄意面 | Tomato Pasta | 意面 | 盘 / 堆心 | 番茄、意面 | 2,024 | 4 | — |
| `D_PASTA_MUSHROOM_PASTA` | 蘑菇意面 | Mushroom Pasta | 意面 | 盘 / 堆心 | 蘑菇、意面 | 1,638 | 3 | — |
| `D_V_FISH_AND_PRAWN_PASTA` | 鱼肉虾肉意面 | Fish and Prawn Pasta | 意面 | 盘 / 堆心 | 意面、鱼、虾 | 2,640 | — | 变体 ← 番茄意面 |
| `D_V_MIXED_FRUIT_PIE` | 双果派 | Mixed Fruit Pie | 派 | 盘 / 扇形 | 鸡蛋、面粉、苹果 | 1,976 | — | 变体 ← 水果派 |
| `D_V_CHERRY_PIE` | 樱桃派 | Cherry Pie | 派 | 盘 / 扇形 | 鸡蛋、樱桃、面粉 | 1,976 | — | 变体 ← 水果派 |
| `D_PIE_FRUIT_PIE` | 水果派 | Fruit Pie | 派 | 盘 / 扇形 | 面团、苹果 | 1,976 | 8 | 补缺原型 |
| `D_PIE_MINCE_PIE` | 肉馅饼 | Mince Pie | 派 | 盘 / 扇形 | 面团、牛肉、果干 | 1,372 | 5 | 补缺原型 |
| `D_V_APPLE_PIE` | 苹果派 | Apple Pie | 派 | 盘 / 扇形 | 鸡蛋、苹果、面粉 | 1,976 | — | 变体 ← 水果派 |
| `D_V_BLACKBERRY_PIE` | 黑莓派 | Blackberry Pie | 派 | 盘 / 扇形 | 鸡蛋、黑莓、面粉 | 1,976 | — | 变体 ← 水果派 |
| `D_V_MARGHERITA_PIZZA` | 基础披萨 | Margherita Pizza | 披萨 | 盘 / 堆心 | 番茄酱、奶酪、面团 | 2,438 | — | 变体 ← 玛格丽特披萨 |
| `D_PIZZA_OLIVE_PIZZA` | 橄榄披萨 | Olive Pizza | 披萨 | 盘 / 堆心 | 番茄酱、奶酪、橄榄、面团 | 3,104 | — | — |
| `D_PIZZA_MARGHERITA_PIZZA` | 玛格丽特披萨 | Margherita Pizza | 披萨 | 盘 / 堆心 | 面团、奶酪、番茄酱 | 2,290 | 7 | — |
| `D_V_MUSHROOM_PIZZA` | 蘑菇披萨 | Mushroom Pizza | 披萨 | 盘 / 堆心 | 番茄酱、奶酪、蘑菇、面团 | 2,718 | — | 变体 ← 玛格丽特披萨 |
| `D_PIZZA_PEPPERONI_PIZZA` | 辣肠披萨 | Pepperoni Pizza | 披萨 | 盘 / 堆心 | 番茄酱、奶酪、面团、意大利辣香肠 | 3,104 | 3 | — |
| `D_PIZZA_CHICKEN_PIZZA` | 鸡肉披萨 | Chicken Pizza | 披萨 | 盘 / 堆心 | 番茄酱、奶酪、鸡肉、面团 | 3,104 | 1 | — |
| `D_RAVIOLI_BEEF_RAVIOLI` | 牛肉意式饺 | Beef Ravioli | 意式饺 | 盘 / 堆心 | 意面、牛肉、番茄 | 3,104 | 9 | 补缺原型 |
| `D_RAVIOLI_CARROT_RAVIOLI` | 胡萝卜意式饺 | Carrot Ravioli | 意式饺 | 盘 / 堆心 | 意面、胡萝卜、奶酪 | 3,104 | 8 | 补缺原型 |
| `D_RAVIOLI_SHRIMP_RAVIOLI` | 虾肉意式饺 | Shrimp Ravioli | 意式饺 | 盘 / 堆心 | 意面、虾、番茄 | 3,104 | 7 | 补缺原型 |
| `D_V_TURKEY_DINNER` | 火鸡全餐 | Turkey Dinner | 烤肉 | 盘 / 堆心 | 胡萝卜、土豆、鸡肉 | 2,862 | — | 变体 ← 烤鸡配土豆胡萝卜 |
| `D_V_TURKEY_WITH_POTATO` | 火鸡配土豆 | Turkey with Potato | 烤肉 | 盘 / 堆心 | 土豆、鸡肉 | 2,196 | — | 变体 ← 烤鸡配土豆胡萝卜 |
| `D_V_TURKEY_WITH_CARROT` | 火鸡配胡萝卜 | Turkey with Carrot | 烤肉 | 盘 / 堆心 | 胡萝卜、鸡肉 | 2,196 | — | 变体 ← 烤鸡配土豆胡萝卜 |
| `D_V_ROAST_TURKEY` | 烤火鸡 | Roast Turkey | 烤肉 | 盘 / 堆心 | 鸡肉 | 1,358 | — | 变体 ← 烤鸡配土豆胡萝卜 |
| `D_V_ROASTED_PORK_WITH_POTATO_CARROT_AND_BROCCOLI` | 烤牛肉加西兰花 | Roasted Pork with Potato, Carrot and Broccoli | 烤肉 | 盘 / 堆心 | 西兰花、胡萝卜、牛肉、土豆 | 3,523 | — | 变体 ← 烤鸡配土豆胡萝卜 |
| `D_V_ROASTED_PORK_WITH_POTATO_AND_CARROT` | 烤牛肉配土豆胡萝卜 | Roasted Pork with Potato and Carrot | 烤肉 | 盘 / 堆心 | 胡萝卜、牛肉、土豆 | 2,862 | — | 变体 ← 烤鸡配土豆胡萝卜 |
| `D_ROAST_ROASTED_PORK_POTATO_CARROT` | 烤猪肉配土豆胡萝卜 | Roasted Pork with Potato and Carrot | 烤肉 | 盘 / 堆心 | 土豆、胡萝卜、猪肉 | 2,346 | — | — |
| `D_ROAST_ROASTED_PORK_POTATO_CARROT_BROCCOLI` | 烤猪肉配土豆胡萝卜西兰花 | Roasted Pork with Potato, Carrot and Broccoli | 烤肉 | 盘 / 堆心 | 土豆、胡萝卜、西兰花、猪肉 | 2,840 | — | — |
| `D_V_ROASTED_CHICKEN_WITH_POTATO_CARROT_AND_BROCC` | 烤鸡加西兰花 | Roasted Chicken with Potato, Carrot and Broccoli | 烤肉 | 盘 / 堆心 | 西兰花、胡萝卜、鸡肉、土豆 | 3,523 | — | 变体 ← 烤鸡配土豆胡萝卜 |
| `D_ROAST_ROASTED_CHICKEN_POTATO_CARROT` | 烤鸡配土豆胡萝卜 | Roasted Chicken with Potato and Carrot | 烤肉 | 盘 / 堆心 | 胡萝卜、鸡肉、土豆 | 2,862 | 21 | — |
| `D_ROAST_ROASTED_CHICKEN_POTATO_CARROT_BROCCOLI` | 烤鸡配土豆胡萝卜西兰花 | Roasted Chicken with Potato, Carrot and Broccoli | 烤肉 | 盘 / 堆心 | 土豆、胡萝卜、西兰花 | 2,346 | — | — |
| `D_V_SUMMER_SALAD` | 全料夏日沙拉 | Summer Salad | 沙拉 | 盘 / 堆心 | 生菜、黄瓜、玉米、番茄、洋葱 | 4,185 | 5 | 变体 ← 生菜沙拉 |
| `D_V_ONION_AND_CORN_SALAD` | 洋葱玉米沙拉 | Onion and Corn Salad | 沙拉 | 盘 / 堆心 | 玉米、洋葱 | 2,187 | — | 变体 ← 生菜沙拉 |
| `D_V_ONION_AND_LETTUCE_SALAD` | 洋葱生菜沙拉 | Onion and Lettuce Salad | 沙拉 | 盘 / 堆心 | 生菜、洋葱 | 2,188 | — | 变体 ← 生菜沙拉 |
| `D_V_ONION_AND_TOMATO_SALAD` | 洋葱番茄沙拉 | Onion and Tomato Salad | 沙拉 | 盘 / 堆心 | 番茄、洋葱 | 2,188 | — | 变体 ← 生菜沙拉 |
| `D_V_ONION_AND_CUCUMBER_SALAD` | 洋葱黄瓜沙拉 | Onion and Cucumber Salad | 沙拉 | 盘 / 堆心 | 黄瓜、洋葱 | 2,188 | — | 变体 ← 生菜沙拉 |
| `D_SALAD_LETTUCE_SALAD` | 生菜沙拉 | Lettuce Salad | 沙拉 | 盘 / 堆心 | 生菜 | 1,530 | 9 | — |
| `D_SALAD_LETTUCE_CORN_ONION_SALAD` | 生菜玉米洋葱沙拉 | Lettuce, Corn and Onion Salad | 沙拉 | 盘 / 堆心 | 生菜、玉米、洋葱 | 2,853 | — | — |
| `D_SALAD_LETTUCE_TOMATO_SALAD` | 生菜番茄沙拉 | Lettuce and Tomato Salad | 沙拉 | 盘 / 堆心 | 生菜、番茄 | 2,196 | 6 | — |
| `D_SALAD_LETTUCE_TOMATO_ONION_SALAD` | 生菜番茄洋葱沙拉 | Lettuce, Tomato and Onion Salad | 沙拉 | 盘 / 堆心 | 生菜、番茄、洋葱 | 2,854 | — | — |
| `D_SALAD_LETTUCE_TOMATO_CUCUMBER_SALAD` | 生菜番茄黄瓜沙拉 | Lettuce, Tomato and Cucumber Salad | 沙拉 | 盘 / 堆心 | 生菜、黄瓜、番茄 | 2,862 | 2 | — |
| `D_SALAD_LETTUCE_TOMATO_CUCUMBER_ONION_SALAD` | 生菜番茄黄瓜洋葱沙拉 | Lettuce, Tomato, Cucumber and Onion Salad | 沙拉 | 盘 / 堆心 | 生菜、黄瓜、番茄、洋葱 | 3,520 | — | — |
| `D_SALAD_LETTUCE_CUCUMBER_ONION_SALAD` | 生菜黄瓜洋葱沙拉 | Lettuce, Cucumber and Onion Salad | 沙拉 | 盘 / 堆心 | 生菜、黄瓜、洋葱 | 2,854 | — | — |
| `D_SALAD_TOMATO_CORN_ONION_SALAD` | 番茄玉米洋葱沙拉 | Tomato, Corn and Onion Salad | 沙拉 | 盘 / 堆心 | 玉米、番茄、洋葱 | 2,853 | — | — |
| `D_SALAD_TOMATO_CUCUMBER_ONION_SALAD` | 番茄黄瓜洋葱沙拉 | Tomato, Cucumber and Onion Salad | 沙拉 | 盘 / 堆心 | 黄瓜、番茄、洋葱 | 2,854 | — | — |
| `D_SMOOTHIE_BASIC_S_MORE` | 基础斯慕 | Basic S'more | 烤棉花糖饼干 | 盘 / 斯慕 | 全麦饼干、棉花糖 | 1,312 | 3 | — |
| `D_SMOOTHIE_CHOCOLATE_S_MORE` | 巧克力斯慕 | Chocolate S'more | 烤棉花糖饼干 | 盘 / 斯慕 | 全麦饼干、巧克力、棉花糖 | 1,432 | 1 | — |
| `D_SMOOTHIE_FRUIT_S_MORE` | 水果斯慕 | Fruit S'more | 烤棉花糖饼干 | 盘 / 斯慕 | 全麦饼干、棉花糖 | 1,312 | — | — |
| `D_SMOOTHIE_STRAWBERRY_S_MORE` | 草莓斯慕 | Strawberry S'more | 烤棉花糖饼干 | 盘 / 斯慕 | 全麦饼干、棉花糖、草莓 | 1,700 | — | — |
| `D_SMOOTHIE_BANANA_S_MORE` | 香蕉斯慕 | Banana S'more | 烤棉花糖饼干 | 盘 / 斯慕 | 全麦饼干、棉花糖、香蕉 | 1,696 | 1 | — |
| `D_SOUP_ONION_POTATO_CARROT_SOUP` | 洋葱土豆胡萝卜汤 | Onion, Potato and Carrot Soup | 汤品 | 碗 / 填碗 | 胡萝卜、土豆、洋葱 | 2,476 | 11 | — |
| `D_SOUP_ONION_POTATO_LEEK_SOUP` | 洋葱土豆韭葱汤 | Onion, Potato and Leek Soup | 汤品 | 碗 / 填碗 | 土豆、韭葱、洋葱 | 2,476 | — | — |
| `D_SOUP_ONION_BROCCOLI_CHEESE_SOUP` | 洋葱西兰花奶酪汤 | Onion, Broccoli and Cheese Soup | 汤品 | 碗 / 填碗 | 西兰花、奶酪、洋葱 | 2,502 | — | — |
| `D_STEAM_STEAMED_FISH` | 清蒸鱼 | Steamed Fish | 蒸菜 | 盘 / 填碗 | 鱼 | 1,530 | 8 | — |
| `D_STEAM_BEEF_DUMPLINGS` | 牛肉蒸饺 | Beef Dumplings | 蒸菜 | 盘 / 填碗 | 牛肉、面粉 | 2,023 | 23 | — |
| `D_STEAM_CARROT_DUMPLINGS` | 胡萝卜蒸饺 | Carrot Dumplings | 蒸菜 | 盘 / 填碗 | 胡萝卜、面粉 | 2,023 | 1 | — |
| `D_STEAM_SHRIMP_DUMPLINGS` | 虾肉蒸饺 | Shrimp Dumplings | 蒸菜 | 盘 / 填碗 | 面粉、虾 | 1,973 | 1 | — |
| `D_V_MIXED_STEW` | 什锦炖菜 | Mixed Stew | 炖菜 | 碗 / 填碗 | 胡萝卜、牛肉、土豆、洋葱 | 1,312 | — | 变体 ← 炖菜 |
| `D_V_POTATO_AND_ONION_STEW` | 土豆洋葱炖菜 | Potato and Onion Stew | 炖菜 | 碗 / 填碗 | 土豆、洋葱 | 1,312 | — | 变体 ← 炖菜 |
| `D_V_BEEF_STEW` | 土豆炖牛肉 | Beef Stew | 炖菜 | 碗 / 填碗 | 牛肉、土豆 | 1,312 | — | 变体 ← 炖菜 |
| `D_V_POTATO_AND_CARROT_STEW` | 土豆胡萝卜炖菜 | Potato and Carrot Stew | 炖菜 | 碗 / 填碗 | 胡萝卜、土豆 | 1,312 | — | 变体 ← 炖菜 |
| `D_STEW_VEGETABLE_STEW` | 炖菜 | Vegetable Stew | 炖菜 | 碗 / 填碗 | 土豆、牛肉 | 1,312 | — | 补缺原型 |
| `D_SUSHI_ASSORTED_SUSHI` | 什锦寿司 | Assorted Sushi | 寿司刺身 | 盘 / 握寿司 | 海苔、大米、鱼 | 2,280 | — | — |
| `D_SUSHI_SHRIMP_SASHIMI` | 虾肉刺身 | Shrimp Sashimi | 寿司刺身 | 盘 / 握寿司 | 虾 | 2,280 | 4 | — |
| `D_V_PRAWN_SUSHI` | 虾肉寿司 | Prawn Sushi | 寿司刺身 | 盘 / 握寿司 | 海苔、虾、大米 | 2,280 | — | 变体 ← 鱼肉刺身 |
| `D_SUSHI_FISH_SASHIMI` | 鱼肉刺身 | Fish Sashimi | 寿司刺身 | 盘 / 握寿司 | 鱼 | 2,280 | 17 | — |
| `D_SUSHI_FISH_SUSHI` | 鱼肉寿司 | Fish Sushi | 寿司刺身 | 盘 / 握寿司 | 海苔、鱼、大米 | 2,280 | 7 | — |
| `D_SUSHI_CUCUMBER_SUSHI` | 黄瓜寿司 | Cucumber Sushi | 寿司刺身 | 盘 / 握寿司 | 黄瓜、海苔、大米 | 2,280 | 7 | — |
| `D_V_FISH_AND_CUCUMBER_SUSHI` | 黄瓜鱼肉什锦寿司 | Fish and Cucumber Sushi | 寿司刺身 | 盘 / 握寿司 | 黄瓜、海苔、鱼、大米 | 2,280 | 2 | 变体 ← 鱼肉刺身 |
| `D_TACO_TACO` | 塔可 | Taco | 塔可 | 盘 / 堆心 | 面团、牛肉、生菜、奶酪、番茄 | 1,492 | 1 | 补缺原型 |

> `关卡` 列 = 139 关里引用到这道菜的关数（0 表示只有配方表收录，
> 关卡表没点名）。逐关清单在 [关卡映射](../../../../wecook/assets/scenes/themes/reference.json) 的 `dishes` 字段。

## 4. 厨具与容器 26 件

工作站按格距 0.6 对齐；`容器` 一节的 4 件是可手持空容器，
与菜品 GLB 里的 `_container` 节点逐顶点同源。

| ID | 中文 | 用途 | 尺寸 W×H×D | 占地 | 面数 | 关节 | 出现布局 |
| --- | --- | --- | --- | --- | ---: | ---: | --- |
| `K_BOWL` | 碗 | 盛装汤/炖菜 | 0.220 × 0.092 × 0.220 | 0.37 × 0.37 格 | 720 | — | — |
| `K_CRATE_LINER` | 备料箱内衬 | 备料箱通用内衬 | 0.356 × 0.243 × 0.356 | 0.59 × 0.59 格 | 1,820 | — | — |
| `K_CUP` | 杯 | 盛装饮料 | 0.130 × 0.145 × 0.130 | 0.22 × 0.22 格 | 616 | — | — |
| `K_PLATE_DIRTY` | 脏盘 | 待清洗的脏盘 | 0.300 × 0.035 × 0.300 | 0.5 × 0.5 格 | 2,056 | — | — |
| `K_TRAY` | 托盘 | 盛装套餐 | 0.340 × 0.032 × 0.240 | 0.57 × 0.4 格 | 1,680 | — | — |
| `K_BAMBOO_BASKET` | 竹蒸笼 | 蒸 | 0.392 × 0.162 × 0.392 | 0.65 × 0.65 格 | 576 | 1 | — |
| `K_BIN` | 垃圾桶 | 丢弃食材 | 0.360 × 0.183 × 0.360 | 0.6 × 0.6 格 | 424 | 1 | L_KITCHEN_DUO, L_KITCHEN_SOLO, L_KITCHEN_TEAM |
| `K_BLENDER` | 搅拌机 | 打碎搅拌 | 0.245 × 0.199 × 0.220 | 0.41 × 0.37 格 | 2,096 | 2 | — |
| `K_CONVEYOR_BELT` | 传送带 | 运送食材与菜品 | 1.098 × 0.191 × 0.600 | 1.83 × 1 格 | 2,760 | 1 | — |
| `K_CUTTING_BOARD` | 砧板 | 切配 | 0.517 × 0.057 × 0.360 | 0.86 × 0.6 格 | 1,404 | 1 | L_KITCHEN_DUO, L_KITCHEN_SOLO, L_KITCHEN_TEAM |
| `K_FIRE_EXTINGUISHER` | 灭火器 | 灭火 | 0.170 × 0.225 × 0.160 | 0.28 × 0.27 格 | 1,120 | 1 | — |
| `K_FRYER` | 炸锅 | 炸 | 0.560 × 0.461 × 0.560 | 0.93 × 0.93 格 | 1,944 | 1 | — |
| `K_GRILL` | 烤架 | 烤 | 0.576 × 0.278 × 0.446 | 0.96 × 0.74 格 | 2,540 | 1 | — |
| `K_INGREDIENT_CRATE` | 食材仓库 | 取食材 | 0.452 × 0.338 × 0.452 | 0.75 × 0.75 格 | 596 | 1 | L_KITCHEN_DUO, L_KITCHEN_TEAM |
| `K_KNIFE` | 刀具 | 切配 | 0.270 × 0.030 × 0.038 | 0.45 × 0.06 格 | 512 | — | — |
| `K_MARSHMALLOW_ROASTING_STICK` | 棉花糖烤叉 | 烤棉花糖 | 0.420 × 0.044 × 0.043 | 0.7 × 0.07 格 | 524 | — | — |
| `K_MULTIPAN` | 多功能锅 | 四格并行煎 | 0.560 × 0.132 × 0.300 | 0.93 × 0.5 格 | 1,720 | 4 | — |
| `K_OVEN` | 烤箱 | 烤披萨、蛋糕 | 0.576 × 0.460 × 0.502 | 0.96 × 0.84 格 | 2,872 | 1 | L_KITCHEN_TEAM |
| `K_PAN` | 平底锅 | 煎 | 0.562 × 0.052 × 0.392 | 0.94 × 0.65 格 | 1,072 | — | — |
| `K_PLATE` | 盘子 | 盛装菜品 | 0.300 × 0.035 × 0.300 | 0.5 × 0.5 格 | 864 | — | L_KITCHEN_DUO, L_KITCHEN_SOLO, L_KITCHEN_TEAM |
| `K_PLATE_RETURN` | 餐盘回收台 | 回收脏盘 | 0.576 × 0.402 × 0.555 | 0.96 × 0.93 格 | 1,320 | 1 | — |
| `K_POT` | 汤锅 | 煮、炖 | 0.576 × 0.299 × 0.454 | 0.96 × 0.76 格 | 3,048 | 1 | L_KITCHEN_DUO, L_KITCHEN_TEAM |
| `K_SERVING_COUNTER` | 出餐台 | 出餐 | 0.940 × 0.392 × 0.645 | 1.57 × 1.08 格 | 1,320 | 1 | — |
| `K_SINK` | 水池 | 清洗盘子 | 0.576 × 0.527 × 0.520 | 0.96 × 0.87 格 | 1,844 | 1 | L_KITCHEN_DUO, L_KITCHEN_TEAM |
| `K_STAND_MIXER` | 立式搅拌机 | 搅拌面团 | 0.365 × 0.272 × 0.300 | 0.61 × 0.5 格 | 1,764 | 2 | — |
| `K_STOVE` | 灶台 | 加热 | 0.576 × 0.443 × 0.522 | 0.96 × 0.87 格 | 2,188 | 2 | L_KITCHEN_DUO, L_KITCHEN_SOLO, L_KITCHEN_TEAM |

> 关节清单在 `meta/components.json` 的 `joints`：每个关节带 pivot、
> 轴向、行程。Godot 里直接按这些参数做 AnimationPlayer，不用猜。

## 5. 锅内状态与半成品 9 件

`PC_` 是锅里显示的内容物，`H_` 是玩家能拿在手上的中间状态。
`PC_` 件按 meta 里的 `socket` 挂到锅上的空节点
（`K_PAN_content` / `K_POT_content`）下面，跟着锅一起动，
不需要引擎每帧同步世界坐标；`H_` 件直接摆在盘上，
可拿起可放下，阶段推进时整件替换。

| ID | 中文 | 角色 | 阶段 | 尺寸 W×H×D | 面数 | 挂点 | 上一件 → 下一件 |
| --- | --- | --- | --- | --- | ---: | --- | --- |
| `PC_PATTY_BURNT` | 焦肉饼（锅内） |  |  | 0.105×0.013×0.105 | 1280 | `K_PAN_content` | PC_PATTY_COOKED → — |
| `PC_PATTY_COOKED` | 熟肉饼（锅内） |  |  | 0.109×0.015×0.113 | 1280 | `K_PAN_content` | PC_PATTY_RAW → H_BURGER_BASE |
| `PC_PATTY_RAW` | 生肉饼（锅内） |  |  | 0.117×0.017×0.114 | 1279 | `K_PAN_content` | — → PC_PATTY_COOKED |
| `PC_SOUP_BURNT` | 焦汤（锅内） |  |  | 0.376×0.130×0.376 | 5722 | `K_POT_content` | PC_SOUP_COOKED → — |
| `PC_SOUP_COOKED` | 熟汤（锅内） |  |  | 0.376×0.180×0.376 | 6040 | `K_POT_content` | PC_SOUP_RAW → D_SOUP_ONION_POTATO_CARROT_SOUP |
| `PC_SOUP_RAW` | 生汤（锅内） |  |  | 0.376×0.184×0.376 | 5298 | `K_POT_content` | H_SOUP_PREP → PC_SOUP_COOKED |
| `H_BURGER_BASE` | 汉堡半成品·面包底+肉饼 |  |  | 0.099×0.030×0.100 | 2140 | `—` | PC_PATTY_COOKED → H_BURGER_OPEN |
| `H_BURGER_OPEN` | 汉堡半成品·加芝士生菜 |  |  | 0.099×0.070×0.100 | 3548 | `—` | H_BURGER_BASE → D_BURGER_CHEESEBURGER_LETTUCE |
| `H_SOUP_PREP` | 汤料盘 |  |  | 0.300×0.079×0.300 | 3552 | `—` | — → PC_SOUP_RAW |

首间厨房的验收场布局与首批两道配方的分步操作在
`meta/first_kitchen.json`；接入方式见 `docs/PREP_KIT.md`，
交付物只有模型：这 9 件不依赖任何引擎脚本，挂点与链条都在 meta 里。

## 6. 关卡主题 21 件

一块主题是 5×5 格的地块（2.985 m），出 floor / backdrop / props / sign
四类节点，**不含家具**。X 向可按 3.000 m 无缝平铺，Y 向会留背板。

| ID | 中文 | 英文 | 用途 | 尺寸 | 覆盖关卡 | 面数 |
| --- | --- | --- | --- | --- | ---: | ---: |
| `S_BIG_TOP_FAIRGROUND` | 马戏大帐篷 | Big Top Fairground | 大帐篷 | 3.112 × 2.160 × 3.072 | 10 | 1,504 |
| `S_BLIZZARD_BATTLEMENTS_KEEP` | 雪山城堡 | Blizzard Battlements & Keep | World 6 | 2.985 × 2.160 × 2.985 | 2 | 1,952 |
| `S_CAMPSITE_TREEHOUSE` | 营地树顶 | Campsite & Treehouse | 营地 | 3.178 × 2.260 × 2.985 | 10 | 1,772 |
| `S_CITY_STREET_FOOD` | 城市路边摊 | City Street Food | World 1 | 2.985 × 2.160 × 2.985 | 5 | 1,864 |
| `S_COURTYARD_THE_KEEP` | 恐怖地宫 | Courtyard & The Keep | 地宫 | 2.985 × 2.160 × 2.985 | 20 | 1,572 |
| `S_FAIRGROUND` | 马戏嘉年华 | Fairground | World 3 | 3.112 × 2.160 × 3.072 | 29 | 1,504 |
| `S_FOREST_FLOOR_TREEHOUSE` | 森林树屋 | Forest Floor & Treehouse | World 2 | 3.178 × 2.260 × 2.985 | 8 | 1,772 |
| `S_GOURMET_GALAXY` | 太空餐厅 | Gourmet Galaxy | World 5 | 2.985 × 2.160 × 2.985 | 7 | 1,452 |
| `S_KEVIN_S_CHRISTMAS_CRACKER` | 圣诞主题 | Kevin's Christmas Cracker | 圣诞 | 2.985 × 2.160 × 2.985 | 5 | 1,612 |
| `S_MOON_HARVEST` | 中秋主题 | Moon Harvest | 中秋 | 2.985 × 2.160 × 2.985 | 5 | 1,612 |
| `S_OC1_CIRCUS` | OC1马戏团 | OC1 Circus | OC1 马戏团 | 3.112 × 2.160 × 3.072 | — | 1,504 |
| `S_OC1_HAUNTED_HOUSE` | OC1鬼屋 | OC1 Haunted House | OC1 鬼屋 | 2.985 × 2.160 × 2.985 | — | 1,572 |
| `S_OC1_PIRATE_SHIP` | OC1海盗船 | OC1 Pirate Ship | OC1 海盗船 | 2.985 × 2.160 × 2.985 | — | 1,504 |
| `S_OC1_SNOWY_KITCHEN` | OC1雪山 | OC1 Snowy Kitchen | OC1 雪山 | 2.985 × 2.160 × 2.985 | — | 1,952 |
| `S_OC1_SPACE_KITCHEN` | OC1太空 | OC1 Space Kitchen | OC1 太空 | 2.985 × 2.160 × 2.985 | — | 1,452 |
| `S_OC1_STREET_FOOD` | OC1路边摊 | OC1 Street Food | OC1 路边摊 | 2.985 × 2.160 × 2.985 | — | 1,864 |
| `S_RAPIDS_MINES` | 急流矿坑 | Rapids & Mines | World 4 | 2.985 × 2.160 × 2.985 | 8 | 1,176 |
| `S_SPRING_FESTIVAL` | 春节主题 | Spring Festival | 春节 | 2.985 × 2.160 × 2.985 | 12 | 1,612 |
| `S_SUN_S_OUT` | 夏日主题 | Sun's Out, Buns Out | 夏日 | 3.062 × 2.160 × 2.985 | 5 | 1,524 |
| `S_THE_BEACH_RESORT` | 海滩度假村 | The Beach & Resort | 海滩 | 3.062 × 2.160 × 2.985 | 8 | 1,524 |
| `S_WINTER_WONDERLAND` | 冬日仙境 | Winter Wonderland | 冬日 | 2.985 × 2.160 × 2.985 | 5 | 1,952 |

> 21 套资产对 35 个主题名：多数 exact，少数 reuse（例如 The Peckening
> 复用马戏嘉年华）。逐关映射在 [关卡映射](../../../../wecook/assets/scenes/themes/reference.json) 的 `themeId`。

## 7. 机关 19 件

每个机关至少一个可动节点；行程与轴向写在 `joints` 里，
循环姿态是闭区间（例如传送带 0–0.05 = 一个板距），不会跳变。

| ID | 中文 | 用途 | 尺寸 | 占地 | 面数 | 可动节点 |
| --- | --- | --- | --- | --- | ---: | ---: |
| `M_BELLOWS` | 鼓风机 | 给烧烤架加火 | 0.530 × 0.570 × 0.320 | 0.88 × 0.53 格 | 928 | 1 |
| `M_BOARDED_DOOR` | 木板门 | 抵御僵尸面包 | 0.900 × 1.600 × 0.130 | 1.5 × 0.22 格 | 72 | 1 |
| `M_BUTTON` | 按钮 | 激活 / 切换 | 0.240 × 0.122 × 0.240 | 0.4 × 0.4 格 | 560 | 1 |
| `M_CANNON` | 大炮 | 发射玩家 | 0.700 × 0.442 × 0.520 | 1.17 × 0.87 格 | 720 | 1 |
| `M_CONVEYOR_BELT` | 传送带 | 运送 / 加速玩家 | 1.098 × 0.390 × 0.600 | 1.83 × 1 格 | 2,760 | 1 |
| `M_DRINK_DISPENSER` | 饮料机 | 出对应颜色汽水 | 0.480 × 0.900 × 0.610 | 0.8 × 1.02 格 | 1,368 | 1 |
| `M_FIRE_HYDRANT` | 消防栓 | 灭火 | 0.560 × 0.510 × 0.260 | 0.93 × 0.43 格 | 320 | 1 |
| `M_FLAME_THROWER` | 火焰喷射器 | 击退僵尸 / 特殊道具 | 0.337 × 0.715 × 0.320 | 0.56 × 0.53 格 | 620 | 1 |
| `M_FLYING_RECIPE_BOOK` | 飞行食典 | 载玩家穿梭 | 0.640 × 0.120 × 0.520 | 1.07 × 0.87 格 | 452 | 1 |
| `M_GUILLOTINE` | 闸刀 | 切食材，有冷却 | 0.700 × 0.900 × 0.620 | 1.17 × 1.03 格 | 1,344 | 1 |
| `M_HOT_AIR_BALLOON` | 热气球 | 动态平台 / 火焰 | 0.723 × 1.488 × 0.707 | 1.2 × 1.18 格 | 808 | 1 |
| `M_LEVER` | 操控杆 | 控制机关 | 0.300 × 0.440 × 0.240 | 0.5 × 0.4 格 | 512 | 1 |
| `M_MOVING_PLATFORM` | 移动平台 | 载人或载物 | 0.900 × 0.240 × 0.900 | 1.5 × 1.5 格 | 528 | 1 |
| `M_SAUCE_DISPENSER` | 酱汁机 | 浇酱汁 | 0.480 × 0.900 × 0.610 | 0.8 × 1.02 格 | 1,368 | 1 |
| `M_STEAM_OVEN` | 蒸汽炉 | 需加煤 | 0.600 × 1.050 × 0.560 | 1 × 0.93 格 | 936 | 1 |
| `M_TELEPORTER` | 传送门 | 传送玩家与物品 | 0.640 × 0.110 × 0.640 | 1.07 × 1.07 格 | 670 | 1 |
| `M_WATER_GUN` | 水枪 | 灭火 / 洗盘 | 0.380 × 0.622 × 0.360 | 0.63 × 0.6 格 | 608 | 1 |
| `M_WAVE` | 海浪 | 卷走物件与玩家 | 3.015 × 0.594 × 1.000 | 5.03 × 1.67 格 | 760 | 1 |
| `M_WIND` | 风 | 推动平台与物品 | 0.760 × 1.580 × 0.520 | 1.27 × 0.87 格 | 1,856 | 1 |

## 8. 场景模块 21 件

模块按格拼装：`gx/gy` 是占地最小格，`rot` 只允许 0/90/180/270。
拼装器会校验越界、重叠、未覆盖与工作站落位。

| ID | 名称 | 类别 | 占地 | 尺寸 W×H×D | 面数 |
| --- | --- | --- | --- | --- | ---: |
| `C_CEILING` | 天花板 1×1 | 结构模块 | 1 × 1 格 | 0.585 × 0.040 × 0.585 | 60 |
| `C_STAIR` | 单级踏步 0.15 | 结构模块 | 1 × 1 格 | 0.585 × 0.150 × 0.585 | 48 |
| `C_STAIR_2X1` | 单级踏步 2×1 | 结构模块 | 2 × 1 格 | 1.185 × 0.150 × 0.585 | 72 |
| `P_BARREL` | 木桶 | 装饰散件 | 1 × 1 格 | 0.380 × 0.500 × 0.380 | 376 |
| `P_CRATE` | 木箱 | 装饰散件 | 1 × 1 格 | 0.370 × 0.382 × 0.370 | 72 |
| `P_PLANT` | 盆栽 | 装饰散件 | 1 × 1 格 | 0.401 × 0.588 × 0.450 | 192 |
| `T_PLATFORM` | 抬高平台 0.30 | 地面模块 | 1 × 1 格 | 0.585 × 0.300 × 0.585 | 22 |
| `T_PLATFORM_2X2` | 大平台 2×2 | 地面模块 | 2 × 2 格 | 1.185 × 0.300 × 1.185 | 88 |
| `T_TILE_2X2` | 大地砖 2×2 | 地面模块 | 2 × 2 格 | 1.189 × 0.060 × 1.189 | 240 |
| `T_TILE_A` | 棋盘地砖 A | 地面模块 | 1 × 1 格 | 0.589 × 0.060 × 0.589 | 60 |
| `T_TILE_B` | 棋盘地砖 B | 地面模块 | 1 × 1 格 | 0.589 × 0.060 × 0.589 | 60 |
| `T_TILE_EDGE` | 收边砖 | 地面模块 | 1 × 1 格 | 0.589 × 0.100 × 0.589 | 72 |
| `W_CORNER` | 转角（四向可旋） | 墙体模块 | 1 × 1 格 | 0.593 × 1.260 × 0.593 | 60 |
| `W_DOOR` | 门洞 1×1 | 墙体模块 | 1 × 1 格 | 0.600 × 1.260 × 0.585 | 60 |
| `W_GATE` | 大门洞 2×1 | 墙体模块 | 2 × 1 格 | 1.200 × 1.260 × 0.585 | 92 |
| `W_POST` | 方柱 | 墙体模块 | 1 × 1 格 | 0.585 × 1.260 × 0.585 | 48 |
| `W_WALL` | 直墙 1×1 | 墙体模块 | 1 × 1 格 | 0.600 × 1.260 × 0.585 | 48 |
| `W_WALL_1X2` | 直墙 1×2 | 墙体模块 | 1 × 2 格 | 0.585 × 1.260 × 1.200 | 90 |
| `W_WALL_1X3` | 直墙 1×3 | 墙体模块 | 1 × 3 格 | 0.585 × 1.260 × 1.800 | 132 |
| `W_WALL_LOW` | 护栏 0.32 | 墙体模块 | 1 × 1 格 | 0.600 × 0.380 × 0.585 | 36 |
| `W_WALL_LOW_1X2` | 护栏 1×2 | 墙体模块 | 1 × 2 格 | 0.585 × 0.380 × 1.200 | 68 |

## 9. 家具 13 件

家具是装饰层，不参与可走面判定；只能落在地砖上、不压工作站、
不与另一件家具重叠。原点同样是底面中心。

| ID | 名称 | 尺寸 W×H×D | 占地 | 面数 | 出现布局 |
| --- | --- | --- | --- | ---: | --- |
| `FU_BENCH` | 长凳 1.10×0.30 / 高 0.23 | 1.100 × 0.226 × 0.300 | 2 × 1 格 | 48 | — |
| `FU_BOOTH` | 卡座 1.14×0.52 / 坐面 0.23 | 1.140 × 0.650 × 0.520 | 2 × 1 格 | 356 | — |
| `FU_CABINET` | 矮柜 0.56×0.46 / 高 0.52 | 0.580 × 0.500 × 0.513 | 1 × 1 格 | 144 | — |
| `FU_CHAIR` | 餐椅 / 坐面 0.20 | 0.360 × 0.490 × 0.367 | 1 × 1 格 | 516 | L_KITCHEN_TEAM |
| `FU_COUNTER` | 备餐台 0.56×0.56 / 台面 0.36 | 0.560 × 0.360 × 0.560 | 1 × 1 格 | 344 | — |
| `FU_LAMP` | 落地灯 / 高 0.94 | 0.340 × 0.940 × 0.340 | 1 × 1 格 | 404 | — |
| `FU_MENU_BOARD` | A 字菜单牌 / 高 0.72 | 0.500 × 0.705 × 0.345 | 1 × 1 格 | 60 | — |
| `FU_PLANT` | 盆栽 / 高 0.64 | 0.282 × 0.560 × 0.287 | 1 × 1 格 | 1,440 | L_KITCHEN_SOLO |
| `FU_RUG` | 地毯 1.16×1.16 / 2×2 格 | 1.160 × 0.010 × 1.160 | 2 × 2 格 | 60 | — |
| `FU_SHELF` | 置物架 0.56×0.28 / 高 1.10 | 0.548 × 1.100 × 0.270 | 1 × 1 格 | 456 | L_KITCHEN_TEAM |
| `FU_STOOL` | 圆凳 Ø0.30 / 高 0.24 | 0.304 × 0.240 × 0.304 | 1 × 1 格 | 408 | L_KITCHEN_DUO |
| `FU_TABLE_LONG` | 长餐桌 1.14×0.56 / 高 0.36 | 1.140 × 0.340 × 0.560 | 2 × 1 格 | 344 | L_KITCHEN_TEAM |
| `FU_TABLE_ROUND` | 圆餐桌 Ø0.56 / 高 0.34 | 0.560 × 0.340 × 0.560 | 1 × 1 格 | 920 | L_KITCHEN_DUO |

## 10. 关卡与主题映射（139 关）

139 = 本体 44 + DLC 95。每关在 [关卡映射](../../../../wecook/assets/scenes/themes/reference.json) 里有 `dishes`，
是这道关会用到的菜品 ID 集合。下表按**主题名**汇总：同一个主题资产
可能服务多个主题名，`匹配` 标 exact / reuse。

| 主题名 | 资产 | 匹配 | 关卡数 | 关卡 |
| --- | --- | --- | ---: | --- |
| 中秋厨房 | `S_MOON_HARVEST` 中秋主题 | exact | 5 | D10·1-1 D10·1-2 D10·1-3 D10·1-4 D10·1-5 |
| 冬日仙境 | `S_WINTER_WONDERLAND` 冬日仙境 | exact | 5 | D7·1-1 D7·1-2 D7·1-3 D7·1-4 D7·1-5 |
| 嘉年华 | `S_FAIRGROUND` 马戏嘉年华 | exact | 10 | 3-1 3-2 3-3 3-4 3-5 D4·1-4 D4·2-1 D4·2-2 D4·2-3 D4·2-4 |
| 圣诞小屋 | `S_KEVIN_S_CHRISTMAS_CRACKER` 圣诞主题 | exact | 5 | D5·1-1 D5·1-2 D5·1-3 D5·1-4 D5·1-5 |
| 地宫 | `S_COURTYARD_THE_KEEP` 恐怖地宫 | exact | 11 | D3·Horde 1 D3·Horde 2 D3·Horde 3 D3·Horde 4 D3·Horde 5 D3·Horde 6 D3·3-1 D3·3-2 D3·3-3 D3·Horde 7 D3·Horde 8 |
| 城市路边摊 | `S_CITY_STREET_FOOD` 城市路边摊 | exact | 4 | 1-1 1-2 1-3 1-4 |
| 夏日嘉年华 | `S_SUN_S_OUT` 夏日主题 | exact | 5 | D9·1-1 D9·1-2 D9·1-3 D9·1-4 D9·1-5 |
| 太空餐厅 | `S_GOURMET_GALAXY` 太空餐厅 | exact | 5 | 5-1 5-2 5-3 5-4 5-5 |
| 急流 | `S_RAPIDS_MINES` 急流矿坑 | exact | 2 | 4-1 4-2 |
| 春节厨房 | `S_SPRING_FESTIVAL` 春节主题 | exact | 7 | D6·1-1 D6·1-2 D6·1-3 D6·1-4 D6·1-5 D6·1-6 D6·1-7 |
| 森林地面 | `S_FOREST_FLOOR_TREEHOUSE` 森林树屋 | exact | 5 | 2-1 2-2 2-3 D2·1-1 D2·1-2 |
| 海滩 | `S_THE_BEACH_RESORT` 海滩度假村 | exact | 2 | D1·1-1 D1·1-2 |
| 矿坑 | `S_RAPIDS_MINES` 急流矿坑 | exact | 4 | 4-3 4-4 4-5 4-6 |
| 营地 | `S_CAMPSITE_TREEHOUSE` 营地树顶 | exact | 5 | D2·2-1 D2·2-2 D2·2-3 D2·2-4 D2·3-3 |
| 雪山堡垒 | `S_BLIZZARD_BATTLEMENTS_KEEP` 雪山城堡 | exact | 1 | 6-1 |
| 马戏大帐篷 | `S_BIG_TOP_FAIRGROUND` 马戏大帐篷 | exact | 7 | D4·1-1 D4·1-2 D4·1-3 D4·3-1 D4·3-2 D4·3-3 D4·3-4 |
| The Peckening | `S_FAIRGROUND` 马戏嘉年华 | reuse | 18 | Kevin 1 Kevin 2 Kevin 3 Kevin 4 Kevin 5 Kevin 6 Kevin 7 Kevin 8 D1·Kevin 1 D2·Kevin 1 D2·Kevin 2 D2·Kevin 3 … |
| 城垛 | `S_BLIZZARD_BATTLEMENTS_KEEP` 雪山城堡 | reuse | 1 | D3·2-3 |
| 城堡 | `S_COURTYARD_THE_KEEP` 恐怖地宫 | reuse | 4 | 6-2 6-3 6-4 6-5 |
| 城堡地宫 | `S_COURTYARD_THE_KEEP` 恐怖地宫 | reuse | 1 | D3·1-3 |
| 寿司城（动态） | `S_CITY_STREET_FOOD` 城市路边摊 | reuse | 1 | 1-6 |
| 度假村 | `S_THE_BEACH_RESORT` 海滩度假村 | reuse | 5 | D1·1-3 D1·1-4 D1·2-1 D1·2-3 D1·2-4 |
| 庭院 | `S_COURTYARD_THE_KEEP` 恐怖地宫 | reuse | 2 | D3·2-1 D3·2-2 |
| 恐怖庭院 | `S_COURTYARD_THE_KEEP` 恐怖地宫 | reuse | 2 | D3·1-1 D3·1-2 |
| 春日厨房 | `S_SPRING_FESTIVAL` 春节主题 | reuse | 5 | D8·1-1 D8·1-2 D8·1-3 D8·1-4 D8·1-5 |
| 最终厨房（动态） | `S_GOURMET_GALAXY` 太空餐厅 | reuse | 1 | 6-6 |
| 树屋 | `S_FOREST_FLOOR_TREEHOUSE` 森林树屋 | reuse | 3 | 2-4 2-5 2-6 |
| 树顶 | `S_CAMPSITE_TREEHOUSE` 营地树顶 | reuse | 4 | D2·1-3 D2·1-4 D2·3-1 D2·3-2 |
| 树顶（动态） | `S_CAMPSITE_TREEHOUSE` 营地树顶 | reuse | 1 | D2·3-4 |
| 海滩（动态） | `S_THE_BEACH_RESORT` 海滩度假村 | reuse | 1 | D1·3-4 |
| 漂流河 | `S_RAPIDS_MINES` 急流矿坑 | reuse | 1 | D1·2-2 |
| 热气球 | `S_FAIRGROUND` 马戏嘉年华 | reuse | 1 | 1-5 |
| 矿坑（动态） | `S_RAPIDS_MINES` 急流矿坑 | reuse | 1 | 3-6 |
| 虫洞（动态） | `S_GOURMET_GALAXY` 太空餐厅 | reuse | 1 | 5-6 |
| 马戏团 | `S_BIG_TOP_FAIRGROUND` 马戏大帐篷 | reuse | 3 | D1·3-1 D1·3-2 D1·3-3 |

> DLC 关号写作 `D<编号>·<关卡>`：编号是按 `reference.json` 出现顺序编的 DLC 序号，
> 关卡号在各 DLC 内独立从 1-1 开始，不加前缀会重名。

## 11. 三套可拼装厨房

| 布局 | 网格 | 主题 | 场景模块 | 工作站 | 家具 | 推荐订单 |
| --- | --- | --- | ---: | ---: | ---: | --- |
| `L_KITCHEN_SOLO` 单人 5×5 厨房 | 5×5 | `S_CITY_STREET_FOOD` | 25 | 4 | 1 | D_SALAD_LETTUCE_SALAD、D_BURGER_BASIC_BURGER、D_SUSHI_FISH_SASHIMI |
| `L_KITCHEN_DUO` 双人 7×6 厨房 | 7×6 | `S_FOREST_FLOOR_TREEHOUSE` | 38 | 7 | 2 | D_BURGER_CHEESEBURGER、D_PIZZA_MARGHERITA_PIZZA、D_PANCAKE_PANCAKE、D_BURRITO_BEEF_BURRITO |
| `L_KITCHEN_TEAM` 四人 9×7 厨房 | 9×7 | `S_GOURMET_GALAXY` | 59 | 10 | 4 | D_BURGER_COMPLETE_BURGER、D_PIZZA_MARGHERITA_PIZZA、D_HOTDOG_HOT_DOG_KETCHUP、D_CAKE_CHOCOLATE_CAKE、D_BURRITO_CHICKEN_BURRITO |

拼装：`assemble_mod.py` 读 `meta/layouts.json`，先跑 `mod_layout`
的占地/重叠/落位校验，再输出整关 GLB 与预览图。

## 12. `meta/catalog.json` 字段

| 字段 | 说明 |
| --- | --- |
| `items[]` | 一条记录 = 一个 GLB；558 条 |
| `items[].id` | 组件 ID；食材带状态后缀 |
| `items[].kind` | ingredient / dish / cookware / theme / mechanism / module / furniture |
| `items[].cn` / `en` | 中英文名；无官方英文的补缺件用常用名 |
| `items[].desc` | 一句话说明：状态、族、装盘方式、可动节点等 |
| `items[].file` | 包内 `models/` 下的文件名 |
| `items[].blend` | 同名 Blender 源文件，`source/blend/<ID>.blend` |
| `items[].size` | `[宽, 高, 深]`，米 |
| `items[].tris` / `bytes` | 面数与文件字节 |
| `items[].tags` | 检索标签（族/状态/variant/prototype/low-confidence） |
| `items[].refs` | 交叉引用：被几道菜用 / 被几关用 / 出现在哪些布局 |
| `counts.byKind` | 按类汇总件数、面数、字节 |

## 13. 不在本包里的东西

| 项 | 状态 |
| --- | --- |
| 角色 / 厨师 / NPC（45 件） | **不做**，本包只含物品与场景 |
| 订单流程 / 出餐判定 / 客人 AI | 引擎侧实现，包内只给菜品与关卡数据 |
| `S_PECKENING` 专属主题 | 未建；19 个 Kevin 关复用 `S_FAIRGROUND` |
| 盘子堆 / 杯盖吸管 | 未建；只有单片盘与光杯 |
| 逐关完整布局 | 只给 3 套样例布局，其余按模块自己拼 |

改动记录见 `WORKLOG.md`；各层的构建口径见 `README.md` 与
`DISH_KIT.md` / `SCENE_KIT.md` / `MOD_KIT.md` / `FUR_KIT.md` / `CONT_KIT.md`。
