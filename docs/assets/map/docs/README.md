> **交付包 `map_select_v1`** — 选关页非地形资产 88 件 + 模型设计文档。
>
> | 目录 | 内容 |
> | --- | --- |
> | `models/` | 88 个 GLB，未压缩，纯色 PBR，无 UV / 无贴图 |
> | `meta/` | `props.json` 逐件契约 · `scatter.json` 129 个散布实例（9 种）· `schema.json` 字段说明 |
> | `docs/` | 本文（交付说明）· `PLAN.md`（制作计划）· `REF_SKELETON_W1.md`（逐件形态依据）· `GODOT.md`（引擎接入）· `reference/` 代表渲染 |
>
> 地形（地表 / 道路 / 水面 / 崖壁 / 山体）**不在包内**，由 Godot 的 hex 网格生成。
> 下文路径已按包内结构调整：`out/map_glb` → `models/`，`out/map_meta` → `meta/`，`out/shot` → `docs/reference/`。
> 构建脚本仍留在仓库 `projects/map/scripts/`，包内不含。

# map · 选关地图资产（B1–B7，88 件全交付）

《胡闹厨房》选关页的非地形部分。**地形不在本库**——地表、道路、水面、崖壁由 Godot 的 hex 网格生成，
这里只做「摆在地形上的东西」。计划与分批见 [PLAN.md](PLAN.md)，逐件形态依据见 [REF_SKELETON_W1.md](REF_SKELETON_W1.md)。

## 交付内容

| 组 | 件数 | 面数 | 说明 |
| --- | ---: | ---: | --- |
| 骨架 | 21 | 18,624 | 车、旗、门锁、树石、屋帐、摩天轮风车 |
| W1 寿司街 | 9 | 15,688 | 寿司店、条纹摊、拉面摊、灯笼串、贩卖机、招牌、雨棚、樱树、寿司车 |
| W2 森林 | 7 | 6,068 | 巨树、树屋、蘑菇、木栈道、吊桥、营火、原木栅栏 |
| W3 嘉年华 | 7 | 12,448 | 大帐篷、旋转木马、售票亭、气球车、爆米花车、灯串拱门、小丑立牌 |
| W4 矿坑 | 6 | 6,604 | 水车、矿洞口、矿车、井架、矿坑招牌、矿石堆 |
| W5 太空 | 5 | 7,208 | 火箭、穹顶基地、巡视车、晶体簇、雷达天线 |
| W6 城堡 | 7 | 20,192 | 主楼（八角塔+密垛+青顶）、高塔、圆塔（开口）、门楼（券石拱门）、城墙、石拱桥、角楼 |
| DLC 六主题 | 19 | 28,792 | 中秋 3 / 冬日 3 / 春节 3 / 海滩 3 / 营地 3 / 地宫 4，每主题 3–4 件「章节识别件」 |
| B7 通用小件 | 7 | 864 | 木箱、木桶、灌木、花簇、树桩、短栅栏、路灯（MultiMesh 用，单件 ≤240 面） |
| **合计** | **88** | **116,488** | GLB 5.9 MB，纯色 PBR，无 UV / 无贴图，55 色色板 |

一张场景渲染：`docs/reference/map_shot_1920x1080.png`（未调色版 `*_raw.png`），1920×1080 / Cycles 96 spp / 正交 /
俯角 48° / 方位 -74° / ortho 78.2 m / 地块放大 1.42×（`ISLE`）/ 摆位展开 1.92（`S`）。
88 个 GLB 之外还有 **250 个散布实例**（松树 / 阔叶树 / 樱花 / 岩石 / 灌木 / 花簇 / 小件），
由 `assemble_shot.scatter()` 自动避让摆放。对照图 `docs/reference/compare_ref_vs_shot.png`。

一张城堡特写：`docs/reference/castle_shot_1600x1000.png`，同一套材质与光照，相机 50°/-64°，
用来和 `src/ref/map_castle_node.jpg` 逐项比对（`docs/reference/castle_compare.png`）。

## 与原版对齐的六条硬约束

原版（`src/ref/map_overview.jpg`）不是「一堆模型摆在草地上」，下面六条缺一条就不像。改渲染前先读。

| # | 约束 | 实现位置 |
| --- | --- | --- |
| 1 | **满幅**：土黄 hex 荒野铺满整幅，没有天空、没有悬空岛、没有蓝色背景 | `desert_field()` 铺 ±68 m；`fit_anchors()` 只按地块/物件定画幅 |
| 2 | **绿地是无缝整块**，边缘圆润、沿岸有 1 m 级起伏；绿色 hex 马赛克是错的 | `blob_pts()` 闭合 Catmull-Rom（18 控制点 + 法向扰动） |
| 3 | 绿地是**抬起的台面**，比荒野高 0.72 m，侧壁草色、底沿压深 | `island_mesh()` 四环截面；`DESERT_Z` |
| 4 | **俯角 48°**、方位 -74°（路面近水平微斜 ~15°），正交相机 | `ELEV` / `AZIM` |
| 5 | 主光来自**屏幕左上**、高度 42°，阴影落右下；暖色环境光兜暗部 | `setup_lights()` 按相机基向量算光向 |
| 6 | 出图必须过**暖调 + 强暗角**（角落压到 ~38%，且暗角偏暖） | `grade_shot.py` |
| 7 | **城堡是八边形塔 + 一圈密垛 + 两阶挑檐 + 青绿八角尖顶**，不是"圆柱套方盒"；圆塔顶是**开口**的，门楼是**券石拱门** | `build_map_w6.py`（对照 `src/ref/map_castle_node.jpg`） |

取色基准（参考图像素统计，非目测）：草 `#679338`、沙 `#9E8549`、路 `#6F7578`、树 `#405E21`。
渲染完用同一套掩膜再统计一次，误差控制在 ±6/通道内。

## 坐标与尺度契约

| 项 | 值 |
| --- | --- |
| 格 | flat-top hex，**边长 = 外接圆 R = 1.00 m**（宽 2.00 / 高 1.732） |
| 层高 | 0.60 m/层；崖壁按 2 层（`hex_grid.level` 可调，不要小于 0.4） |
| 原点 | 底面接地点中心，z = 0（车轮例外：原点在轴心） |
| 朝向 | +X 为正面，+Z 向上，导出后 Godot 里需绕 Y 转 -90° 才是 -Z 前向 |
| 旋转 | 只允许 60° 步进 |
| 占格 | `meta/props.json` 的 `cells` / `flat`，落位校验用 |
| 摆位 | 世界米，`assemble_shot.py` 的 `LAYOUT` / `scatter()`；`S` 是全局展开系数（现 1.92，`LAYOUT` 里写的是「格」） |
| 地块 | `ISLE` 是预览地块的放大系数（现 1.42），只影响渲染，不影响资产 |

## 命令

```bash
B=/Applications/Blender.app/Contents/MacOS/Blender
PY=python3

# 全量 44 件（DRACO=0 才能进 Godot）
BLENDER_THREADS=4 DRACO=0 $B -b --factory-startup -P projects/map/scripts/build_map.py

# 分批
... -P build_map.py -- --set core          # 骨架 21 件
... -P build_map.py -- --set w1            # W1 9 件
... -P build_map.py -- --set W2            # W2 7 件
... -P build_map.py -- --set W3            # W3 7 件
... -P build_map.py -- --set W4            # W4 矿坑 6 件
... -P build_map.py -- --set W5            # W5 太空 5 件
... -P build_map.py -- --set W6            # W6 城堡 7 件
... -P build_map.py -- --set DLC           # DLC 19 件
... -P build_map.py -- --set B7            # 通用小件 7 件
... -P build_map.py -- --only LS_VAN       # 单件

# 拼场景 + 出图（读 models 的 GLB，不是重新建模）
BLENDER_THREADS=4 $B -b --factory-startup -P projects/map/scripts/assemble_shot.py
... -- --res 960x540 --samples 24          # 快速看构图
... -- --probe                             # 不渲染，只打印各方位角下的投影包围盒

# 城堡特写（与参考图同角度，用于逐项比对）
$B -b --factory-startup -P projects/map/scripts/shot_castle.py -- --res 1600x1000 --samples 72
$PY projects/map/scripts/castle_compare.py

# 出图分两步：渲染落 *_raw.png，调色写到正式文件（--keep 可另存）
$PY projects/map/scripts/grade_shot.py docs/reference/map_shot_1920x1080_raw.png \
   docs/reference/map_shot_1920x1080.png
$PY projects/map/scripts/stack_compare.py projects/map/src/ref/map_overview.jpg \
   docs/reference/map_shot_1920x1080.png docs/reference/compare_ref_vs_shot.png
```

## 脚本

| 文件 | 职责 |
| --- | --- |
| `scripts/map_base.py` | 55 色色板（hex→linear）、材质、落地/烘焙、根节点与 GLB 导出 |
| `scripts/map_kit.py` | 图元：拱墙、双坡顶、条纹板、燕尾旗、寿司卷、风扇箱、灯笼、轮 |
| `scripts/build_map.py` | 骨架 + W1 共 30 件注册表与构建；写 `meta/props.json` |
| `scripts/build_map_w23.py` | W2 / W3 共 14 件，用 `REG` 列表被主脚本收编；含 `gore_prisms` 条纹帐篷顶 |
| `scripts/build_map_w6.py` | W6 城堡 7 件；含通用件 `stone_shaft` / `stone_box`（砌石分块）、`ring_wall`（无盖环墙）、`crenel_ring` / `crenel_circle`（垛口）、`arch_plate`（券洞墙） |
| `scripts/build_map_w45.py` | W4 矿坑 6 + W5 太空 5 + W6 石拱桥 / 角楼；含 `spoked_wheel`（水车轮）、`ico`（手噪石头） |
| `scripts/build_map_dlc.py` | B6 六主题 19 件 + B7 小件 7 件；含 `star`（五角星板） |
| `scripts/shot_castle.py` | 城堡特写渲染：固定的簇状摆位 + 草地圆盘 + 陪衬石树 |
| `scripts/castle_compare.py` | 参考图 / 自建城堡上下对拼，出 `docs/reference/castle_compare.png` |
| `scripts/assemble_shot.py` | 读 GLB 拼场景、造地块与 hex 荒野、避让散布、按锚点定画幅、单张渲染 |
| `scripts/grade_shot.py` | 出图后处理：暖调 LUT、饱和 +8%、椭圆暖色暗角 |
| `scripts/stack_compare.py` | 原版 / 成图上下对拼，出 `compare_ref_vs_shot.png` |

**踩过的坑，改脚本前先读：**

1. 手动改过 `location` / `scale` 的对象，`join` 前必须逐个 `transform_apply`
   （`map_base.bake_all`）。否则 `matrix_world` 是旧值，位移会被静默丢掉——旗面就这样掉到地上过一次。
2. 落地只抬「沉到地下」的件（zmin < 0），不能压悬空件：旗面是独立文件，
   本来就悬在 1.17 m，压下去会贴地。
3. 细杆一律 `bev=0`。倒角对 0.05 m 的杆子看不见，却让吊桥从 5,084 面涨到 908 面
   （`map_kit.beam` 默认已改为不倒角）。
4. **手写挤出体的侧面环绕方向必须是 `(上i, 下i, 下j, 上j)`**。写反了法线朝内，
   Cycles 不剔背面，但侧壁会渲成一条黑线——地块台面就这样白丢过一个版本。
5. 画幅不能用「所有物件包围盒」自动拟合：地块比物件大，拟合会被地块反推，
   镜头一拉远物件就缩成一片。现在用 `fit_anchors()`：横向按地块铺到 107%，
   纵向把地块南沿压到画幅 -2%，南北留白才和原版一致。
6. **`LAYOUT` 里的坐标是「格」，不是米**（乘 `S=1.5` 才是世界米）。按米写会整组飘到北岸沙地上，
   而且 `clear_zone()` 会连带清错东西。城堡第一版就这么飘出去过一次。
7. **石墙的"石块感"不能靠贴色差**。纯色平面之间差 3 档灰就变迷彩，差 1 档又看不见。
   正确做法：砌块按 0.008 m 内缩，缝里露一层深色内壳（`stone_shaft` / `stone_box` 的 `gap`），
   缝本身变成阴影线。块数也要按塔宽算：8 边形一面对边 1.2 m，一层 3 块就成砖墙了。
8. **垛口必须长在连续矮墙上**（`parapet` + `crenel_ring`），且齿宽 ≈ 间隙的 4~6 倍。
   只在塔身上摆一排方齿，齿之间会透光，读成"牙齿"而不是城墙。
9. **删除场景对象要「先收集再统一删」**。边遍历 `bpy.data.objects` 边 `remove()`，
   下一轮循环会拿到 `StructRNA of type Object has been removed`。
10. **`arch_plate` 的墙高必须 ≥ 起拱高 + 券半径**。石桥第一版写 `height=1.06, r=0.92, z0=0.30`，
   券顶比墙顶高 0.16，于是券墙从桥面里穿出来，渲染成一排肋条——而且桥面还压在券里。
11. **门脸不要开在 +Y**。相机在南侧（`AZIM=-74°`），矿洞口朝北等于没开，只看得到一个灰盒子。
   门、招牌、气闸一律朝 **-Y**。
12. **B7 小件一律 `bev=0`**。0.006 的倒角会把 48 面的栅栏吹到 456 面，直接破掉 MultiMesh 的 240 面上限。
13. **水面用 `water`（`#2C6470`），不要用 `sea`**。`sea` 太亮太饱和，铺在草地上读成游泳池；
   而且水面要和地面齐平（top ≈ +0.01），压出 6 cm 的边就会投一圈黑边。

## 与参考图的差距（明确没做到）

- **六边形偏小**：格边长按游戏网格定 1 m，原版地图上相对更大（约 1.6–2 m），
  所以荒野的蜂巢纹更密。这是玩法尺度的取舍，不是渲染问题。
- **物件相对地块偏小**：扩图后 88 件铺在约 64 格宽的地块上，原版约 22 格宽就放下全部内容。
  想要原版的「挤」，只能砍件数或缩地块——两条都与「世界更多」的玩法目标冲突。
- **面数超预算**：计划 38,000 / 上限 40,000，实际 116,488（约 2.9 倍）。
  超的主要是砌石分块（城堡 20,192 面）与「每件都带倒角 + 高分圆」的散件。
  B7 已压到 864 面 / 7 件，可以进 MultiMesh；其余件按 88 个独立 GLB 算，draw call 不是瓶颈。
- **城堡与参考仍差一档**：形制（八边形塔 / 密垛 / 挑檐 / 青顶 / 开口圆塔 / 券石拱门）对上了，
  但参考图的城堡是「连续厚重的墙体包着一组塔」，我的是「若干独立塔 + 一段墙 + 桥 + 角楼」，体量咬合仍不够。
  另外参考图右侧的门楼是米黄砂岩，我统一用了灰绿石。
- **DLC 只有「识别件」**：每主题 3–4 件，没有氛围件（灯串、摊位棚、地面装饰）。
  远看能靠剪影认出主题，近看是孤零零几个物件。
- **荒野没有台地台阶**：原版沙地上有抬起的层级台地（hex 台阶 + 斜坡边），
  这里只做了单层平面倒角。用 `union_prism()` 补，但需要额外的边界提取与阴影调校。
- **地面是预览件**：`assemble_shot.py` 里的地块、水塘与 hex 荒野只为让模型有落脚点，
  不是交付物；真实地形在 Godot 侧生成（地块轮廓照 `BLOB_CTRL` 复刻即可）。
- **没做的 3D**：关卡编号、星级、预览图、锁的「需 X 星」提示——全是 UI。
- **旗面图案**是色块拼的，不是贴图；四型只区分颜色与图标，远看能分，近看粗糙。
- **没有 LOD、没有骨骼**：树的「被车挤歪」用 1 个根部 pivot，引擎 tween。

## 下一步

件数已经齐了（88/88），剩下的是**校验与接入**，顺序不能反：

1. **补 `check_map.py`**（PLAN 第 6 节的 A–G 七组）。现在 88 件从没跑过验收：
   非流形、法线、原点 z=0、包围盒 vs `props.json`、槽数、`cells`/`flat` 自洽，一条都没验。
   脚本还没写，这是最大的一处空白。
2. **补 `pack_map.py`**：经 `dist_kit` 写 `dist/map/`，校验红灯不写。
3. **`hex_grid.gd` + `hex_world.tscn`**：铺 1,100 格 + 300 实例 + 车绕行，60 fps @1080p 是硬指标。
4. 面数若要回到 40,000 以内：优先给城堡砌石降档（`rows/cols` 减半，或远塔改用 `stone_box` 单层），
   其次砍 B7 以外的倒角（`bev` 0.018 → 0）。

城堡若要继续贴近参考，按这个顺序改：① 主楼与门楼之间补一段「转角墙」让两塔咬合；
② 门楼换砂岩材质（新增 3 个色 key）；③ 主楼底再加一圈 0.3 m 的石基台阶。
