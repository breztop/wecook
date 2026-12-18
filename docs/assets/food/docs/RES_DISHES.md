# 菜名枚举对照表 · 226 条

由 `projects/food/scripts/gen_res.py` 从口径数据生成，**不要手改**。
枚举与镜像表在 `projects/food/godot/scripts/res/kit_dish.gd`，**同序**（下标 = 枚举序号）。

```gdscript
var v   := KitDish.variant(KitDish.Dish.saladLettuceTomatoSalad)
var key := KitDish.key(KitDish.Dish.saladLettuceTomatoSalad)   # 要落盘就用字符串
```

三片范围：

| 类型 | 条数 | 含义 |
| --- | ---: | --- |
| 配方 | 91 | 有配方口径，`variant()` 解得出配料链 |
| 拼装 | 53 | 配方变体但没有独立模型，靠组合摆出来 |
| 仅资产 | 82 | 有 `D_*` 模型、没有配方口径，只在关卡订单池里出现 |

`仅资产` 的菜 `variant()` 返回 `null`，用 `KitDish.has_recipe()` 先判。

## 索引（按菜谱）

| 菜谱 | 中文 | 条数 | 配方 | 拼装 |
| --- | --- | ---: | ---: | ---: |
| `R_BREAKFAST` | 英式早餐 | 5 | 5 | 0 |
| `R_BURGER` | 汉堡 | 5 | 5 | 0 |
| `R_BURRITO` | 卷饼 | 3 | 3 | 0 |
| `R_CAKE` | 蛋糕 | 4 | 4 | 0 |
| `R_CAKE_2` | 月饼 | 3 | 0 | 3 |
| `R_COMBO` | 套餐拼盘 | 16 | 14 | 2 |
| `R_CURRY` | 咖喱 | 1 | 0 | 1 |
| `R_DESSERT` | 圣诞甜点 | 2 | 0 | 2 |
| `R_DONUT` | 甜甜圈 | 3 | 3 | 0 |
| `R_FLOAT` | 冰淇淋苏打 | 4 | 0 | 4 |
| `R_FRIED` | 炸物 | 6 | 4 | 2 |
| `R_FRUIT` | 水果拼盘 | 4 | 0 | 4 |
| `R_HOTDOG` | 热狗 | 7 | 7 | 0 |
| `R_HOTDRINK` | 热巧克力 | 4 | 0 | 4 |
| `R_HOTDRINK_2` | 茶 | 1 | 0 | 1 |
| `R_HOTPOT` | 火锅 | 4 | 2 | 2 |
| `R_KEBAB` | 烤串 | 5 | 4 | 1 |
| `R_MILKSHAKE` | 奶昔 | 5 | 3 | 2 |
| `R_PANCAKE` | 煎饼 | 5 | 5 | 0 |
| `R_PASTA` | 意面 | 4 | 3 | 1 |
| `R_PIE` | 水果派 | 4 | 0 | 4 |
| `R_PIZZA` | 披萨 | 5 | 3 | 2 |
| `R_ROAST` | 烤肉大餐 | 4 | 1 | 3 |
| `R_ROAST_2` | 火鸡大餐 | 4 | 0 | 4 |
| `R_SALAD` | 沙拉 | 9 | 9 | 0 |
| `R_SALAD_2` | 夏日沙拉 | 5 | 0 | 5 |
| `R_SMORE` | 烤棉花糖饼干 | 5 | 5 | 0 |
| `R_SOUP` | 汤 | 3 | 3 | 0 |
| `R_STEAM` | 蒸菜 | 4 | 4 | 0 |
| `R_STEW` | 炖菜 | 4 | 0 | 4 |
| `R_SUSHI` | 刺身 | 2 | 2 | 0 |
| `R_SUSHI_2` | 寿司 | 4 | 2 | 2 |
| **合计** | 52 组 | **144** | **91** | **53** |

## 索引（仅资产，按资产分组）

| 资产组 | 条数 |
| --- | ---: |
| OC1专属 | 1 |
| 冰淇淋苏打 | 8 |
| 咖喱 | 2 |
| 塔可 | 1 |
| 套餐拼盘 | 2 |
| 奶昔 | 3 |
| 寿司刺身 | 3 |
| 意式饺 | 3 |
| 意面 | 2 |
| 披萨 | 3 |
| 水果拼盘 | 5 |
| 沙拉 | 5 |
| 派 | 6 |
| 火锅 | 5 |
| 炖菜 | 5 |
| 炸物 | 4 |
| 烤串 | 1 |
| 烤肉 | 10 |
| 热饮 | 6 |
| 甜点 | 4 |
| 蛋糕 | 3 |
| **合计** | **82** |

## R_BREAKFAST · 英式早餐（5 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 59 | `Dish.breakfastBaconEggBreakfast` | `D_BREAKFAST_BACON_EGG_BREAKFAST` | 培根鸡蛋早餐 | 配方 |
| 60 | `Dish.breakfastBeansSausageBreakfast` | `D_BREAKFAST_BEANS_SAUSAGE_BREAKFAST` | 豆子香肠早餐 | 配方 |
| 61 | `Dish.breakfastBaconEggSausageBreakfast` | `D_BREAKFAST_BACON_EGG_SAUSAGE_BREAKFAST` | 培根鸡蛋香肠早餐 | 配方 |
| 62 | `Dish.breakfastBeansEggSausageBreakfast` | `D_BREAKFAST_BEANS_EGG_SAUSAGE_BREAKFAST` | 豆子鸡蛋香肠早餐 | 配方 |
| 63 | `Dish.breakfastCompleteBreakfast` | `D_BREAKFAST_COMPLETE_BREAKFAST` | 全套早餐 | 配方 |

## R_BURGER · 汉堡（5 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 27 | `Dish.burgerBasicBurger` | `D_BURGER_BASIC_BURGER` | 基础汉堡 | 配方 |
| 28 | `Dish.burgerCheeseburger` | `D_BURGER_CHEESEBURGER` | 芝士汉堡 | 配方 |
| 29 | `Dish.burgerCheeseburgerLettuce` | `D_BURGER_CHEESEBURGER_LETTUCE` | 芝士生菜汉堡 | 配方 |
| 30 | `Dish.burgerCompleteBurger` | `D_BURGER_COMPLETE_BURGER` | 全套汉堡 | 配方 |
| 31 | `Dish.burgerDoublePattyPineappleBurger` | `D_BURGER_DOUBLE_PATTY_PINEAPPLE_BURGER` | 双层菠萝肉饼汉堡 | 配方 |

## R_BURRITO · 卷饼（3 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 32 | `Dish.burritoBeefBurrito` | `D_BURRITO_BEEF_BURRITO` | 牛肉卷饼 | 配方 |
| 33 | `Dish.burritoChickenBurrito` | `D_BURRITO_CHICKEN_BURRITO` | 鸡肉卷饼 | 配方 |
| 34 | `Dish.burritoMushroomBurrito` | `D_BURRITO_MUSHROOM_BURRITO` | 蘑菇卷饼 | 配方 |

## R_CAKE · 蛋糕（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 92 | `Dish.cakeHoneyCake` | `D_CAKE_HONEY_CAKE` | 蜂蜜蛋糕 | 配方 |
| 93 | `Dish.cakeCarrotCake` | `D_CAKE_CARROT_CAKE` | 胡萝卜蛋糕 | 配方 |
| 94 | `Dish.cakeChocolateCake` | `D_CAKE_CHOCOLATE_CAKE` | 巧克力蛋糕 | 配方 |
| 95 | `Dish.cakeCherryCake` | `D_CAKE_CHERRY_CAKE` | 樱桃蛋糕 | 配方 |

## R_CAKE_2 · 月饼（3 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 123 | `Dish.cake2V123` | `CAKE_2_V123` | 巧克力月饼 | 拼装 |
| 124 | `Dish.cake2V124` | `CAKE_2_V124` | 草莓月饼 | 拼装 |
| 125 | `Dish.cake2V125` | `CAKE_2_V125` | 西瓜月饼 | 拼装 |

## R_COMBO · 套餐拼盘（16 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 64 | `Dish.comboBurgerFries` | `D_COMBO_BURGER_FRIES` | 汉堡薯条 | 配方 |
| 65 | `Dish.comboBurgerOnion` | `D_COMBO_BURGER_ONION` | 汉堡洋葱 | 配方 |
| 66 | `Dish.comboBurgerCheeseFries` | `D_COMBO_BURGER_CHEESE_FRIES` | 芝士汉堡薯条 | 配方 |
| 67 | `Dish.comboBurgerCheeseOnion` | `D_COMBO_BURGER_CHEESE_ONION` | 芝士汉堡洋葱 | 配方 |
| 68 | `Dish.comboBurgerRedSoda` | `D_COMBO_BURGER_RED_SODA` | 汉堡红汽水 | 配方 |
| 69 | `Dish.comboBurgerOnionRedSoda` | `D_COMBO_BURGER_ONION_RED_SODA` | 汉堡洋葱红汽水 | 配方 |
| 70 | `Dish.comboBurgerCheeseYellowSoda` | `D_COMBO_BURGER_CHEESE_YELLOW_SODA` | 芝士汉堡黄汽水 | 配方 |
| 71 | `Dish.comboBurgerFriesGreenSoda` | `D_COMBO_BURGER_FRIES_GREEN_SODA` | 汉堡薯条绿汽水 | 配方 |
| 72 | `Dish.comboChickenBurgerOnion` | `D_COMBO_CHICKEN_BURGER_ONION` | 鸡肉汉堡洋葱 | 配方 |
| 73 | `Dish.comboChickenBurgerCheese` | `D_COMBO_CHICKEN_BURGER_CHEESE` | 鸡肉汉堡芝士 | 配方 |
| 74 | `Dish.comboChickenBurgerOnionFries` | `D_COMBO_CHICKEN_BURGER_ONION_FRIES` | 鸡肉汉堡洋葱薯条 | 配方 |
| 75 | `Dish.comboChickenBurgerCheeseFries` | `D_COMBO_CHICKEN_BURGER_CHEESE_FRIES` | 鸡肉汉堡芝士薯条 | 配方 |
| 76 | `Dish.comboChickenBurgerYellowSoda` | `D_COMBO_CHICKEN_BURGER_YELLOW_SODA` | 鸡肉汉堡黄汽水 | 配方 |
| 77 | `Dish.comboChickenBurgerFriesGreenSoda` | `D_COMBO_CHICKEN_BURGER_FRIES_GREEN_SODA` | 鸡肉汉堡薯条绿汽水 | 配方 |
| 78 | `Dish.comboV78` | `COMBO_V78` | 鸡肉汉堡洋葱红汽水 | 拼装 |
| 79 | `Dish.comboV79` | `COMBO_V79` | 鸡肉汉堡芝士绿汽水 | 拼装 |

## R_CURRY · 咖喱（1 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 143 | `Dish.curryV143` | `CURRY_V143` | 咖喱 | 拼装 |

## R_DESSERT · 圣诞甜点（2 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 121 | `Dish.dessertV121` | `DESSERT_V121` | 果干圣诞甜点 | 拼装 |
| 122 | `Dish.dessertV122` | `DESSERT_V122` | 香橙果干甜点 | 拼装 |

## R_DONUT · 甜甜圈（3 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 105 | `Dish.donutRaspberryDonut` | `D_DONUT_RASPBERRY_DONUT` | 树莓甜甜圈 | 配方 |
| 106 | `Dish.donutHoneyDonut` | `D_DONUT_HONEY_DONUT` | 蜂蜜甜甜圈 | 配方 |
| 107 | `Dish.donutChocolateDonut` | `D_DONUT_CHOCOLATE_DONUT` | 巧克力甜甜圈 | 配方 |

## R_FLOAT · 冰淇淋苏打（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 117 | `Dish.floatV117` | `FLOAT_V117` | 巧克力橙味苏打 | 拼装 |
| 118 | `Dish.floatV118` | `FLOAT_V118` | 巧克力樱桃苏打 | 拼装 |
| 119 | `Dish.floatV119` | `FLOAT_V119` | 香草橙味苏打 | 拼装 |
| 120 | `Dish.floatV120` | `FLOAT_V120` | 香草樱桃苏打 | 拼装 |

## R_FRIED · 炸物（6 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 35 | `Dish.friedFries` | `D_FRIED_FRIES` | 薯条 | 配方 |
| 36 | `Dish.friedV36` | `FRIED_V36` | 炸鱼 | 拼装 |
| 37 | `Dish.friedFriedChicken` | `D_FRIED_FRIED_CHICKEN` | 炸鸡 | 配方 |
| 38 | `Dish.friedFriedChickenFries` | `D_FRIED_FRIED_CHICKEN_FRIES` | 炸鸡薯条 | 配方 |
| 39 | `Dish.friedV39` | `FRIED_V39` | 炸鱼薯条 | 拼装 |
| 40 | `Dish.friedOnionRings` | `D_FRIED_ONION_RINGS` | 洋葱圈 | 配方 |

## R_FRUIT · 水果拼盘（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 96 | `Dish.fruitV96` | `FRUIT_V96` | 橙桃拼盘 | 拼装 |
| 97 | `Dish.fruitV97` | `FRUIT_V97` | 橙葡拼盘 | 拼装 |
| 98 | `Dish.fruitV98` | `FRUIT_V98` | 桃葡拼盘 | 拼装 |
| 99 | `Dish.fruitV99` | `FRUIT_V99` | 三色水果拼盘 | 拼装 |

## R_HOTDOG · 热狗（7 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 80 | `Dish.hotdogBasicHotDog` | `D_HOTDOG_BASIC_HOT_DOG` | 基础热狗 | 配方 |
| 81 | `Dish.hotdogHotDogKetchup` | `D_HOTDOG_HOT_DOG_KETCHUP` | 番茄酱热狗 | 配方 |
| 82 | `Dish.hotdogHotDogMustard` | `D_HOTDOG_HOT_DOG_MUSTARD` | 芥末热狗 | 配方 |
| 83 | `Dish.hotdogHotDogKetchupMustard` | `D_HOTDOG_HOT_DOG_KETCHUP_MUSTARD` | 双酱热狗 | 配方 |
| 84 | `Dish.hotdogHotDogOnion` | `D_HOTDOG_HOT_DOG_ONION` | 洋葱热狗 | 配方 |
| 85 | `Dish.hotdogHotDogOnionKetchup` | `D_HOTDOG_HOT_DOG_ONION_KETCHUP` | 洋葱番茄酱热狗 | 配方 |
| 86 | `Dish.hotdogHotDogOnionMustard` | `D_HOTDOG_HOT_DOG_ONION_MUSTARD` | 洋葱芥末热狗 | 配方 |

## R_HOTDRINK · 热巧克力（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 113 | `Dish.hotdrinkV113` | `HOTDRINK_V113` | 基础热巧克力 | 拼装 |
| 114 | `Dish.hotdrinkV114` | `HOTDRINK_V114` | 奶油热巧克力 | 拼装 |
| 115 | `Dish.hotdrinkV115` | `HOTDRINK_V115` | 棉花糖热巧克力 | 拼装 |
| 116 | `Dish.hotdrinkV116` | `HOTDRINK_V116` | 全料热巧克力 | 拼装 |

## R_HOTDRINK_2 · 茶（1 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 144 | `Dish.hotdrink2V144` | `HOTDRINK_2_V144` | 热茶 | 拼装 |

## R_HOTPOT · 火锅（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 51 | `Dish.hotpotV51` | `HOTPOT_V51` | 基础火锅 | 拼装 |
| 52 | `Dish.hotpotBeefHotPot` | `D_HOTPOT_BEEF_HOT_POT` | 牛肉火锅 | 配方 |
| 53 | `Dish.hotpotV53` | `HOTPOT_V53` | 虾肉火锅 | 拼装 |
| 54 | `Dish.hotpotMixedHotPot` | `D_HOTPOT_MIXED_HOT_POT` | 什锦火锅 | 配方 |

## R_KEBAB · 烤串（5 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 46 | `Dish.kebabPineappleMushroomTomatoKebab` | `D_KEBAB_PINEAPPLE_MUSHROOM_TOMATO_KEBAB` | 菠萝蘑菇番茄串 | 配方 |
| 47 | `Dish.kebabPineappleMushroomBeefKebab` | `D_KEBAB_PINEAPPLE_MUSHROOM_BEEF_KEBAB` | 菠萝蘑菇牛肉串 | 配方 |
| 48 | `Dish.kebabTomatoChickenBeefKebab` | `D_KEBAB_TOMATO_CHICKEN_BEEF_KEBAB` | 番茄鸡肉牛肉串 | 配方 |
| 49 | `Dish.kebabTomatoChickenKebab` | `D_KEBAB_TOMATO_CHICKEN_KEBAB` | 番茄鸡肉串 | 配方 |
| 50 | `Dish.kebabV50` | `KEBAB_V50` | 牛肉蘑菇番茄串 | 拼装 |

## R_MILKSHAKE · 奶昔（5 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 108 | `Dish.milkshakeStrawberrySmoothie` | `D_MILKSHAKE_STRAWBERRY_SMOOTHIE` | 草莓奶昔 | 配方 |
| 109 | `Dish.milkshakeBananaSmoothie` | `D_MILKSHAKE_BANANA_SMOOTHIE` | 香蕉奶昔 | 配方 |
| 110 | `Dish.milkshakeWatermelonSmoothie` | `D_MILKSHAKE_WATERMELON_SMOOTHIE` | 西瓜奶昔 | 配方 |
| 111 | `Dish.milkshakeV111` | `MILKSHAKE_V111` | 香蕉菠萝奶昔 | 拼装 |
| 112 | `Dish.milkshakeV112` | `MILKSHAKE_V112` | 热带水果奶昔 | 拼装 |

## R_PANCAKE · 煎饼（5 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 87 | `Dish.pancakePancake` | `D_PANCAKE_PANCAKE` | 薄煎饼 | 配方 |
| 88 | `Dish.pancakeChocolatePancake` | `D_PANCAKE_CHOCOLATE_PANCAKE` | 巧克力薄煎饼 | 配方 |
| 89 | `Dish.pancakeHoneyPancake` | `D_PANCAKE_HONEY_PANCAKE` | 蜂蜜薄煎饼 | 配方 |
| 90 | `Dish.pancakeStrawberryPancake` | `D_PANCAKE_STRAWBERRY_PANCAKE` | 草莓薄煎饼 | 配方 |
| 91 | `Dish.pancakeBlueberryPancake` | `D_PANCAKE_BLUEBERRY_PANCAKE` | 蓝莓薄煎饼 | 配方 |

## R_PASTA · 意面（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 19 | `Dish.pastaTomatoPasta` | `D_PASTA_TOMATO_PASTA` | 番茄意面 | 配方 |
| 20 | `Dish.pastaBeefPasta` | `D_PASTA_BEEF_PASTA` | 牛肉意面 | 配方 |
| 21 | `Dish.pastaMushroomPasta` | `D_PASTA_MUSHROOM_PASTA` | 蘑菇意面 | 配方 |
| 22 | `Dish.pastaV22` | `PASTA_V22` | 鱼肉虾肉意面 | 拼装 |

## R_PIE · 水果派（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 131 | `Dish.pieV131` | `PIE_V131` | 苹果派 | 拼装 |
| 132 | `Dish.pieV132` | `PIE_V132` | 黑莓派 | 拼装 |
| 133 | `Dish.pieV133` | `PIE_V133` | 樱桃派 | 拼装 |
| 134 | `Dish.pieV134` | `PIE_V134` | 双果派 | 拼装 |

## R_PIZZA · 披萨（5 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 41 | `Dish.pizzaV41` | `PIZZA_V41` | 基础披萨 | 拼装 |
| 42 | `Dish.pizzaPepperoniPizza` | `D_PIZZA_PEPPERONI_PIZZA` | 辣肠披萨 | 配方 |
| 43 | `Dish.pizzaChickenPizza` | `D_PIZZA_CHICKEN_PIZZA` | 鸡肉披萨 | 配方 |
| 44 | `Dish.pizzaV44` | `PIZZA_V44` | 蘑菇披萨 | 拼装 |
| 45 | `Dish.pizzaOlivePizza` | `D_PIZZA_OLIVE_PIZZA` | 橄榄披萨 | 配方 |

## R_ROAST · 烤肉大餐（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 55 | `Dish.roastRoastedChickenPotatoCarrot` | `D_ROAST_ROASTED_CHICKEN_POTATO_CARROT` | 烤鸡配土豆胡萝卜 | 配方 |
| 56 | `Dish.roastV56` | `ROAST_V56` | 烤牛肉配土豆胡萝卜 | 拼装 |
| 57 | `Dish.roastV57` | `ROAST_V57` | 烤鸡加西兰花 | 拼装 |
| 58 | `Dish.roastV58` | `ROAST_V58` | 烤牛肉加西兰花 | 拼装 |

## R_ROAST_2 · 火鸡大餐（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 139 | `Dish.roast2V139` | `ROAST_2_V139` | 烤火鸡 | 拼装 |
| 140 | `Dish.roast2V140` | `ROAST_2_V140` | 火鸡配胡萝卜 | 拼装 |
| 141 | `Dish.roast2V141` | `ROAST_2_V141` | 火鸡配土豆 | 拼装 |
| 142 | `Dish.roast2V142` | `ROAST_2_V142` | 火鸡全餐 | 拼装 |

## R_SALAD · 沙拉（9 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 1 | `Dish.saladLettuceSalad` | `D_SALAD_LETTUCE_SALAD` | 生菜沙拉 | 配方 |
| 2 | `Dish.saladLettuceTomatoSalad` | `D_SALAD_LETTUCE_TOMATO_SALAD` | 生菜番茄沙拉 | 配方 |
| 3 | `Dish.saladLettuceTomatoCucumberSalad` | `D_SALAD_LETTUCE_TOMATO_CUCUMBER_SALAD` | 生菜番茄黄瓜沙拉 | 配方 |
| 4 | `Dish.saladLettuceCornOnionSalad` | `D_SALAD_LETTUCE_CORN_ONION_SALAD` | 生菜玉米洋葱沙拉 | 配方 |
| 5 | `Dish.saladLettuceCucumberOnionSalad` | `D_SALAD_LETTUCE_CUCUMBER_ONION_SALAD` | 生菜黄瓜洋葱沙拉 | 配方 |
| 6 | `Dish.saladLettuceTomatoOnionSalad` | `D_SALAD_LETTUCE_TOMATO_ONION_SALAD` | 生菜番茄洋葱沙拉 | 配方 |
| 7 | `Dish.saladTomatoCornOnionSalad` | `D_SALAD_TOMATO_CORN_ONION_SALAD` | 番茄玉米洋葱沙拉 | 配方 |
| 8 | `Dish.saladTomatoCucumberOnionSalad` | `D_SALAD_TOMATO_CUCUMBER_ONION_SALAD` | 番茄黄瓜洋葱沙拉 | 配方 |
| 9 | `Dish.saladLettuceTomatoCucumberOnionSalad` | `D_SALAD_LETTUCE_TOMATO_CUCUMBER_ONION_SALAD` | 生菜番茄黄瓜洋葱沙拉 | 配方 |

## R_SALAD_2 · 夏日沙拉（5 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 126 | `Dish.salad2V126` | `SALAD_2_V126` | 洋葱玉米沙拉 | 拼装 |
| 127 | `Dish.salad2V127` | `SALAD_2_V127` | 洋葱黄瓜沙拉 | 拼装 |
| 128 | `Dish.salad2V128` | `SALAD_2_V128` | 洋葱生菜沙拉 | 拼装 |
| 129 | `Dish.salad2V129` | `SALAD_2_V129` | 洋葱番茄沙拉 | 拼装 |
| 130 | `Dish.salad2V130` | `SALAD_2_V130` | 全料夏日沙拉 | 拼装 |

## R_SMORE · 烤棉花糖饼干（5 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 100 | `Dish.smoothieBasicSMore` | `D_SMOOTHIE_BASIC_S_MORE` | 基础斯慕 | 配方 |
| 101 | `Dish.smoothieChocolateSMore` | `D_SMOOTHIE_CHOCOLATE_S_MORE` | 巧克力斯慕 | 配方 |
| 102 | `Dish.smoothieBananaSMore` | `D_SMOOTHIE_BANANA_S_MORE` | 香蕉斯慕 | 配方 |
| 103 | `Dish.smoothieStrawberrySMore` | `D_SMOOTHIE_STRAWBERRY_S_MORE` | 草莓斯慕 | 配方 |
| 104 | `Dish.smoothieFruitSMore` | `D_SMOOTHIE_FRUIT_S_MORE` | 水果斯慕 | 配方 |

## R_SOUP · 汤（3 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 16 | `Dish.soupOnionPotatoCarrotSoup` | `D_SOUP_ONION_POTATO_CARROT_SOUP` | 洋葱土豆胡萝卜汤 | 配方 |
| 17 | `Dish.soupOnionPotatoLeekSoup` | `D_SOUP_ONION_POTATO_LEEK_SOUP` | 洋葱土豆韭葱汤 | 配方 |
| 18 | `Dish.soupOnionBroccoliCheeseSoup` | `D_SOUP_ONION_BROCCOLI_CHEESE_SOUP` | 洋葱西兰花奶酪汤 | 配方 |

## R_STEAM · 蒸菜（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 23 | `Dish.steamSteamedFish` | `D_STEAM_STEAMED_FISH` | 清蒸鱼 | 配方 |
| 24 | `Dish.steamBeefDumplings` | `D_STEAM_BEEF_DUMPLINGS` | 牛肉蒸饺 | 配方 |
| 25 | `Dish.steamCarrotDumplings` | `D_STEAM_CARROT_DUMPLINGS` | 胡萝卜蒸饺 | 配方 |
| 26 | `Dish.steamShrimpDumplings` | `D_STEAM_SHRIMP_DUMPLINGS` | 虾肉蒸饺 | 配方 |

## R_STEW · 炖菜（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 135 | `Dish.stewV135` | `STEW_V135` | 土豆炖牛肉 | 拼装 |
| 136 | `Dish.stewV136` | `STEW_V136` | 土豆胡萝卜炖菜 | 拼装 |
| 137 | `Dish.stewV137` | `STEW_V137` | 土豆洋葱炖菜 | 拼装 |
| 138 | `Dish.stewV138` | `STEW_V138` | 什锦炖菜 | 拼装 |

## R_SUSHI · 刺身（2 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 10 | `Dish.sushiFishSashimi` | `D_SUSHI_FISH_SASHIMI` | 鱼肉刺身 | 配方 |
| 11 | `Dish.sushiShrimpSashimi` | `D_SUSHI_SHRIMP_SASHIMI` | 虾肉刺身 | 配方 |

## R_SUSHI_2 · 寿司（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 12 | `Dish.sushiFishSushi` | `D_SUSHI_FISH_SUSHI` | 鱼肉寿司 | 配方 |
| 13 | `Dish.sushiCucumberSushi` | `D_SUSHI_CUCUMBER_SUSHI` | 黄瓜寿司 | 配方 |
| 14 | `Dish.sushi2V14` | `SUSHI_2_V14` | 黄瓜鱼肉什锦寿司 | 拼装 |
| 15 | `Dish.sushi2V15` | `SUSHI_2_V15` | 虾肉寿司 | 拼装 |

## 仅资产 · OC1专属（1 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.oc1TurkeyDinner` | `D_OC1_TURKEY_DINNER` | 火鸡大餐 | 仅资产 |

## 仅资产 · 冰淇淋苏打（8 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.floatChocolateMilkshakeCherryIceCream` | `D_FLOAT_CHOCOLATE_MILKSHAKE_CHERRY_ICE_CREAM` | 巧克力奶昔樱桃冰淇淋 | 仅资产 |
| 0 | `Dish.floatChocolateMilkshakeOrangeIceCream` | `D_FLOAT_CHOCOLATE_MILKSHAKE_ORANGE_ICE_CREAM` | 巧克力奶昔橙冰淇淋 | 仅资产 |
| 0 | `Dish.floatVanillaMilkshakeCherryIceCream` | `D_FLOAT_VANILLA_MILKSHAKE_CHERRY_ICE_CREAM` | 香草奶昔樱桃冰淇淋 | 仅资产 |
| 0 | `Dish.floatVanillaMilkshakeOrangeIceCream` | `D_FLOAT_VANILLA_MILKSHAKE_ORANGE_ICE_CREAM` | 香草奶昔橙冰淇淋 | 仅资产 |
| 0 | `Dish.vChocolateMilkshakeWithCherryIceCream` | `D_V_CHOCOLATE_MILKSHAKE_WITH_CHERRY_ICE_CREAM` | 巧克力樱桃苏打 | 仅资产 |
| 0 | `Dish.vChocolateMilkshakeWithOrangeIceCream` | `D_V_CHOCOLATE_MILKSHAKE_WITH_ORANGE_ICE_CREAM` | 巧克力橙味苏打 | 仅资产 |
| 0 | `Dish.vVanillaMilkshakeWithCherryIceCream` | `D_V_VANILLA_MILKSHAKE_WITH_CHERRY_ICE_CREAM` | 香草樱桃苏打 | 仅资产 |
| 0 | `Dish.vVanillaMilkshakeWithOrangeIceCream` | `D_V_VANILLA_MILKSHAKE_WITH_ORANGE_ICE_CREAM` | 香草橙味苏打 | 仅资产 |

## 仅资产 · 咖喱（2 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.curryCurry` | `D_CURRY_CURRY` | 咖喱 | 仅资产 |
| 0 | `Dish.vCurry` | `D_V_CURRY` | 咖喱 | 仅资产 |

## 仅资产 · 塔可（1 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.tacoTaco` | `D_TACO_TACO` | 塔可 | 仅资产 |

## 仅资产 · 套餐拼盘（2 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.vChickenBurgerWithCheeseAndGreenSoda` | `D_V_CHICKEN_BURGER_WITH_CHEESE_AND_GREEN_SODA` | 鸡肉汉堡芝士绿汽水 | 仅资产 |
| 0 | `Dish.vChickenBurgerWithOnionAndRedSoda` | `D_V_CHICKEN_BURGER_WITH_ONION_AND_RED_SODA` | 鸡肉汉堡洋葱红汽水 | 仅资产 |

## 仅资产 · 奶昔（3 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.milkshakePineappleSmoothie` | `D_MILKSHAKE_PINEAPPLE_SMOOTHIE` | 菠萝奶昔 | 仅资产 |
| 0 | `Dish.vPineappleAndBananaSmoothie` | `D_V_PINEAPPLE_AND_BANANA_SMOOTHIE` | 香蕉菠萝奶昔 | 仅资产 |
| 0 | `Dish.vTropicalSmoothie` | `D_V_TROPICAL_SMOOTHIE` | 热带水果奶昔 | 仅资产 |

## 仅资产 · 寿司刺身（3 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.sushiAssortedSushi` | `D_SUSHI_ASSORTED_SUSHI` | 什锦寿司 | 仅资产 |
| 0 | `Dish.vFishAndCucumberSushi` | `D_V_FISH_AND_CUCUMBER_SUSHI` | 黄瓜鱼肉什锦寿司 | 仅资产 |
| 0 | `Dish.vPrawnSushi` | `D_V_PRAWN_SUSHI` | 虾肉寿司 | 仅资产 |

## 仅资产 · 意式饺（3 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.ravioliBeefRavioli` | `D_RAVIOLI_BEEF_RAVIOLI` | 牛肉意式饺 | 仅资产 |
| 0 | `Dish.ravioliCarrotRavioli` | `D_RAVIOLI_CARROT_RAVIOLI` | 胡萝卜意式饺 | 仅资产 |
| 0 | `Dish.ravioliShrimpRavioli` | `D_RAVIOLI_SHRIMP_RAVIOLI` | 虾肉意式饺 | 仅资产 |

## 仅资产 · 意面（2 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.pastaSeafoodPasta` | `D_PASTA_SEAFOOD_PASTA` | 海鲜意面 | 仅资产 |
| 0 | `Dish.vFishAndPrawnPasta` | `D_V_FISH_AND_PRAWN_PASTA` | 鱼肉虾肉意面 | 仅资产 |

## 仅资产 · 披萨（3 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.pizzaMargheritaPizza` | `D_PIZZA_MARGHERITA_PIZZA` | 玛格丽特披萨 | 仅资产 |
| 0 | `Dish.vMargheritaPizza` | `D_V_MARGHERITA_PIZZA` | 基础披萨 | 仅资产 |
| 0 | `Dish.vMushroomPizza` | `D_V_MUSHROOM_PIZZA` | 蘑菇披萨 | 仅资产 |

## 仅资产 · 水果拼盘（5 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.fruitFruitPlatter` | `D_FRUIT_FRUIT_PLATTER` | 切块水果拼盘 | 仅资产 |
| 0 | `Dish.vFruitPlatter` | `D_V_FRUIT_PLATTER` | 三色水果拼盘 | 仅资产 |
| 0 | `Dish.vOrangeAndGrapePlatter` | `D_V_ORANGE_AND_GRAPE_PLATTER` | 橙葡拼盘 | 仅资产 |
| 0 | `Dish.vOrangeAndPeachPlatter` | `D_V_ORANGE_AND_PEACH_PLATTER` | 橙桃拼盘 | 仅资产 |
| 0 | `Dish.vPeachAndGrapePlatter` | `D_V_PEACH_AND_GRAPE_PLATTER` | 桃葡拼盘 | 仅资产 |

## 仅资产 · 沙拉（5 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.vOnionAndCornSalad` | `D_V_ONION_AND_CORN_SALAD` | 洋葱玉米沙拉 | 仅资产 |
| 0 | `Dish.vOnionAndCucumberSalad` | `D_V_ONION_AND_CUCUMBER_SALAD` | 洋葱黄瓜沙拉 | 仅资产 |
| 0 | `Dish.vOnionAndLettuceSalad` | `D_V_ONION_AND_LETTUCE_SALAD` | 洋葱生菜沙拉 | 仅资产 |
| 0 | `Dish.vOnionAndTomatoSalad` | `D_V_ONION_AND_TOMATO_SALAD` | 洋葱番茄沙拉 | 仅资产 |
| 0 | `Dish.vSummerSalad` | `D_V_SUMMER_SALAD` | 全料夏日沙拉 | 仅资产 |

## 仅资产 · 派（6 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.pieFruitPie` | `D_PIE_FRUIT_PIE` | 水果派 | 仅资产 |
| 0 | `Dish.pieMincePie` | `D_PIE_MINCE_PIE` | 肉馅饼 | 仅资产 |
| 0 | `Dish.vApplePie` | `D_V_APPLE_PIE` | 苹果派 | 仅资产 |
| 0 | `Dish.vBlackberryPie` | `D_V_BLACKBERRY_PIE` | 黑莓派 | 仅资产 |
| 0 | `Dish.vCherryPie` | `D_V_CHERRY_PIE` | 樱桃派 | 仅资产 |
| 0 | `Dish.vMixedFruitPie` | `D_V_MIXED_FRUIT_PIE` | 双果派 | 仅资产 |

## 仅资产 · 火锅（5 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.hotpotDoubleBeefHotPot` | `D_HOTPOT_DOUBLE_BEEF_HOT_POT` | 双牛肉火锅 | 仅资产 |
| 0 | `Dish.hotpotDoubleShrimpHotPot` | `D_HOTPOT_DOUBLE_SHRIMP_HOT_POT` | 双虾火锅 | 仅资产 |
| 0 | `Dish.hotpotShrimpHotPot` | `D_HOTPOT_SHRIMP_HOT_POT` | 虾火锅 | 仅资产 |
| 0 | `Dish.vBasicHotPot` | `D_V_BASIC_HOT_POT` | 基础火锅 | 仅资产 |
| 0 | `Dish.vShrimpHotPot` | `D_V_SHRIMP_HOT_POT` | 虾肉火锅 | 仅资产 |

## 仅资产 · 炖菜（5 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.stewVegetableStew` | `D_STEW_VEGETABLE_STEW` | 炖菜 | 仅资产 |
| 0 | `Dish.vBeefStew` | `D_V_BEEF_STEW` | 土豆炖牛肉 | 仅资产 |
| 0 | `Dish.vMixedStew` | `D_V_MIXED_STEW` | 什锦炖菜 | 仅资产 |
| 0 | `Dish.vPotatoAndCarrotStew` | `D_V_POTATO_AND_CARROT_STEW` | 土豆胡萝卜炖菜 | 仅资产 |
| 0 | `Dish.vPotatoAndOnionStew` | `D_V_POTATO_AND_ONION_STEW` | 土豆洋葱炖菜 | 仅资产 |

## 仅资产 · 炸物（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.friedNuggets` | `D_FRIED_NUGGETS` | 炸鸡块 | 仅资产 |
| 0 | `Dish.friedNuggetsFries` | `D_FRIED_NUGGETS_FRIES` | 炸鸡块薯条 | 仅资产 |
| 0 | `Dish.vFishAndChips` | `D_V_FISH_AND_CHIPS` | 炸鱼薯条 | 仅资产 |
| 0 | `Dish.vFriedFish` | `D_V_FRIED_FISH` | 炸鱼 | 仅资产 |

## 仅资产 · 烤串（1 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.vBeefMushroomAndTomatoKebab` | `D_V_BEEF_MUSHROOM_AND_TOMATO_KEBAB` | 牛肉蘑菇番茄串 | 仅资产 |

## 仅资产 · 烤肉（10 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.roastRoastedChickenPotatoCarrotBroccoli` | `D_ROAST_ROASTED_CHICKEN_POTATO_CARROT_BROCCOLI` | 烤鸡配土豆胡萝卜西兰花 | 仅资产 |
| 0 | `Dish.roastRoastedPorkPotatoCarrot` | `D_ROAST_ROASTED_PORK_POTATO_CARROT` | 烤猪肉配土豆胡萝卜 | 仅资产 |
| 0 | `Dish.roastRoastedPorkPotatoCarrotBroccoli` | `D_ROAST_ROASTED_PORK_POTATO_CARROT_BROCCOLI` | 烤猪肉配土豆胡萝卜西兰花 | 仅资产 |
| 0 | `Dish.vRoastedChickenWithPotatoCarrotAndBrocc` | `D_V_ROASTED_CHICKEN_WITH_POTATO_CARROT_AND_BROCC` | 烤鸡加西兰花 | 仅资产 |
| 0 | `Dish.vRoastedPorkWithPotatoAndCarrot` | `D_V_ROASTED_PORK_WITH_POTATO_AND_CARROT` | 烤牛肉配土豆胡萝卜 | 仅资产 |
| 0 | `Dish.vRoastedPorkWithPotatoCarrotAndBroccoli` | `D_V_ROASTED_PORK_WITH_POTATO_CARROT_AND_BROCCOLI` | 烤牛肉加西兰花 | 仅资产 |
| 0 | `Dish.vRoastTurkey` | `D_V_ROAST_TURKEY` | 烤火鸡 | 仅资产 |
| 0 | `Dish.vTurkeyDinner` | `D_V_TURKEY_DINNER` | 火鸡全餐 | 仅资产 |
| 0 | `Dish.vTurkeyWithCarrot` | `D_V_TURKEY_WITH_CARROT` | 火鸡配胡萝卜 | 仅资产 |
| 0 | `Dish.vTurkeyWithPotato` | `D_V_TURKEY_WITH_POTATO` | 火鸡配土豆 | 仅资产 |

## 仅资产 · 热饮（6 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.hotdrinkHotChocolate` | `D_HOTDRINK_HOT_CHOCOLATE` | 热巧克力 | 仅资产 |
| 0 | `Dish.vHotChocolate` | `D_V_HOT_CHOCOLATE` | 基础热巧克力 | 仅资产 |
| 0 | `Dish.vHotChocolateWithCreamAndMarshmallow` | `D_V_HOT_CHOCOLATE_WITH_CREAM_AND_MARSHMALLOW` | 全料热巧克力 | 仅资产 |
| 0 | `Dish.vHotChocolateWithMarshmallow` | `D_V_HOT_CHOCOLATE_WITH_MARSHMALLOW` | 棉花糖热巧克力 | 仅资产 |
| 0 | `Dish.vHotChocolateWithWhippedCream` | `D_V_HOT_CHOCOLATE_WITH_WHIPPED_CREAM` | 奶油热巧克力 | 仅资产 |
| 0 | `Dish.vTea` | `D_V_TEA` | 热茶 | 仅资产 |

## 仅资产 · 甜点（4 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.dessertChristmasDessert` | `D_DESSERT_CHRISTMAS_DESSERT` | 圣诞甜点 | 仅资产 |
| 0 | `Dish.dessertChristmasPudding` | `D_DESSERT_CHRISTMAS_PUDDING` | 圣诞布丁 | 仅资产 |
| 0 | `Dish.vChristmasDessert` | `D_V_CHRISTMAS_DESSERT` | 果干圣诞甜点 | 仅资产 |
| 0 | `Dish.vChristmasDessertWithOrange` | `D_V_CHRISTMAS_DESSERT_WITH_ORANGE` | 香橙果干甜点 | 仅资产 |

## 仅资产 · 蛋糕（3 条）

| # | 枚举 | 键 / 资产 id | 中文 | 类型 |
| ---: | --- | --- | --- | --- |
| 0 | `Dish.vChocolateMooncake` | `D_V_CHOCOLATE_MOONCAKE` | 巧克力月饼 | 仅资产 |
| 0 | `Dish.vStrawberryMooncake` | `D_V_STRAWBERRY_MOONCAKE` | 草莓月饼 | 仅资产 |
| 0 | `Dish.vWatermelonMooncake` | `D_V_WATERMELON_MOONCAKE` | 西瓜月饼 | 仅资产 |
