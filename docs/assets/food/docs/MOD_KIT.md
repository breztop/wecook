# MOD_KIT — 场景模块化组件（砖块库）

21 件，1,996 面 / 0.17 MB。**一件只造一格（或一段），不造整间房。**

`out/mod/<ID>.glb`，meta 在 `out/food_meta/components.json`（`kind = module`）。

```bash
DRACO=0 $BLENDER -b --factory-startup -P scripts/build_mod.py
DRACO=0 $BLENDER -b --factory-startup -P scripts/build_mod.py -- --ids T_TILE_A,W_WALL
python3 scripts/check_food.py --require-full -v      # P 组断言
python3 scripts/gen_level_meta.py                          # 生成 meta/layouts.json
BLENDER_THREADS=4 $BLENDER -b -P scripts/assemble_mod.py -- --id all   # 拼三套厨房
```

## 1. 为什么拆成砖

原来 21 件「关卡主题」是**一体成型的成品板**：每件 5×5 格（2.985 m），地砖 25 块在导出前合并成一个网格，
只有一侧有背板，装饰件写死在主题函数里。它只能看，不能拼：

- 一块板只有一面墙，拼两块会在中间多出一堵背板，把厨房切成两半
- 地砖已合并，取不出单块，没法按关卡尺寸铺
- 每块板都带同一套装饰（招牌、树、旗杆），拼 20 块就重复 20 次

所以把「房间」拆成「砖」。主题板保留作展示件（一格 0.60 m 之后已重建为 5×5 格，
与厨具同源），关卡用砖拼。

## 2. 落格约定

| 项 | 值 | 说明 |
| --- | ---: | --- |
| 格 | 0.60 m | 游戏的工作站模块宽，与厨具、菜品同一套 |
| 原点 | 占地中心的地面 (0,0,0) | 按格坐标落位即对齐，不需要额外偏移 |
| 地砖边长 | 0.585 m | 格 − 0.015 缝 |
| 砖厚 | 0.060 m | 顶面压在 z=0，底面 −0.06 |
| 墙高 | 1.20 m | 含压顶；压顶在**长度方向**与墙身同宽，不外挑 |
| 墙厚 | 0.100 m | 墙在格心，不是贴在可走格边缘 |
| 平台高差 | 0.30 m | 一级踏步 0.15，`0 → 0.15 → 0.30` 两级上平台 |
| 可走面 | n×格 − 0.015 | 与外圈地砖的缝对齐 |
| 墙体 | n×格 | **不留缝**，墙缝会透光 |

墙格自带一块基座地砖（`_pad`），所以「一堵墙」本身就是完整的一格，铺装时不必再单独放砖。

## 3. 三槽材质

所有组件只用三个材质槽，换主题 = 换这三个材质，几何一件不动：

| 槽 | 默认材质 | 用途 |
| --- | --- | --- |
| `base` | `M_Scn_Rock` | 地面、平台面、柱基 |
| `wall` | `M_Scn_Dark` | 墙体、桶箍、木箱包边 |
| `trim` | `M_Kit_Wood` | 压顶、踢脚、边框、木色件 |

校验里 E2 对 `module` 的材质上限就是 **3**，多一个槽直接失败。

## 4. 21 件清单

| ID | 子类 | 用途 | 占地 | 尺寸 W×D×H (m) | 顶面 z | 面数 | KB |
| --- | --- | --- | --- | --- | ---: | ---: | ---: |
| `T_PLATFORM` | 地面 | 抬高平台 0.30 | 1×1 | 0.585 × 0.585 × 0.300 | 0.30 | 22 | 3.6 |
| `T_PLATFORM_2X2` | 地面 | 大平台 2×2 | 2×2 | 1.185 × 1.185 × 0.300 | 0.30 | 88 | 8.2 |
| `T_TILE_2X2` | 地面 | 大地砖 2×2 | 2×2 | 1.189 × 1.189 × 0.060 | 0.00 | 240 | 18.5 |
| `T_TILE_A` | 地面 | 棋盘地砖 A | 1×1 | 0.589 × 0.589 × 0.060 | 0.00 | 60 | 6.2 |
| `T_TILE_B` | 地面 | 棋盘地砖 B | 1×1 | 0.589 × 0.589 × 0.060 | 0.00 | 60 | 6.2 |
| `T_TILE_EDGE` | 地面 | 收边砖 | 1×1 | 0.589 × 0.589 × 0.100 | 0.04 | 72 | 7.1 |
| `W_CORNER` | 墙体 | 转角（四向可旋） | 1×1 | 0.593 × 0.593 × 1.260 | 1.20 | 60 | 6.9 |
| `W_DOOR` | 墙体 | 门洞 1×1 | 1×1 | 0.600 × 0.585 × 1.260 | 1.20 | 60 | 6.9 |
| `W_GATE` | 墙体 | 大门洞 2×1 | 2×1 | 1.200 × 0.585 × 1.260 | 1.20 | 92 | 9.3 |
| `W_POST` | 墙体 | 方柱 | 1×1 | 0.585 × 0.585 × 1.260 | 1.20 | 48 | 6.1 |
| `W_WALL` | 墙体 | 直墙 1×1 | 1×1 | 0.600 × 0.585 × 1.260 | 1.20 | 48 | 6.1 |
| `W_WALL_1X2` | 墙体 | 直墙 1×2 | 1×2 | 0.585 × 1.200 × 1.260 | 1.20 | 90 | 9.2 |
| `W_WALL_1X3` | 墙体 | 直墙 1×3 | 1×3 | 0.585 × 1.800 × 1.260 | 1.20 | 132 | 12.1 |
| `W_WALL_LOW` | 墙体 | 护栏 0.32 | 1×1 | 0.600 × 0.585 × 0.380 | 0.32 | 36 | 5.1 |
| `W_WALL_LOW_1X2` | 墙体 | 护栏 1×2 | 1×2 | 0.585 × 1.200 × 0.380 | 0.32 | 68 | 7.4 |
| `C_CEILING` | 结构 | 天花板 1×1 | 1×1 | 0.585 × 0.585 × 0.040 | 1.24 | 60 | 6.3 |
| `C_STAIR` | 结构 | 单级踏步 0.15 | 1×1 | 0.585 × 0.585 × 0.150 | 0.15 | 48 | 6.1 |
| `C_STAIR_2X1` | 结构 | 单级踏步 2×1 | 2×1 | 1.185 × 0.585 × 0.150 | 0.15 | 72 | 7.4 |
| `P_BARREL` | 装饰散件 | 木桶 | 1×1 | 0.380 × 0.380 × 0.500 | 0.50 | 376 | 14.4 |
| `P_CRATE` | 装饰散件 | 木箱 | 1×1 | 0.370 × 0.370 × 0.382 | 0.38 | 72 | 7.1 |
| `P_PLANT` | 装饰散件 | 盆栽 | 1×1 | 0.401 × 0.450 × 0.588 | 0.59 | 192 | 9.2 |

占地 2 格及以上的有 7 件：`T_TILE_2X2`、`T_PLATFORM_2X2`、`W_WALL_1X2`、`W_WALL_1X3`、`W_WALL_LOW_1X2`、`W_GATE`、`C_STAIR_2X1`。多格件的原点仍在**占地中心**，
旋转 90° 后占地变 `[ny, nx]`（`mod.rot90Grid`），引擎别按原 nx/ny 占位。

## 5. 拼装规则

**墙是一条连续折线，不是一圈贴边。** 直墙占整格、墙在格心；转角只覆盖
「格心 → 两条格边」的两个半臂，另外半臂由相邻直墙补。所以：

```
直墙 ── 转角 ── 直墙        每段的墙长从格心到格心
        │
       直墙
```

- 沿 X 走的墙用 `W_WALL`，沿 Y 走的同一件绕 Z 转 90°，**不需要第二套模型**
- `W_WALL_1X2` / `W_WALL_1X3` 的长度每段差正好 0.6（P7 断言），拼第三段不会错位
- 门洞 `W_DOOR` 净通行 0.45 × 0.90，`W_GATE` 双格净通行 1.05
- 转角四向：`W_CORNER` 默认覆盖「西 + 北」，绕 Z 转 90/180/270 得其余三个朝向
- 平台 `T_PLATFORM` 与踏步 `C_STAIR` 同格宽，平台边放踏步正好接上，高差 0.15

**铺装顺序**：先地形（地砖 / 平台 / 踏步），再墙（墙格自带基座），最后散件。
墙格不要另放地砖——基座会与地砖重叠 0.004（边条外凸），深度冲突。

## 6. 主题映射

21 个主题各有一套三槽配色。切换主题只换材质，几何与占地不变：

| 主题 | base 槽 | wall 槽 | trim 槽 |
| --- | --- | --- | --- |
| `S_BIG_TOP_FAIRGROUND` | `M_Scn_Fabric_Red` | `M_Scn_Glow` | `M_Scn_Fabric_Blue` |
| `S_BLIZZARD_BATTLEMENTS_KEEP` | `M_Scn_Snow` | `M_Scn_Rock` | `M_Scn_Fabric_Blue` |
| `S_CAMPSITE_TREEHOUSE` | `M_Scn_Grass` | `M_Kit_Wood` | `M_Scn_Fabric_Red` |
| `S_CITY_STREET_FOOD` | `M_Scn_Sand` | `M_Scn_Dark` | `M_Kit_Wood` |
| `S_COURTYARD_THE_KEEP` | `M_Scn_Rock` | `M_Scn_Dark` | `M_Food_CharDeep` |
| `S_FAIRGROUND` | `M_Scn_Sand` | `M_Scn_Fabric_Red` | `M_Scn_Glow` |
| `S_FOREST_FLOOR_TREEHOUSE` | `M_Scn_Grass` | `M_Kit_Wood` | `M_Food_Green2` |
| `S_GOURMET_GALAXY` | `M_Scn_Dark` | `M_Scn_Neon` | `M_Kit_Metal` |
| `S_KEVIN_S_CHRISTMAS_CRACKER` | `M_Scn_Snow` | `M_Scn_Fabric_Red` | `M_Food_Green1` |
| `S_MOON_HARVEST` | `M_Scn_Dark` | `M_Scn_Glow` | `M_Scn_Fabric_Red` |
| `S_OC1_CIRCUS` | `M_Scn_Fabric_Red` | `M_Scn_Glow` | `M_Scn_Fabric_Blue` |
| `S_OC1_HAUNTED_HOUSE` | `M_Scn_Dark` | `M_Scn_Rock` | `M_Food_CharDeep` |
| `S_OC1_PIRATE_SHIP` | `M_Kit_Wood` | `M_Scn_Dark` | `M_Scn_Fabric_Red` |
| `S_OC1_SNOWY_KITCHEN` | `M_Scn_Snow` | `M_Scn_Rock` | `M_Kit_Wood` |
| `S_OC1_SPACE_KITCHEN` | `M_Scn_Dark` | `M_Scn_Neon` | `M_Kit_Metal` |
| `S_OC1_STREET_FOOD` | `M_Scn_Sand` | `M_Scn_Dark` | `M_Kit_Wood` |
| `S_RAPIDS_MINES` | `M_Scn_Rock` | `M_Scn_Dark` | `M_Kit_Metal` |
| `S_SPRING_FESTIVAL` | `M_Scn_Fabric_Red` | `M_Scn_Glow` | `M_Kit_Wood` |
| `S_SUN_S_OUT` | `M_Scn_Sand` | `M_Scn_Sky` | `M_Scn_Glow` |
| `S_THE_BEACH_RESORT` | `M_Scn_Sand` | `M_Kit_Wood` | `M_Scn_Sky` |
| `S_WINTER_WONDERLAND` | `M_Scn_Snow` | `M_Scn_Fabric_Blue` | `M_Scn_Glow` |

## 7. 校验（P 组）

| 项 | 断言 |
| --- | --- |
| P1 | 占地尺寸：可走面 = n×格 − 0.015（±6 mm），墙体长度 = n×格 |
| P2 | 顶面高度：地形 0 / 平台 0.30 / 踏步 0.15 / 墙 1.20 / 护栏 0.32 |
| P3 | 材质只用统一三槽，且 ≤ 3 个（E2 同源） |
| P4 | `meta.grids` 与 `mod.grid` 一致 |
| P5 | 几何不越出自己的占地（压顶允许外挑 0.08） |
| P6 | `meta` 里的组件集合与 `modIds` 完全一致 |
| P7 | 墙段长度等差一格 |
| P8 | 地砖顶面严格 z=0（厨具的落位面） |

## 8. 已知边界

- 组件只覆盖**规则网格**。斜面、弧形墙、不规则悬崖没有对应件，需要时加新件而不是改现有件
- 立面收边只有「地砖侧面 0.002 的外凸条」，没有踢脚线级别的细节；远景够用，特写会薄
- `C_CEILING` 只在 1.20 高度有件，做封闭室内需要墙高一致；高低错层的顶没有
- 拼装器只认 `meta/layouts.json` 的矩形网格；斜放（非 90° 倍数）不支持
- 工作站只接受单格厨具（宽 ≤ 0.62）；出餐台 1.5 格、传送带 1.8 格要按两格件单独摆，
  不在 `stations` 里
- `preview_mod.py` 保留为接缝自测，不再是布局入口

## 9. 拼装器与关卡布局

`scripts/assemble_mod.py` 读 `meta/layouts.json`，按格坐标拼模块、按格心放厨具，
先跑 `mod_layout.validate_layout`（占地越界 / 重叠 / 未覆盖 / 工作站落位）再出 GLB。
纯 python 侧 `check_food` 的 `O7` 用同一套校验器，不依赖 Blender。

```bash
BLENDER_THREADS=4 $BLENDER -b --factory-startup -P scripts/assemble_mod.py -- --id all
# out/mod_demo/L_KITCHEN_SOLO.glb  / .png   5×5，4 件厨具
# out/mod_demo/L_KITCHEN_DUO.glb   / .png   7×6，7 件厨具 + 2×2 平台 + 踏步
# out/mod_demo/L_KITCHEN_TEAM.glb  / .png   9×7，10 件厨具 + 平台 + 踏步
```

布局 JSON 的字段：

| 字段 | 说明 |
| --- | --- |
| `grid` | `[列, 行]`，格距 0.60 |
| `cells[]` | `{id, gx, gy, rot}`；`gx/gy` 是占地最小格，`rot` 只允许 0/90/180/270 |
| `stations[]` | `{id, gx, gy, rot}`；只接受单格厨具，必须落在可放地面上 |
| `furniture[]` | 家具 `{id, gx, gy, rot}`；必须落在地砖、不压工作站 |
| `orders[]` | 推荐订单，引用已建菜品 ID |

家具从 `out/fur/` 导入，和厨具走同一条 `_import_station` 路径；三套布局共摆 7 件
（SOLO 绿植 / DUO 圆桌 + 圆凳 / TEAM 长桌 + 两把椅子 + 置物架）。家具是装饰层，
不参与可走面判定，`mod_layout` 只保证落在地砖、不压工作站、不重叠、不越界。

拼装器不实例化主题：主题是 5×5 的整块场景，比布局大。换主题按第 6 节换三个材质槽，
几何不动。
