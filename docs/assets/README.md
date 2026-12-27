# GLB 素材概览与 Godot 接入

厨房包保留的 555 个 GLB 按 `wecook/assets/<类别>/<子类>/<ID>.glb` 归档，通过 Git LFS 获取。

| 目录 | GLB 数 | 用途 |
| --- | ---: | --- |
| `ingredients/` | 273 | 69 种食材的各阶段模型，已移除 3 份重复焦糊模型 |
| `dishes/` | 173 | 成品菜与配方变体 |
| `equipment/` | 45 | 厨具、容器与机关 |
| `food/` | 9 | 锅内内容物与可拿取的半成品 |
| `furniture/` | 16 | 13 件家具与 3 件装饰散件 |
| `modules/` | 18 | 地砖、平台、墙体、天花板与踏步 |
| `scenes/` | 21 | 关卡主题的地块、背景、装饰与标牌 |

[关卡素材参考](../../wecook/assets/scenes/themes/reference.json)保留原素材包的 44 个本体关卡和 95 个 DLC 关卡映射，可按关卡查找主题 ID 和菜品 ID。

[样例生成器](food/src/gen_res.py)直接读取这份映射。在仓库根目录运行 `python3 docs/assets/food/src/gen_res.py` 可重新生成 `docs/assets/food/godot/` 下的样例资源及配套说明。可玩关卡的配置在 `wecook/levels/` 中维护。

## 素材查询

工程共 652 个 GLB，含厨房包 555 个、选关包 88 个和原创模型 9 个。按 ID 查路径用 [models.json](../../wecook/assets/models.json)。上游样例和生成器说明仅供对照。

| 内容 | 入口 |
| --- | --- |
| 选关模型与布局资料 | [地图资料](map/docs/README.md) |
| HUD 样稿接入 | [局内界面](hud/README.md) |
| 139 关主题与菜品参考 | [关卡素材映射](../../wecook/assets/scenes/themes/reference.json) |
| 食材数据与资源定义 | [主清单](food/data/meta/catalog.json) |
| 生成与替换 | [地图](#选关地形细节) · [角色与红椒](#wecook-原创模型) · [第一关](#第一关海港鱼市) · [食材](#食材与工位外观) · [清洁工位](#清洁工位) |
| 食材四态和成品菜逐件说明 | [食材与成品菜](food.md) |
| 厨具、机关、场景、家具和半成品逐件说明 | [厨具与场景模型](kitchen-and-scenes.md) |

本地验收记录存放在 `docs/model_review/`，13 个 Blender 源文件存放在 `docs/assets/food/source/blend/`。这两处沿用本地备份的 Git 忽略规则，克隆后无需这些文件即可运行游戏。

## 来源与版本

修复版 v2 提供 548 个基线模型。v3 新增 10 个 ID，并同名替换 `K_PAN`、`K_POT`、`K_INGREDIENT_CRATE`。工程沿用素材 ID，可以据此对照素材包内的文件和元数据。

[修复说明](food/REPAIRS.md)、[增量说明](food/DELTA.md)、[逐件元数据](food/data/meta/components.json)和[厨房样例数据](food/data/meta/first_kitchen.json)已合并。

另有 88 个选关模型位于 `wecook/assets/map/`，来源为 map_select_v1。见[道具清单](map/meta/props.json)和[接入评估](../architecture/README.md)。

## 饮料与奶茶店原创素材库（V4，待玩法接入）

`wecook/assets/cafe/` 是独立可复用的表现资源库：21 款成品饮品、茶/咖啡/果汁/酒饮加工阶段、6 台设备与 4 套门店装饰。包含 36 个 GLB、71 个 TSCN、4 个 Shader、2 个材质/网格资源和 1 个局部静态美术合批脚本，最终运行资源 6,331,061 字节。复用原工程现有家具、食材和容器；未增加正式 Item、食谱、工位逻辑、关卡、联网协议或版本号。

设备采用自适应细分并保留原有零件、材质和操作锚点；19 个无纹理 GLB 清理未使用的 UV 并对位置、法线逐角点完全相同的顶点去重。GLB 全部通过 Git LFS 获取，只提交最终版本；作者生成代码、编辑素材及旧版留在独立美术备份。茶饮容器、液体 Shader、配料和组合 TSCN 可继续复用。

## 第一关海港鱼市

第 1 关「刺身小街」的[海港鱼市组件](../../wecook/levels/level_01/art/)使用 Godot 原生网格和已有 GLB 搭建，替换旧店面、街景和工位外观。圆角网格来自细分的 BoxMesh，顶点沿边角法线倒圆，分别保存为单位柜体 `cushion.tres` 和厚度 0.14 米的 `slab.tres`。七种 `pier_*.tscn` 继承共享工位，鱼虾箱使用 `custom_crate_trim` 切换到场景内的冰床、包边与标牌。第一关保留冰床和包边，虾柜与其他关卡和手持共用 F_SWEEP_SHRIMP_RAW。已移除旧拼接虾和独立陈列入口。

## 食材与工位外观

第 12 关使用的共享食材由 `scripts/build_food.py` 在 Blender 中原创建模，沿用原资源路径。芝麻汉堡胚替换 `F_SHEET_SLICED_BUN_RAW`，带孔芝士块和三层芝士片替换 `F_CHUNK_CHEESE_RAW`、`F_CHUNK_CHEESE_CUT`。仅重建这三项可运行 `blender -b -t 4 -P scripts/build_food.py -- burgers`。

运行 `blender -b -t 4 -P scripts/build_food.py` 可重新生成原创番茄意面和海苔。脚本沿用素材包的 D_PASTA_TOMATO_PASTA 和 F_SHEET_NORI_SEAWEED_RAW 编号，分别替换成带盘沿、盘绕面条、番茄酱和罗勒的成品盘，以及波纹海苔片。

运行 `blender -b -t 4 -P scripts/build_servings.py` 可重建其余 15 道在用成品和 18 份食材。模型由 [Blender 脚本](../../scripts/build_servings.py)生成，复用番茄意面的瓷盘和配色，按原编号覆盖素材包的 GLB。

- 成品包括 4 种刺身和寿司、3 种意面、3 种沙拉、3 种炸物和 2 种卷饼。食物与盘体分开建模，盘径统一为 0.30，游戏内约 0.77。
- 加工食材包括 F_SWEEP_FISH、F_SWEEP_SHRIMP、F_CHUNK_BEEF、F_COMPOUND_MUSHROOM 的 CUT 和 COOK，另有 F_SWEEP_CUCUMBER_CUT、F_BULB_TOMATO_COOK、F_GRAIN_RICE_COOK、F_DOUGH_PASTA_COOK。另有 F_SWEEP_SHRIMP_RAW、F_CHUNK_BEEF_RAW、F_CHUNK_CHICKEN 的 RAW、CUT、COOK 和 F_BULB_POTATO_COOK。手持生料倍率由 [KitchenItemView](../../wecook/kitchen/world/kitchen_item_view.gd) 控制。
- 锅具沿用 K_POT 和 K_PAN。煮锅加热时合盖，完成时开盖展示米丘或面巢。烧焦统一使用 WC_PEPPER_BURN。已从工程和路径索引移除 F_GRAIN_RICE_BURN、F_DOUGH_PASTA_BURN、F_SWEEP_SHRIMP_BURN，原始素材清单仍保留上游记录。

[食材工位](../../wecook/kitchen/components/stock/)复用原有食材箱，顶层按海鲜、肉类、果蔬和主食搭配衬底。通用柜侧用同一食材模型制作浅浮雕，正面标牌、订单和手持提示共用 [14 枚原料图标](../../wecook/assets/ui/icons/ingredients/)。第一关鱼柜保留立体标牌，虾柜使用共享图标。海苔柜在竹垫上错开铺三张海苔，米柜使用改色的 K_BOWL 和一份 F_GRAIN_RICE_RAW。

单独重建生虾用 `blender -b -t 4 -P scripts/build_servings.py -- --raw-prawn`。连续曲面沿弧线渐细，壳纹与虾身共用网格，尾部由两瓣扇尾收束。

[出餐台](../../wecook/kitchen/world/station_trim.gd)沿用 K_SERVING_COUNTER 的台体和出餐口，恢复朝向和黄铜铃、红饰条，配条纹窗檐。传送带款保留移动台面和送餐方向标。双格台共用一套外观，仍有两个交互点。

## 界面与声音

选关卡片直接渲染当前厨房，静态对照图存放在 `build/previews/`。界面图标、字体与许可、主题和翻译集中在 [assets/ui](../../wecook/assets/ui/)。菜品图标在原有 SVG 上增加盘沿纹饰和配料细节。出餐铃音为项目合成的 [service_bell.wav](../../wecook/assets/audio/service_bell.wav)。

## 选关地形细节

五区分别布景，替换了重复的七处摆位、简易路面、停车坪和桥板。地形仍按六角网格计算，道具按占地大小留出行车空间。

[Blender 生成脚本](../../scripts/build_map_details.py)使用 map_select_v1 的 LS_ROCK、LS_PROP_FLOWER 和 LS_PROP_BUSH 组合碎岩和草花，另建六角停车坪、路缘石和两款带铆钉的桥板。导出结果为 `wecook/assets/original/WC_MAP_DETAILS.glb`。保留原始素材，替换地图里用基础几何体绘制的停车坪和木板。

生成脚本调用[地标建模脚本](../../scripts/map_landmarks.py)补充钟楼、店铺、灯塔、树木、街道设施和餐车配件，将以下原创组件与原有六件地形模型一起导出。没有修改 map_select_v1 源模型。

| 用途 | GLB 网格 |
| --- | --- |
| 城镇与港口 | Clockhouse、Bakery、NoodleBar、Beacon |
| 庭院与街边 | Orchard、PetalTree、Bunting、Planter |
| 路口、机关和桥桩 | Junction、SwitchRim、Chevron、Piling |
| LS_VAN 车顶与侧棚 | CateringRack |

新增组件在 Blender 中按面采样近距离环境遮蔽，连同颜色写入顶点。Godot 的 `map_paint.gdshader` 在兼容渲染器下将线性颜色转成 sRGB，树冠的摆动也由这个着色器处理。道路由 `ui/map_roads.gd` 沿桥头和停车点铺设，建筑位置、朝向及避让半径在 `ui/map_layout.gd` 的 `DISTRICTS` 中配置。

使用 Blender 5.3 在工作区根目录执行以下命令。

```sh
blender -b -noaudio --factory-startup --python-exit-code 1 -P scripts/build_map_details.py
python3 scripts/check_models.py
godot --headless --path wecook --import
godot --headless --fixed-fps 60 --path wecook --script res://tests/world_map_flow.gd
```

原有六件地形网格为 Landing、Kerb、Scree、Meadow、Plank0 和 Plank1。Godot 按名称加载组件。每个网格的原点是独立摆放锚点，在建模软件中打开整个组件库时各部分会重叠。静态组件按类型合批，桥板按桥梁分别合批，升降由桥节点控制。

有图形环境时运行 `godot --path wecook --fixed-fps 30 --script res://tests/model_flow.gd -- --world --capture --map-only`。预览保存在 build 下，world_terrain.png、world_bridge.png、world_map.png 和 world_overview.png 分别展示首区、桥面、选关和全图。world_region_02.png 至 world_region_05.png 展示其余四区。桥面和后四区预览使用测试星数，不写入玩家存档。

## wecook 原创模型

### 披萨与柴火炉

运行 `blender -b -noaudio -t 4 -P scripts/build_pizza.py` 生成原创分层模型 `WC_PIZZA.glb`。面团、饼底、托盘、番茄酱、芝士、辣肠、鸡肉、熟制和焦化外观按状态显隐。披萨改用该模型，原有面团和成品资源保留给其他用途。第 13、15、34、36 关启用 `pizza_oven`，用 `pizza_oven.gd` 构建拱炉，其他关卡保留 K_OVEN。第 13 关运河使用世界地图水面着色器和独立岸线数据。

原始交付包没有厨师与红椒。`wecook/assets/original/` 新增两名穿围裙和厨师帽的角色 Ember 与 Tide，以及红椒的生、切、熟、焦四态。本次重建了上述六个 GLB，补充脸部细节和帽带缝线，并将颜色和粗糙度写入 Principled BSDF。模型校验脚本会检查导出后的材质颜色是否仍有区分。建模源为 [Blender 生成脚本](../../scripts/build_originals.py)，使用 Blender 5.3 在工作区根目录重新生成。

```sh
blender --background --factory-startup -noaudio --python-exit-code 1 --python scripts/build_originals.py
python3 scripts/check_models.py
godot --headless --path wecook --import
```

早期两关的模型替换记录涵盖厨师、食材、成品、盘堆、工位、地面和围栏。蘑菇来自 F_COMPOUND_MUSHROOM 系列。每个炉台组合 K_STOVE 和 K_PAN，预处理台使用 FU_COUNTER 与 K_CUTTING_BOARD，原料箱使用 K_INGREDIENT_CRATE 与 K_CRATE_LINER。盘架和回收区分别使用 K_PLATE 与 K_PLATE_DIRTY。交付台使用 K_SERVING_COUNTER。

## 第一章模型优化与来源

- 用户提供的 `backup/kitchen_cucumber_glb.zip` 内含 `F_GRAIN_CUCUMBER_RAW.glb` 和 `F_GRAIN_CUCUMBER_CUT.glb`。原文件内容直接替换 `ingredients/sweep/` 下同阶段的 `F_SWEEP_CUCUMBER_*`，不另建编号。完整生成菜品时不再写入切片文件。
- [厨具生成脚本](../../scripts/build_utensils.py)用 Blender 5.3 重建 `K_POT` 和 `K_CUTTING_BOARD`，保留 `K_POT_lid`、`K_CUTTING_BOARD_knife` 两个转轴。运行 `blender -b -t 4 -P scripts/build_utensils.py`。
- [菜品生成脚本](../../scripts/build_servings.py)增加 `-- --sushi-prep` 选项，可单独生成生米、黄瓜寿司、鱼寿司和田园沙拉。换用立体米堆、带皮黄瓜条和有籽切面。柜口、盘托、出餐台及灶圈由 `station_trim.gd` 组合，效果记录见[模型优化清单](model_updates.md)。
- [清洁工位脚本](../../scripts/build_cleanup.py)调整 `WC_PEDAL_BIN` 的浅砂色边框和开口宽度，`WC_WASH_STATION` 换为浅蓝水面和低饱和度柜体。

## 清洁工位

深绿色垃圾桶 WC_PEDAL_BIN 和双格洗碗台 WC_WASH_STATION 分别替换关卡中的柜台加 K_BIN、小水槽加盘架组合。原始 K_BIN 和 K_SINK 仍保留在素材库。

[原创 Blender 脚本](../../scripts/build_cleanup.py)按 1.18 米格距建模。用 Blender 5.3 在仓库根目录执行以下命令。

```sh
blender --background --factory-startup -noaudio --python-exit-code 1 --python scripts/build_cleanup.py
python3 scripts/check_models.py
godot --headless --path wecook --import
```

- WC_PEDAL_BIN 保留原编号，参考 `docs/level/2/第1章/1-1/1-1-实战-全都好吃.jpg` 左上角的垃圾桶，用上面的 Blender 脚本将绿色窄边桶替换为浅棕宽方框、深色敞口和暗橄榄绿桶身。仅重建垃圾桶时在 Blender 命令末尾追加 `-- --bin-only`。
- 脏盘收集台复用净盘架柜体，配暖色托盘和侧栏。按工位库存叠放 K_PLATE 和 K_PLATE_DIRTY，手持脏盘时显示整摞。
- WC_WASH_STATION 占两格。原点对齐水盆中心，沿本地 +X 延伸到沥水架，WaterStream 只在洗盘时显示。两格共用一套柜体和台面，分别校验交互距离。

## 工程接入

- GLB 使用 Y 向上，按米标注。常规模型以底面中心作为原点，拼装格距为 0.60 m。
- 关卡场景负责碰撞、交互范围、动画和烹饪状态。替换模型时沿用工位的 `ItemAnchor` 和角色的 `Avatar/HandAnchor`，并按模型尺寸调整碰撞。见[关卡模型接入](../level_integration.md#模型和联机接入)。
- 锅内内容物挂在 `K_PAN_content` 或 `K_POT_content` 下，以导入节点的局部变换为准。`PC_PATTY_*` 与 `PC_SOUP_*` 各有生、熟、焦三个状态。
- v3 备料箱为空腔结构，货物放到 `contents` 挂点，`K_CRATE_LINER` 可用作内衬。复现样例时从原包核对落位高度和内容物最大高度。

## v2 修复与验收

### 厨房布局

`meta/layouts.json` 中三套样例的 12 个角块都已旋回相邻墙面。DUO 和 TEAM 的四个散件移至 `props[]`，原格补了地砖。8 个盘子或砧板条目增加了 `supportId: "FU_COUNTER"`。

导入时先铺 `cells[]`，再放 `furniture[]` 和 `props[]`。有 `supportId` 的工作站先在同格放支撑件，工作站原点取支撑件的 `surfaceZ`。目前样例里的备餐台高度是 0.36 m。坐标依旧是 X 向右、Y 向上，Blender 格行 `gy` 映射到 Godot 的 −Z。

### 关节与挂点

盖子、烤箱门、搅拌机和四格锅的行程已调整。砧板刀使用端部枢轴，补上刀柄与刀刃之间的连接。木板门绕左侧竖铰链开启。驱动时以静止姿势为零，`range` 表示围绕 `axisGodot` 对应正轴的有符号角度或位移。Blender 的 +Y 轴对应 Godot 的 −Z 轴，转换时需处理符号。旋转行程用度，平移用米。

| 节点 | 父级 | 局部坐标（X、Y、Z，米） |
| --- | --- | --- |
| `K_CUTTING_BOARD_debris` | 砧板根节点 | (0, 0.028, 0.050) |
| `K_SERVING_COUNTER_tray_anchor` | 出餐台根节点 | (0, 0.392, 0) |
| `M_MOVING_PLATFORM_surface` | 活动平台 | (0, 0.080, 0)，静止时相对根节点 Y=0.120 |
| `M_HOT_AIR_BALLOON_surface` | 活动吊篮 | (0, 0.300, 0) |
| `M_DRINK_DISPENSER_spout` / `M_SAUCE_DISPENSER_spout` | 各自根节点 | (0, 0.530, −0.352) |

碰撞和玩法动画由 Godot 游戏场景添加。升降平台使用活动台面下的站立挂点作为载物和可走面参考。

### 模型外观

- 重做了 51 个菜品的内容物网格。鱼、虾刺身使用裸露切片，寿司使用海苔与饭卷。披萨增加连续饼底。汤、火锅和炖菜增加可见汤面。卷饼区分馅料，炸洋葱圈和甜甜圈保留中孔。鸡肉套餐按配方摆放洋葱圈、薯条或饮料。
- 既有的盘、托盘和碗网格继续使用。菜品的 `_container` 和 `_content` 节点名及资产 ID 沿用原值。更新了对应的配料和外观说明。
- 灶台增加浅色炉圈，回收台增加回收标识，出餐台标出托盘区。饮料机和酱汁机增加出液嘴和俯视标记。
- 内容确实相同的少数配方继续共享外观，例如两条配方表中配料相同的英式早餐。已有咖喱模型仍作低置信度占位，来源表的配料待核对。主题展示板继续沿用原有主题映射。

### 验收

Blender 和临时 Godot 工程逐件打开 548 个模型。Godot 在 42 个关节的全行程上各采样 101 个姿态，检查活动网格最低点，同时验收 6 个挂点、12 个墙角、8 个带台工作站和 4 个散件的地砖。关节结果对应本包的静止模型和行程，游戏内的相邻物体碰撞与目标设备帧时间仍需实测。
