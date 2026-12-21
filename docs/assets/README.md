# GLB 素材概览与 Godot 接入

厨房包的 558 个 GLB 按 `wecook/assets/<类别>/<子类>/<ID>.glb` 归档，通过 Git LFS 获取。

| 目录 | GLB 数 | 用途 |
| --- | ---: | --- |
| `ingredients/` | 276 | 69 种食材的生、切、熟、焦四态 |
| `dishes/` | 173 | 成品菜与配方变体 |
| `equipment/` | 45 | 厨具、容器与机关 |
| `food/` | 9 | 锅内内容物与可拿取的半成品 |
| `furniture/` | 16 | 13 件家具与 3 件装饰散件 |
| `modules/` | 18 | 地砖、平台、墙体、天花板与踏步 |
| `scenes/` | 21 | 关卡主题的地块、背景、装饰与标牌 |

逐件查询见[食材与成品菜](food.md)和[厨具与场景模型](kitchen-and-scenes.md)。

[关卡素材参考](../../wecook/assets/scenes/themes/reference.json)保留原素材包的 44 个本体关卡和 95 个 DLC 关卡映射，可按关卡查找主题 ID 和菜品 ID。

[样例生成器](food/src/gen_res.py)直接读取这份映射。在仓库根目录运行 `python3 docs/assets/food/src/gen_res.py` 可重新生成 `docs/assets/food/godot/` 下的样例资源及配套说明。当前两关的游戏规则仍在 `wecook/levels/` 中维护。

## 来源与版本

修复版 v2 提供 548 个基线模型。v3 新增 10 个 ID，并同名替换 `K_PAN`、`K_POT`、`K_INGREDIENT_CRATE`。工程沿用素材 ID，可以据此对照素材包内的文件和元数据。

[修复说明](food/REPAIRS.md)、[增量说明](food/DELTA.md)、[逐件元数据](food/data/meta/components.json)和[厨房样例数据](food/data/meta/first_kitchen.json)已合并。13 个 Blender 源文件在本地 `docs/assets/food/source/blend/`，由 Git 忽略。

另有 88 个选关模型位于 `wecook/assets/map/`，来源为 map_select_v1。见[道具清单](map/meta/props.json)和[接入评估](../architecture/README.md)。

## 选关地形细节

[Blender 生成脚本](../../scripts/build_map_details.py)使用 map_select_v1 的 LS_ROCK、LS_PROP_FLOWER 和 LS_PROP_BUSH 组合碎岩和草花，另建六角停车坪、路缘石和两款带铆钉的桥板。导出结果为 `wecook/assets/original/WC_MAP_DETAILS.glb`。保留原始素材，替换地图里用基础几何体绘制的停车坪和木板。

生成脚本调用[地标建模脚本](../../scripts/map_landmarks.py)，将以下原创组件与原有六件地形模型一起导出。没有修改 map_select_v1 源模型。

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

原始交付包没有厨师与红椒。`wecook/assets/original/` 新增两名穿围裙和厨师帽的角色 Ember 与 Tide，以及红椒的生、切、熟、焦四态。本次重建了上述六个 GLB，补充脸部细节和帽带缝线，并将颜色和粗糙度写入 Principled BSDF。模型校验脚本会检查导出后的材质颜色是否仍有区分。建模源为 [Blender 生成脚本](../../scripts/build_originals.py)，使用 Blender 5.3 在工作区根目录重新生成。

```sh
blender --background --factory-startup -noaudio --python-exit-code 1 --python scripts/build_originals.py
python3 scripts/check_models.py
godot --headless --path wecook --import
```

两关已替换厨师、食材、成品、盘堆、工位、地面和围栏。蘑菇来自 F_COMPOUND_MUSHROOM 系列。每个炉台组合 K_STOVE 和 K_PAN，预处理台使用 FU_COUNTER 与 K_CUTTING_BOARD，原料箱使用 K_INGREDIENT_CRATE 与 K_CRATE_LINER。盘架和回收区分别使用 K_PLATE 与 K_PLATE_DIRTY。交付台使用 K_SERVING_COUNTER。

## 清洁工位

[原创 Blender 脚本](../../scripts/build_cleanup.py)按 1.18 米格距建模。用 Blender 5.3 在仓库根目录执行以下命令。

```sh
blender --background --factory-startup -noaudio --python-exit-code 1 --python scripts/build_cleanup.py
python3 scripts/check_models.py
godot --headless --path wecook --import
```

- WC_PEDAL_BIN 占一格，Lid、Pedal 的原点分别为后铰链和踏板轴，持有可丢弃物并选中工位时打开。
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
