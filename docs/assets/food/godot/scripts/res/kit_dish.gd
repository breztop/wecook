extends RefCounted
class_name KitDish
## 菜名枚举 —— 226 个菜品资产 + 拼装变体，按菜谱分组。
##
## 由 `projects/food/scripts/gen_res.py` 生成，**不要手改**：改口径后重跑。
## 对照表见 `projects/food/docs/RES_DISHES.md`。
##
##     var v := KitDish.variant(KitDish.Dish.saladLettuceTomatoSalad)
##     var id := KitDish.key(KitDish.Dish.burgerCheeseburger)   # "D_BURGER_CHEESEBURGER"
##     KitDish.from_key("D_BURGER_CHEESEBURGER")                # 反查，未知返回 -1
##
## 三片范围：
##   recipes     有配方的菜（variant 解得出）
##   assets      有模型但没有配方口径（82 个，只在订单池里出现，variant 返回 null）
##   combos      拼装变体（没有独立模型，靠组合摆出来）
##
## 两条约定：
##  1. 枚举值只当句柄，**绝不写进 .tres / 存档**。要落盘就用 `KitDish.key()` 拿字符串：
##     枚举和 ENTRIES 由同一份数据同时生成，顺序一变 int 就静默错位，且查不出来。
##  2. ENTRIES 的下标 = 枚举序号，两者必须同序。要加菜只改口径数据再重跑本脚本。

enum Dish {
	# --- R_BREAKFAST · 英式早餐（5）
	breakfastBaconEggBreakfast,  ## 培根鸡蛋早餐
	breakfastBeansSausageBreakfast,  ## 豆子香肠早餐
	breakfastBaconEggSausageBreakfast,  ## 培根鸡蛋香肠早餐
	breakfastBeansEggSausageBreakfast,  ## 豆子鸡蛋香肠早餐
	breakfastCompleteBreakfast,  ## 全套早餐

	# --- R_BURGER · 汉堡（5）
	burgerBasicBurger,  ## 基础汉堡
	burgerCheeseburger,  ## 芝士汉堡
	burgerCheeseburgerLettuce,  ## 芝士生菜汉堡
	burgerCompleteBurger,  ## 全套汉堡
	burgerDoublePattyPineappleBurger,  ## 双层菠萝肉饼汉堡

	# --- R_BURRITO · 卷饼（3）
	burritoBeefBurrito,  ## 牛肉卷饼
	burritoChickenBurrito,  ## 鸡肉卷饼
	burritoMushroomBurrito,  ## 蘑菇卷饼

	# --- R_CAKE · 蛋糕（4）
	cakeHoneyCake,  ## 蜂蜜蛋糕
	cakeCarrotCake,  ## 胡萝卜蛋糕
	cakeChocolateCake,  ## 巧克力蛋糕
	cakeCherryCake,  ## 樱桃蛋糕

	# --- R_CAKE_2 · 月饼（3）
	cake2V123,  ## 巧克力月饼
	cake2V124,  ## 草莓月饼
	cake2V125,  ## 西瓜月饼

	# --- R_COMBO · 套餐拼盘（16）
	comboBurgerFries,  ## 汉堡薯条
	comboBurgerOnion,  ## 汉堡洋葱
	comboBurgerCheeseFries,  ## 芝士汉堡薯条
	comboBurgerCheeseOnion,  ## 芝士汉堡洋葱
	comboBurgerRedSoda,  ## 汉堡红汽水
	comboBurgerOnionRedSoda,  ## 汉堡洋葱红汽水
	comboBurgerCheeseYellowSoda,  ## 芝士汉堡黄汽水
	comboBurgerFriesGreenSoda,  ## 汉堡薯条绿汽水
	comboChickenBurgerOnion,  ## 鸡肉汉堡洋葱
	comboChickenBurgerCheese,  ## 鸡肉汉堡芝士
	comboChickenBurgerOnionFries,  ## 鸡肉汉堡洋葱薯条
	comboChickenBurgerCheeseFries,  ## 鸡肉汉堡芝士薯条
	comboChickenBurgerYellowSoda,  ## 鸡肉汉堡黄汽水
	comboChickenBurgerFriesGreenSoda,  ## 鸡肉汉堡薯条绿汽水
	comboV78,  ## 鸡肉汉堡洋葱红汽水
	comboV79,  ## 鸡肉汉堡芝士绿汽水

	# --- R_CURRY · 咖喱（1）
	curryV143,  ## 咖喱

	# --- R_DESSERT · 圣诞甜点（2）
	dessertV121,  ## 果干圣诞甜点
	dessertV122,  ## 香橙果干甜点

	# --- R_DONUT · 甜甜圈（3）
	donutRaspberryDonut,  ## 树莓甜甜圈
	donutHoneyDonut,  ## 蜂蜜甜甜圈
	donutChocolateDonut,  ## 巧克力甜甜圈

	# --- R_FLOAT · 冰淇淋苏打（4）
	floatV117,  ## 巧克力橙味苏打
	floatV118,  ## 巧克力樱桃苏打
	floatV119,  ## 香草橙味苏打
	floatV120,  ## 香草樱桃苏打

	# --- R_FRIED · 炸物（6）
	friedFries,  ## 薯条
	friedV36,  ## 炸鱼
	friedFriedChicken,  ## 炸鸡
	friedFriedChickenFries,  ## 炸鸡薯条
	friedV39,  ## 炸鱼薯条
	friedOnionRings,  ## 洋葱圈

	# --- R_FRUIT · 水果拼盘（4）
	fruitV96,  ## 橙桃拼盘
	fruitV97,  ## 橙葡拼盘
	fruitV98,  ## 桃葡拼盘
	fruitV99,  ## 三色水果拼盘

	# --- R_HOTDOG · 热狗（7）
	hotdogBasicHotDog,  ## 基础热狗
	hotdogHotDogKetchup,  ## 番茄酱热狗
	hotdogHotDogMustard,  ## 芥末热狗
	hotdogHotDogKetchupMustard,  ## 双酱热狗
	hotdogHotDogOnion,  ## 洋葱热狗
	hotdogHotDogOnionKetchup,  ## 洋葱番茄酱热狗
	hotdogHotDogOnionMustard,  ## 洋葱芥末热狗

	# --- R_HOTDRINK · 热巧克力（4）
	hotdrinkV113,  ## 基础热巧克力
	hotdrinkV114,  ## 奶油热巧克力
	hotdrinkV115,  ## 棉花糖热巧克力
	hotdrinkV116,  ## 全料热巧克力

	# --- R_HOTDRINK_2 · 茶（1）
	hotdrink2V144,  ## 热茶

	# --- R_HOTPOT · 火锅（4）
	hotpotV51,  ## 基础火锅
	hotpotBeefHotPot,  ## 牛肉火锅
	hotpotV53,  ## 虾肉火锅
	hotpotMixedHotPot,  ## 什锦火锅

	# --- R_KEBAB · 烤串（5）
	kebabPineappleMushroomTomatoKebab,  ## 菠萝蘑菇番茄串
	kebabPineappleMushroomBeefKebab,  ## 菠萝蘑菇牛肉串
	kebabTomatoChickenBeefKebab,  ## 番茄鸡肉牛肉串
	kebabTomatoChickenKebab,  ## 番茄鸡肉串
	kebabV50,  ## 牛肉蘑菇番茄串

	# --- R_MILKSHAKE · 奶昔（5）
	milkshakeStrawberrySmoothie,  ## 草莓奶昔
	milkshakeBananaSmoothie,  ## 香蕉奶昔
	milkshakeWatermelonSmoothie,  ## 西瓜奶昔
	milkshakeV111,  ## 香蕉菠萝奶昔
	milkshakeV112,  ## 热带水果奶昔

	# --- R_PANCAKE · 煎饼（5）
	pancakePancake,  ## 薄煎饼
	pancakeChocolatePancake,  ## 巧克力薄煎饼
	pancakeHoneyPancake,  ## 蜂蜜薄煎饼
	pancakeStrawberryPancake,  ## 草莓薄煎饼
	pancakeBlueberryPancake,  ## 蓝莓薄煎饼

	# --- R_PASTA · 意面（4）
	pastaTomatoPasta,  ## 番茄意面
	pastaBeefPasta,  ## 牛肉意面
	pastaMushroomPasta,  ## 蘑菇意面
	pastaV22,  ## 鱼肉虾肉意面

	# --- R_PIE · 水果派（4）
	pieV131,  ## 苹果派
	pieV132,  ## 黑莓派
	pieV133,  ## 樱桃派
	pieV134,  ## 双果派

	# --- R_PIZZA · 披萨（5）
	pizzaV41,  ## 基础披萨
	pizzaPepperoniPizza,  ## 辣肠披萨
	pizzaChickenPizza,  ## 鸡肉披萨
	pizzaV44,  ## 蘑菇披萨
	pizzaOlivePizza,  ## 橄榄披萨

	# --- R_ROAST · 烤肉大餐（4）
	roastRoastedChickenPotatoCarrot,  ## 烤鸡配土豆胡萝卜
	roastV56,  ## 烤牛肉配土豆胡萝卜
	roastV57,  ## 烤鸡加西兰花
	roastV58,  ## 烤牛肉加西兰花

	# --- R_ROAST_2 · 火鸡大餐（4）
	roast2V139,  ## 烤火鸡
	roast2V140,  ## 火鸡配胡萝卜
	roast2V141,  ## 火鸡配土豆
	roast2V142,  ## 火鸡全餐

	# --- R_SALAD · 沙拉（9）
	saladLettuceSalad,  ## 生菜沙拉
	saladLettuceTomatoSalad,  ## 生菜番茄沙拉
	saladLettuceTomatoCucumberSalad,  ## 生菜番茄黄瓜沙拉
	saladLettuceCornOnionSalad,  ## 生菜玉米洋葱沙拉
	saladLettuceCucumberOnionSalad,  ## 生菜黄瓜洋葱沙拉
	saladLettuceTomatoOnionSalad,  ## 生菜番茄洋葱沙拉
	saladTomatoCornOnionSalad,  ## 番茄玉米洋葱沙拉
	saladTomatoCucumberOnionSalad,  ## 番茄黄瓜洋葱沙拉
	saladLettuceTomatoCucumberOnionSalad,  ## 生菜番茄黄瓜洋葱沙拉

	# --- R_SALAD_2 · 夏日沙拉（5）
	salad2V126,  ## 洋葱玉米沙拉
	salad2V127,  ## 洋葱黄瓜沙拉
	salad2V128,  ## 洋葱生菜沙拉
	salad2V129,  ## 洋葱番茄沙拉
	salad2V130,  ## 全料夏日沙拉

	# --- R_SMORE · 烤棉花糖饼干（5）
	smoothieBasicSMore,  ## 基础斯慕
	smoothieChocolateSMore,  ## 巧克力斯慕
	smoothieBananaSMore,  ## 香蕉斯慕
	smoothieStrawberrySMore,  ## 草莓斯慕
	smoothieFruitSMore,  ## 水果斯慕

	# --- R_SOUP · 汤（3）
	soupOnionPotatoCarrotSoup,  ## 洋葱土豆胡萝卜汤
	soupOnionPotatoLeekSoup,  ## 洋葱土豆韭葱汤
	soupOnionBroccoliCheeseSoup,  ## 洋葱西兰花奶酪汤

	# --- R_STEAM · 蒸菜（4）
	steamSteamedFish,  ## 清蒸鱼
	steamBeefDumplings,  ## 牛肉蒸饺
	steamCarrotDumplings,  ## 胡萝卜蒸饺
	steamShrimpDumplings,  ## 虾肉蒸饺

	# --- R_STEW · 炖菜（4）
	stewV135,  ## 土豆炖牛肉
	stewV136,  ## 土豆胡萝卜炖菜
	stewV137,  ## 土豆洋葱炖菜
	stewV138,  ## 什锦炖菜

	# --- R_SUSHI · 刺身（2）
	sushiFishSashimi,  ## 鱼肉刺身
	sushiShrimpSashimi,  ## 虾肉刺身

	# --- R_SUSHI_2 · 寿司（4）
	sushiFishSushi,  ## 鱼肉寿司
	sushiCucumberSushi,  ## 黄瓜寿司
	sushi2V14,  ## 黄瓜鱼肉什锦寿司
	sushi2V15,  ## 虾肉寿司

	# --- 仅资产 · OC1专属（1）
	oc1TurkeyDinner,  ## 火鸡大餐

	# --- 仅资产 · 冰淇淋苏打（8）
	floatChocolateMilkshakeCherryIceCream,  ## 巧克力奶昔樱桃冰淇淋
	floatChocolateMilkshakeOrangeIceCream,  ## 巧克力奶昔橙冰淇淋
	floatVanillaMilkshakeCherryIceCream,  ## 香草奶昔樱桃冰淇淋
	floatVanillaMilkshakeOrangeIceCream,  ## 香草奶昔橙冰淇淋
	vChocolateMilkshakeWithCherryIceCream,  ## 巧克力樱桃苏打
	vChocolateMilkshakeWithOrangeIceCream,  ## 巧克力橙味苏打
	vVanillaMilkshakeWithCherryIceCream,  ## 香草樱桃苏打
	vVanillaMilkshakeWithOrangeIceCream,  ## 香草橙味苏打

	# --- 仅资产 · 咖喱（2）
	curryCurry,  ## 咖喱
	vCurry,  ## 咖喱

	# --- 仅资产 · 塔可（1）
	tacoTaco,  ## 塔可

	# --- 仅资产 · 套餐拼盘（2）
	vChickenBurgerWithCheeseAndGreenSoda,  ## 鸡肉汉堡芝士绿汽水
	vChickenBurgerWithOnionAndRedSoda,  ## 鸡肉汉堡洋葱红汽水

	# --- 仅资产 · 奶昔（3）
	milkshakePineappleSmoothie,  ## 菠萝奶昔
	vPineappleAndBananaSmoothie,  ## 香蕉菠萝奶昔
	vTropicalSmoothie,  ## 热带水果奶昔

	# --- 仅资产 · 寿司刺身（3）
	sushiAssortedSushi,  ## 什锦寿司
	vFishAndCucumberSushi,  ## 黄瓜鱼肉什锦寿司
	vPrawnSushi,  ## 虾肉寿司

	# --- 仅资产 · 意式饺（3）
	ravioliBeefRavioli,  ## 牛肉意式饺
	ravioliCarrotRavioli,  ## 胡萝卜意式饺
	ravioliShrimpRavioli,  ## 虾肉意式饺

	# --- 仅资产 · 意面（2）
	pastaSeafoodPasta,  ## 海鲜意面
	vFishAndPrawnPasta,  ## 鱼肉虾肉意面

	# --- 仅资产 · 披萨（3）
	pizzaMargheritaPizza,  ## 玛格丽特披萨
	vMargheritaPizza,  ## 基础披萨
	vMushroomPizza,  ## 蘑菇披萨

	# --- 仅资产 · 水果拼盘（5）
	fruitFruitPlatter,  ## 切块水果拼盘
	vFruitPlatter,  ## 三色水果拼盘
	vOrangeAndGrapePlatter,  ## 橙葡拼盘
	vOrangeAndPeachPlatter,  ## 橙桃拼盘
	vPeachAndGrapePlatter,  ## 桃葡拼盘

	# --- 仅资产 · 沙拉（5）
	vOnionAndCornSalad,  ## 洋葱玉米沙拉
	vOnionAndCucumberSalad,  ## 洋葱黄瓜沙拉
	vOnionAndLettuceSalad,  ## 洋葱生菜沙拉
	vOnionAndTomatoSalad,  ## 洋葱番茄沙拉
	vSummerSalad,  ## 全料夏日沙拉

	# --- 仅资产 · 派（6）
	pieFruitPie,  ## 水果派
	pieMincePie,  ## 肉馅饼
	vApplePie,  ## 苹果派
	vBlackberryPie,  ## 黑莓派
	vCherryPie,  ## 樱桃派
	vMixedFruitPie,  ## 双果派

	# --- 仅资产 · 火锅（5）
	hotpotDoubleBeefHotPot,  ## 双牛肉火锅
	hotpotDoubleShrimpHotPot,  ## 双虾火锅
	hotpotShrimpHotPot,  ## 虾火锅
	vBasicHotPot,  ## 基础火锅
	vShrimpHotPot,  ## 虾肉火锅

	# --- 仅资产 · 炖菜（5）
	stewVegetableStew,  ## 炖菜
	vBeefStew,  ## 土豆炖牛肉
	vMixedStew,  ## 什锦炖菜
	vPotatoAndCarrotStew,  ## 土豆胡萝卜炖菜
	vPotatoAndOnionStew,  ## 土豆洋葱炖菜

	# --- 仅资产 · 炸物（4）
	friedNuggets,  ## 炸鸡块
	friedNuggetsFries,  ## 炸鸡块薯条
	vFishAndChips,  ## 炸鱼薯条
	vFriedFish,  ## 炸鱼

	# --- 仅资产 · 烤串（1）
	vBeefMushroomAndTomatoKebab,  ## 牛肉蘑菇番茄串

	# --- 仅资产 · 烤肉（10）
	roastRoastedChickenPotatoCarrotBroccoli,  ## 烤鸡配土豆胡萝卜西兰花
	roastRoastedPorkPotatoCarrot,  ## 烤猪肉配土豆胡萝卜
	roastRoastedPorkPotatoCarrotBroccoli,  ## 烤猪肉配土豆胡萝卜西兰花
	vRoastedChickenWithPotatoCarrotAndBrocc,  ## 烤鸡加西兰花
	vRoastedPorkWithPotatoAndCarrot,  ## 烤牛肉配土豆胡萝卜
	vRoastedPorkWithPotatoCarrotAndBroccoli,  ## 烤牛肉加西兰花
	vRoastTurkey,  ## 烤火鸡
	vTurkeyDinner,  ## 火鸡全餐
	vTurkeyWithCarrot,  ## 火鸡配胡萝卜
	vTurkeyWithPotato,  ## 火鸡配土豆

	# --- 仅资产 · 热饮（6）
	hotdrinkHotChocolate,  ## 热巧克力
	vHotChocolate,  ## 基础热巧克力
	vHotChocolateWithCreamAndMarshmallow,  ## 全料热巧克力
	vHotChocolateWithMarshmallow,  ## 棉花糖热巧克力
	vHotChocolateWithWhippedCream,  ## 奶油热巧克力
	vTea,  ## 热茶

	# --- 仅资产 · 甜点（4）
	dessertChristmasDessert,  ## 圣诞甜点
	dessertChristmasPudding,  ## 圣诞布丁
	vChristmasDessert,  ## 果干圣诞甜点
	vChristmasDessertWithOrange,  ## 香橙果干甜点

	# --- 仅资产 · 蛋糕（3）
	vChocolateMooncake,  ## 巧克力月饼
	vStrawberryMooncake,  ## 草莓月饼
	vWatermelonMooncake,  ## 西瓜月饼
}

## 与 enum 同序，下标 = 枚举序号。
## 每项 [变体键, 中文名, 菜谱路径("" = 无配方), 拼装序号(0 = 有独立模型或仅资产)]
const ENTRIES := [
	["D_BREAKFAST_BACON_EGG_BREAKFAST", "培根鸡蛋早餐", "res://resources/recipes/R_BREAKFAST.tres", 0],
	["D_BREAKFAST_BEANS_SAUSAGE_BREAKFAST", "豆子香肠早餐", "res://resources/recipes/R_BREAKFAST.tres", 0],
	["D_BREAKFAST_BACON_EGG_SAUSAGE_BREAKFAST", "培根鸡蛋香肠早餐", "res://resources/recipes/R_BREAKFAST.tres", 0],
	["D_BREAKFAST_BEANS_EGG_SAUSAGE_BREAKFAST", "豆子鸡蛋香肠早餐", "res://resources/recipes/R_BREAKFAST.tres", 0],
	["D_BREAKFAST_COMPLETE_BREAKFAST", "全套早餐", "res://resources/recipes/R_BREAKFAST.tres", 0],
	["D_BURGER_BASIC_BURGER", "基础汉堡", "res://resources/recipes/R_BURGER.tres", 0],
	["D_BURGER_CHEESEBURGER", "芝士汉堡", "res://resources/recipes/R_BURGER.tres", 0],
	["D_BURGER_CHEESEBURGER_LETTUCE", "芝士生菜汉堡", "res://resources/recipes/R_BURGER.tres", 0],
	["D_BURGER_COMPLETE_BURGER", "全套汉堡", "res://resources/recipes/R_BURGER.tres", 0],
	["D_BURGER_DOUBLE_PATTY_PINEAPPLE_BURGER", "双层菠萝肉饼汉堡", "res://resources/recipes/R_BURGER.tres", 0],
	["D_BURRITO_BEEF_BURRITO", "牛肉卷饼", "res://resources/recipes/R_BURRITO.tres", 0],
	["D_BURRITO_CHICKEN_BURRITO", "鸡肉卷饼", "res://resources/recipes/R_BURRITO.tres", 0],
	["D_BURRITO_MUSHROOM_BURRITO", "蘑菇卷饼", "res://resources/recipes/R_BURRITO.tres", 0],
	["D_CAKE_HONEY_CAKE", "蜂蜜蛋糕", "res://resources/recipes/R_CAKE.tres", 0],
	["D_CAKE_CARROT_CAKE", "胡萝卜蛋糕", "res://resources/recipes/R_CAKE.tres", 0],
	["D_CAKE_CHOCOLATE_CAKE", "巧克力蛋糕", "res://resources/recipes/R_CAKE.tres", 0],
	["D_CAKE_CHERRY_CAKE", "樱桃蛋糕", "res://resources/recipes/R_CAKE.tres", 0],
	["CAKE_2_V123", "巧克力月饼", "res://resources/recipes/R_CAKE_2.tres", 123],
	["CAKE_2_V124", "草莓月饼", "res://resources/recipes/R_CAKE_2.tres", 124],
	["CAKE_2_V125", "西瓜月饼", "res://resources/recipes/R_CAKE_2.tres", 125],
	["D_COMBO_BURGER_FRIES", "汉堡薯条", "res://resources/recipes/R_COMBO.tres", 0],
	["D_COMBO_BURGER_ONION", "汉堡洋葱", "res://resources/recipes/R_COMBO.tres", 0],
	["D_COMBO_BURGER_CHEESE_FRIES", "芝士汉堡薯条", "res://resources/recipes/R_COMBO.tres", 0],
	["D_COMBO_BURGER_CHEESE_ONION", "芝士汉堡洋葱", "res://resources/recipes/R_COMBO.tres", 0],
	["D_COMBO_BURGER_RED_SODA", "汉堡红汽水", "res://resources/recipes/R_COMBO.tres", 0],
	["D_COMBO_BURGER_ONION_RED_SODA", "汉堡洋葱红汽水", "res://resources/recipes/R_COMBO.tres", 0],
	["D_COMBO_BURGER_CHEESE_YELLOW_SODA", "芝士汉堡黄汽水", "res://resources/recipes/R_COMBO.tres", 0],
	["D_COMBO_BURGER_FRIES_GREEN_SODA", "汉堡薯条绿汽水", "res://resources/recipes/R_COMBO.tres", 0],
	["D_COMBO_CHICKEN_BURGER_ONION", "鸡肉汉堡洋葱", "res://resources/recipes/R_COMBO.tres", 0],
	["D_COMBO_CHICKEN_BURGER_CHEESE", "鸡肉汉堡芝士", "res://resources/recipes/R_COMBO.tres", 0],
	["D_COMBO_CHICKEN_BURGER_ONION_FRIES", "鸡肉汉堡洋葱薯条", "res://resources/recipes/R_COMBO.tres", 0],
	["D_COMBO_CHICKEN_BURGER_CHEESE_FRIES", "鸡肉汉堡芝士薯条", "res://resources/recipes/R_COMBO.tres", 0],
	["D_COMBO_CHICKEN_BURGER_YELLOW_SODA", "鸡肉汉堡黄汽水", "res://resources/recipes/R_COMBO.tres", 0],
	["D_COMBO_CHICKEN_BURGER_FRIES_GREEN_SODA", "鸡肉汉堡薯条绿汽水", "res://resources/recipes/R_COMBO.tres", 0],
	["COMBO_V78", "鸡肉汉堡洋葱红汽水", "res://resources/recipes/R_COMBO.tres", 78],
	["COMBO_V79", "鸡肉汉堡芝士绿汽水", "res://resources/recipes/R_COMBO.tres", 79],
	["CURRY_V143", "咖喱", "res://resources/recipes/R_CURRY.tres", 143],
	["DESSERT_V121", "果干圣诞甜点", "res://resources/recipes/R_DESSERT.tres", 121],
	["DESSERT_V122", "香橙果干甜点", "res://resources/recipes/R_DESSERT.tres", 122],
	["D_DONUT_RASPBERRY_DONUT", "树莓甜甜圈", "res://resources/recipes/R_DONUT.tres", 0],
	["D_DONUT_HONEY_DONUT", "蜂蜜甜甜圈", "res://resources/recipes/R_DONUT.tres", 0],
	["D_DONUT_CHOCOLATE_DONUT", "巧克力甜甜圈", "res://resources/recipes/R_DONUT.tres", 0],
	["FLOAT_V117", "巧克力橙味苏打", "res://resources/recipes/R_FLOAT.tres", 117],
	["FLOAT_V118", "巧克力樱桃苏打", "res://resources/recipes/R_FLOAT.tres", 118],
	["FLOAT_V119", "香草橙味苏打", "res://resources/recipes/R_FLOAT.tres", 119],
	["FLOAT_V120", "香草樱桃苏打", "res://resources/recipes/R_FLOAT.tres", 120],
	["D_FRIED_FRIES", "薯条", "res://resources/recipes/R_FRIED.tres", 0],
	["FRIED_V36", "炸鱼", "res://resources/recipes/R_FRIED.tres", 36],
	["D_FRIED_FRIED_CHICKEN", "炸鸡", "res://resources/recipes/R_FRIED.tres", 0],
	["D_FRIED_FRIED_CHICKEN_FRIES", "炸鸡薯条", "res://resources/recipes/R_FRIED.tres", 0],
	["FRIED_V39", "炸鱼薯条", "res://resources/recipes/R_FRIED.tres", 39],
	["D_FRIED_ONION_RINGS", "洋葱圈", "res://resources/recipes/R_FRIED.tres", 0],
	["FRUIT_V96", "橙桃拼盘", "res://resources/recipes/R_FRUIT.tres", 96],
	["FRUIT_V97", "橙葡拼盘", "res://resources/recipes/R_FRUIT.tres", 97],
	["FRUIT_V98", "桃葡拼盘", "res://resources/recipes/R_FRUIT.tres", 98],
	["FRUIT_V99", "三色水果拼盘", "res://resources/recipes/R_FRUIT.tres", 99],
	["D_HOTDOG_BASIC_HOT_DOG", "基础热狗", "res://resources/recipes/R_HOTDOG.tres", 0],
	["D_HOTDOG_HOT_DOG_KETCHUP", "番茄酱热狗", "res://resources/recipes/R_HOTDOG.tres", 0],
	["D_HOTDOG_HOT_DOG_MUSTARD", "芥末热狗", "res://resources/recipes/R_HOTDOG.tres", 0],
	["D_HOTDOG_HOT_DOG_KETCHUP_MUSTARD", "双酱热狗", "res://resources/recipes/R_HOTDOG.tres", 0],
	["D_HOTDOG_HOT_DOG_ONION", "洋葱热狗", "res://resources/recipes/R_HOTDOG.tres", 0],
	["D_HOTDOG_HOT_DOG_ONION_KETCHUP", "洋葱番茄酱热狗", "res://resources/recipes/R_HOTDOG.tres", 0],
	["D_HOTDOG_HOT_DOG_ONION_MUSTARD", "洋葱芥末热狗", "res://resources/recipes/R_HOTDOG.tres", 0],
	["HOTDRINK_V113", "基础热巧克力", "res://resources/recipes/R_HOTDRINK.tres", 113],
	["HOTDRINK_V114", "奶油热巧克力", "res://resources/recipes/R_HOTDRINK.tres", 114],
	["HOTDRINK_V115", "棉花糖热巧克力", "res://resources/recipes/R_HOTDRINK.tres", 115],
	["HOTDRINK_V116", "全料热巧克力", "res://resources/recipes/R_HOTDRINK.tres", 116],
	["HOTDRINK_2_V144", "热茶", "res://resources/recipes/R_HOTDRINK_2.tres", 144],
	["HOTPOT_V51", "基础火锅", "res://resources/recipes/R_HOTPOT.tres", 51],
	["D_HOTPOT_BEEF_HOT_POT", "牛肉火锅", "res://resources/recipes/R_HOTPOT.tres", 0],
	["HOTPOT_V53", "虾肉火锅", "res://resources/recipes/R_HOTPOT.tres", 53],
	["D_HOTPOT_MIXED_HOT_POT", "什锦火锅", "res://resources/recipes/R_HOTPOT.tres", 0],
	["D_KEBAB_PINEAPPLE_MUSHROOM_TOMATO_KEBAB", "菠萝蘑菇番茄串", "res://resources/recipes/R_KEBAB.tres", 0],
	["D_KEBAB_PINEAPPLE_MUSHROOM_BEEF_KEBAB", "菠萝蘑菇牛肉串", "res://resources/recipes/R_KEBAB.tres", 0],
	["D_KEBAB_TOMATO_CHICKEN_BEEF_KEBAB", "番茄鸡肉牛肉串", "res://resources/recipes/R_KEBAB.tres", 0],
	["D_KEBAB_TOMATO_CHICKEN_KEBAB", "番茄鸡肉串", "res://resources/recipes/R_KEBAB.tres", 0],
	["KEBAB_V50", "牛肉蘑菇番茄串", "res://resources/recipes/R_KEBAB.tres", 50],
	["D_MILKSHAKE_STRAWBERRY_SMOOTHIE", "草莓奶昔", "res://resources/recipes/R_MILKSHAKE.tres", 0],
	["D_MILKSHAKE_BANANA_SMOOTHIE", "香蕉奶昔", "res://resources/recipes/R_MILKSHAKE.tres", 0],
	["D_MILKSHAKE_WATERMELON_SMOOTHIE", "西瓜奶昔", "res://resources/recipes/R_MILKSHAKE.tres", 0],
	["MILKSHAKE_V111", "香蕉菠萝奶昔", "res://resources/recipes/R_MILKSHAKE.tres", 111],
	["MILKSHAKE_V112", "热带水果奶昔", "res://resources/recipes/R_MILKSHAKE.tres", 112],
	["D_PANCAKE_PANCAKE", "薄煎饼", "res://resources/recipes/R_PANCAKE.tres", 0],
	["D_PANCAKE_CHOCOLATE_PANCAKE", "巧克力薄煎饼", "res://resources/recipes/R_PANCAKE.tres", 0],
	["D_PANCAKE_HONEY_PANCAKE", "蜂蜜薄煎饼", "res://resources/recipes/R_PANCAKE.tres", 0],
	["D_PANCAKE_STRAWBERRY_PANCAKE", "草莓薄煎饼", "res://resources/recipes/R_PANCAKE.tres", 0],
	["D_PANCAKE_BLUEBERRY_PANCAKE", "蓝莓薄煎饼", "res://resources/recipes/R_PANCAKE.tres", 0],
	["D_PASTA_TOMATO_PASTA", "番茄意面", "res://resources/recipes/R_PASTA.tres", 0],
	["D_PASTA_BEEF_PASTA", "牛肉意面", "res://resources/recipes/R_PASTA.tres", 0],
	["D_PASTA_MUSHROOM_PASTA", "蘑菇意面", "res://resources/recipes/R_PASTA.tres", 0],
	["PASTA_V22", "鱼肉虾肉意面", "res://resources/recipes/R_PASTA.tres", 22],
	["PIE_V131", "苹果派", "res://resources/recipes/R_PIE.tres", 131],
	["PIE_V132", "黑莓派", "res://resources/recipes/R_PIE.tres", 132],
	["PIE_V133", "樱桃派", "res://resources/recipes/R_PIE.tres", 133],
	["PIE_V134", "双果派", "res://resources/recipes/R_PIE.tres", 134],
	["PIZZA_V41", "基础披萨", "res://resources/recipes/R_PIZZA.tres", 41],
	["D_PIZZA_PEPPERONI_PIZZA", "辣肠披萨", "res://resources/recipes/R_PIZZA.tres", 0],
	["D_PIZZA_CHICKEN_PIZZA", "鸡肉披萨", "res://resources/recipes/R_PIZZA.tres", 0],
	["PIZZA_V44", "蘑菇披萨", "res://resources/recipes/R_PIZZA.tres", 44],
	["D_PIZZA_OLIVE_PIZZA", "橄榄披萨", "res://resources/recipes/R_PIZZA.tres", 0],
	["D_ROAST_ROASTED_CHICKEN_POTATO_CARROT", "烤鸡配土豆胡萝卜", "res://resources/recipes/R_ROAST.tres", 0],
	["ROAST_V56", "烤牛肉配土豆胡萝卜", "res://resources/recipes/R_ROAST.tres", 56],
	["ROAST_V57", "烤鸡加西兰花", "res://resources/recipes/R_ROAST.tres", 57],
	["ROAST_V58", "烤牛肉加西兰花", "res://resources/recipes/R_ROAST.tres", 58],
	["ROAST_2_V139", "烤火鸡", "res://resources/recipes/R_ROAST_2.tres", 139],
	["ROAST_2_V140", "火鸡配胡萝卜", "res://resources/recipes/R_ROAST_2.tres", 140],
	["ROAST_2_V141", "火鸡配土豆", "res://resources/recipes/R_ROAST_2.tres", 141],
	["ROAST_2_V142", "火鸡全餐", "res://resources/recipes/R_ROAST_2.tres", 142],
	["D_SALAD_LETTUCE_SALAD", "生菜沙拉", "res://resources/recipes/R_SALAD.tres", 0],
	["D_SALAD_LETTUCE_TOMATO_SALAD", "生菜番茄沙拉", "res://resources/recipes/R_SALAD.tres", 0],
	["D_SALAD_LETTUCE_TOMATO_CUCUMBER_SALAD", "生菜番茄黄瓜沙拉", "res://resources/recipes/R_SALAD.tres", 0],
	["D_SALAD_LETTUCE_CORN_ONION_SALAD", "生菜玉米洋葱沙拉", "res://resources/recipes/R_SALAD.tres", 0],
	["D_SALAD_LETTUCE_CUCUMBER_ONION_SALAD", "生菜黄瓜洋葱沙拉", "res://resources/recipes/R_SALAD.tres", 0],
	["D_SALAD_LETTUCE_TOMATO_ONION_SALAD", "生菜番茄洋葱沙拉", "res://resources/recipes/R_SALAD.tres", 0],
	["D_SALAD_TOMATO_CORN_ONION_SALAD", "番茄玉米洋葱沙拉", "res://resources/recipes/R_SALAD.tres", 0],
	["D_SALAD_TOMATO_CUCUMBER_ONION_SALAD", "番茄黄瓜洋葱沙拉", "res://resources/recipes/R_SALAD.tres", 0],
	["D_SALAD_LETTUCE_TOMATO_CUCUMBER_ONION_SALAD", "生菜番茄黄瓜洋葱沙拉", "res://resources/recipes/R_SALAD.tres", 0],
	["SALAD_2_V126", "洋葱玉米沙拉", "res://resources/recipes/R_SALAD_2.tres", 126],
	["SALAD_2_V127", "洋葱黄瓜沙拉", "res://resources/recipes/R_SALAD_2.tres", 127],
	["SALAD_2_V128", "洋葱生菜沙拉", "res://resources/recipes/R_SALAD_2.tres", 128],
	["SALAD_2_V129", "洋葱番茄沙拉", "res://resources/recipes/R_SALAD_2.tres", 129],
	["SALAD_2_V130", "全料夏日沙拉", "res://resources/recipes/R_SALAD_2.tres", 130],
	["D_SMOOTHIE_BASIC_S_MORE", "基础斯慕", "res://resources/recipes/R_SMORE.tres", 0],
	["D_SMOOTHIE_CHOCOLATE_S_MORE", "巧克力斯慕", "res://resources/recipes/R_SMORE.tres", 0],
	["D_SMOOTHIE_BANANA_S_MORE", "香蕉斯慕", "res://resources/recipes/R_SMORE.tres", 0],
	["D_SMOOTHIE_STRAWBERRY_S_MORE", "草莓斯慕", "res://resources/recipes/R_SMORE.tres", 0],
	["D_SMOOTHIE_FRUIT_S_MORE", "水果斯慕", "res://resources/recipes/R_SMORE.tres", 0],
	["D_SOUP_ONION_POTATO_CARROT_SOUP", "洋葱土豆胡萝卜汤", "res://resources/recipes/R_SOUP.tres", 0],
	["D_SOUP_ONION_POTATO_LEEK_SOUP", "洋葱土豆韭葱汤", "res://resources/recipes/R_SOUP.tres", 0],
	["D_SOUP_ONION_BROCCOLI_CHEESE_SOUP", "洋葱西兰花奶酪汤", "res://resources/recipes/R_SOUP.tres", 0],
	["D_STEAM_STEAMED_FISH", "清蒸鱼", "res://resources/recipes/R_STEAM.tres", 0],
	["D_STEAM_BEEF_DUMPLINGS", "牛肉蒸饺", "res://resources/recipes/R_STEAM.tres", 0],
	["D_STEAM_CARROT_DUMPLINGS", "胡萝卜蒸饺", "res://resources/recipes/R_STEAM.tres", 0],
	["D_STEAM_SHRIMP_DUMPLINGS", "虾肉蒸饺", "res://resources/recipes/R_STEAM.tres", 0],
	["STEW_V135", "土豆炖牛肉", "res://resources/recipes/R_STEW.tres", 135],
	["STEW_V136", "土豆胡萝卜炖菜", "res://resources/recipes/R_STEW.tres", 136],
	["STEW_V137", "土豆洋葱炖菜", "res://resources/recipes/R_STEW.tres", 137],
	["STEW_V138", "什锦炖菜", "res://resources/recipes/R_STEW.tres", 138],
	["D_SUSHI_FISH_SASHIMI", "鱼肉刺身", "res://resources/recipes/R_SUSHI.tres", 0],
	["D_SUSHI_SHRIMP_SASHIMI", "虾肉刺身", "res://resources/recipes/R_SUSHI.tres", 0],
	["D_SUSHI_FISH_SUSHI", "鱼肉寿司", "res://resources/recipes/R_SUSHI_2.tres", 0],
	["D_SUSHI_CUCUMBER_SUSHI", "黄瓜寿司", "res://resources/recipes/R_SUSHI_2.tres", 0],
	["SUSHI_2_V14", "黄瓜鱼肉什锦寿司", "res://resources/recipes/R_SUSHI_2.tres", 14],
	["SUSHI_2_V15", "虾肉寿司", "res://resources/recipes/R_SUSHI_2.tres", 15],
	["D_OC1_TURKEY_DINNER", "火鸡大餐", "", 0],
	["D_FLOAT_CHOCOLATE_MILKSHAKE_CHERRY_ICE_CREAM", "巧克力奶昔樱桃冰淇淋", "", 0],
	["D_FLOAT_CHOCOLATE_MILKSHAKE_ORANGE_ICE_CREAM", "巧克力奶昔橙冰淇淋", "", 0],
	["D_FLOAT_VANILLA_MILKSHAKE_CHERRY_ICE_CREAM", "香草奶昔樱桃冰淇淋", "", 0],
	["D_FLOAT_VANILLA_MILKSHAKE_ORANGE_ICE_CREAM", "香草奶昔橙冰淇淋", "", 0],
	["D_V_CHOCOLATE_MILKSHAKE_WITH_CHERRY_ICE_CREAM", "巧克力樱桃苏打", "", 0],
	["D_V_CHOCOLATE_MILKSHAKE_WITH_ORANGE_ICE_CREAM", "巧克力橙味苏打", "", 0],
	["D_V_VANILLA_MILKSHAKE_WITH_CHERRY_ICE_CREAM", "香草樱桃苏打", "", 0],
	["D_V_VANILLA_MILKSHAKE_WITH_ORANGE_ICE_CREAM", "香草橙味苏打", "", 0],
	["D_CURRY_CURRY", "咖喱", "", 0],
	["D_V_CURRY", "咖喱", "", 0],
	["D_TACO_TACO", "塔可", "", 0],
	["D_V_CHICKEN_BURGER_WITH_CHEESE_AND_GREEN_SODA", "鸡肉汉堡芝士绿汽水", "", 0],
	["D_V_CHICKEN_BURGER_WITH_ONION_AND_RED_SODA", "鸡肉汉堡洋葱红汽水", "", 0],
	["D_MILKSHAKE_PINEAPPLE_SMOOTHIE", "菠萝奶昔", "", 0],
	["D_V_PINEAPPLE_AND_BANANA_SMOOTHIE", "香蕉菠萝奶昔", "", 0],
	["D_V_TROPICAL_SMOOTHIE", "热带水果奶昔", "", 0],
	["D_SUSHI_ASSORTED_SUSHI", "什锦寿司", "", 0],
	["D_V_FISH_AND_CUCUMBER_SUSHI", "黄瓜鱼肉什锦寿司", "", 0],
	["D_V_PRAWN_SUSHI", "虾肉寿司", "", 0],
	["D_RAVIOLI_BEEF_RAVIOLI", "牛肉意式饺", "", 0],
	["D_RAVIOLI_CARROT_RAVIOLI", "胡萝卜意式饺", "", 0],
	["D_RAVIOLI_SHRIMP_RAVIOLI", "虾肉意式饺", "", 0],
	["D_PASTA_SEAFOOD_PASTA", "海鲜意面", "", 0],
	["D_V_FISH_AND_PRAWN_PASTA", "鱼肉虾肉意面", "", 0],
	["D_PIZZA_MARGHERITA_PIZZA", "玛格丽特披萨", "", 0],
	["D_V_MARGHERITA_PIZZA", "基础披萨", "", 0],
	["D_V_MUSHROOM_PIZZA", "蘑菇披萨", "", 0],
	["D_FRUIT_FRUIT_PLATTER", "切块水果拼盘", "", 0],
	["D_V_FRUIT_PLATTER", "三色水果拼盘", "", 0],
	["D_V_ORANGE_AND_GRAPE_PLATTER", "橙葡拼盘", "", 0],
	["D_V_ORANGE_AND_PEACH_PLATTER", "橙桃拼盘", "", 0],
	["D_V_PEACH_AND_GRAPE_PLATTER", "桃葡拼盘", "", 0],
	["D_V_ONION_AND_CORN_SALAD", "洋葱玉米沙拉", "", 0],
	["D_V_ONION_AND_CUCUMBER_SALAD", "洋葱黄瓜沙拉", "", 0],
	["D_V_ONION_AND_LETTUCE_SALAD", "洋葱生菜沙拉", "", 0],
	["D_V_ONION_AND_TOMATO_SALAD", "洋葱番茄沙拉", "", 0],
	["D_V_SUMMER_SALAD", "全料夏日沙拉", "", 0],
	["D_PIE_FRUIT_PIE", "水果派", "", 0],
	["D_PIE_MINCE_PIE", "肉馅饼", "", 0],
	["D_V_APPLE_PIE", "苹果派", "", 0],
	["D_V_BLACKBERRY_PIE", "黑莓派", "", 0],
	["D_V_CHERRY_PIE", "樱桃派", "", 0],
	["D_V_MIXED_FRUIT_PIE", "双果派", "", 0],
	["D_HOTPOT_DOUBLE_BEEF_HOT_POT", "双牛肉火锅", "", 0],
	["D_HOTPOT_DOUBLE_SHRIMP_HOT_POT", "双虾火锅", "", 0],
	["D_HOTPOT_SHRIMP_HOT_POT", "虾火锅", "", 0],
	["D_V_BASIC_HOT_POT", "基础火锅", "", 0],
	["D_V_SHRIMP_HOT_POT", "虾肉火锅", "", 0],
	["D_STEW_VEGETABLE_STEW", "炖菜", "", 0],
	["D_V_BEEF_STEW", "土豆炖牛肉", "", 0],
	["D_V_MIXED_STEW", "什锦炖菜", "", 0],
	["D_V_POTATO_AND_CARROT_STEW", "土豆胡萝卜炖菜", "", 0],
	["D_V_POTATO_AND_ONION_STEW", "土豆洋葱炖菜", "", 0],
	["D_FRIED_NUGGETS", "炸鸡块", "", 0],
	["D_FRIED_NUGGETS_FRIES", "炸鸡块薯条", "", 0],
	["D_V_FISH_AND_CHIPS", "炸鱼薯条", "", 0],
	["D_V_FRIED_FISH", "炸鱼", "", 0],
	["D_V_BEEF_MUSHROOM_AND_TOMATO_KEBAB", "牛肉蘑菇番茄串", "", 0],
	["D_ROAST_ROASTED_CHICKEN_POTATO_CARROT_BROCCOLI", "烤鸡配土豆胡萝卜西兰花", "", 0],
	["D_ROAST_ROASTED_PORK_POTATO_CARROT", "烤猪肉配土豆胡萝卜", "", 0],
	["D_ROAST_ROASTED_PORK_POTATO_CARROT_BROCCOLI", "烤猪肉配土豆胡萝卜西兰花", "", 0],
	["D_V_ROASTED_CHICKEN_WITH_POTATO_CARROT_AND_BROCC", "烤鸡加西兰花", "", 0],
	["D_V_ROASTED_PORK_WITH_POTATO_AND_CARROT", "烤牛肉配土豆胡萝卜", "", 0],
	["D_V_ROASTED_PORK_WITH_POTATO_CARROT_AND_BROCCOLI", "烤牛肉加西兰花", "", 0],
	["D_V_ROAST_TURKEY", "烤火鸡", "", 0],
	["D_V_TURKEY_DINNER", "火鸡全餐", "", 0],
	["D_V_TURKEY_WITH_CARROT", "火鸡配胡萝卜", "", 0],
	["D_V_TURKEY_WITH_POTATO", "火鸡配土豆", "", 0],
	["D_HOTDRINK_HOT_CHOCOLATE", "热巧克力", "", 0],
	["D_V_HOT_CHOCOLATE", "基础热巧克力", "", 0],
	["D_V_HOT_CHOCOLATE_WITH_CREAM_AND_MARSHMALLOW", "全料热巧克力", "", 0],
	["D_V_HOT_CHOCOLATE_WITH_MARSHMALLOW", "棉花糖热巧克力", "", 0],
	["D_V_HOT_CHOCOLATE_WITH_WHIPPED_CREAM", "奶油热巧克力", "", 0],
	["D_V_TEA", "热茶", "", 0],
	["D_DESSERT_CHRISTMAS_DESSERT", "圣诞甜点", "", 0],
	["D_DESSERT_CHRISTMAS_PUDDING", "圣诞布丁", "", 0],
	["D_V_CHRISTMAS_DESSERT", "果干圣诞甜点", "", 0],
	["D_V_CHRISTMAS_DESSERT_WITH_ORANGE", "香橙果干甜点", "", 0],
	["D_V_CHOCOLATE_MOONCAKE", "巧克力月饼", "", 0],
	["D_V_STRAWBERRY_MOONCAKE", "草莓月饼", "", 0],
	["D_V_WATERMELON_MOONCAKE", "西瓜月饼", "", 0],
]

## 枚举成员数（= ENTRIES.size()）
const COUNT := 226


static func _entry(d: int) -> Array:
	if d < 0 or d >= ENTRIES.size():
		return []
	return ENTRIES[d]


## 变体键：有独立模型时就是 `D_*` 资产 id。要落盘用这个。
static func key(d: Dish) -> String:
	var e := _entry(d)
	return str(e[0]) if not e.is_empty() else ""


static func cn(d: Dish) -> String:
	var e := _entry(d)
	return str(e[1]) if not e.is_empty() else ""


static func recipe_path(d: Dish) -> String:
	var e := _entry(d)
	return str(e[2]) if not e.is_empty() else ""


## 有没有配方口径（仅资产的菜返回 false，订单能做、但解不出配料链）
static func has_recipe(d: Dish) -> bool:
	return recipe_path(d) != ""


static func recipe(d: Dish) -> KitRecipe:
	var path: String = recipe_path(d)
	if path == "":
		return null
	return load(path) as KitRecipe


## 解变体。仅资产的菜返回 null。
static func variant(d: Dish) -> KitRecipeVariant:
	var r: KitRecipe = recipe(d)
	if r == null:
		return null
	var e := _entry(d)
	var no: int = int(e[3])
	if no > 0:
		return r.variant_by_no(no)
	return r.variant_of(key(d))


## 字符串 → 枚举。未知返回 -1，调用方自己挡。
static func from_key(k: String) -> int:
	for i in ENTRIES.size():
		if str(ENTRIES[i][0]) == k:
			return i
	return -1
