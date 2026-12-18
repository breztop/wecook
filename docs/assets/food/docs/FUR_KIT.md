# 家具库 FURNITURE · 13 件

主题只出地面、背板、标志物和招牌；工作站只出灶台、砧板、盘子这些「玩法件」。
两者之间缺的是**家具层**——桌子、椅子、架子、地毯、灯具——关卡里除了机器，
没有任何生活痕迹，厨房看起来像仓库。这个库补的就是这 13 件。

    out/fur/*.glb          13 个 GLB（未压缩，DRACO=0）
    out/food_meta/components.json   逐件尺寸 / 包围盒 / 材质 / 占地
    meta/furIds + meta/furGrid      家具清单与格数

## 1. 口径

| 项 | 值 |
| --- | --- |
| 格距 | 0.60 m（与 food 全库一致） |
| 原点 | 底面中心，`bboxGltf[0][1] = 0` |
| 轴向 | Blender Z-up，导出 glTF Y-up；`+X` 前 / `+Y` 左 |
| 最高件 | 置物架 1.10（墙高 1.26，不会穿顶） |
| 材质 | 共用 40 槽色板，不新建材质 |
| 面数 | 合计 5,500，最大单件 1,440（盆栽） |
| 体积 | 合计 177 KB |

家具**不做关节**：抽屉、柜门都是关着的静态件。要开合再按厨具的关节约定加空节点，
现在没有玩法需求，不预先加。

## 2. 清单

| ID | 中文 | 尺寸 W×H×D（m） | 占地 | 面数 |
| --- | --- | --- | --- | ---: |
| `FU_TABLE_ROUND` | 圆餐桌 | 0.56 × 0.34 × 0.56 | 1×1 | 920 |
| `FU_TABLE_LONG` | 长餐桌 | 1.14 × 0.34 × 0.56 | 2×1 | 344 |
| `FU_CHAIR` | 餐椅 | 0.36 × 0.49 × 0.37 | 1×1 | 516 |
| `FU_STOOL` | 圆凳 | 0.30 × 0.24 × 0.30 | 1×1 | 408 |
| `FU_BENCH` | 长凳 | 1.10 × 0.23 × 0.30 | 2×1 | 48 |
| `FU_BOOTH` | 卡座 | 1.14 × 0.65 × 0.52 | 2×1 | 356 |
| `FU_SHELF` | 置物架 | 0.55 × 1.10 × 0.27 | 1×1 | 456 |
| `FU_CABINET` | 矮柜 | 0.58 × 0.50 × 0.51 | 1×1 | 144 |
| `FU_COUNTER` | 备餐台 | 0.56 × 0.36 × 0.56 | 1×1 | 344 |
| `FU_RUG` | 地毯 | 1.16 × 0.01 × 1.16 | 2×2 | 60 |
| `FU_LAMP` | 落地灯 | 0.34 × 0.94 × 0.34 | 1×1 | 404 |
| `FU_MENU_BOARD` | A 字菜单牌 | 0.50 × 0.70 × 0.34 | 1×1 | 60 |
| `FU_PLANT` | 盆栽 | 0.28 × 0.56 × 0.29 | 1×1 | 1,440 |

高度是按角色 0.78 m 反推的，不是现实 1:1：现实 0.75 m 的餐桌压到 0.34，
椅子坐面 0.20，和台面 0.39 / 墙 1.26 同一套比例。直接按现实尺寸建，
角色站过去会只到桌沿。

## 3. 构建

```bash
BLENDER_THREADS=2 DRACO=0 $BLENDER -b --factory-startup \
    -P projects/food/scripts/build_fur.py

# 只重建某几件
BLENDER_THREADS=2 DRACO=0 $BLENDER -b --factory-startup \
    -P projects/food/scripts/build_fur.py -- --ids FU_CHAIR,FU_PLANT
```

`build_fur.py` 与 `build_mod.py` 走同一条 `build_cw.build_one` 路径，只换三处：
注册表 `fur_kit.FUR_BUILDERS`、产物目录 `out/fur`、`kind='furniture'`。
没有单独的导出 / 减面逻辑，所以材质槽、轴向、包围盒口径和厨具完全一致。

## 4. 摆进关卡

`meta/layouts.json` 的每套布局多一个 `furniture[]`：

```json
"furniture": [
  {"id": "FU_TABLE_LONG", "gx": 2, "gy": 3, "rot": 0},
  {"id": "FU_CHAIR", "gx": 2, "gy": 4, "rot": 0}
]
```

`gx/gy` 是占地最小格，`rot` 只允许 0/90/180/270。`mod_layout.validate_layout`
会卡四条：

1. 家具必须整块落在地砖（`T_TILE_*`）上，不能落在平台/台阶/墙/散件格；
2. 不能压住工作站；
3. 两件家具不能重叠；
4. 不能越界。

拼装器 `assemble_mod.py` 从 `out/fur/` 导入 GLB，按格心放置，和厨具同一条路径：

```bash
BLENDER_THREADS=2 $BLENDER -b --factory-startup \
    -P projects/food/scripts/assemble_mod.py -- --id all
# out/mod_demo/L_KITCHEN_{SOLO,DUO,TEAM}.glb / .png
```

当前三套布局摆了 7 件：SOLO 一盆绿植；DUO 圆桌 + 圆凳；TEAM 长桌 + 两把椅子 +
置物架。家具是装饰层，不参与可走面判定——角色绕不过去属于关卡设计，
校验器只保证「放得下、不压工作站」。

## 5. 不做的

- **不做室内隔断 / 吧台**：那属于场景模块（`W_WALL_LOW`、`K_SERVING_COUNTER`），
  家具库只收可移动的桌柜椅架。
- **不做发光体**：落地灯里那圈 `M_Scn_Glow` 只是自发光材质，不带 Light 节点；
  引擎要真实照明自己加灯。
- **不做抽屉/柜门开合**：静态件，没有关节。
- **不做主题专属家具**：13 件是通用款；主题色靠材质槽换，不按主题各建一套。
