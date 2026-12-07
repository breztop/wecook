# 食材与成品菜模型

本页覆盖 449 个 GLB。目录以 `wecook/assets/` 为起点。尺寸按 X × Y × Z 计，单位为米。面数为三角面数。

## 食材（69 种，276 个 GLB）

每行对应四个文件，在 ID 后加 `_RAW.glb`、`_CUT.glb`、`_COOK.glb` 或 `_BURN.glb`，分别表示生、切、熟、焦。实际状态切换由关卡规则决定。

| ID | 中文 | 英文 | 族 | 尺寸 W×H×D（RAW） | 面数 生/切/熟/焦 | 菜品里切件 | 菜品里熟制 | 用于菜品 | 目录 |
| --- | --- | --- | --- | --- | ---: | :---: | :---: | ---: | --- |
| `F_BULB_APPLE` | 苹果 | Apple | 球果类 | 0.128 × 0.116 × 0.127 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 3 | `ingredients/bulb/` |
| `F_BULB_BLUEBERRY` | 蓝莓 | Blueberry | 球果类 | 0.050 × 0.046 × 0.051 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 1 | `ingredients/bulb/` |
| `F_BULB_CHERRY` | 樱桃 | Cherry | 球果类 | 0.046 × 0.098 × 0.047 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 6 | `ingredients/bulb/` |
| `F_BULB_EGG` | 鸡蛋 | Egg | 球果类 | 0.046 × 0.062 × 0.046 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 25 | `ingredients/bulb/` |
| `F_BULB_OLIVES` | 橄榄 | Olives | 球果类 | 0.056 × 0.051 × 0.049 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 1 | `ingredients/bulb/` |
| `F_BULB_ONION` | 洋葱 | Onion | 球果类 | 0.106 × 0.132 × 0.106 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 26 | `ingredients/bulb/` |
| `F_BULB_ORANGE` | 橙子 | Orange | 球果类 | 0.124 × 0.123 × 0.126 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 8 | `ingredients/bulb/` |
| `F_BULB_PEACH` | 桃子 | Peach | 球果类 | 0.114 × 0.108 × 0.116 | 3,990/5,386/3,990/3,990 | ✓ | — | 3 | `ingredients/bulb/` |
| `F_BULB_POTATO` | 土豆 | Potato | 球果类 | 0.138 × 0.092 × 0.108 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 36 | `ingredients/bulb/` |
| `F_BULB_STRAWBERRY` | 草莓 | Strawberry | 球果类 | 0.076 × 0.095 × 0.070 | 3,988/5,386/3,988/3,988 | ✓ | ✓ | 5 | `ingredients/bulb/` |
| `F_BULB_TOMATO` | 番茄 | Tomato | 球果类 | 0.138 × 0.124 × 0.137 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 19 | `ingredients/bulb/` |
| `F_BULB_WATERMELON` | 西瓜 | Watermelon | 球果类 | 0.237 × 0.212 × 0.234 | 3,990/5,386/3,990/3,990 | ✓ | ✓ | 3 | `ingredients/bulb/` |
| `F_SWEEP_BANANA` | 香蕉 | Banana | 条状类 | 0.154 × 0.041 × 0.062 | 4,274/6,074/4,274/4,274 | ✓ | ✓ | 4 | `ingredients/sweep/` |
| `F_SWEEP_CARROT` | 胡萝卜 | Carrot | 条状类 | 0.155 × 0.068 × 0.051 | 4,274/5,770/4,274/4,274 | ✓ | ✓ | 15 | `ingredients/sweep/` |
| `F_SWEEP_CUCUMBER` | 黄瓜 | Cucumber | 条状类 | 0.150 × 0.048 × 0.049 | 4,274/5,770/4,274/4,274 | ✓ | ✓ | 8 | `ingredients/sweep/` |
| `F_SWEEP_FISH` | 鱼 | Fish | 条状类 | 0.154 × 0.061 × 0.070 | 4,500/5,476/4,500/4,500 | ✓ | ✓ | 8 | `ingredients/sweep/` |
| `F_SWEEP_LEEK` | 韭葱 | Leek | 条状类 | 0.146 × 0.079 × 0.040 | 4,274/5,770/4,274/4,274 | ✓ | ✓ | 1 | `ingredients/sweep/` |
| `F_SWEEP_PEPPERONI` | 意大利辣香肠 | Pepperoni | 条状类 | 0.111 × 0.037 × 0.037 | 4,274/5,770/4,274/4,274 | ✓ | ✓ | 1 | `ingredients/sweep/` |
| `F_SWEEP_SAUSAGE` | 香肠 | Sausage | 条状类 | 0.138 × 0.045 × 0.045 | 4,274/5,770/4,274/4,274 | ✓ | ✓ | 11 | `ingredients/sweep/` |
| `F_SWEEP_SHRIMP` | 虾 | Shrimp / Prawn | 条状类 | 0.109 × 0.032 × 0.063 | 4,274/5,770/4,274/4,274 | ✓ | ✓ | 9 | `ingredients/sweep/` |
| `F_SWEEP_VANILLA` | 香草 | Vanilla | 条状类 | 0.144 × 0.012 × 0.015 | 4,274/5,770/4,274/4,274 | — | — | 4 | `ingredients/sweep/` |
| `F_LEAF_BOK_CHOY` | 小白菜 | Bok Choy | 叶菜类 | 0.136 × 0.100 × 0.149 | 6,000/7,947/6,000/6,000 | ✓ | ✓ | 4 | `ingredients/leaf/` |
| `F_LEAF_LETTUCE` | 生菜 | Lettuce | 叶菜类 | 0.158 × 0.047 × 0.158 | 5,890/7,950/5,890/5,890 | ✓ | ✓ | 12 | `ingredients/leaf/` |
| `F_LEAF_SPRING_ONION` | 葱 | Spring Onion | 叶菜类 | 0.094 × 0.126 × 0.099 | 5,890/7,950/5,890/5,890 | — | — | — | `ingredients/leaf/` |
| `F_CHUNK_BEEF` | 牛肉 | Beef | 块状类 | 0.104 × 0.055 × 0.084 | 2,720/3,846/2,696/2,704 | ✓ | ✓ | 28 | `ingredients/chunk/` |
| `F_CHUNK_BEEF_JOINT` | 大块牛肉 | Beef Joint | 块状类 | 0.217 × 0.140 × 0.158 | 2,712/3,912/2,712/2,712 | — | — | — | `ingredients/chunk/` |
| `F_CHUNK_CHEESE` | 奶酪 | Cheese | 块状类 | 0.065 × 0.095 × 0.112 | 2,850/3,846/2,850/2,850 | ✓ | ✓ | 17 | `ingredients/chunk/` |
| `F_CHUNK_CHICKEN` | 鸡肉 | Chicken | 块状类 | 0.188 × 0.120 × 0.138 | 2,648/3,660/2,648/2,632 | ✓ | ✓ | 23 | `ingredients/chunk/` |
| `F_CHUNK_ICE` | 冰块 | Ice | 块状类 | 0.069 × 0.052 × 0.061 | 2,850/3,268/2,850/2,850 | — | — | 4 | `ingredients/chunk/` |
| `F_CHUNK_PORK` | 猪肉 | Pork | 块状类 | 0.094 × 0.050 × 0.084 | 2,704/3,846/2,680/2,672 | — | — | 2 | `ingredients/chunk/` |
| `F_GRAIN_BEANS` | 豆子 | Beans | 谷物类 | 0.144 × 0.044 × 0.144 | 2,682/2,602/2,410/2,682 | — | ✓ | 4 | `ingredients/grain/` |
| `F_GRAIN_FLOUR` | 面粉 | Flour | 谷物类 | 0.140 × 0.043 × 0.140 | 2,702/2,626/2,702/2,702 | — | ✓ | 24 | `ingredients/grain/` |
| `F_GRAIN_ICE_CREAM_FLOAT_TOPPINGS` | 冰淇淋苏打配料 | Ice Cream Float Toppings | 谷物类 | 0.144 × 0.057 × 0.144 | 2,686/2,598/2,686/2,686 | — | — | 4 | `ingredients/grain/` |
| `F_GRAIN_RICE` | 大米 | Rice | 谷物类 | 0.136 × 0.035 × 0.136 | 2,714/2,610/2,714/2,714 | — | ✓ | 10 | `ingredients/grain/` |
| `F_GRAIN_SPICES` | 香料 | Spices | 谷物类 | 0.140 × 0.033 × 0.140 | 2,706/2,602/2,706/2,706 | — | — | — | `ingredients/grain/` |
| `F_GRAIN_TEA_LEAVES` | 茶叶 | Tea Leaves | 谷物类 | 0.140 × 0.033 × 0.140 | 2,772/2,622/2,772/2,772 | — | ✓ | 1 | `ingredients/grain/` |
| `F_DOUGH_BUN` | 汉堡面包 | Bun | 面团类 | 0.108 × 0.065 × 0.110 | 3,800/4,792/3,800/3,800 | — | ✓ | 21 | `ingredients/dough/` |
| `F_DOUGH_DOUGH` | 面团 | Dough | 面团类 | 0.101 × 0.049 × 0.104 | 3,512/5,130/3,512/3,512 | — | ✓ | 9 | `ingredients/dough/` |
| `F_DOUGH_HOT_DOG_BUN` | 热狗面包 | Hot Dog Bun | 面团类 | 0.133 × 0.046 × 0.054 | 3,800/5,120/3,800/3,800 | — | ✓ | 7 | `ingredients/dough/` |
| `F_DOUGH_MARSHMALLOW` | 棉花糖 | Marshmallow | 面团类 | 0.053 × 0.042 × 0.053 | 4,000/4,192/4,000/4,000 | — | ✓ | 7 | `ingredients/dough/` |
| `F_DOUGH_NOODLES` | 面条 | Noodles | 面团类 | 0.151 × 0.026 × 0.043 | 4,000/5,376/4,000/4,000 | — | ✓ | 4 | `ingredients/dough/` |
| `F_DOUGH_PASTA` | 意面 | Pasta | 面团类 | 0.148 × 0.021 × 0.038 | 3,800/5,130/3,800/3,800 | — | ✓ | 8 | `ingredients/dough/` |
| `F_DOUGH_WHIPPED_CREAM` | 打发奶油 | Whipped Cream | 面团类 | 0.064 × 0.079 × 0.062 | 3,872/4,580/3,872/3,872 | — | — | 1 | `ingredients/dough/` |
| `F_SHEET_BACON` | 培根 | Bacon | 片状类 | 0.153 × 0.022 × 0.054 | 984/1,146/984/984 | — | ✓ | 3 | `ingredients/sheet/` |
| `F_SHEET_CHOCOLATE` | 巧克力 | Chocolate | 片状类 | 0.115 × 0.018 × 0.058 | 744/908/744/744 | — | ✓ | 14 | `ingredients/sheet/` |
| `F_SHEET_DRIED_FRUIT` | 果干 | Dried Fruit | 片状类 | 0.118 × 0.022 × 0.081 | 880/884/880/880 | — | ✓ | 5 | `ingredients/sheet/` |
| `F_SHEET_FAJITA` | 墨西哥薄饼 | Fajita / Tortilla | 片状类 | 0.150 × 0.106 × 0.150 | 1,152/1,216/1,152/1,152 | — | ✓ | 3 | `ingredients/sheet/` |
| `F_SHEET_GRAHAM_CRACKER` | 全麦饼干 | Graham Cracker | 片状类 | 0.111 × 0.022 × 0.090 | 776/772/776/776 | — | ✓ | 5 | `ingredients/sheet/` |
| `F_SHEET_NORI_SEAWEED` | 海苔 | Nori Seaweed | 片状类 | 0.148 × 0.017 × 0.153 | 896/2,760/896/896 | — | ✓ | 5 | `ingredients/sheet/` |
| `F_SHEET_SLICED_BUN` | 切片面包 | Sliced Bun | 片状类 | 0.119 × 0.043 × 0.113 | 2,032/2,208/2,032/2,032 | — | — | — | `ingredients/sheet/` |
| `F_COMPOUND_BLACKBERRY` | 黑莓 | Blackberry | 复合类 | 0.057 × 0.053 × 0.057 | 2,400/2,400/2,080/2,400 | ✓ | ✓ | 1 | `ingredients/compound/` |
| `F_COMPOUND_BROCCOLI` | 西兰花 | Broccoli | 复合类 | 0.162 × 0.160 × 0.167 | 5,510/7,438/5,510/5,510 | ✓ | ✓ | 5 | `ingredients/compound/` |
| `F_COMPOUND_CHOPPED_FRUIT` | 切块水果 | Chopped Fruit | 复合类 | 0.117 × 0.061 × 0.092 | 5,510/7,438/5,510/5,510 | — | — | 1 | `ingredients/compound/` |
| `F_COMPOUND_CORN` | 玉米 | Corn | 复合类 | 0.152 × 0.050 × 0.078 | 5,800/6,762/5,800/5,800 | ✓ | — | 4 | `ingredients/compound/` |
| `F_COMPOUND_GRAPES` | 葡萄 | Grapes | 复合类 | 0.096 × 0.110 × 0.096 | 4,832/4,832/4,192/4,832 | ✓ | — | 3 | `ingredients/compound/` |
| `F_COMPOUND_MUSHROOM` | 蘑菇 | Mushroom | 复合类 | 0.081 × 0.087 × 0.081 | 4,608/4,896/4,608/4,608 | ✓ | ✓ | 6 | `ingredients/compound/` |
| `F_COMPOUND_PINEAPPLE` | 菠萝 | Pineapple | 复合类 | 0.145 × 0.245 × 0.146 | 5,510/7,438/5,510/5,510 | ✓ | ✓ | 6 | `ingredients/compound/` |
| `F_COMPOUND_RASPBERRY` | 树莓 | Raspberry | 复合类 | 0.062 × 0.061 × 0.063 | 2,760/2,760/2,440/2,760 | ✓ | ✓ | 1 | `ingredients/compound/` |
| `F_BOTTLE_CHERRY_SODA` | 樱桃汽水 | Cherry Soda | 瓶装类 | 0.060 × 0.149 × 0.060 | 692/692/692/692 | — | — | 2 | `ingredients/bottle/` |
| `F_BOTTLE_CREAM` | 奶油 | Cream | 瓶装类 | 0.056 × 0.131 × 0.056 | 570/570/570/570 | — | — | 3 | `ingredients/bottle/` |
| `F_BOTTLE_GREEN_SODA` | 绿色汽水 | Green Soda | 瓶装类 | 0.060 × 0.149 × 0.060 | 692/692/692/692 | — | — | 3 | `ingredients/bottle/` |
| `F_BOTTLE_HONEY` | 蜂蜜 | Honey | 瓶装类 | 0.106 × 0.120 × 0.060 | 698/698/698/698 | — | — | 6 | `ingredients/bottle/` |
| `F_BOTTLE_HOT_WATER` | 热水 | Hot Water | 瓶装类 | 0.060 × 0.149 × 0.060 | 692/692/692/692 | — | — | 1 | `ingredients/bottle/` |
| `F_BOTTLE_KETCHUP` | 番茄酱 | Ketchup | 瓶装类 | 0.052 × 0.149 × 0.052 | 570/570/570/570 | — | — | 9 | `ingredients/bottle/` |
| `F_BOTTLE_MILK` | 牛奶 | Milk | 瓶装类 | 0.062 × 0.149 × 0.062 | 610/610/610/610 | — | — | 8 | `ingredients/bottle/` |
| `F_BOTTLE_MUSTARD` | 芥末酱 | Mustard | 瓶装类 | 0.052 × 0.149 × 0.052 | 570/570/570/570 | — | — | 3 | `ingredients/bottle/` |
| `F_BOTTLE_ORANGE_SODA` | 橙色汽水 | Orange Soda | 瓶装类 | 0.060 × 0.149 × 0.060 | 692/692/692/692 | — | — | — | `ingredients/bottle/` |
| `F_BOTTLE_RED_SODA` | 红色汽水 | Red Soda | 瓶装类 | 0.060 × 0.149 × 0.060 | 692/692/692/692 | — | — | 3 | `ingredients/bottle/` |
| `F_BOTTLE_YELLOW_SODA` | 黄色汽水 | Yellow Soda | 瓶装类 | 0.060 × 0.149 × 0.060 | 692/692/692/692 | — | — | 2 | `ingredients/bottle/` |

## 成品菜（173 个 GLB）

文件名为 ID 加 `.glb`。`D_V_` 表示配方变体，归入 `dishes/variants/`。容器和内容物由模型中的 `_container`、`_content` 节点区分。关卡数来自原素材包的参考关卡表。

| ID | 中文 | 英文 | 组 | 容器/摆位 | 配料 | 面数 | 关卡 | 备注 | 目录 |
| --- | --- | --- | --- | --- | --- | ---: | ---: | --- | --- |
| `D_BREAKFAST_COMPLETE_BREAKFAST` | 全套早餐 | Complete Breakfast | 英式早餐 | 盘 / 横排 | 香肠、培根、鸡蛋、豆子 | 3,133 | 4 | — | `dishes/breakfast/` |
| `D_BREAKFAST_BACON_EGG_BREAKFAST` | 培根鸡蛋早餐 | Bacon and Egg Breakfast | 英式早餐 | 盘 / 横排 | 培根、鸡蛋 | 2,024 | — | — | `dishes/breakfast/` |
| `D_BREAKFAST_BACON_EGG_SAUSAGE_BREAKFAST` | 培根鸡蛋香肠早餐 | Bacon, Egg and Sausage Breakfast | 英式早餐 | 盘 / 横排 | 香肠、培根、鸡蛋、豆子 | 3,133 | — | — | `dishes/breakfast/` |
| `D_BREAKFAST_BEANS_SAUSAGE_BREAKFAST` | 豆子香肠早餐 | Beans and Sausage Breakfast | 英式早餐 | 盘 / 横排 | 香肠、豆子 | 1,973 | — | — | `dishes/breakfast/` |
| `D_BREAKFAST_BEANS_EGG_SAUSAGE_BREAKFAST` | 豆子鸡蛋香肠早餐 | Beans, Egg and Sausage Breakfast | 英式早餐 | 盘 / 横排 | 香肠、鸡蛋、豆子 | 2,639 | — | — | `dishes/breakfast/` |
| `D_BURGER_COMPLETE_BURGER` | 全套汉堡 | Complete Burger | 汉堡 | 盘 / 叠高 | 汉堡面包、牛肉、生菜、番茄 | 3,678 | 4 | — | `dishes/burger/` |
| `D_BURGER_DOUBLE_PATTY_PINEAPPLE_BURGER` | 双层菠萝肉饼汉堡 | Double Patty with Pineapple Burger | 汉堡 | 盘 / 叠高 | 汉堡面包、牛肉、牛肉、菠萝 | 3,506 | — | — | `dishes/burger/` |
| `D_BURGER_BASIC_BURGER` | 基础汉堡 | Basic Burger | 汉堡 | 盘 / 叠高 | 汉堡面包、牛肉 | 2,346 | 14 | — | `dishes/burger/` |
| `D_BURGER_CHEESEBURGER` | 芝士汉堡 | Cheeseburger | 汉堡 | 盘 / 叠高 | 汉堡面包、牛肉、奶酪 | 2,986 | 8 | — | `dishes/burger/` |
| `D_BURGER_CHEESEBURGER_LETTUCE` | 芝士生菜汉堡 | Cheeseburger with Lettuce | 汉堡 | 盘 / 叠高 | 汉堡面包、牛肉、奶酪、生菜 | 3,652 | — | — | `dishes/burger/` |
| `D_BURRITO_BEEF_BURRITO` | 牛肉卷饼 | Beef Burrito | 卷饼 | 盘 / 卷饼及露出的馅料 | 牛肉、大米、墨西哥薄饼 | 4,204 | 6 | — | `dishes/burrito/` |
| `D_BURRITO_MUSHROOM_BURRITO` | 蘑菇卷饼 | Mushroom Burrito | 卷饼 | 盘 / 卷饼及露出的馅料 | 蘑菇、大米、墨西哥薄饼 | 4,924 | 4 | — | `dishes/burrito/` |
| `D_BURRITO_CHICKEN_BURRITO` | 鸡肉卷饼 | Chicken Burrito | 卷饼 | 盘 / 卷饼及露出的馅料 | 鸡肉、大米、墨西哥薄饼 | 4,204 | 4 | — | `dishes/burrito/` |
| `D_V_CHOCOLATE_MOONCAKE` | 巧克力月饼 | Chocolate Mooncake | 蛋糕 | 盘 / 扇形 | 巧克力、鸡蛋、面粉 | 2,517 | 5 | 变体 ← 胡萝卜蛋糕 | `dishes/variants/` |
| `D_CAKE_CHOCOLATE_CAKE` | 巧克力蛋糕 | Chocolate Cake | 蛋糕 | 盘 / 扇形 | 巧克力、鸡蛋、面粉、蜂蜜 | 2,637 | 4 | — | `dishes/cake/` |
| `D_CAKE_CHERRY_CAKE` | 樱桃蛋糕 | Cherry Cake | 蛋糕 | 盘 / 扇形 | 鸡蛋、樱桃、面粉、蜂蜜 | 2,809 | — | — | `dishes/cake/` |
| `D_CAKE_CARROT_CAKE` | 胡萝卜蛋糕 | Carrot Cake | 蛋糕 | 盘 / 扇形 | 胡萝卜、鸡蛋、面粉、蜂蜜 | 2,809 | 5 | — | `dishes/cake/` |
| `D_V_STRAWBERRY_MOONCAKE` | 草莓月饼 | Strawberry Mooncake | 蛋糕 | 盘 / 扇形 | 鸡蛋、草莓、面粉 | 2,208 | — | 变体 ← 胡萝卜蛋糕 | `dishes/variants/` |
| `D_CAKE_HONEY_CAKE` | 蜂蜜蛋糕 | Honey Cake | 蛋糕 | 盘 / 扇形 | 鸡蛋、面粉、蜂蜜 | 2,143 | 3 | — | `dishes/cake/` |
| `D_V_WATERMELON_MOONCAKE` | 西瓜月饼 | Watermelon Mooncake | 蛋糕 | 盘 / 扇形 | 鸡蛋、西瓜、面粉 | 2,689 | — | 变体 ← 胡萝卜蛋糕 | `dishes/variants/` |
| `D_COMBO_BURGER_ONION` | 汉堡洋葱 | Burger with Onion | 套餐拼盘 | 托盘 / 套餐 | 牛肉、洋葱、汉堡面包、土豆 | 3,888 | — | — | `dishes/combo/` |
| `D_COMBO_BURGER_ONION_RED_SODA` | 汉堡洋葱红汽水 | Burger with Onion and Red Soda | 套餐拼盘 | 托盘 / 套餐 | 洋葱、红色汽水、汉堡面包、土豆 | 3,826 | — | — | `dishes/combo/` |
| `D_COMBO_BURGER_RED_SODA` | 汉堡红汽水 | Burger with Red Soda | 套餐拼盘 | 托盘 / 套餐 | 牛肉、红色汽水、汉堡面包、土豆 | 3,926 | — | — | `dishes/combo/` |
| `D_COMBO_BURGER_FRIES` | 汉堡薯条 | Burger with Fries | 套餐拼盘 | 托盘 / 套餐 | 牛肉、土豆、汉堡面包 | 3,590 | 1 | — | `dishes/combo/` |
| `D_COMBO_BURGER_FRIES_GREEN_SODA` | 汉堡薯条绿汽水 | Burger with Fries and Green Soda | 套餐拼盘 | 托盘 / 套餐 | 绿色汽水、土豆、汉堡面包 | 3,528 | 1 | — | `dishes/combo/` |
| `D_COMBO_BURGER_CHEESE_ONION` | 芝士汉堡洋葱 | Burger with Cheese and Onion | 套餐拼盘 | 托盘 / 套餐 | 洋葱、奶酪、汉堡面包、土豆 | 3,822 | — | — | `dishes/combo/` |
| `D_COMBO_BURGER_CHEESE_FRIES` | 芝士汉堡薯条 | Burger with Cheese and Fries | 套餐拼盘 | 托盘 / 套餐 | 奶酪、土豆、汉堡面包 | 3,524 | — | — | `dishes/combo/` |
| `D_COMBO_BURGER_CHEESE_YELLOW_SODA` | 芝士汉堡黄汽水 | Burger with Cheese and Yellow Soda | 套餐拼盘 | 托盘 / 套餐 | 奶酪、黄色汽水、汉堡面包、土豆 | 3,860 | — | — | `dishes/combo/` |
| `D_COMBO_CHICKEN_BURGER_ONION` | 鸡肉汉堡洋葱 | Chicken Burger with Onion | 套餐拼盘 | 托盘 / 按配方摆放配菜的托盘套餐 | 鸡肉、洋葱、汉堡面包 | 4,228 | — | — | `dishes/combo/` |
| `D_V_CHICKEN_BURGER_WITH_ONION_AND_RED_SODA` | 鸡肉汉堡洋葱红汽水 | Chicken Burger with Onion and Red Soda | 套餐拼盘 | 托盘 / 按配方摆放配菜的托盘套餐 | 鸡肉、洋葱、红色汽水、汉堡面包 | 4,508 | — | 变体 ← 汉堡薯条 | `dishes/variants/` |
| `D_COMBO_CHICKEN_BURGER_ONION_FRIES` | 鸡肉汉堡洋葱薯条 | Chicken Burger with Onion and Fries | 套餐拼盘 | 托盘 / 按配方摆放配菜的托盘套餐 | 鸡肉、洋葱、土豆、汉堡面包 | 4,984 | 1 | — | `dishes/combo/` |
| `D_COMBO_CHICKEN_BURGER_CHEESE` | 鸡肉汉堡芝士 | Chicken Burger with Cheese | 套餐拼盘 | 托盘 / 按配方摆放配菜的托盘套餐 | 鸡肉、奶酪、汉堡面包 | 3,376 | — | — | `dishes/combo/` |
| `D_V_CHICKEN_BURGER_WITH_CHEESE_AND_GREEN_SODA` | 鸡肉汉堡芝士绿汽水 | Chicken Burger with Cheese and Green Soda | 套餐拼盘 | 托盘 / 按配方摆放配菜的托盘套餐 | 鸡肉、奶酪、绿色汽水、汉堡面包 | 3,656 | — | 变体 ← 汉堡薯条 | `dishes/variants/` |
| `D_COMBO_CHICKEN_BURGER_CHEESE_FRIES` | 鸡肉汉堡芝士薯条 | Chicken Burger with Cheese and Fries | 套餐拼盘 | 托盘 / 按配方摆放配菜的托盘套餐 | 鸡肉、奶酪、土豆、汉堡面包 | 4,132 | — | — | `dishes/combo/` |
| `D_COMBO_CHICKEN_BURGER_FRIES_GREEN_SODA` | 鸡肉汉堡薯条绿汽水 | Chicken Burger with Fries and Green Soda | 套餐拼盘 | 托盘 / 按配方摆放配菜的托盘套餐 | 鸡肉、绿色汽水、土豆、汉堡面包 | 4,304 | 1 | — | `dishes/combo/` |
| `D_COMBO_CHICKEN_BURGER_YELLOW_SODA` | 鸡肉汉堡黄汽水 | Chicken Burger with Yellow Soda | 套餐拼盘 | 托盘 / 按配方摆放配菜的托盘套餐 | 鸡肉、黄色汽水、汉堡面包 | 3,548 | — | — | `dishes/combo/` |
| `D_CURRY_CURRY` | 咖喱 | Curry | 咖喱 | 碗 / 填碗 | 大米、牛肉 | 1,296 | — | 补缺原型 低置信 | `dishes/curry/` |
| `D_V_CURRY` | 咖喱 | Curry | 咖喱 | 碗 / 填碗 | 大米、牛肉 | 1,296 | — | 变体 ← 咖喱 低置信 | `dishes/variants/` |
| `D_DESSERT_CHRISTMAS_PUDDING` | 圣诞布丁 | Christmas Pudding | 甜点 | 盘 / 堆心 | 果干、奶油 | 2,300 | 5 | 补缺原型 | `dishes/dessert/` |
| `D_DESSERT_CHRISTMAS_DESSERT` | 圣诞甜点 | Christmas Dessert | 甜点 | 盘 / 堆心 | 果干 | 1,682 | — | 补缺原型 | `dishes/dessert/` |
| `D_V_CHRISTMAS_DESSERT` | 果干圣诞甜点 | Christmas Dessert | 甜点 | 盘 / 堆心 | 鸡蛋、果干、面粉 | 1,682 | — | 变体 ← 圣诞甜点 | `dishes/variants/` |
| `D_V_CHRISTMAS_DESSERT_WITH_ORANGE` | 香橙果干甜点 | Christmas Dessert with Orange | 甜点 | 盘 / 堆心 | 鸡蛋、橙子、果干、面粉 | 2,392 | — | 变体 ← 圣诞甜点 | `dishes/variants/` |
| `D_DONUT_CHOCOLATE_DONUT` | 巧克力甜甜圈 | Chocolate Donut | 甜甜圈 | 盘 / 环形甜甜圈 | 巧克力、鸡蛋、面粉 | 3,824 | — | — | `dishes/donut/` |
| `D_DONUT_RASPBERRY_DONUT` | 树莓甜甜圈 | Raspberry Donut | 甜甜圈 | 盘 / 环形甜甜圈 | 鸡蛋、树莓、面粉 | 3,824 | 2 | — | `dishes/donut/` |
| `D_DONUT_HONEY_DONUT` | 蜂蜜甜甜圈 | Honey Donut | 甜甜圈 | 盘 / 环形甜甜圈 | 鸡蛋、面粉、蜂蜜 | 3,824 | 2 | — | `dishes/donut/` |
| `D_FLOAT_CHOCOLATE_MILKSHAKE_CHERRY_ICE_CREAM` | 巧克力奶昔樱桃冰淇淋 | Chocolate Milkshake with Cherry Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 巧克力、冰淇淋苏打配料、樱桃 | 1,592 | — | — | `dishes/float/` |
| `D_FLOAT_CHOCOLATE_MILKSHAKE_ORANGE_ICE_CREAM` | 巧克力奶昔橙冰淇淋 | Chocolate Milkshake with Orange Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 巧克力、冰淇淋苏打配料、橙子 | 1,592 | 5 | — | `dishes/float/` |
| `D_V_CHOCOLATE_MILKSHAKE_WITH_CHERRY_ICE_CREAM` | 巧克力樱桃苏打 | Chocolate Milkshake with Cherry Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 樱桃汽水、巧克力、牛奶、冰块、樱桃 | 1,876 | — | 变体 ← 巧克力奶昔橙冰淇淋 | `dishes/variants/` |
| `D_V_CHOCOLATE_MILKSHAKE_WITH_ORANGE_ICE_CREAM` | 巧克力橙味苏打 | Chocolate Milkshake with Orange Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 巧克力、牛奶、冰块、橙子 | 1,756 | — | 变体 ← 巧克力奶昔橙冰淇淋 | `dishes/variants/` |
| `D_FLOAT_VANILLA_MILKSHAKE_CHERRY_ICE_CREAM` | 香草奶昔樱桃冰淇淋 | Vanilla Milkshake with Cherry Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 冰淇淋苏打配料、樱桃、香草 | 1,592 | — | — | `dishes/float/` |
| `D_FLOAT_VANILLA_MILKSHAKE_ORANGE_ICE_CREAM` | 香草奶昔橙冰淇淋 | Vanilla Milkshake with Orange Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 冰淇淋苏打配料、橙子、香草 | 1,592 | — | — | `dishes/float/` |
| `D_V_VANILLA_MILKSHAKE_WITH_CHERRY_ICE_CREAM` | 香草樱桃苏打 | Vanilla Milkshake with Cherry Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 樱桃汽水、牛奶、香草、冰块、樱桃 | 1,876 | — | 变体 ← 巧克力奶昔橙冰淇淋 | `dishes/variants/` |
| `D_V_VANILLA_MILKSHAKE_WITH_ORANGE_ICE_CREAM` | 香草橙味苏打 | Vanilla Milkshake with Orange Ice Cream | 冰淇淋苏打 | 杯 / 插杯 | 牛奶、香草、冰块、橙子 | 1,756 | — | 变体 ← 巧克力奶昔橙冰淇淋 | `dishes/variants/` |
| `D_FRIED_ONION_RINGS` | 洋葱圈 | Onion Rings | 炸物 | 盘 / 炸洋葱圈 | 洋葱 | 4,448 | — | — | `dishes/fried/` |
| `D_V_FRIED_FISH` | 炸鱼 | Fried Fish | 炸物 | 盘 / 堆心 | 鱼 | 3,348 | — | 变体 ← 薯条 | `dishes/variants/` |
| `D_V_FISH_AND_CHIPS` | 炸鱼薯条 | Fish and Chips | 炸物 | 盘 / 堆心 | 土豆、鱼 | 2,196 | — | 变体 ← 薯条 | `dishes/variants/` |
| `D_FRIED_FRIED_CHICKEN` | 炸鸡 | Fried Chicken | 炸物 | 盘 / 堆心 | 鸡肉 | 1,530 | — | — | `dishes/fried/` |
| `D_FRIED_NUGGETS` | 炸鸡块 | Nuggets | 炸物 | 盘 / 堆心 | 鸡肉 | 1,344 | 5 | 补缺原型 | `dishes/fried/` |
| `D_FRIED_NUGGETS_FRIES` | 炸鸡块薯条 | Nuggets & Fries | 炸物 | 盘 / 堆心 | 鸡肉、土豆 | 1,744 | 5 | 补缺原型 | `dishes/fried/` |
| `D_FRIED_FRIED_CHICKEN_FRIES` | 炸鸡薯条 | Fried Chicken with Fries | 炸物 | 盘 / 堆心 | 鸡肉、土豆 | 2,196 | — | — | `dishes/fried/` |
| `D_FRIED_FRIES` | 薯条 | Fries | 炸物 | 盘 / 堆心 | 土豆 | 1,530 | 4 | — | `dishes/fried/` |
| `D_V_FRUIT_PLATTER` | 三色水果拼盘 | Fruit Platter | 水果拼盘 | 盘 / 阵列 | 桃子、橙子、葡萄 | 2,862 | — | 变体 ← 切块水果拼盘 | `dishes/variants/` |
| `D_FRUIT_FRUIT_PLATTER` | 切块水果拼盘 | Fruit Platter | 水果拼盘 | 盘 / 阵列 | 切块水果 | 1,358 | 7 | — | `dishes/fruit/` |
| `D_V_PEACH_AND_GRAPE_PLATTER` | 桃葡拼盘 | Peach and Grape Platter | 水果拼盘 | 盘 / 阵列 | 桃子、葡萄 | 2,196 | — | 变体 ← 切块水果拼盘 | `dishes/variants/` |
| `D_V_ORANGE_AND_PEACH_PLATTER` | 橙桃拼盘 | Orange and Peach Platter | 水果拼盘 | 盘 / 阵列 | 桃子、橙子 | 2,196 | — | 变体 ← 切块水果拼盘 | `dishes/variants/` |
| `D_V_ORANGE_AND_GRAPE_PLATTER` | 橙葡拼盘 | Orange and Grape Platter | 水果拼盘 | 盘 / 阵列 | 橙子、葡萄 | 2,196 | — | 变体 ← 切块水果拼盘 | `dishes/variants/` |
| `D_HOTDOG_HOT_DOG_KETCHUP_MUSTARD` | 双酱热狗 | Hot Dog with Ketchup and Mustard | 热狗 | 盘 / 热狗 | 热狗面包、番茄酱、香肠、芥末酱 | 1,898 | 1 | — | `dishes/hotdog/` |
| `D_HOTDOG_BASIC_HOT_DOG` | 基础热狗 | Basic Hot Dog | 热狗 | 盘 / 热狗 | 热狗面包、香肠 | 1,834 | 3 | — | `dishes/hotdog/` |
| `D_HOTDOG_HOT_DOG_ONION` | 洋葱热狗 | Hot Dog with Onion | 热狗 | 盘 / 热狗 | 热狗面包、香肠、洋葱 | 2,210 | — | — | `dishes/hotdog/` |
| `D_HOTDOG_HOT_DOG_ONION_KETCHUP` | 洋葱番茄酱热狗 | Hot Dog with Onion and Ketchup | 热狗 | 盘 / 热狗 | 热狗面包、番茄酱、香肠、洋葱、番茄 | 2,618 | — | — | `dishes/hotdog/` |
| `D_HOTDOG_HOT_DOG_ONION_MUSTARD` | 洋葱芥末热狗 | Hot Dog with Onion and Mustard | 热狗 | 盘 / 热狗 | 热狗面包、香肠、洋葱、芥末酱 | 2,242 | — | — | `dishes/hotdog/` |
| `D_HOTDOG_HOT_DOG_KETCHUP` | 番茄酱热狗 | Hot Dog with Ketchup | 热狗 | 盘 / 热狗 | 热狗面包、番茄酱、香肠、番茄 | 2,242 | — | — | `dishes/hotdog/` |
| `D_HOTDOG_HOT_DOG_MUSTARD` | 芥末热狗 | Hot Dog with Mustard | 热狗 | 盘 / 热狗 | 热狗面包、香肠、芥末酱 | 1,866 | — | — | `dishes/hotdog/` |
| `D_V_HOT_CHOCOLATE_WITH_CREAM_AND_MARSHMALLOW` | 全料热巧克力 | Hot Chocolate with Cream and Marshmallow | 热饮 | 杯 / 插杯 | 巧克力、棉花糖、牛奶、奶油 | 1,592 | — | 变体 ← 热巧克力 | `dishes/variants/` |
| `D_V_HOT_CHOCOLATE` | 基础热巧克力 | Hot Chocolate | 热饮 | 杯 / 插杯 | 巧克力、牛奶 | 1,188 | — | 变体 ← 热巧克力 | `dishes/variants/` |
| `D_V_HOT_CHOCOLATE_WITH_WHIPPED_CREAM` | 奶油热巧克力 | Hot Chocolate with Whipped Cream | 热饮 | 杯 / 插杯 | 巧克力、牛奶、奶油、打发奶油 | 1,428 | — | 变体 ← 热巧克力 | `dishes/variants/` |
| `D_V_HOT_CHOCOLATE_WITH_MARSHMALLOW` | 棉花糖热巧克力 | Hot Chocolate with Marshmallow | 热饮 | 杯 / 插杯 | 巧克力、棉花糖、牛奶 | 1,472 | — | 变体 ← 热巧克力 | `dishes/variants/` |
| `D_HOTDRINK_HOT_CHOCOLATE` | 热巧克力 | Hot Chocolate | 热饮 | 杯 / 插杯 | 巧克力 | 1,068 | 15 | — | `dishes/hotdrink/` |
| `D_V_TEA` | 热茶 | Tea | 热饮 | 杯 / 插杯 | 热水、茶叶 | 1,144 | — | 变体 ← 热巧克力 | `dishes/variants/` |
| `D_HOTPOT_MIXED_HOT_POT` | 什锦火锅 | Mixed Hot Pot | 火锅 | 碗 / 带汤面的碗装菜 | 小白菜、牛肉、面条、虾 | 2,552 | 7 | — | `dishes/hotpot/` |
| `D_HOTPOT_DOUBLE_BEEF_HOT_POT` | 双牛肉火锅 | Double Beef Hot Pot | 火锅 | 碗 / 带汤面的碗装菜 | 牛肉 | 2,396 | — | — | `dishes/hotpot/` |
| `D_HOTPOT_DOUBLE_SHRIMP_HOT_POT` | 双虾火锅 | Double Shrimp Hot Pot | 火锅 | 碗 / 带汤面的碗装菜 | 虾 | 2,828 | — | — | `dishes/hotpot/` |
| `D_V_BASIC_HOT_POT` | 基础火锅 | Basic Hot Pot | 火锅 | 碗 / 带汤面的碗装菜 | 小白菜、面条 | 2,900 | — | 变体 ← 虾火锅 | `dishes/variants/` |
| `D_HOTPOT_BEEF_HOT_POT` | 牛肉火锅 | Beef Hot Pot | 火锅 | 碗 / 带汤面的碗装菜 | 小白菜、牛肉、面条 | 2,624 | — | — | `dishes/hotpot/` |
| `D_HOTPOT_SHRIMP_HOT_POT` | 虾火锅 | Shrimp Hot Pot | 火锅 | 碗 / 带汤面的碗装菜 | 虾 | 2,108 | — | — | `dishes/hotpot/` |
| `D_V_SHRIMP_HOT_POT` | 虾肉火锅 | Shrimp Hot Pot | 火锅 | 碗 / 带汤面的碗装菜 | 小白菜、面条、虾 | 2,732 | — | 变体 ← 虾火锅 | `dishes/variants/` |
| `D_V_BEEF_MUSHROOM_AND_TOMATO_KEBAB` | 牛肉蘑菇番茄串 | Beef, Mushroom and Tomato Kebab | 烤串 | 盘 / 横排 | 牛肉、番茄、蘑菇 | 2,476 | — | 变体 ← 菠萝蘑菇番茄串 | `dishes/variants/` |
| `D_KEBAB_TOMATO_CHICKEN_KEBAB` | 番茄鸡肉串 | Tomato and Chicken Kebab | 烤串 | 盘 / 横排 | 鸡肉、番茄 | 2,196 | — | — | `dishes/kebab/` |
| `D_KEBAB_TOMATO_CHICKEN_BEEF_KEBAB` | 番茄鸡肉牛肉串 | Tomato, Chicken and Beef Kebab | 烤串 | 盘 / 横排 | 牛肉、鸡肉、番茄 | 2,862 | — | — | `dishes/kebab/` |
| `D_KEBAB_PINEAPPLE_MUSHROOM_BEEF_KEBAB` | 菠萝蘑菇牛肉串 | Pineapple, Mushroom and Beef Kebab | 烤串 | 盘 / 横排 | 牛肉、蘑菇、菠萝 | 2,476 | 5 | — | `dishes/kebab/` |
| `D_KEBAB_PINEAPPLE_MUSHROOM_TOMATO_KEBAB` | 菠萝蘑菇番茄串 | Pineapple, Mushroom and Tomato Kebab | 烤串 | 盘 / 横排 | 番茄、蘑菇、菠萝 | 2,476 | — | — | `dishes/kebab/` |
| `D_V_TROPICAL_SMOOTHIE` | 热带水果奶昔 | Tropical Smoothie | 奶昔 | 杯 / 插杯 | 西瓜、香蕉、菠萝、草莓 | 1,920 | 1 | 变体 ← 香蕉奶昔 | `dishes/variants/` |
| `D_MILKSHAKE_STRAWBERRY_SMOOTHIE` | 草莓奶昔 | Strawberry Smoothie | 奶昔 | 杯 / 插杯 | 草莓 | 1,068 | 1 | — | `dishes/milkshake/` |
| `D_MILKSHAKE_PINEAPPLE_SMOOTHIE` | 菠萝奶昔 | Pineapple Smoothie | 奶昔 | 杯 / 插杯 | 菠萝 | 1,068 | 1 | — | `dishes/milkshake/` |
| `D_MILKSHAKE_WATERMELON_SMOOTHIE` | 西瓜奶昔 | Watermelon Smoothie | 奶昔 | 杯 / 插杯 | 西瓜 | 1,068 | 1 | — | `dishes/milkshake/` |
| `D_MILKSHAKE_BANANA_SMOOTHIE` | 香蕉奶昔 | Banana Smoothie | 奶昔 | 杯 / 插杯 | 香蕉 | 1,068 | 5 | — | `dishes/milkshake/` |
| `D_V_PINEAPPLE_AND_BANANA_SMOOTHIE` | 香蕉菠萝奶昔 | Pineapple and Banana Smoothie | 奶昔 | 杯 / 插杯 | 香蕉、菠萝 | 1,352 | — | 变体 ← 香蕉奶昔 | `dishes/variants/` |
| `D_OC1_TURKEY_DINNER` | 火鸡大餐 | Turkey Dinner | OC1专属 | 盘 / 堆心 | 鸡肉 | 1,358 | — | — | `dishes/oc1/` |
| `D_PANCAKE_CHOCOLATE_PANCAKE` | 巧克力薄煎饼 | Chocolate Pancake | 煎饼 | 盘 / 叠饼 | 巧克力、鸡蛋、面粉 | 2,528 | 5 | — | `dishes/pancake/` |
| `D_PANCAKE_STRAWBERRY_PANCAKE` | 草莓薄煎饼 | Strawberry Pancake | 煎饼 | 盘 / 叠饼 | 鸡蛋、草莓、面粉 | 2,996 | — | — | `dishes/pancake/` |
| `D_PANCAKE_BLUEBERRY_PANCAKE` | 蓝莓薄煎饼 | Blueberry Pancake | 煎饼 | 盘 / 叠饼 | 鸡蛋、蓝莓、面粉 | 3,044 | — | — | `dishes/pancake/` |
| `D_PANCAKE_PANCAKE` | 薄煎饼 | Pancake | 煎饼 | 盘 / 叠饼 | 鸡蛋、面粉 | 2,144 | 17 | — | `dishes/pancake/` |
| `D_PANCAKE_HONEY_PANCAKE` | 蜂蜜薄煎饼 | Honey Pancake | 煎饼 | 盘 / 叠饼 | 鸡蛋、面粉、蜂蜜 | 2,312 | 1 | — | `dishes/pancake/` |
| `D_PASTA_SEAFOOD_PASTA` | 海鲜意面 | Seafood Pasta | 意面 | 盘 / 堆心 | 意面 | 1,358 | 3 | — | `dishes/pasta/` |
| `D_PASTA_BEEF_PASTA` | 牛肉意面 | Beef Pasta | 意面 | 盘 / 堆心 | 牛肉、意面 | 2,024 | 4 | — | `dishes/pasta/` |
| `D_PASTA_TOMATO_PASTA` | 番茄意面 | Tomato Pasta | 意面 | 盘 / 堆心 | 番茄、意面 | 2,024 | 4 | — | `dishes/pasta/` |
| `D_PASTA_MUSHROOM_PASTA` | 蘑菇意面 | Mushroom Pasta | 意面 | 盘 / 堆心 | 蘑菇、意面 | 1,638 | 3 | — | `dishes/pasta/` |
| `D_V_FISH_AND_PRAWN_PASTA` | 鱼肉虾肉意面 | Fish and Prawn Pasta | 意面 | 盘 / 堆心 | 意面、鱼、虾 | 2,640 | — | 变体 ← 番茄意面 | `dishes/variants/` |
| `D_V_MIXED_FRUIT_PIE` | 双果派 | Mixed Fruit Pie | 派 | 盘 / 扇形 | 鸡蛋、面粉、苹果、樱桃 | 3,184 | — | 变体 ← 水果派 | `dishes/variants/` |
| `D_V_CHERRY_PIE` | 樱桃派 | Cherry Pie | 派 | 盘 / 扇形 | 鸡蛋、樱桃、面粉 | 2,824 | — | 变体 ← 水果派 | `dishes/variants/` |
| `D_PIE_FRUIT_PIE` | 水果派 | Fruit Pie | 派 | 盘 / 扇形 | 面团、苹果 | 1,976 | 8 | 补缺原型 | `dishes/pie/` |
| `D_PIE_MINCE_PIE` | 肉馅饼 | Mince Pie | 派 | 盘 / 扇形 | 面团、牛肉、果干 | 1,372 | 5 | 补缺原型 | `dishes/pie/` |
| `D_V_APPLE_PIE` | 苹果派 | Apple Pie | 派 | 盘 / 扇形 | 鸡蛋、苹果、面粉 | 1,384 | — | 变体 ← 水果派 | `dishes/variants/` |
| `D_V_BLACKBERRY_PIE` | 黑莓派 | Blackberry Pie | 派 | 盘 / 扇形 | 鸡蛋、黑莓、面粉 | 1,976 | — | 变体 ← 水果派 | `dishes/variants/` |
| `D_V_MARGHERITA_PIZZA` | 基础披萨 | Margherita Pizza | 披萨 | 盘 / 圆饼底披萨 | 番茄酱、奶酪、面团 | 3,348 | — | 变体 ← 玛格丽特披萨 | `dishes/variants/` |
| `D_PIZZA_OLIVE_PIZZA` | 橄榄披萨 | Olive Pizza | 披萨 | 盘 / 圆饼底披萨 | 番茄酱、奶酪、橄榄、面团 | 4,212 | — | — | `dishes/pizza/` |
| `D_PIZZA_MARGHERITA_PIZZA` | 玛格丽特披萨 | Margherita Pizza | 披萨 | 盘 / 圆饼底披萨 | 面团、奶酪、番茄酱 | 3,348 | 7 | — | `dishes/pizza/` |
| `D_V_MUSHROOM_PIZZA` | 蘑菇披萨 | Mushroom Pizza | 披萨 | 盘 / 圆饼底披萨 | 番茄酱、奶酪、蘑菇、面团 | 3,960 | — | 变体 ← 玛格丽特披萨 | `dishes/variants/` |
| `D_PIZZA_PEPPERONI_PIZZA` | 辣肠披萨 | Pepperoni Pizza | 披萨 | 盘 / 圆饼底披萨 | 番茄酱、奶酪、面团、意大利辣香肠 | 2,644 | 3 | — | `dishes/pizza/` |
| `D_PIZZA_CHICKEN_PIZZA` | 鸡肉披萨 | Chicken Pizza | 披萨 | 盘 / 圆饼底披萨 | 番茄酱、奶酪、鸡肉、面团 | 3,096 | 1 | — | `dishes/pizza/` |
| `D_RAVIOLI_BEEF_RAVIOLI` | 牛肉意式饺 | Beef Ravioli | 意式饺 | 盘 / 堆心 | 意面、牛肉、番茄 | 3,104 | 9 | 补缺原型 | `dishes/ravioli/` |
| `D_RAVIOLI_CARROT_RAVIOLI` | 胡萝卜意式饺 | Carrot Ravioli | 意式饺 | 盘 / 堆心 | 意面、胡萝卜、奶酪 | 3,104 | 8 | 补缺原型 | `dishes/ravioli/` |
| `D_RAVIOLI_SHRIMP_RAVIOLI` | 虾肉意式饺 | Shrimp Ravioli | 意式饺 | 盘 / 堆心 | 意面、虾、番茄 | 3,104 | 7 | 补缺原型 | `dishes/ravioli/` |
| `D_V_TURKEY_DINNER` | 火鸡全餐 | Turkey Dinner | 烤肉 | 盘 / 堆心 | 胡萝卜、土豆、鸡肉 | 2,862 | — | 变体 ← 烤鸡配土豆胡萝卜 | `dishes/variants/` |
| `D_V_TURKEY_WITH_POTATO` | 火鸡配土豆 | Turkey with Potato | 烤肉 | 盘 / 堆心 | 土豆、鸡肉 | 2,196 | — | 变体 ← 烤鸡配土豆胡萝卜 | `dishes/variants/` |
| `D_V_TURKEY_WITH_CARROT` | 火鸡配胡萝卜 | Turkey with Carrot | 烤肉 | 盘 / 堆心 | 胡萝卜、鸡肉 | 2,196 | — | 变体 ← 烤鸡配土豆胡萝卜 | `dishes/variants/` |
| `D_V_ROAST_TURKEY` | 烤火鸡 | Roast Turkey | 烤肉 | 盘 / 堆心 | 鸡肉 | 1,358 | — | 变体 ← 烤鸡配土豆胡萝卜 | `dishes/variants/` |
| `D_V_ROASTED_PORK_WITH_POTATO_CARROT_AND_BROCCOLI` | 烤牛肉加西兰花 | Roasted Pork with Potato, Carrot and Broccoli | 烤肉 | 盘 / 堆心 | 西兰花、胡萝卜、牛肉、土豆 | 3,523 | — | 变体 ← 烤鸡配土豆胡萝卜 | `dishes/variants/` |
| `D_V_ROASTED_PORK_WITH_POTATO_AND_CARROT` | 烤牛肉配土豆胡萝卜 | Roasted Pork with Potato and Carrot | 烤肉 | 盘 / 堆心 | 胡萝卜、牛肉、土豆 | 2,862 | — | 变体 ← 烤鸡配土豆胡萝卜 | `dishes/variants/` |
| `D_ROAST_ROASTED_PORK_POTATO_CARROT` | 烤猪肉配土豆胡萝卜 | Roasted Pork with Potato and Carrot | 烤肉 | 盘 / 堆心 | 土豆、胡萝卜、猪肉 | 2,346 | — | — | `dishes/roast/` |
| `D_ROAST_ROASTED_PORK_POTATO_CARROT_BROCCOLI` | 烤猪肉配土豆胡萝卜西兰花 | Roasted Pork with Potato, Carrot and Broccoli | 烤肉 | 盘 / 堆心 | 土豆、胡萝卜、西兰花、猪肉 | 2,840 | — | — | `dishes/roast/` |
| `D_V_ROASTED_CHICKEN_WITH_POTATO_CARROT_AND_BROCC` | 烤鸡加西兰花 | Roasted Chicken with Potato, Carrot and Broccoli | 烤肉 | 盘 / 堆心 | 西兰花、胡萝卜、鸡肉、土豆 | 3,523 | — | 变体 ← 烤鸡配土豆胡萝卜 | `dishes/variants/` |
| `D_ROAST_ROASTED_CHICKEN_POTATO_CARROT` | 烤鸡配土豆胡萝卜 | Roasted Chicken with Potato and Carrot | 烤肉 | 盘 / 堆心 | 胡萝卜、鸡肉、土豆 | 2,862 | 21 | — | `dishes/roast/` |
| `D_ROAST_ROASTED_CHICKEN_POTATO_CARROT_BROCCOLI` | 烤鸡配土豆胡萝卜西兰花 | Roasted Chicken with Potato, Carrot and Broccoli | 烤肉 | 盘 / 堆心 | 土豆、胡萝卜、西兰花 | 2,346 | — | — | `dishes/roast/` |
| `D_V_SUMMER_SALAD` | 全料夏日沙拉 | Summer Salad | 沙拉 | 盘 / 堆心 | 生菜、黄瓜、玉米、番茄、洋葱 | 4,185 | 5 | 变体 ← 生菜沙拉 | `dishes/variants/` |
| `D_V_ONION_AND_CORN_SALAD` | 洋葱玉米沙拉 | Onion and Corn Salad | 沙拉 | 盘 / 堆心 | 玉米、洋葱 | 2,187 | — | 变体 ← 生菜沙拉 | `dishes/variants/` |
| `D_V_ONION_AND_LETTUCE_SALAD` | 洋葱生菜沙拉 | Onion and Lettuce Salad | 沙拉 | 盘 / 堆心 | 生菜、洋葱 | 2,188 | — | 变体 ← 生菜沙拉 | `dishes/variants/` |
| `D_V_ONION_AND_TOMATO_SALAD` | 洋葱番茄沙拉 | Onion and Tomato Salad | 沙拉 | 盘 / 堆心 | 番茄、洋葱 | 2,188 | — | 变体 ← 生菜沙拉 | `dishes/variants/` |
| `D_V_ONION_AND_CUCUMBER_SALAD` | 洋葱黄瓜沙拉 | Onion and Cucumber Salad | 沙拉 | 盘 / 堆心 | 黄瓜、洋葱 | 2,188 | — | 变体 ← 生菜沙拉 | `dishes/variants/` |
| `D_SALAD_LETTUCE_SALAD` | 生菜沙拉 | Lettuce Salad | 沙拉 | 盘 / 堆心 | 生菜 | 1,530 | 9 | — | `dishes/salad/` |
| `D_SALAD_LETTUCE_CORN_ONION_SALAD` | 生菜玉米洋葱沙拉 | Lettuce, Corn and Onion Salad | 沙拉 | 盘 / 堆心 | 生菜、玉米、洋葱 | 2,853 | — | — | `dishes/salad/` |
| `D_SALAD_LETTUCE_TOMATO_SALAD` | 生菜番茄沙拉 | Lettuce and Tomato Salad | 沙拉 | 盘 / 堆心 | 生菜、番茄 | 2,196 | 6 | — | `dishes/salad/` |
| `D_SALAD_LETTUCE_TOMATO_ONION_SALAD` | 生菜番茄洋葱沙拉 | Lettuce, Tomato and Onion Salad | 沙拉 | 盘 / 堆心 | 生菜、番茄、洋葱 | 2,854 | — | — | `dishes/salad/` |
| `D_SALAD_LETTUCE_TOMATO_CUCUMBER_SALAD` | 生菜番茄黄瓜沙拉 | Lettuce, Tomato and Cucumber Salad | 沙拉 | 盘 / 堆心 | 生菜、黄瓜、番茄 | 2,862 | 2 | — | `dishes/salad/` |
| `D_SALAD_LETTUCE_TOMATO_CUCUMBER_ONION_SALAD` | 生菜番茄黄瓜洋葱沙拉 | Lettuce, Tomato, Cucumber and Onion Salad | 沙拉 | 盘 / 堆心 | 生菜、黄瓜、番茄、洋葱 | 3,520 | — | — | `dishes/salad/` |
| `D_SALAD_LETTUCE_CUCUMBER_ONION_SALAD` | 生菜黄瓜洋葱沙拉 | Lettuce, Cucumber and Onion Salad | 沙拉 | 盘 / 堆心 | 生菜、黄瓜、洋葱 | 2,854 | — | — | `dishes/salad/` |
| `D_SALAD_TOMATO_CORN_ONION_SALAD` | 番茄玉米洋葱沙拉 | Tomato, Corn and Onion Salad | 沙拉 | 盘 / 堆心 | 玉米、番茄、洋葱 | 2,853 | — | — | `dishes/salad/` |
| `D_SALAD_TOMATO_CUCUMBER_ONION_SALAD` | 番茄黄瓜洋葱沙拉 | Tomato, Cucumber and Onion Salad | 沙拉 | 盘 / 堆心 | 黄瓜、番茄、洋葱 | 2,854 | — | — | `dishes/salad/` |
| `D_SMOOTHIE_BASIC_S_MORE` | 基础斯慕 | Basic S'more | 烤棉花糖饼干 | 盘 / 斯慕 | 全麦饼干、棉花糖 | 1,312 | 3 | — | `dishes/smoothie/` |
| `D_SMOOTHIE_CHOCOLATE_S_MORE` | 巧克力斯慕 | Chocolate S'more | 烤棉花糖饼干 | 盘 / 斯慕 | 全麦饼干、巧克力、棉花糖 | 1,432 | 1 | — | `dishes/smoothie/` |
| `D_SMOOTHIE_FRUIT_S_MORE` | 水果斯慕 | Fruit S'more | 烤棉花糖饼干 | 盘 / 斯慕 | 全麦饼干、棉花糖、切块水果 | 1,548 | — | — | `dishes/smoothie/` |
| `D_SMOOTHIE_STRAWBERRY_S_MORE` | 草莓斯慕 | Strawberry S'more | 烤棉花糖饼干 | 盘 / 斯慕 | 全麦饼干、棉花糖、草莓 | 1,548 | — | — | `dishes/smoothie/` |
| `D_SMOOTHIE_BANANA_S_MORE` | 香蕉斯慕 | Banana S'more | 烤棉花糖饼干 | 盘 / 斯慕 | 全麦饼干、棉花糖、香蕉 | 1,696 | 1 | — | `dishes/smoothie/` |
| `D_SOUP_ONION_POTATO_CARROT_SOUP` | 洋葱土豆胡萝卜汤 | Onion, Potato and Carrot Soup | 汤品 | 碗 / 带汤面的碗装菜 | 胡萝卜、土豆、洋葱 | 2,288 | 11 | — | `dishes/soup/` |
| `D_SOUP_ONION_POTATO_LEEK_SOUP` | 洋葱土豆韭葱汤 | Onion, Potato and Leek Soup | 汤品 | 碗 / 带汤面的碗装菜 | 土豆、韭葱、洋葱 | 2,396 | — | — | `dishes/soup/` |
| `D_SOUP_ONION_BROCCOLI_CHEESE_SOUP` | 洋葱西兰花奶酪汤 | Onion, Broccoli and Cheese Soup | 汤品 | 碗 / 带汤面的碗装菜 | 西兰花、奶酪、洋葱 | 2,816 | — | — | `dishes/soup/` |
| `D_STEAM_STEAMED_FISH` | 清蒸鱼 | Steamed Fish | 蒸菜 | 盘 / 填碗 | 鱼 | 1,530 | 8 | — | `dishes/steam/` |
| `D_STEAM_BEEF_DUMPLINGS` | 牛肉蒸饺 | Beef Dumplings | 蒸菜 | 盘 / 填碗 | 牛肉、面粉 | 2,023 | 23 | — | `dishes/steam/` |
| `D_STEAM_CARROT_DUMPLINGS` | 胡萝卜蒸饺 | Carrot Dumplings | 蒸菜 | 盘 / 填碗 | 胡萝卜、面粉 | 2,023 | 1 | — | `dishes/steam/` |
| `D_STEAM_SHRIMP_DUMPLINGS` | 虾肉蒸饺 | Shrimp Dumplings | 蒸菜 | 盘 / 填碗 | 面粉、虾 | 1,973 | 1 | — | `dishes/steam/` |
| `D_V_MIXED_STEW` | 什锦炖菜 | Mixed Stew | 炖菜 | 碗 / 带汤面的碗装菜 | 胡萝卜、牛肉、土豆、洋葱 | 2,252 | — | 变体 ← 炖菜 | `dishes/variants/` |
| `D_V_POTATO_AND_ONION_STEW` | 土豆洋葱炖菜 | Potato and Onion Stew | 炖菜 | 碗 / 带汤面的碗装菜 | 土豆、洋葱 | 2,360 | — | 变体 ← 炖菜 | `dishes/variants/` |
| `D_V_BEEF_STEW` | 土豆炖牛肉 | Beef Stew | 炖菜 | 碗 / 带汤面的碗装菜 | 牛肉、土豆 | 2,180 | — | 变体 ← 炖菜 | `dishes/variants/` |
| `D_V_POTATO_AND_CARROT_STEW` | 土豆胡萝卜炖菜 | Potato and Carrot Stew | 炖菜 | 碗 / 带汤面的碗装菜 | 胡萝卜、土豆 | 2,180 | — | 变体 ← 炖菜 | `dishes/variants/` |
| `D_STEW_VEGETABLE_STEW` | 炖菜 | Vegetable Stew | 炖菜 | 碗 / 带汤面的碗装菜 | 土豆、胡萝卜、洋葱 | 2,288 | — | 补缺原型 | `dishes/stew/` |
| `D_SUSHI_ASSORTED_SUSHI` | 什锦寿司 | Assorted Sushi | 寿司刺身 | 盘 / 海苔饭卷 | 海苔、大米、鱼 | 3,240 | — | — | `dishes/sushi/` |
| `D_SUSHI_SHRIMP_SASHIMI` | 虾肉刺身 | Shrimp Sashimi | 寿司刺身 | 盘 / 刺身切片 | 虾 | 3,744 | 4 | — | `dishes/sushi/` |
| `D_V_PRAWN_SUSHI` | 虾肉寿司 | Prawn Sushi | 寿司刺身 | 盘 / 海苔饭卷 | 海苔、虾、大米 | 3,240 | — | 变体 ← 鱼肉刺身 | `dishes/variants/` |
| `D_SUSHI_FISH_SASHIMI` | 鱼肉刺身 | Fish Sashimi | 寿司刺身 | 盘 / 刺身切片 | 鱼 | 2,160 | 17 | — | `dishes/sushi/` |
| `D_SUSHI_FISH_SUSHI` | 鱼肉寿司 | Fish Sushi | 寿司刺身 | 盘 / 海苔饭卷 | 海苔、鱼、大米 | 3,240 | 7 | — | `dishes/sushi/` |
| `D_SUSHI_CUCUMBER_SUSHI` | 黄瓜寿司 | Cucumber Sushi | 寿司刺身 | 盘 / 海苔饭卷 | 黄瓜、海苔、大米 | 3,240 | 7 | — | `dishes/sushi/` |
| `D_V_FISH_AND_CUCUMBER_SUSHI` | 黄瓜鱼肉什锦寿司 | Fish and Cucumber Sushi | 寿司刺身 | 盘 / 海苔饭卷 | 黄瓜、海苔、鱼、大米 | 3,240 | 2 | 变体 ← 鱼肉刺身 | `dishes/variants/` |
| `D_TACO_TACO` | 塔可 | Taco | 塔可 | 盘 / 堆心 | 面团、牛肉、生菜、奶酪、番茄 | 1,492 | 1 | 补缺原型 | `dishes/taco/` |
