# 胡闹厨房订单与配方手册

[44 关订单](#本体逐关订单) · [分阶段订单](#分阶段订单) · [34 道菜做法](#本体配方速查) · [DLC 与节庆](#扩展关卡) · [全版本图鉴](#全版本图鉴) · [厨具](#工序与厨具) · [资料说明](#资料说明)

查《胡闹厨房 2》本体时，先按关卡找菜名，再查做法和建议 ID。查其他版本或同类变体时，按菜类查图鉴。图鉴的 144 个变体包含本体订单，两组数量有重叠。

在仓库根目录用 `python3 scripts/doc.py docs/reference/recipes.md --row sushi_fish` 查配方，用 `python3 scripts/doc.py docs/reference/recipes.md 寿司` 查整类。

## 本体逐关订单

01～36 为主线，37～44 为凯文隐藏关（K = Kevin），不含序章、DLC 和节庆更新。**粗体**标出按表中顺序首次出现的菜。订单列只表示可出现的种类，出单顺序不固定。

| 编号 | 关卡 | 场景 | 订单 | 新增数 | 机制与解锁 |
| --- | --- | --- | --- | --- | --- |
| 01 | 1-1 | 城市路边摊 | **鱼刺身**、**虾刺身** | 2 | 教学关，只切鱼装盘 |
| 02 | 1-2 | 城市路边摊 | **鱼寿司** | 1 | 首次引入煮饭 |
| 03 | 1-3 | 城市路边摊 | 虾刺身、**黄瓜寿司** | 1 | 双人分工配合 |
| 04 | 1-4 | 城市路边摊 | 鱼寿司、黄瓜寿司 | 0 | 引入传送带 |
| 05 | 1-5 | 热气球 | **番茄意面** | 1 | 首次意面；双气球平台 |
| 06 | 1-6 | 寿司城（动态） | **生菜沙拉**、**生菜番茄沙拉**、**生菜番茄黄瓜沙拉**、鱼寿司、黄瓜寿司 | 3 | 动态关：气球坠毁+风暴火球 |
| 07 | 2-1 | 森林地面 | **薯条**、**炸鸡块**、**炸鸡块配薯条** | 3 | 首次炸物；引入炸锅 |
| 08 | 2-2 | 森林地面 | **牛肉意面**、**鱼虾意面** | 2 | — |
| 09 | 2-3 | 森林地面 | 牛肉意面、**蘑菇意面** | 1 | — |
| 10 | 2-4 | 树屋 | **牛肉卷饼**、**蘑菇卷饼** | 2 | 首次卷饼 |
| 11 | 2-5 | 树屋 | 牛肉卷饼、**鸡肉卷饼** | 1 | — |
| 12 | 2-6 | 树屋 | **牛肉汉堡**、**芝士牛肉汉堡** | 2 | 首次汉堡 |
| 13 | 3-1 | 嘉年华 | **芝士披萨** | 1 | 首次披萨；引入烤箱 |
| 14 | 3-2 | 嘉年华 | 牛肉汉堡、芝士牛肉汉堡、**生菜芝士牛肉汉堡** | 1 | — |
| 15 | 3-3 | 嘉年华 | 芝士披萨、**辣香肠披萨** | 1 | — |
| 16 | 3-4 | 嘉年华 | 牛肉汉堡、芝士牛肉汉堡、**生菜番茄牛肉汉堡**、生菜芝士牛肉汉堡 | 1 | — |
| 17 | 3-5 | 嘉年华 | 薯条、炸鸡块、炸鸡块配薯条 | 0 | — |
| 18 | 3-6 | 矿坑（动态） | 牛肉卷饼、鸡肉卷饼 | 0 | 动态关：矿坑被淹变急流 |
| 19 | 4-1 | 急流 | 鱼刺身、虾刺身、鱼寿司、黄瓜寿司 | 0 | 鱼黄瓜寿司待复核 |
| 20 | 4-2 | 急流 | 生菜沙拉、生菜番茄沙拉、薯条、炸鸡块、炸鸡块配薯条 | 0 | — |
| 21 | 4-3 | 矿坑 | 牛肉汉堡、芝士牛肉汉堡、生菜芝士牛肉汉堡 | 0 | — |
| 22 | 4-4 | 矿坑 | 薯条、炸鸡块、炸鸡块配薯条 | 0 | — |
| 23 | 4-5 | 矿坑 | 鱼刺身、鱼寿司、黄瓜寿司、**鱼黄瓜寿司** | 1 | — |
| 24 | 4-6 | 矿坑 | 牛肉卷饼、鸡肉卷饼、蘑菇卷饼 | 0 | — |
| 25 | 5-1 | 太空餐厅 | 鱼寿司、黄瓜寿司、鱼黄瓜寿司、牛肉汉堡 | 0 | — |
| 26 | 5-2 | 太空餐厅 | 牛肉汉堡、芝士牛肉汉堡、生菜番茄牛肉汉堡、生菜芝士牛肉汉堡 | 0 | — |
| 27 | 5-3 | 太空餐厅 | 牛肉卷饼、鸡肉卷饼、蘑菇卷饼 | 0 | — |
| 28 | 5-4 | 太空餐厅 | **原味煎饼**、**巧克力煎饼** | 2 | 首次煎饼；引入搅拌机 |
| 29 | 5-5 | 太空餐厅 | 番茄意面、牛肉意面、蘑菇意面 | 0 | — |
| 30 | 5-6 | 虫洞（动态） | 番茄意面、牛肉意面、蘑菇意面、鱼虾意面 | 0 | 动态关：虫洞传送 |
| 31 | 6-1 | 雪山堡垒 | **蜂蜜蛋糕**、**巧克力蛋糕**、**胡萝卜蛋糕** | 3 | 首次蛋糕 |
| 32 | 6-2 | 城堡 | 原味煎饼、巧克力煎饼、蜂蜜蛋糕、巧克力蛋糕、胡萝卜蛋糕 | 0 | — |
| 33 | 6-3 | 城堡 | 原味煎饼、巧克力煎饼、蜂蜜蛋糕、巧克力蛋糕 | 0 | — |
| 34 | 6-4 | 城堡 | 牛肉汉堡、芝士牛肉汉堡、生菜番茄牛肉汉堡、生菜芝士牛肉汉堡、芝士披萨、辣香肠披萨、**鸡肉披萨** | 1 | 芝士牛肉汉堡据订单卡补入 |
| 35 | 6-5 | 城堡 | 芝士牛肉汉堡、生菜芝士牛肉汉堡 | 0 | 普通牛肉汉堡待复核 |
| 36 | 6-6 | 最终厨房（动态） | [七轮共 23 种订单](#分阶段订单)，新增**蒸牛肉饺**、**蒸胡萝卜饺** | 2 | 终局大关；首次蒸饺 |
| 37 | K1 | The Peckening | **清蒸鱼**、蒸牛肉饺 | 1 | 隐藏关，1-3 达成 2 连击解锁 |
| 38 | K2 | The Peckening | 清蒸鱼、蒸牛肉饺、蒸胡萝卜饺、**蒸虾饺** | 1 | 2-2 达成连击解锁 |
| 39 | K3 | The Peckening | 清蒸鱼、蒸牛肉饺、蒸胡萝卜饺、蒸虾饺 | 0 | 2-4 得分解锁 |
| 40 | K4 | The Peckening | 清蒸鱼、蒸牛肉饺、蒸胡萝卜饺、蒸虾饺 | 0 | 3-1 得分解锁 |
| 41 | K5 | The Peckening | 清蒸鱼、蒸牛肉饺、蒸胡萝卜饺、蒸虾饺 | 0 | 4-3 连击解锁 |
| 42 | K6 | The Peckening | 清蒸鱼、蒸牛肉饺、蒸胡萝卜饺、蒸虾饺 | 0 | 4-5 得分解锁 |
| 43 | K7 | The Peckening | 清蒸鱼、蒸牛肉饺、蒸胡萝卜饺、蒸虾饺 | 0 | 5-5 连击解锁 |
| 44 | K8 | The Peckening | 清蒸鱼、蒸牛肉饺、蒸胡萝卜饺、蒸虾饺 | 0 | 6-4 连击解锁 |

**待复核** 后续需用实战画面确认 4-1 的鱼黄瓜寿司和 6-5 的普通牛肉汉堡。合集版索引与原版成就记录有出入，暂不计入这两关。

**6-4** 逐关表未列芝士牛肉汉堡。本页按实玩摘录中的订单卡记录计入。

## 分阶段订单

**1-6** 热气球阶段出三种沙拉。坠落后新增鱼寿司和黄瓜寿司，队列里的沙拉单可以保留。

**6-6** 按《全都好吃》的实拍记录分七轮。完成当前订单后推进，第 4 轮结束后切换场景。

| 轮次 | 订单 |
| --- | --- |
| 1 | 生菜番茄沙拉、生菜番茄黄瓜沙拉 |
| 2 | 鱼刺身、虾刺身、鱼寿司、黄瓜寿司 |
| 3 | 炸鸡块、炸鸡块配薯条、番茄意面、鱼虾意面 |
| 4 | 芝士牛肉汉堡、生菜番茄牛肉汉堡、生菜芝士牛肉汉堡 |
| 5 | 牛肉卷饼、蘑菇卷饼 |
| 6 | 芝士披萨、辣香肠披萨、蒸牛肉饺、蒸胡萝卜饺 |
| 7 | 巧克力蛋糕、胡萝卜蛋糕、原味煎饼、巧克力煎饼 |

### 各章新增数量

| 章节 | 新增配方数 | 占比 | 说明 |
| --- | --- | --- | --- |
| 世界1 | 8 | 23.53% | 寿司、沙拉、意面入门 |
| 世界2 | 11 | 32.35% | 炸物、卷饼、汉堡登场 |
| 世界3 | 4 | 11.76% | 披萨与套餐变体 |
| 世界4 | 1 | 2.94% | 混合复习，杯装寿司变体 |
| 世界5 | 2 | 5.88% | 煎饼与甜点线开启 |
| 世界6 | 6 | 17.65% | 蛋糕线与终局蒸饺 |
| Kevin关 | 2 | 5.88% | 蒸饺专属关，虾肉蒸饺首发 |
| 合计 | 34 | 100.00% | 应与成就「生活的调味品」34 道菜一致 |

## 本体配方速查

从食材箱或供料点取料。切配用砧板，煮用煮锅，煎炒用平底锅，炸用深炸炉，搅拌用搅拌机。各项独立加工可并行。每单最后将所列成品和配料装在同一只净盘上，送到出餐口。

按首次出现顺序排列。括号内保留逐关表的异名，末列对应图鉴变体编号。逐关表的 Fish pasta 简称为鱼肉意面，实玩摘录和图鉴均要求鱼、虾两种配料。

| 序 | 首次 | 菜名 | 英文名 | 建议 ID | 原料与加工 | 图鉴 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 1-1 | 鱼刺身（生鱼片） | Raw fish | `sashimi_fish` | 生鱼切片，保持生食状态 | [10](#刺身) |
| 2 | 1-1 | 虾刺身（生虾刺身） | Raw shrimp | `sashimi_prawn` | 生虾切好，不加热 | [11](#刺身) |
| 3 | 1-2 | 鱼寿司（鱼肉寿司） | fish sushi | `sushi_fish` | 生米煮熟，生鱼切片，加海苔 | [12](#寿司) |
| 4 | 1-3 | 黄瓜寿司 | cucumber sushi | `sushi_cucumber` | 生米煮熟，黄瓜切好，加海苔 | [13](#寿司) |
| 5 | 1-5 | 番茄意面 | Tomato pasta | `pasta_tomato` | 煮熟意面，番茄切好后炒熟 | [19](#意面) |
| 6 | 1-6 | 生菜沙拉 | salad | `salad_lettuce` | 切生菜 | [1](#沙拉) |
| 7 | 1-6 | 生菜番茄沙拉 | salad + tomato | `salad_tomato` | 生菜、番茄分别切好 | [2](#沙拉) |
| 8 | 1-6 | 生菜番茄黄瓜沙拉 | salad + tomato + cucumber | `salad_cucumber` | 生菜、番茄、黄瓜分别切好 | [3](#沙拉) |
| 9 | 2-1 | 薯条 | Fries | `fries` | 土豆切条后炸熟 | [35](#炸物) |
| 10 | 2-1 | 炸鸡块 | Nuggets | `fried_chicken` | 鸡肉切块后炸熟 | [37](#炸物) |
| 11 | 2-1 | 炸鸡块配薯条（炸鸡薯条） | Nuggets & fries | `fried_chicken_fries` | 鸡肉切块，土豆切条，分别炸熟 | [38](#炸物) |
| 12 | 2-2 | 鱼虾意面（鱼肉意面） | Fish pasta | `pasta_seafood` | 煮熟意面，鱼和虾分别切好、煎熟 | [22](#意面) |
| 13 | 2-2 | 牛肉意面 | Beef pasta | `pasta_beef` | 煮熟意面，牛肉切好后煎熟 | [20](#意面) |
| 14 | 2-3 | 蘑菇意面 | Mushroom pasta | `pasta_mushroom` | 煮熟意面，蘑菇切好后炒熟 | [21](#意面) |
| 15 | 2-4 | 牛肉卷饼 | Beef burrito | `burrito_beef` | 生米煮熟，牛肉切好煎熟，加玉米饼皮 | [32](#卷饼) |
| 16 | 2-4 | 蘑菇卷饼 | Mushroom burrito | `burrito_mushroom` | 生米煮熟，蘑菇切好炒熟，加玉米饼皮 | [34](#卷饼) |
| 17 | 2-5 | 鸡肉卷饼 | Chicken burrito | `burrito_chicken` | 生米煮熟，鸡肉切好煎熟，加玉米饼皮 | [33](#卷饼) |
| 18 | 2-6 | 牛肉汉堡（汉堡） | Burger | `burger_beef` | 牛肉切好煎成肉饼，夹入面包胚 | [27](#汉堡) |
| 19 | 2-6 | 芝士牛肉汉堡（芝士汉堡） | Cheeseburger | `burger_cheese` | 牛肉切好煎成肉饼，与切好的芝士夹入面包胚 | [28](#汉堡) |
| 20 | 3-1 | 芝士披萨（披萨） | Pizza | `pizza_cheese` | 面团在砧板上做成饼底，铺上切好的番茄、芝士，整份入烤箱 | [41](#披萨) |
| 21 | 3-2 | 生菜芝士牛肉汉堡（芝士汉堡加生菜） | Cheeseburger (+ salad) | `burger_lettuce_cheese` | 牛肉切好煎成肉饼，与切好的生菜、芝士夹入面包胚 | [29](#汉堡) |
| 22 | 3-3 | 辣香肠披萨（辣肠披萨） | Pizza (+ pepperoni) | `pizza_pepperoni` | 面团在砧板上做成饼底，铺上切好的番茄、芝士、辣香肠，整份入烤箱 | [42](#披萨) |
| 23 | 3-4 | 生菜番茄牛肉汉堡（汉堡加番茄生菜） | Burger (+ tomato + salad) | `burger_lettuce_tomato` | 牛肉切好煎成肉饼，与切好的生菜、番茄夹入面包胚 | [30](#汉堡) |
| 24 | 4-5 | 鱼黄瓜寿司（黄瓜鱼肉什锦寿司） | cucumber + fish sushi | `sushi_fish_cucumber` | 生米煮熟，生鱼和黄瓜分别切好，加海苔 | [14](#寿司) |
| 25 | 5-4 | 原味煎饼（薄煎饼） | Pancake | `pancake_plain` | 面粉、鸡蛋搅成面糊，煎熟 | [87](#煎饼) |
| 26 | 5-4 | 巧克力煎饼（巧克力薄煎饼） | Chocolate pancake | `pancake_chocolate` | 巧克力切好，与面粉、鸡蛋搅成面糊，煎熟 | [88](#煎饼) |
| 27 | 6-1 | 胡萝卜蛋糕 | Carrot cake | `cake_carrot` | 蜂蜜块、胡萝卜分别切好，与面粉、鸡蛋搅成面糊，入烤箱烤熟 | [93](#蛋糕) |
| 28 | 6-1 | 巧克力蛋糕 | Chocolate cake | `cake_chocolate` | 蜂蜜块、巧克力分别切好，与面粉、鸡蛋搅成面糊，入烤箱烤熟 | [94](#蛋糕) |
| 29 | 6-1 | 蜂蜜蛋糕 | Honey cake | `cake_honey` | 蜂蜜块切好，与面粉、鸡蛋搅成面糊，入烤箱烤熟 | [92](#蛋糕) |
| 30 | 6-4 | 鸡肉披萨 | Pizza (+ chicken) | `pizza_chicken` | 面团在砧板上做成饼底，铺上切好的番茄、芝士、生鸡肉，整份入烤箱 | [43](#披萨) |
| 31 | 6-6 | 蒸牛肉饺（牛肉蒸饺） | Beef raviolis | `dumpling_beef` | 牛肉切好，与面粉搅拌成饺料，入蒸笼蒸熟 | [24](#蒸菜) |
| 32 | 6-6 | 蒸胡萝卜饺（胡萝卜蒸饺） | Carrot raviolis | `dumpling_carrot` | 胡萝卜切好，与面粉搅拌成饺料，入蒸笼蒸熟 | [25](#蒸菜) |
| 33 | K1 | 清蒸鱼 | Steamed fish | `steamed_fish` | 鱼切好后直接入蒸笼蒸熟 | [23](#蒸菜) |
| 34 | K2 | 蒸虾饺（虾肉蒸饺） | Shrimp raviolis | `dumpling_prawn` | 虾切好，与面粉搅拌成饺料，入蒸笼蒸熟 | [26](#蒸菜) |

逐关表把煎饼和蛋糕统称为甜点，其余菜类沿用图鉴分类。

### WeCook 配置建议

- 表中 ID 仅供参考。关卡按阶段引用配方 ID，配方记录食材及所需加工状态。
- 切鱼得到生鱼片，装盘后才匹配鱼刺身。蒸熟后只能匹配熟鱼要求。
- 鱼虾意面和炸鸡块配薯条在装盘时组合。煎饼和蛋糕要先混合面糊再加热。
- 洗盘是共用流程。需要洗盘时，从返还点取脏盘，送到洗槽洗净后再装盘。

当前关卡配置见[接入指南](../level_integration.md)。

## 扩展关卡

共 95 条。菜品级有逐关记录，菜类级只确认类别，待核对表示具体分配仍需实测。新增沿用各扩展包的记录。

### Surf 'n' Turf

| 序 | 关卡 | 场景 | 配方 | 新增 | 精度 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 1-1 | 海滩 | Smoothies（1 种） | Smoothies | 菜品级 | 奶昔首发：香蕉/草莓/西瓜三选一 |
| 2 | 1-2 | 海滩 | Smoothies（5 种） | — | 菜品级 | 食材箱与砧板每隔约 35 秒沉浮换位 |
| 3 | 1-3 | 度假村 | Burgers | Burgers | 菜品级 | 引入水枪洗盘/灭火 |
| 4 | 1-4 | 度假村 | Smoothies | — | 菜品级 | — |
| 5 | 2-1 | 度假村 | Kebabs | Kebabs | 菜品级 | 肉串首发：鸡肉番茄/鸡肉番茄牛肉等 |
| 6 | 2-2 | 漂流河 | Kebabs | — | 菜品级 | 动态关：平台顺流漂移 |
| 7 | 2-3 | 度假村 | Burgers | — | 菜品级 | 引入环形传送带，会周期变向 |
| 8 | 2-4 | 度假村 | Cake | Cake | 菜品级 | — |
| 9 | 3-1 | 马戏团 | Kebabs | — | 菜品级 | — |
| 10 | 3-2 | 马戏团 | Smoothies + Kebabs | — | 菜品级 | 双配方关 |
| 11 | 3-3 | 马戏团 | Pancakes | Pancakes | 菜品级 | — |
| 12 | 3-4 | 海滩（动态） | Smoothies + Kebabs | — | 菜品级 | 厨房被海浪冲刷三次，布局变化 |
| 13 | Kevin 1 | The Peckening | Dumplings / Fish | — | 菜类级 | 隐藏关，蒸饺类 |

### Campfire Cook Off

| 序 | 关卡 | 场景 | 配方 | 新增 | 精度 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| 14 | 1-1 | 森林地面 | Smores | Smores | 菜品级 | 烤棉花糖饼干首发 |
| 15 | 1-2 | 森林地面 | Smores（加香蕉/巧克力） | — | 菜品级 | 引入营火，火力随时间衰减 |
| 16 | 1-3 | 树顶 | Pizza | Pizza | 菜品级 | 引入背包运输 |
| 17 | 1-4 | 树顶 | Pancakes | Pancakes | 菜品级 | 巧克力与蓝莓煎饼 |
| 18 | 2-1 | 营地 | Cooked Breakfast | Cooked Breakfast | 菜品级 | 英式早餐首发 |
| 19 | 2-2 | 营地 | Cooked Breakfast | — | 菜品级 | 背包机制 |
| 20 | 2-3 | 营地 | Smores | — | 菜品级 | 香蕉/草莓/巧克力组合 |
| 21 | 2-4 | 营地 | Cooked Breakfast | — | 菜品级 | — |
| 22 | 3-1 | 树顶 | Pancakes + Cake | Cake | 菜品级 | — |
| 23 | 3-2 | 树顶 | Pizza | — | 菜品级 | 鸡肉/辣肠/橄榄披萨 |
| 24 | 3-3 | 营地 | Smores | — | 菜品级 | — |
| 25 | 3-4 | 树顶（动态） | Cooked Breakfast | — | 菜品级 | 厨房漂流两次，布局与厨具变化 |
| 26 | Kevin 1 | The Peckening | Dumplings | — | 菜类级 | 隐藏关 |
| 27 | Kevin 2 | The Peckening | Dumplings + Fish | — | 菜类级 | 隐藏关 |
| 28 | Kevin 3 | The Peckening | Dumplings | — | 菜类级 | 隐藏关 |

### Night of the Hangry Horde

| 序 | 关卡 | 场景 | 配方 | 新增 | 精度 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| 29 | 1-1 | 恐怖庭院 | Soup / Roasted / Fruit Pie | Soup、Roasted、Fruit Pie | 待核对 | DLC 新增三大菜类：汤、烤肉、水果派 |
| 30 | 1-2 | 恐怖庭院 | Soup / Roasted | — | 待核对 | 敌群关：僵尸面包来袭 |
| 31 | 1-3 | 城堡地宫 | Fruit Pie / Soup | — | 待核对 | 引入闸刀 |
| 32 | Horde 1 | 地宫 | Soup / Roasted | — | 待核对 | 狂潮模式第 1 波 |
| 33 | Horde 2 | 地宫 | Roasted / Fruit Pie | — | 待核对 | 狂潮模式 |
| 34 | Horde 3 | 地宫 | Soup / Roasted | — | 待核对 | 狂潮模式 |
| 35 | 2-1 | 庭院 | Roasted | — | 待核对 | 引入蒸汽炉，需加煤 |
| 36 | 2-2 | 庭院 | Soup | — | 待核对 | — |
| 37 | 2-3 | 城垛 | Fruit Pie | — | 待核对 | — |
| 38 | Horde 4 | 地宫 | Soup / Roasted | — | 待核对 | 引入解锁门 |
| 39 | Horde 5 | 地宫 | Fruit Pie / Soup | — | 待核对 | 狂潮模式 |
| 40 | Horde 6 | 地宫 | Roasted | — | 待核对 | 狂潮模式 |
| 41 | 3-1 | 地宫 | Fruit Pie | — | 待核对 | — |
| 42 | 3-2 | 地宫 | Soup / Roasted | — | 待核对 | — |
| 43 | 3-3 | 地宫 | Fruit Pie / Soup | — | 待核对 | — |
| 44 | Horde 7 | 地宫 | Roasted / Fruit Pie | — | 待核对 | 狂潮模式 |
| 45 | Horde 8 | 地宫 | Soup / Roasted | — | 待核对 | 狂潮模式终局 |
| 46 | Kevin 1 | The Peckening | Dumplings | — | 菜类级 | 隐藏关 |
| 47 | Kevin 2 | The Peckening | Dumplings / Fish | — | 菜类级 | 隐藏关 |
| 48 | Kevin 3 | The Peckening | Dumplings | — | 菜类级 | 隐藏关 |

### Carnival of Chaos

| 序 | 关卡 | 场景 | 配方 | 新增 | 精度 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| 49 | 1-1 | 马戏大帐篷 | Meal Deals（汉堡+炸物） | Meal Deals | 菜品级 | 套餐首发；引入大炮 |
| 50 | 1-2 | 马戏大帐篷 | Cheese Pizza | Cheese Pizza | 菜品级 | — |
| 51 | 1-3 | 马戏大帐篷 | Hamburgers + Chicken Patties + Fried Food | — | 菜品级 | — |
| 52 | 1-4 | 嘉年华 | Hot Dogs + Condiments | Hot Dogs | 菜品级 | 热狗首发；引入酱汁机 |
| 53 | 2-1 | 嘉年华 | Donuts（Cherry） | Donuts | 菜品级 | 甜甜圈首发 |
| 54 | 2-2 | 嘉年华 | Hamburgers + Fried Food + Drink | — | 菜品级 | 引入饮料机 |
| 55 | 2-3 | 嘉年华 | Tacos | Tacos | 菜品级 | 墨西哥塔可 |
| 56 | 2-4 | 嘉年华 | Hot Dogs | — | 菜品级 | — |
| 57 | 3-1 | 马戏大帐篷 | Chocolate/Honey/Cherry Donuts | — | 菜品级 | — |
| 58 | 3-2 | 马戏大帐篷 | Chicken Patty + Fried Food + Drink | — | 菜品级 | — |
| 59 | 3-3 | 马戏大帐篷 | Steamed Food（牛/胡萝卜/虾） | — | 菜品级 | 蒸饺类 |
| 60 | 3-4 | 马戏大帐篷 | Hot Dogs + Donuts | — | 菜品级 | 综合关 |
| 61 | Kevin 1 | The Peckening | Steamed Food | — | 菜类级 | 隐藏关 |
| 62 | Kevin 2 | The Peckening | Steamed Food | — | 菜类级 | 隐藏关 |
| 63 | Kevin 3 | The Peckening | Steamed Food | — | 菜类级 | 隐藏关 |

### Kevin's Christmas Cracker

| 序 | 关卡 | 场景 | 配方 | 新增 | 精度 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| 64 | 1-1 | 圣诞小屋 | Hot Chocolate / Pancakes / Roast Dinners | Hot Chocolate、Roast Dinners | 菜类级 | 节庆菜类首发：热巧克力、烤肉晚宴 |
| 65 | 1-2 | 圣诞小屋 | Hot Chocolate / Pancakes / Roast Dinners | — | 菜类级 | — |
| 66 | 1-3 | 圣诞小屋 | Hot Chocolate / Pancakes / Roast Dinners | — | 菜类级 | — |
| 67 | 1-4 | 圣诞小屋 | Hot Chocolate / Pancakes / Roast Dinners | — | 菜类级 | — |
| 68 | 1-5 | 圣诞小屋 | Hot Chocolate / Pancakes / Roast Dinners | — | 菜类级 | — |

### Chinese New Year

| 序 | 关卡 | 场景 | 配方 | 新增 | 精度 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| 69 | 1-1 | 春节厨房 | Hot Pot / Fruit Platter / Dumplings | Hot Pot、Fruit Platter | 菜类级 | 节庆菜类首发：火锅、水果拼盘；含蒸饺 |
| 70 | 1-2 | 春节厨房 | Hot Pot / Fruit Platter / Dumplings | — | 菜类级 | — |
| 71 | 1-3 | 春节厨房 | Hot Pot / Fruit Platter / Dumplings | — | 菜类级 | — |
| 72 | 1-4 | 春节厨房 | Hot Pot / Fruit Platter / Dumplings | — | 菜类级 | — |
| 73 | 1-5 | 春节厨房 | Hot Pot / Fruit Platter / Dumplings | — | 菜类级 | — |
| 74 | 1-6 | 春节厨房 | Hot Pot / Fruit Platter / Dumplings | — | 菜类级 | — |
| 75 | 1-7 | 春节厨房 | Hot Pot / Fruit Platter / Dumplings | — | 菜类级 | — |

### Winter Wonderland

| 序 | 关卡 | 场景 | 配方 | 新增 | 精度 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| 76 | 1-1 | 冬日仙境 | Hot Chocolate / Pancakes / Roast Dinners / Christmas Puddings / Mince Pies | Christmas Puddings、Mince Pies | 菜类级 | 官方列出 5 大新食谱；含 Horde 关 |
| 77 | 1-2 | 冬日仙境 | Hot Chocolate / Pancakes / Roast Dinners / Christmas Puddings / Mince Pies | — | 菜类级 | — |
| 78 | 1-3 | 冬日仙境 | Hot Chocolate / Pancakes / Roast Dinners / Christmas Puddings / Mince Pies | — | 菜类级 | — |
| 79 | 1-4 | 冬日仙境 | Hot Chocolate / Pancakes / Roast Dinners / Christmas Puddings / Mince Pies | — | 菜类级 | — |
| 80 | 1-5 | 冬日仙境 | Hot Chocolate / Pancakes / Roast Dinners / Christmas Puddings / Mince Pies | — | 菜类级 | — |

### Spring Festival

| 序 | 关卡 | 场景 | 配方 | 新增 | 精度 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| 81 | 1-1 | 春日厨房 | Dumplings / Sashimi / Hot Chocolate | — | 菜类级 | 含刺身与蒸饺；具体变体待核对 |
| 82 | 1-2 | 春日厨房 | Dumplings / Sashimi / Hot Chocolate | — | 菜类级 | — |
| 83 | 1-3 | 春日厨房 | Dumplings / Sashimi / Hot Chocolate | — | 菜类级 | — |
| 84 | 1-4 | 春日厨房 | Dumplings / Sashimi / Hot Chocolate | — | 菜类级 | — |
| 85 | 1-5 | 春日厨房 | Dumplings / Sashimi / Hot Chocolate | — | 菜类级 | — |

### Sun's Out, Buns Out

| 序 | 关卡 | 场景 | 配方 | 新增 | 精度 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| 86 | 1-1 | 夏日嘉年华 | Summer Salad / Ice Cream Floats / Burgers | Summer Salad、Ice Cream Floats | 菜类级 | 引入烟花干扰机制 |
| 87 | 1-2 | 夏日嘉年华 | Summer Salad / Ice Cream Floats / Burgers | — | 菜类级 | — |
| 88 | 1-3 | 夏日嘉年华 | Summer Salad / Ice Cream Floats / Burgers | — | 菜类级 | — |
| 89 | 1-4 | 夏日嘉年华 | Summer Salad / Ice Cream Floats / Burgers | — | 菜类级 | — |
| 90 | 1-5 | 夏日嘉年华 | Summer Salad / Ice Cream Floats / Burgers | — | 菜类级 | — |

### Moon Harvest

| 序 | 关卡 | 场景 | 配方 | 新增 | 精度 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| 91 | 1-1 | 中秋厨房 | Mooncakes / Sashimi | Mooncakes | 菜类级 | 月饼首发；具体变体待核对 |
| 92 | 1-2 | 中秋厨房 | Mooncakes / Sashimi | — | 菜类级 | — |
| 93 | 1-3 | 中秋厨房 | Mooncakes / Sashimi | — | 菜类级 | — |
| 94 | 1-4 | 中秋厨房 | Mooncakes / Sashimi | — | 菜类级 | — |
| 95 | 1-5 | 中秋厨房 | Mooncakes / Sashimi | — | 菜类级 | — |

## 全版本图鉴

OC1、OC2 分别指一代和二代，AYCE 指《全都好吃》。版本分组按菜类统计，部分变体在后续扩展包才加入。各类的来源、首次出现、厨具、容器和置信度由该类全部变体共用。具体订单以变体行和本体做法为准。

| 版本分组 | 配方类数 | 具体变体数 | 占比 | 说明 |
| --- | --- | --- | --- | --- |
| OC2本体 | 11 | 51 | 35.42% | 刺身、寿司、意面、炸物、卷饼、汉堡、披萨、煎饼、蛋糕 |
| OC2 DLC | 16 | 80 | 55.56% | Surf 'n' Turf、Campfire、Hangry Horde、Carnival 与节庆更新 |
| OC1 / AYCE | 5 | 13 | 9.03% | 炖菜、火鸡大餐、咖喱、茶 |
| 合计 | 32 | 144 | 100.00% | 32 类配方 / 144 个具体变体 |

### OC2本体

[沙拉](#沙拉) · [刺身](#刺身) · [寿司](#寿司) · [意面](#意面) · [蒸菜](#蒸菜) · [汉堡](#汉堡) · [卷饼](#卷饼) · [炸物](#炸物) · [披萨](#披萨) · [煎饼](#煎饼) · [蛋糕](#蛋糕)

#### 沙拉

第1类 · **Salad** · 9 种 · OC2本体 · 首见 教程 / 1-6 · P0 核心 · 置信度高

- 必需食材为生菜 Lettuce。可选食材为番茄 Tomato、黄瓜 Cucumber、玉米 Corn、洋葱 Onion。
- 切 → 装盘。厨具为砧板、盘子，用盘子出餐。
- OC1 教学关卡已出现，OC2 正式关卡 1-6 首发

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 1 | 生菜沙拉 | Lettuce Salad | 生菜（切） | — |
| 2 | 生菜番茄沙拉 | Lettuce and Tomato Salad | 生菜（切）+ 番茄（切） | — |
| 3 | 生菜番茄黄瓜沙拉 | Lettuce, Tomato and Cucumber Salad | 生菜 + 番茄 + 黄瓜（均切） | — |
| 4 | 生菜玉米洋葱沙拉 | Lettuce, Corn and Onion Salad | 生菜 + 玉米 + 洋葱（均切） | 图鉴收录，关卡未逐一核实 |
| 5 | 生菜黄瓜洋葱沙拉 | Lettuce, Cucumber and Onion Salad | 生菜 + 黄瓜 + 洋葱（均切） | 图鉴收录 |
| 6 | 生菜番茄洋葱沙拉 | Lettuce, Tomato and Onion Salad | 生菜 + 番茄 + 洋葱（均切） | 图鉴收录 |
| 7 | 番茄玉米洋葱沙拉 | Tomato, Corn and Onion Salad | 番茄 + 玉米 + 洋葱（均切） | 图鉴收录 |
| 8 | 番茄黄瓜洋葱沙拉 | Tomato, Cucumber and Onion Salad | 番茄 + 黄瓜 + 洋葱（均切） | 图鉴收录 |
| 9 | 生菜番茄黄瓜洋葱沙拉 | Lettuce, Tomato, Cucumber and Onion Salad | 生菜 + 番茄 + 黄瓜 + 洋葱（均切） | 图鉴收录 |

#### 刺身

第2类 · **Sashimi** · 2 种 · OC2本体 · 首见 1-1 · P0 核心 · 置信度高

- 必需食材为鱼 Fish 或 虾 Shrimp。无可选食材。
- 切 → 装盘。厨具为砧板、盘子，用盘子出餐。
- 全游戏最简单的配方

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 10 | 鱼肉刺身 | Fish Sashimi | 鱼肉（切） | 成就名 Raw fish |
| 11 | 虾肉刺身 | Shrimp Sashimi | 虾肉（切） | 成就名 Raw shrimp |

#### 寿司

第3类 · **Sushi** · 4 种 · OC2本体 · 首见 1-2 · P0 核心 · 置信度高

- 必需食材为大米 Rice、海苔 Nori、鱼和/或黄瓜。可选食材为虾 Prawn。
- 煮饭 + 切馅 → 装盘。厨具为汤锅、砧板、盘子，用盘子出餐。
- 饭可直接扔进锅；盘子可先装海苔和馅料

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 12 | 鱼肉寿司 | Fish Sushi | 海苔 + 米饭（煮）+ 鱼肉（切） | — |
| 13 | 黄瓜寿司 | Cucumber Sushi | 海苔 + 米饭（煮）+ 黄瓜（切） | — |
| 14 | 黄瓜鱼肉什锦寿司 | Fish and Cucumber Sushi | 海苔 + 米饭（煮）+ 黄瓜（切）+ 鱼肉（切） | — |
| 15 | 虾肉寿司 | Prawn Sushi | 海苔 + 米饭（煮）+ 虾肉（切） | 图鉴收录 |

#### 意面

第5类 · **Pasta** · 4 种 · OC2本体 · 首见 1-5 · P0 核心 · 置信度高

- 必需食材为意面 Pasta。可选食材为番茄、牛肉、蘑菇、鱼+虾。
- 煮面 → 切配料 → 煎 → 装盘。厨具为汤锅、砧板、平底锅，用盘子出餐。
- 拿着盘子接面和配料效率最高

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 19 | 番茄意面 | Tomato Pasta | 意面（煮）+ 番茄（切、煎） | — |
| 20 | 牛肉意面 | Beef Pasta | 意面（煮）+ 牛肉（切、煎） | — |
| 21 | 蘑菇意面 | Mushroom Pasta | 意面（煮）+ 蘑菇（切、煎） | — |
| 22 | 鱼肉虾肉意面 | Fish and Prawn Pasta | 意面（煮）+ 鱼肉 + 虾肉（切、煎） | — |

#### 蒸菜

第6类 · **Steamed Food** · 4 种 · OC2本体（Kevin关） · 首见 Kevin 1 · P0 核心 · 置信度高

- 必需食材为面粉 Flour + 牛肉/虾/胡萝卜，或单用鱼。无可选食材。
- 切 → 搅拌 → 蒸 → 装盘。厨具为搅拌机、竹蒸笼、盘子，用盘子出餐。
- 鱼单独切后直接蒸，不用搅拌

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 23 | 清蒸鱼 | Steamed Fish | 鱼肉（切）→ 蒸 | — |
| 24 | 牛肉蒸饺 | Beef Dumplings | 面粉 + 牛肉（切、搅）→ 蒸 | — |
| 25 | 胡萝卜蒸饺 | Carrot Dumplings | 面粉 + 胡萝卜（切、搅）→ 蒸 | — |
| 26 | 虾肉蒸饺 | Shrimp Dumplings | 面粉 + 虾肉（切、搅）→ 蒸 | — |

#### 汉堡

第7类 · **Burger** · 5 种 · OC2本体 · 首见 2-6 · P0 核心 · 置信度高

- 必需食材为汉堡面包 Bun + 牛肉饼 Beef。可选食材为奶酪、生菜、番茄；鸡肉可替肉饼。
- 切 → 煎肉饼 → 组装。厨具为砧板、平底锅，用手拿/盘子出餐。
- 面包可直接堆叠食材，不必占盘子

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 27 | 基础汉堡 | Basic Burger | 汉堡面包 + 牛肉饼（切、煎） | — |
| 28 | 芝士汉堡 | Cheeseburger | 汉堡面包 + 牛肉饼（煎）+ 奶酪（切） | — |
| 29 | 芝士生菜汉堡 | Cheeseburger with Lettuce | 汉堡面包 + 牛肉饼（煎）+ 奶酪 + 生菜（切） | — |
| 30 | 全套汉堡 | Complete Burger | 汉堡面包 + 牛肉饼（煎）+ 番茄 + 生菜（切） | — |
| 31 | 双层菠萝肉饼汉堡 | Double Patty with Pineapple Burger | 双肉饼（煎）+ 菠萝（切）+ 面包 | 图鉴收录 |

#### 卷饼

第8类 · **Burrito** · 3 种 · OC2本体 · 首见 2-4 · P0 核心 · 置信度高

- 必需食材为米饭 Rice + 墨西哥薄饼 Tortilla。可选食材为牛肉、鸡肉、蘑菇。
- 煮饭 → 切 → 煎 → 组装。厨具为汤锅、砧板、平底锅，用手拿/盘子出餐。
- 薄饼可直接放在桌面堆叠；蘑菇卷饼仅 OC2

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 32 | 牛肉卷饼 | Beef Burrito | 薄饼 + 米饭（煮）+ 牛肉（切、煎） | — |
| 33 | 鸡肉卷饼 | Chicken Burrito | 薄饼 + 米饭（煮）+ 鸡肉（切、煎） | — |
| 34 | 蘑菇卷饼 | Mushroom Burrito | 薄饼 + 米饭（煮）+ 蘑菇（切、煎） | — |

#### 炸物

第9类 · **Fast Food** · 6 种 · OC2本体 · 首见 2-1 · P0 核心 · 置信度高

- 必需食材为土豆/鱼/鸡肉。可选食材为可双拼（薯条+炸物）。
- 切 → 油炸 → 装盘。厨具为砧板、炸锅，用盘子出餐。
- 拿着盘子到炸锅接出锅食物

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 35 | 薯条 | Fries | 土豆（切、炸） | — |
| 36 | 炸鱼 | Fried Fish | 鱼肉（切、炸） | — |
| 37 | 炸鸡 | Fried Chicken | 鸡肉（切、炸） | — |
| 38 | 炸鸡薯条 | Fried Chicken with Fries | 鸡肉（切、炸）+ 土豆（切、炸） | — |
| 39 | 炸鱼薯条 | Fish and Chips | 鱼肉（切、炸）+ 土豆（切、炸） | — |
| 40 | 洋葱圈 | Onion Rings | 洋葱（切、炸） | OC1 / 图鉴收录 |

#### 披萨

第10类 · **Pizza** · 5 种 · OC2本体 · 首见 3-1 · P0 核心 · 置信度高

- 必需食材为面团 Dough + 番茄酱 + 奶酪。可选食材为辣肠/香肠、鸡肉、蘑菇、橄榄。
- 切 → 铺料 → 烤 → 装盘。厨具为砧板、烤箱，用盘子出餐。
- 未烤披萨不要放盘子，会与成品混淆

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 41 | 基础披萨 | Margherita Pizza | 面团 + 番茄酱 + 奶酪（均切，烤） | — |
| 42 | 辣肠披萨 | Pepperoni Pizza | 面团 + 番茄酱 + 奶酪 + 辣肠（均切，烤） | — |
| 43 | 鸡肉披萨 | Chicken Pizza | 面团 + 番茄酱 + 奶酪 + 鸡肉（均切，烤） | — |
| 44 | 蘑菇披萨 | Mushroom Pizza | 面团 + 番茄酱 + 奶酪 + 蘑菇（均切，烤） | — |
| 45 | 橄榄披萨 | Olive Pizza | 面团 + 番茄酱 + 奶酪 + 橄榄（均切，烤） | Campfire Cook Off 加入 |

#### 煎饼

第17类 · **Pancake** · 5 种 · OC2本体 · 首见 5-4 · P0 核心 · 置信度高

- 必需食材为面粉 Flour + 鸡蛋 Egg。可选食材为巧克力、蓝莓、草莓、蜂蜜。
- 切 → 搅拌 → 煎。厨具为搅拌机、平底锅，用盘子出餐。
- 巧克力煎饼本体有；草莓来自 SnT，蓝莓来自 Campfire

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 87 | 薄煎饼 | Pancake | 面粉 + 鸡蛋（搅）→ 煎 | — |
| 88 | 巧克力薄煎饼 | Chocolate Pancake | 面粉 + 鸡蛋 + 巧克力（切、搅）→ 煎 | — |
| 89 | 蜂蜜薄煎饼 | Honey Pancake | 面粉 + 鸡蛋 + 蜂蜜（搅）→ 煎 | 图鉴收录 |
| 90 | 草莓薄煎饼 | Strawberry Pancake | 面粉 + 鸡蛋 + 草莓（切、搅）→ 煎 | Surf 'n' Turf 加入 |
| 91 | 蓝莓薄煎饼 | Blueberry Pancake | 面粉 + 鸡蛋 + 蓝莓（切、搅）→ 煎 | Campfire Cook Off 加入 |

#### 蛋糕

第18类 · **Cake** · 4 种 · OC2本体 · 首见 6-1 · P0 核心 · 置信度高

- 必需食材为面粉 + 鸡蛋 + 蜂蜜。可选食材为胡萝卜、巧克力。
- 切 → 搅拌 → 烤 → 装盘。厨具为搅拌机、烤箱，用盘子出餐。
- 烤的时候连搅拌碗一起入炉，出餐后记得取出碗

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 92 | 蜂蜜蛋糕 | Honey Cake | 面粉 + 鸡蛋 + 蜂蜜（切、搅）→ 烤 | — |
| 93 | 胡萝卜蛋糕 | Carrot Cake | 面粉 + 鸡蛋 + 蜂蜜 + 胡萝卜（切、搅）→ 烤 | — |
| 94 | 巧克力蛋糕 | Chocolate Cake | 面粉 + 鸡蛋 + 蜂蜜 + 巧克力（切、搅）→ 烤 | — |
| 95 | 樱桃蛋糕 | Cherry Cake | 面粉 + 鸡蛋 + 蜂蜜 + 樱桃（切、搅）→ 烤 | 图鉴收录 |

### OC2 DLC

[烤串](#烤串) · [火锅](#火锅) · [烤肉大餐](#烤肉大餐) · [英式早餐](#英式早餐) · [套餐拼盘](#套餐拼盘) · [热狗](#热狗) · [水果拼盘](#水果拼盘) · [烤棉花糖饼干](#烤棉花糖饼干) · [甜甜圈](#甜甜圈) · [奶昔](#奶昔) · [热巧克力](#热巧克力) · [冰淇淋苏打](#冰淇淋苏打) · [圣诞甜点](#圣诞甜点) · [月饼](#月饼) · [夏日沙拉](#夏日沙拉) · [水果派](#水果派)

#### 烤串

第11类 · **Kebab** · 5 种 · Surf 'n' Turf · 首见 Surf 'n' Turf 2-1 · P1 重要 · 置信度高

- 必需食材为从牛肉/鸡肉/蘑菇/菠萝/番茄中任选 3 种。无可选食材。
- 切 → 串签 → 烤。厨具为砧板、烤架、鼓风机，用盘子出餐。
- 烤架需鼓风机加炭

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 46 | 菠萝蘑菇番茄串 | Pineapple, Mushroom and Tomato Kebab | 菠萝 + 蘑菇 + 番茄（切、串、烤） | — |
| 47 | 菠萝蘑菇牛肉串 | Pineapple, Mushroom and Beef Kebab | 菠萝 + 蘑菇 + 牛肉（切、串、烤） | — |
| 48 | 番茄鸡肉牛肉串 | Tomato, Chicken and Beef Kebab | 番茄 + 鸡肉 + 牛肉（切、串、烤） | — |
| 49 | 番茄鸡肉串 | Tomato and Chicken Kebab | 番茄 + 鸡肉（切、串、烤） | — |
| 50 | 牛肉蘑菇番茄串 | Beef, Mushroom and Tomato Kebab | 牛肉 + 蘑菇 + 番茄（切、串、烤） | 规则：任选三种配料 |

#### 火锅

第12类 · **Hot Pot** · 4 种 · Chinese New Year · 首见 Chinese New Year 1-2 · P1 重要 · 置信度高

- 必需食材为面条 Noodles + 小白菜 Bok Choy。可选食材为牛肉、虾。
- 切 → 下锅煮 → 装碗。厨具为砧板、锅(Wok)，用碗出餐。
- 节日免费更新新增

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 51 | 基础火锅 | Basic Hot Pot | 面条 + 小白菜（切、煮） | — |
| 52 | 牛肉火锅 | Beef Hot Pot | 面条 + 小白菜 + 牛肉（切、煮） | — |
| 53 | 虾肉火锅 | Shrimp Hot Pot | 面条 + 小白菜 + 虾（切、煮） | — |
| 54 | 什锦火锅 | Mixed Hot Pot | 面条 + 小白菜 + 牛肉 + 虾（切、煮） | — |

#### 烤肉大餐

第13类 · **Roast Dinner** · 4 种 · Hangry Horde · 首见 Hangry Horde 1-2 · P1 重要 · 置信度高

- 必需食材为土豆 + 胡萝卜 + 鸡肉或牛肉。可选食材为西兰花 Broccoli。
- 切菜 → 入烤盘 → 烤 → 装盘。厨具为砧板、烤箱、烤盘、熔炉，用盘子出餐。
- 肉类不用切；熔炉需加煤加速

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 55 | 烤鸡配土豆胡萝卜 | Roasted Chicken with Potato and Carrot | 鸡肉 + 土豆（切）+ 胡萝卜（切）→ 烤 | — |
| 56 | 烤牛肉配土豆胡萝卜 | Roasted Pork with Potato and Carrot | 牛肉 + 土豆（切）+ 胡萝卜（切）→ 烤 | — |
| 57 | 烤鸡加西兰花 | Roasted Chicken with Potato, Carrot and Broccoli | 鸡肉 + 土豆 + 胡萝卜 + 西兰花（切）→ 烤 | — |
| 58 | 烤牛肉加西兰花 | Roasted Pork with Potato, Carrot and Broccoli | 牛肉 + 土豆 + 胡萝卜 + 西兰花（切）→ 烤 | — |

#### 英式早餐

第14类 · **Cooked Breakfast** · 5 种 · Campfire Cook Off · 首见 Campfire 2-1 · P1 重要 · 置信度高

- 必需食材为培根/香肠/豆子/鸡蛋 组合。无可选食材。
- 切 → 四格锅煎。厨具为砧板、四格平底锅，用盘子出餐。
- 专用四格锅同时煎多种配料

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 59 | 培根鸡蛋早餐 | Bacon and Egg Breakfast | 培根（切、煎）+ 鸡蛋（煎） | — |
| 60 | 豆子香肠早餐 | Beans and Sausage Breakfast | 香肠（切、煎）+ 豆子（煎） | — |
| 61 | 培根鸡蛋香肠早餐 | Bacon, Egg and Sausage Breakfast | 培根 + 香肠（切、煎）+ 鸡蛋 + 豆子（煎） | — |
| 62 | 豆子鸡蛋香肠早餐 | Beans, Egg and Sausage Breakfast | 香肠（切、煎）+ 豆子 + 鸡蛋（煎） | — |
| 63 | 全套早餐 | Complete Breakfast | 培根 + 香肠（切、煎）+ 豆子 + 鸡蛋（煎） | — |

#### 套餐拼盘

第15类 · **Meal Deal** · 16 种 · Carnival of Chaos · 首见 Carnival 1-1 · P1 重要 · 置信度高

- 必需食材为汉堡面包 + 牛肉饼/鸡肉饼。可选食材为奶酪、土豆、洋葱、汽水。
- 切 → 煎/炸 → 装托盘。厨具为砧板、平底锅、炸锅、饮料机，用托盘出餐。
- 所有套餐都含一个汉堡

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 64 | 汉堡薯条 | Burger with Fries | 汉堡（牛肉饼）+ 薯条 | — |
| 65 | 汉堡洋葱 | Burger with Onion | 汉堡（牛肉饼）+ 洋葱圈 | — |
| 66 | 芝士汉堡薯条 | Burger with Cheese and Fries | 芝士汉堡 + 薯条 | — |
| 67 | 芝士汉堡洋葱 | Burger with Cheese and Onion | 芝士汉堡 + 洋葱圈 | — |
| 68 | 汉堡红汽水 | Burger with Red Soda | 汉堡（牛肉饼）+ 红汽水 | — |
| 69 | 汉堡洋葱红汽水 | Burger with Onion and Red Soda | 汉堡 + 洋葱圈 + 红汽水 | — |
| 70 | 芝士汉堡黄汽水 | Burger with Cheese and Yellow Soda | 芝士汉堡 + 黄汽水 | — |
| 71 | 汉堡薯条绿汽水 | Burger with Fries and Green Soda | 汉堡 + 薯条 + 绿汽水 | — |
| 72 | 鸡肉汉堡洋葱 | Chicken Burger with Onion | 鸡肉汉堡 + 洋葱圈 | — |
| 73 | 鸡肉汉堡芝士 | Chicken Burger with Cheese | 鸡肉汉堡 + 芝士 | — |
| 74 | 鸡肉汉堡洋葱薯条 | Chicken Burger with Onion and Fries | 鸡肉汉堡 + 洋葱圈 + 薯条 | — |
| 75 | 鸡肉汉堡芝士薯条 | Chicken Burger with Cheese and Fries | 鸡肉汉堡 + 芝士 + 薯条 | — |
| 76 | 鸡肉汉堡黄汽水 | Chicken Burger with Yellow Soda | 鸡肉汉堡 + 黄汽水 | — |
| 77 | 鸡肉汉堡薯条绿汽水 | Chicken Burger with Fries and Green Soda | 鸡肉汉堡 + 薯条 + 绿汽水 | — |
| 78 | 鸡肉汉堡洋葱红汽水 | Chicken Burger with Onion and Red Soda | 鸡肉汉堡 + 洋葱圈 + 红汽水 | — |
| 79 | 鸡肉汉堡芝士绿汽水 | Chicken Burger with Cheese and Green Soda | 鸡肉汉堡 + 芝士 + 绿汽水 | — |

#### 热狗

第16类 · **Hot Dog** · 7 种 · Carnival of Chaos · 首见 Carnival 1-4 · P1 重要 · 置信度高

- 必需食材为热狗面包 + 香肠。可选食材为番茄酱、芥末、洋葱。
- 切面包 → 煮香肠 → 加酱 → 装盘。厨具为砧板、汤锅、酱汁机，用盘子出餐。
- 酱料由酱汁机挤出

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 80 | 基础热狗 | Basic Hot Dog | 热狗面包（切）+ 香肠（煮） | — |
| 81 | 番茄酱热狗 | Hot Dog with Ketchup | 热狗面包 + 香肠 + 番茄酱 | — |
| 82 | 芥末热狗 | Hot Dog with Mustard | 热狗面包 + 香肠 + 芥末 | — |
| 83 | 双酱热狗 | Hot Dog with Ketchup and Mustard | 热狗面包 + 香肠 + 番茄酱 + 芥末 | — |
| 84 | 洋葱热狗 | Hot Dog with Onion | 热狗面包 + 香肠 + 洋葱（切、煎） | — |
| 85 | 洋葱番茄酱热狗 | Hot Dog with Onion and Ketchup | 热狗面包 + 香肠 + 洋葱 + 番茄酱 | — |
| 86 | 洋葱芥末热狗 | Hot Dog with Onion and Mustard | 热狗面包 + 香肠 + 洋葱 + 芥末 | — |

#### 水果拼盘

第19类 · **Fruit Platter** · 4 种 · Chinese New Year 等 · 首见 Chinese New Year 1-1 · P1 重要 · 置信度高

- 必需食材为橙子/桃子/葡萄 选 2~3 种。无可选食材。
- 切 → 装盘。厨具为砧板、盘子，用盘子出餐。
- 也出现在春节、中秋等节庆更新

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 96 | 橙桃拼盘 | Orange and Peach Platter | 橙子（切）+ 桃子（切） | — |
| 97 | 橙葡拼盘 | Orange and Grape Platter | 橙子（切）+ 葡萄（切） | — |
| 98 | 桃葡拼盘 | Peach and Grape Platter | 桃子（切）+ 葡萄（切） | — |
| 99 | 三色水果拼盘 | Fruit Platter | 橙子 + 桃子 + 葡萄（均切） | — |

#### 烤棉花糖饼干

第20类 · **S'more** · 5 种 · Campfire Cook Off · 首见 Campfire 1-1 · P1 重要 · 置信度高

- 必需食材为全麦饼干 Crackers + 棉花糖 Marshmallow。可选食材为香蕉、巧克力、草莓。
- 切 → 篝火烤 → 组装。厨具为棉花糖烤叉、篝火，用盘子出餐。
- 篝火火力随时间衰减

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 100 | 基础斯慕 | Basic S'more | 全麦饼干 + 棉花糖（切、烤） | — |
| 101 | 巧克力斯慕 | Chocolate S'more | 全麦饼干 + 棉花糖（烤）+ 巧克力（切） | — |
| 102 | 香蕉斯慕 | Banana S'more | 全麦饼干 + 棉花糖（烤）+ 香蕉（切） | — |
| 103 | 草莓斯慕 | Strawberry S'more | 全麦饼干 + 棉花糖（烤）+ 草莓（切） | — |
| 104 | 水果斯慕 | Fruit S'more | 全麦饼干 + 棉花糖（烤）+ 混合水果（切） | — |

#### 甜甜圈

第21类 · **Donut** · 3 种 · Carnival of Chaos · 首见 Carnival 2-1 · P1 重要 · 置信度高

- 必需食材为面粉 + 鸡蛋。可选食材为巧克力、蜂蜜、树莓。
- 切 → 搅拌 → 油炸。厨具为搅拌机、炸锅，用盘子出餐。
- 口味由入锅前的配料决定

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 105 | 树莓甜甜圈 | Raspberry Donut | 面粉 + 鸡蛋 + 树莓（切、搅、炸） | — |
| 106 | 蜂蜜甜甜圈 | Honey Donut | 面粉 + 鸡蛋 + 蜂蜜（切、搅、炸） | — |
| 107 | 巧克力甜甜圈 | Chocolate Donut | 面粉 + 鸡蛋 + 巧克力（切、搅、炸） | — |

#### 奶昔

第22类 · **Smoothie** · 5 种 · Surf 'n' Turf · 首见 Surf 'n' Turf 1-1 · P1 重要 · 置信度高

- 必需食材为草莓/香蕉/西瓜/菠萝（按组合）。无可选食材。
- 切 → 搅拌 → 倒杯。厨具为砧板、搅拌机，用杯子出餐。
- 必须装杯，不能装盘

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 108 | 草莓奶昔 | Strawberry Smoothie | 草莓 ×3（切、搅、倒杯） | — |
| 109 | 香蕉奶昔 | Banana Smoothie | 香蕉 ×3（切、搅、倒杯） | — |
| 110 | 西瓜奶昔 | Watermelon Smoothie | 西瓜 ×3（切、搅、倒杯） | — |
| 111 | 香蕉菠萝奶昔 | Pineapple and Banana Smoothie | 香蕉 ×2 + 菠萝 ×2（切、搅、倒杯） | — |
| 112 | 热带水果奶昔 | Tropical Smoothie | 草莓 + 香蕉 + 西瓜 + 菠萝 各 1（切、搅、倒杯） | — |

#### 热巧克力

第23类 · **Hot Chocolate** · 4 种 · Kevin's Christmas Cracker · 首见 Christmas Cracker 1-1 · P1 重要 · 置信度高

- 必需食材为牛奶 Milk + 巧克力 Chocolate。可选食材为奶油、棉花糖。
- 切 → 煮 → 倒杯。厨具为汤锅、砧板，用杯子出餐。
- 冬季仙境 DLC 也出现

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 113 | 基础热巧克力 | Hot Chocolate | 牛奶 + 巧克力（切、煮） | — |
| 114 | 奶油热巧克力 | Hot Chocolate with Whipped Cream | 牛奶 + 巧克力 + 奶油（切、煮） | — |
| 115 | 棉花糖热巧克力 | Hot Chocolate with Marshmallow | 牛奶 + 巧克力 + 棉花糖（切、煮） | — |
| 116 | 全料热巧克力 | Hot Chocolate with Cream and Marshmallow | 牛奶 + 巧克力 + 奶油 + 棉花糖（切、煮） | — |

#### 冰淇淋苏打

第24类 · **Ice Cream Float** · 4 种 · Sun's Out, Buns Out · 首见 Sun's Out 1-2 · P1 重要 · 置信度高

- 必需食材为冰块 + 牛奶 + 汽水。可选食材为巧克力、香草。
- 切冰 → 搅拌 → 倒杯 → 加汽水。厨具为搅拌机、饮料机，用杯子出餐。
- 汽水可选可乐或橙味

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 117 | 巧克力橙味苏打 | Chocolate Milkshake with Orange Ice Cream | 冰 + 牛奶 + 巧克力（切、搅）+ 橙味汽水 | — |
| 118 | 巧克力樱桃苏打 | Chocolate Milkshake with Cherry Ice Cream | 冰 + 牛奶 + 巧克力（切、搅）+ 樱桃汽水 | — |
| 119 | 香草橙味苏打 | Vanilla Milkshake with Orange Ice Cream | 冰 + 牛奶 + 香草（切、搅）+ 橙味汽水 | — |
| 120 | 香草樱桃苏打 | Vanilla Milkshake with Cherry Ice Cream | 冰 + 牛奶 + 香草（切、搅）+ 樱桃汽水 | — |

#### 圣诞甜点

第25类 · **Christmas Dessert** · 2 种 · Christmas Cracker / Winter Wonderland · 首见 Christmas Cracker 1-2 · P1 重要 · 置信度高

- 必需食材为面粉 + 鸡蛋 + 果干。可选食材为橙子。
- 切 → 搅拌 → 烤。厨具为搅拌机、烤箱，用盘子出餐。
- 对应肉馅派/圣诞布丁类

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 121 | 果干圣诞甜点 | Christmas Dessert | 面粉 + 鸡蛋 + 果干（切、搅、烤） | — |
| 122 | 香橙果干甜点 | Christmas Dessert with Orange | 面粉 + 鸡蛋 + 果干 + 橙子（切、搅、烤） | — |

#### 月饼

第26类 · **Mooncake** · 3 种 · Moon Harvest · 首见 Moon Harvest 1-3 · P1 重要 · 置信度高

- 必需食材为面粉 + 鸡蛋。可选食材为巧克力、草莓、西瓜。
- 切 → 搅拌 → 烤。厨具为搅拌机、烤箱，用盘子出餐。
- 中秋免费更新新增

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 123 | 巧克力月饼 | Chocolate Mooncake | 面粉 + 鸡蛋 + 巧克力（切、搅、烤） | — |
| 124 | 草莓月饼 | Strawberry Mooncake | 面粉 + 鸡蛋 + 草莓（切、搅、烤） | — |
| 125 | 西瓜月饼 | Watermelon Mooncake | 面粉 + 鸡蛋 + 西瓜（切、搅、烤） | — |

#### 夏日沙拉

第27类 · **Summer Salad** · 5 种 · Sun's Out, Buns Out · 首见 Sun's Out 1-3 · P1 重要 · 置信度高

- 必需食材为洋葱 Onion。可选食材为玉米、黄瓜、生菜、番茄。
- 切 → 装盘。厨具为砧板、盘子，用盘子出餐。
- 只在 1-3 出现，与普通沙拉是不同配方

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 126 | 洋葱玉米沙拉 | Onion and Corn Salad | 洋葱 + 玉米（切） | — |
| 127 | 洋葱黄瓜沙拉 | Onion and Cucumber Salad | 洋葱 + 黄瓜（切） | — |
| 128 | 洋葱生菜沙拉 | Onion and Lettuce Salad | 洋葱 + 生菜（切） | — |
| 129 | 洋葱番茄沙拉 | Onion and Tomato Salad | 洋葱 + 番茄（切） | — |
| 130 | 全料夏日沙拉 | Summer Salad | 洋葱 + 玉米 + 黄瓜 + 生菜 + 番茄（均切） | — |

#### 水果派

第28类 · **Fruit Pie** · 4 种 · Hangry Horde · 首见 Hangry Horde 2-2 · P1 重要 · 置信度高

- 必需食材为面粉 + 鸡蛋。可选食材为苹果、黑莓、樱桃。
- 切 → 搅拌 → 烤。厨具为砧板（或闸刀）、搅拌机、烤箱/熔炉，用盘子出餐。
- 水果可用闸刀切

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 131 | 苹果派 | Apple Pie | 面粉 + 鸡蛋 + 苹果（切、搅、烤） | — |
| 132 | 黑莓派 | Blackberry Pie | 面粉 + 鸡蛋 + 黑莓（切、搅、烤） | — |
| 133 | 樱桃派 | Cherry Pie | 面粉 + 鸡蛋 + 樱桃（切、搅、烤） | — |
| 134 | 双果派 | Mixed Fruit Pie | 面粉 + 鸡蛋 + 两种水果（切、搅、烤） | PSN 指南：可加一种或两种水果 |

### OC1 / AYCE

[汤](#汤) · [炖菜](#炖菜) · [火鸡大餐](#火鸡大餐) · [咖喱](#咖喱) · [茶](#茶)

#### 汤

第4类 · **Soup** · 3 种 · Hangry Horde（OC1已有） · 首见 Hangry Horde 1-1（OC1 1-1） · P2 扩展 · 置信度高

- 必需食材为洋葱 Onion + 两种配料。可选食材为土豆、胡萝卜、韭葱、西兰花、奶酪、芹菜。
- 切 → 下锅煮 → 装盘。厨具为汤锅、砧板，用碗/盘子出餐。
- Wiki 列 3 种 OC2 汤；Horde 版所有汤都含洋葱

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 16 | 洋葱土豆胡萝卜汤 | Onion, Potato and Carrot Soup | 洋葱 + 土豆 + 胡萝卜（均切，煮） | — |
| 17 | 洋葱土豆韭葱汤 | Onion, Potato and Leek Soup | 洋葱 + 土豆 + 韭葱（均切，煮） | — |
| 18 | 洋葱西兰花奶酪汤 | Onion, Broccoli and Cheese Soup | 洋葱 + 西兰花 + 奶酪（均切，煮） | — |

#### 炖菜

第29类 · **Stew** · 4 种 · OC1 / Festive Seasoning · 首见 OC1 Festive Seasoning 1-1 · P2 扩展 · 置信度中

- 必需食材为土豆 Potato。可选食材为牛肉、胡萝卜、洋葱。
- 切 → 煮 → 装盘。厨具为砧板、汤锅，用盘子出餐。
- OC1 变体多；AYCE 重制版精简

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 135 | 土豆炖牛肉 | Beef Stew | 土豆（切）+ 牛肉（切、煮） | — |
| 136 | 土豆胡萝卜炖菜 | Potato and Carrot Stew | 土豆 + 胡萝卜（切、煮） | — |
| 137 | 土豆洋葱炖菜 | Potato and Onion Stew | 土豆 + 洋葱（切、煮） | — |
| 138 | 什锦炖菜 | Mixed Stew | 土豆 + 牛肉 + 胡萝卜 + 洋葱（切、煮） | — |

#### 火鸡大餐

第30类 · **Turkey Dinner** · 4 种 · OC1 / Festive Seasoning · 首见 OC1 Festive Seasoning 1-5 · P2 扩展 · 置信度高

- 必需食材为火鸡/鸡肉。可选食材为胡萝卜、土豆。
- 切菜 → 喷火烤。厨具为砧板、火焰喷射器，用盘子出餐。
- 蔬菜要先切，肉可直接烤

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 139 | 烤火鸡 | Roast Turkey | 火鸡/鸡肉（喷火烤） | — |
| 140 | 火鸡配胡萝卜 | Turkey with Carrot | 火鸡 + 胡萝卜（切、喷火烤） | — |
| 141 | 火鸡配土豆 | Turkey with Potato | 火鸡 + 土豆（切、喷火烤） | — |
| 142 | 火鸡全餐 | Turkey Dinner | 火鸡 + 胡萝卜 + 土豆（切、喷火烤） | — |

#### 咖喱

第31类 · **Curry** · 1 种 · OC1 / All You Can Eat · 首见 OC1（AYCE 重制） · P2 扩展 · 置信度待核对

- 必需食材为待核对。可选食材为待核对。
- 待核对。厨具为待核对，用盘子出餐。
- Wiki 仅在 AYCE 配方列表列名，未给配料明细，未编造

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 143 | 咖喱 | Curry | 待核对 | Wiki 未给配料明细，留空待游戏内核对 |

#### 茶

第32类 · **Tea** · 1 种 · OC1 / All You Can Eat · 首见 OC1（AYCE 重制） · P2 扩展 · 置信度中

- 必需食材为热水 Hot Water + 茶叶 Tea Leaves。无可选食材。
- 煮水 → 浸泡 → 倒杯。厨具为汤锅，用杯子出餐。
- OC1 食材表含茶叶与热水，AYCE 配方列表列名

| 编号 | 变体 | 英文名 | 食材与加工 | 备注 |
| --- | --- | --- | --- | --- |
| 144 | 热茶 | Tea | 热水 + 茶叶（煮、倒杯） | 按 OC1 食材表推断 |

## 工序与厨具

| 工序 | 英文 | 对应厨具 | 处理对象 | 复刻要点 |
| --- | --- | --- | --- | --- |
| 切 | Chopping | 砧板 + 刀具 | 蔬菜、肉、鱼、虾、水果、巧克力、棉花糖等 | 切好是独立状态模型/贴图；切错或切焦需重做 |
| 煮 | Boiling | 汤锅 / Wok | 米饭、意面、汤、火锅、热巧克力、香肠 | 容器内的食材可读进度，煮熟后变色 |
| 煎 | Frying | 平底锅 / 四格锅 | 肉饼、培根、香肠、鸡蛋、意面配料 | 有烧焦计时；四格锅可并行煎 4 种 |
| 炸 | Deep Frying | 炸锅 | 土豆、鸡肉、鱼肉、洋葱、甜甜圈、芝士 | 炸篮与油锅分离，出锅进盘子 |
| 烤 | Baking | 烤箱 / 烤盘 / 熔炉 | 披萨、蛋糕、月饼、水果派、烤肉大餐 | 烤箱有计时与烧焦；熔炉需加煤 |
| 搅拌 | Mixing | 立式搅拌机 | 面粉+鸡蛋的甜点基底、蒸饺馅、奶昔 | 碗要取出才能用；连碗一起烤是常见坑 |
| 蒸 | Steaming | 竹蒸笼 | 蒸饺、清蒸鱼 | Kevin 关核心工序 |
| 串烤 | Barbecuing | 烤架 + 鼓风机 | 烤串 | 炭火会衰减，需鼓风机补火 |
| 篝火烤 | Grilling | 篝火 + 烤叉 | 棉花糖 | Campfire DLC 专属，火力衰减 |
| 喷火烤 | Roasting | 火焰喷射器 | 火鸡、胡萝卜、土豆 | OC1 节庆 DLC 专属 |
| 倒杯 | Pouring | 杯子 + 饮料机 | 奶昔、热巧克力、冰淇淋苏打 | 饮品必须装杯，不能装盘 |
| 装盘 | Plating | 盘子 / 托盘 | 几乎所有固体菜 | 脏盘要回收清洗，是核心压力来源 |

## 资料说明

合并自《胡闹厨房逐关新增配方表》《胡闹厨房配方明细表》和实玩订单卡摘录。原始截图与实况链接未随摘录提供。以下保留原表的来源和判断，未独立核验。

- 本体按配料组合区分订单。逐关表称成就按菜品类型统计，34 这一总数相同，不能据此推断成就如何区分变体。
- 图鉴把蒸菜首见写作 Kevin 1。按主线在前的顺序，6-6 已有两种蒸饺。世界 4 总览写作“杯装寿司变体”，配方明细列出的容器为盘子。
- 蛋糕条目写明连碗烘烤，搅拌工序表对此有不同提示。茶的配料来自一代食材推断。两项均待实测。

### 逐关记录

- **「新增」定义**　按关卡推进顺序，某道菜第一次出现即为该关的新增配方。同一道菜在后续关卡重复出现不计新增。本体 36 关 + 8 个 Kevin 关，首次出现合计 34 道，与成就「生活的调味品 / The Spice of Life」总数完全一致。
- **本体数据精度**　1-1 至 6-6 及 Kevin 关的逐关菜品来自 Trophies Hunter / TrueAchievements 的逐关清单，两个独立来源内容一致；场景主题参考 Overcooked Wiki 的动态关卡说明与官方原声带曲目名。
- **Kevin 关说明**　Kevin 关全部是蒸饺类。Kevin 1 为清蒸鱼+牛肉蒸饺；Kevin 2 起扩展为清蒸鱼、牛肉/胡萝卜/虾肉蒸饺。成就指南只逐项列出 Kevin 1 与 Kevin 2-6，Kevin 7/8 按同类填充。
- **DLC 数据精度**　标签分三档：「菜品级」= 有逐关具体菜品来源（Surf 'n' Turf、Campfire Cook Off、Carnival of Chaos 的 TrueAchievements 指南）；「菜类级」= 只有菜类归属（节日免费更新、Kevin 关）；「待核对」= Night of the Hangry Horde 逐关分配，目前仅能确认三大新增菜类（汤、烤肉、水果派）与关卡编号，具体每关对应菜品需在游戏内核对。
- **复刻用法**　本体 44 关是配方解锁曲线，可直接照此安排教学节奏：1-1 切鱼 → 1-2 煮饭 → 1-5 意面 → 2-1 炸锅 → 2-4 卷饼 → 2-6 汉堡 → 3-1 烤箱 → 5-4 搅拌机 → 6-1 蛋糕。每引入一种新配方，通常同步引入一件新厨具。
- **来源清单**　Trophies Hunter / TrueAchievements「The Spice of Life」「Full Mashings」「Fast Foodie」逐关指南；Overcooked Fandom Wiki - Levels 表与各关页面；Steam 社区《Ingredients, Tools, Dishes, Levels and Recipes》《All Recipes and Dishes in Overcooked! All You Can Eat》《全食谱指南》；百度百科与萌娘百科《胡闹厨房2》。

### 配方图鉴

- **字段口径**　必需食材 / 可选食材 / 工序序列 / 首次出现，直接采用 Overcooked Wiki 各配方页的 Required Ingredients、Optional Ingredients、Prep Sequence、First Appearance 字段。厨具与容器由工序反推并与 Steam 全物品指南对照。
- **变体展开依据**　有 Wiki Recipe Types 明列的按原表录入（奶昔 5 种、烤串、甜甜圈、月饼、热巧克力、冰淇淋苏打等）；其余按中文全食谱指南与成就清单中的菜名展开。标注「图鉴收录」的条目来自 Steam 全 DLC 菜品图鉴，关卡归属未逐一核实。
- **数据置信度**　高 = Wiki 字段 + 至少一份中文/英文攻略互证；中 = 仅有食材表或单一来源支撑；待核对 = 来源只列名未给配料，表中如实留白，未编造。
- **咖喱与茶**　Overcooked Wiki 的 AYCE 配方列表列出 Curry 与 Tea，但没有独立配方页和配料明细。原表说明将两者列为待核对，茶的变体行另列推断做法，置信度为中。
- **烧焦与状态**　几乎所有食材都有「生 / 切好 / 熟 / 焦」状态，烧焦后需丢弃。复刻时按 `工序厨具对照` 的工序逐项实现状态机，比单独建成品模型更省工。
- **主要来源**　Overcooked Wiki（BreezeWiki 镜像）各配方页：Salad、Sashimi、Sushi、Soup、Pasta、Steamed Food、Burger、Burrito、Fast Food、Pizza、Kebab、Hot Pot、Roast Dinner、Cooked Breakfast、Meal Deal、Hot Dog、Pancake、Cake、Fruit Platter、S'more、Donut、Smoothie、Hot Chocolate、Ice Cream Float、Christmas Dessert、Mooncake、Summer Salad、Fruit Pie、Stew、Turkey Dinner、Recipe 分类页。
- **辅助来源**　Steam 社区指南《Ingredients, Tools, Dishes, Levels and Recipes》（Kingofbyd）；中文《煮糊了2全菜品步骤及料理技巧》多站互证；PSNProfiles《Night of the Hangry Horde》DLC 指南；Trophies Hunter「The Spice of Life」34 道菜成就清单。
