# 引擎接入 · 选关页（Godot 4.7.2）

《胡闹厨房》选关地图的可运行版本：hex 网格地形 + 88 件 GLB + 选关交互 + 2D UI。
摆位数据只有一份（`scripts/map_data.gd`），Blender 渲染和引擎都读它。

## 跑

```bash
GD=/Users/qix/Code/godot/4.7.2/Godot.app/Contents/MacOS/Godot
cd /Users/qix/Code/3d/projects/map/godot

$GD --path .                                  # 打开选关页
$GD --path . -- --verify                      # 无头自检：格数 / draw call / 关节数
$GD --path . --resolution 1920x1080 -- --shot=/tmp/shot.png   # 出一张图后退出
```

首次在编辑器里打开会重新导入 88 个 GLB（约 1 分钟），属正常。

## 操作

| 键 | 作用 |
| --- | --- |
| `←` `→` / `A` `D` | 上一关 / 下一关 |
| `Enter` / `Space` | 进入关卡（关卡本体未接入，只弹提示） |
| 鼠标左键点节点 | 直接选中 |
| 鼠标右键 / 中键拖动 | 平移镜头 |
| 滚轮 | 缩放 |
| `T` | 餐车自动巡游所有节点 |
| `F` | 镜头复位到参考图构图 |
| `U` / `R` | 调试：全解锁三星 / 重置进度 |

进度存 `user://map_progress.json`。默认 1-1 三星，所以右上角是 `003`，与参考图一致。

## 构图对齐

默认画面逐点对 `docs/reference/map_overview.jpg`：

- 正交相机，俯角 48°、方位 -74°，一屏宽 44 m
- 城堡在左上，路面从门楼向右下走约 20°，餐车停在路右端
- 寿司街在车右侧，`1-1` 贴地编号在节点右下方的草地上
- 左侧留大片土黄荒野，右上/左上各有一块台地

坐标一律用 Blender 轴序写（`scripts/map_data.gd`），Godot 侧统一 `(x, y, z)_b → (x, z, -y)_g`，
yaw 直接是 `rotation.y`，与 Blender 场景逐点等价——**不要**再额外转 -90°。

## 改摆位的流程

摆位只动 `scripts/map_data.gd`，改完必须走这三步：

```bash
cd /Users/qix/Code/3d
python3 projects/map/scripts/check_layout.py                 # 1. 体检：穿模/压路/出界/编号被挡
/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup \
    -P projects/map/scripts/render_select.py -- --res 1920x1080 --samples 48   # 2. 渲染
python3 projects/map/scripts/hud_overlay.py                   # 3. 调色 + 叠 2D UI
```

第 2 步会重写 `assets/meta/scatter.json`——散布（松/树/石/小件）的位置由渲染脚本算好写进去，
引擎读同一份，所以渲染图和引擎里的树石位置完全一致。**改了 `SCATTER` / `SCATTER_KEEPOUT` /
`LAYOUT` 之后不重跑渲染，引擎里的散布就会是旧的。**

`check_layout.py` 的判定：穿模深度 > 0.15 m、件中心离路中线 < 路半宽、件中心在地块外、
编号文字矩形（3.6 × 2.1 m）被件压住。同一组装（城堡各件、矿坑、森林等）内部的咬合不算穿模。

## 文件

| 文件 | 职责 |
| --- | --- |
| `scripts/hex_grid.gd` | flat-top hex（R=1.00 / 层高 0.60），公开 API 只有 `cell_center` / `ground_y` / `set_cell` |
| `scripts/terrain.gd` | 往网格里填地块 / 荒野 / 台地 / 水塘，另造路面与荒野底板 |
| `scripts/map_data.gd` | 相机、地块轮廓、道路、摆位、散布、关卡表——改摆位只动这里 |
| `scripts/props.gd` | GLB 运行时加载；静态件按材质合并、散布件走 MultiMesh |
| `scripts/level_select.gd` | 主控：场景、节点、车、相机、输入、关节动画 |
| `scripts/hud.gd` | 罗盘 / 星数 / 橙色房子标 / 底部面板 |

仓库侧（`../scripts/`）：

| 文件 | 职责 |
| --- | --- |
| `render_select.py` | 解析 `map_data.gd` → Blender 搭同款场景 → Cycles 出图 + 写 `select_meta.json` / `scatter.json` |
| `hud_overlay.py` | 按 `hud.gd` 逐条复刻 2D UI，叠到调色后的渲染图上 |
| `check_layout.py` | 摆位体检 |
| `grade_shot.py` | 暖调 LUT + 饱和度 + 椭圆暗角 |

## 性能口径

- 静态件按**材质名**合并成一张网格，88 件从 ~470 个 draw call 压到 ~55
- 散布件（松/树/石/B7 小件）全部走 MultiMesh
- 带关节的 9 个件留活节点（摩天轮 / 风车 / 旋转木马 / 城门 / 车门 / 树 / 龙灯）
- 地形按类型合并成 3 张网格，不建碰撞体，车轮高度走 `ground_y()` 解析采样

## 已知未验

本工程**没有在 Godot 里跑过最终验收**（按要求未启动引擎）。GDScript 只用独立解析器
（gdtoolkit）做过语法检查，语义和 API 调用未验。以下几项需要实跑确认：

1. 材质按名归并是否真的把 draw call 压到 ~55
2. 星级星形的朝向（相机 up 向量）
3. 6 件悬空件（`MOONCAKE`/`BOARDWALK`/`PINE`/`MN_CART`/`SP_ROVER`/`WIN_SLED`）的 `GROUND_FIX` 是否够
4. `scatter.json` 读取路径在导出包里是否可读（`FileAccess` 读 `res://` 原始文件）

渲染图本身（`../docs/reference/select_page_1920x1080.png`）是 Blender 出的，不代表引擎的实时画面：
光照模型、阴影软硬、抗锯齿都不同。
