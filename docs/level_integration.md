# 全部关卡接入指南

本指南覆盖关卡场景、规则资源、选关登记、存档和验证。路径以 `wecook/` 为项目根目录。用 Godot 导入 `wecook/project.godot`，按 F5 进入主页，点 Play 打开选关地图：开着小车沿航线走到关卡标记旁，按 E 进入该关。

## 新关卡接入步骤

1. 在 `levels/level_XX/` 建立 `kitchen.tscn` 和 `level_XX.tres`。可以像第二关一样继承已有厨房场景，覆盖工位和起点的位置，或按同样的节点接口搭建独立场景。
2. 给场景指定 `level_rules`。场景使用 `kitchen/world/kitchen.gd`，并提供 `World/Stations`、`World/Camera`、`World/Cook`、`World/Cook2`、`World/Spawn` 和 `World/Spawn2`。支持 3–4 人时加入 `World/Spawn3` 和 `World/Spawn4`，厨房按出生点生成额外厨师。每个工位配置唯一的 `station_id`、工位类型及适用的食材。
3. 在规则资源配置班次时长、订单有效期、盘子数量、加工时间、菜谱和星级阈值。`order_schedule` 每项用 `Vector2i(出单秒数, 菜谱下标)` 表示，按时间排序，菜谱下标从 0 开始。当前练习流程要求首项菜谱为红椒，订单栏最多同时显示 4 张订单。`LevelDefinition.validation_error()` 会调用资源的 `validation_error()` 检查配置。
4. 在 `levels/level_XX/definition.tres` 新建关卡定义，填写 `id`（稳定 ID，例如 `level_03`）、`title`、`scene_path` 和 `rules`，再在 `game/game.tscn` 的 `Game.level_definitions` 数组里按显示顺序加入该资源。`LevelCatalog` 会检查空 ID、重复 ID、场景是否存在和规则配置；有问题的条目在选关页置灰并显示原因，其余关卡仍可进入。存档按 ID 隔离，自动使用 `user://<关卡 ID>.cfg`。
5. 从主页进入选关地图，把小车开到新关的标记旁，分别确认练习、单人和同屏双人能使用正确的布局与规则。走通关键工位和出餐链，核对暂停、重开、结算、返回选关及纪录的读取。

## 现有关卡示例

| 关卡 | 场景与规则 | 正式班次 |
| --- | --- | --- |
| 第一关 | `levels/level_01/kitchen.tscn`、`levels/level_01/level_01.tres` | 165 秒，7 张订单，星级阈值 340／560／780 |
| 第二关 | `levels/level_02/kitchen.tscn`、`levels/level_02/level_02.tres` | 继承第一关的厨房节点，调整起点和工位布局。150 秒，6 张订单，星级阈值 340／560／740 |

## 操作与第一关流程示例

| 操作 | 键位 |
| --- | --- |
| 单人移动与交互 | WASD 或方向键移动，E 或空格交互 |
| 同屏双人 | P1 用 WASD 和 E／空格，P2 用方向键和 /（斜杠）或数字键盘 0 |
| 开局、暂停、重开 | Enter 开始单人挑战，T 进入练习，Esc 暂停或继续，R 重开当前模式 |
| 选关地图 | WASD 或方向键驾驶小车，驶近标记后 E 或空格进入该关，Esc 回到主页 |

拿取食材并在砧板放下，空手按住交互直到切好。松开后再按一次取回，下锅烤制。拿空盘到炉台取出熟菜，再送到出餐口。拼盘需要将烤红椒和烤月菇分别加入同一个盘子，装盘顺序任意。

出餐后盘子进入水槽，空手长按交互可洗回盘架。烧焦的食物可空手从炉台取出再扔掉。倒掉已经装盘的菜会把盘子送回水槽。备餐台可以暂存食材和盘子，也可供双人交接。

第一关至少交付 3 道菜并取得 340 分即可通关。订单逾期扣 15 分并重置连单，结算会列出到关门时仍开放的订单。单人和同屏双人分别保存最高分及星级。

## 工程入口

下表及 UI 场景表中的路径相对于 `wecook/`。

| 文件 | 负责内容 |
| --- | --- |
| `levels/level_XX/level_XX.tres` | 各关卡的菜谱、出单时间、分数目标和各工位计时。 |
| `levels/level_XX/definition.tres` | 关卡登记：稳定 ID、选关标题、场景路径和规则资源。 |
| `kitchen/rules/kitchen_state.gd` | 物品流转、菜谱匹配、工位加工、排单、计分和结算。 |
| `game/game.tscn` / `game/game.gd` | 项目入口、页面切换和选关。 |
| `game/shift_controller.gd` | 关卡加载与卸载、开局和重开、菜单行为和正式结算。 |
| `game/level_catalog.gd` | 顺序注册表：判空、按 ID 查重、校验场景与规则，输出可用状态。 |
| `kitchen/world/kitchen.gd` | 共用班次模拟、角色与工位交互、客机 3D 显示。 |
| `game/online_session.gd`、`game/netlink_connection.gd` | 房间成员、加载确认、联机输入、掉线和 NetLink 连接。 |
| `game/kitchen_snapshot.gd`、`kitchen/world/kitchen_replication.gd` | 快照编解码、关卡配置核对与客机状态应用。 |
| `ui/kitchen_presenter.gd` / `ui/kitchen_coach.gd` | 把对局状态和提示整理成 UI 显示数据。 |
| `game/kitchen_record.gd` | 单人、同屏双人和联机纪录的本地读写。 |
| `levels/level_XX/kitchen.tscn` / `actors/cook.tscn` | 可编辑的厨房关卡和可复用的 3D 角色场景。 |
| `levels/components/*.tscn` | 可复用的工位布景组件和排开比对的预览场景。 |

## 关卡组件

`levels/components/` 存放拼好的工位布景。每个场景以 `Node3D` 为根，内部只有 GLB 实例和标记点，实例化到 `World/Stations/<工位>/Visual` 后可以整体移动、旋转。

| 组件 | 组成 | 用途 |
| --- | --- | --- |
| `prep_counter.tscn` | `FU_COUNTER` + `K_CUTTING_BOARD` + `K_KNIFE` | 切配台，砧板顶面 0.976 m |
| `stove_counter.tscn` | `K_STOVE` + `K_PAN` | 炉灶，主灶和副灶共用同一场景 |
| `ingredient_counter.tscn` | `FU_COUNTER` + `K_INGREDIENT_CRATE` | 备料台，箱口嵌进台面，食材种类由工位配置 |
| `transfer_counter.tscn` | `FU_COUNTER` ×2 | 交接台，台面留白可放盘 |
| `sink_counter.tscn` | `FU_COUNTER` 底座 + `K_SINK` | 洗盘台，槽沿 0.96 m |
| `serving_counter.tscn` | `K_SERVING_COUNTER` | 出餐台，托盘区 0.72 × 0.56 m，舱门朝过道 |
| `dock_floor.tscn` | `T_TILE_A` / `T_TILE_B` 各 2 | 2 × 2 地砖段，可按 0.60 m 模数连续拼 |
| `dock_edge.tscn` | `W_WALL_LOW` ×4 + `W_POST` ×2 + `P_CRATE` + `P_BARREL` | 边缘装饰组，3.0 m 一段的护栏、立柱和货箱 |

`preview.tscn` 把八个组件排成一行，附带标签和与关卡一致的平行投影相机，用来比对尺寸、台面高度和俯视轮廓。

约定：

- 根节点在工位原点（底面中心，Y 向上），模型正好占满 `station_shape` 的 1.65 × 1.15 米槽位，台面 0.907 m。
- `Surface` 标记点标出道具落位平面，与工位 `ItemAnchor` 同高：切配、备料、交接、洗盘、出餐为 0.976 m，炉灶取锅沿 1.107 m。`stove_counter` 另有 `PanContent`，`transfer_counter` 有 `PlateZone`，`serving_counter` 有 `TrayZone`。
- 组件只负责模型。`station_id`、`Collision`、`reach_size`、`ItemAnchor`、`Selection` 和标签留在工位上，道具、订单、计分和加工状态仍由 `kitchen_state.gd` 驱动。
- 素材包的原尺寸是 0.36 m 高的样板台，因此台面类组件按工位尺寸逐轴缩放；码头布景保持素材包 0.60 m 模数不缩放。
- 码头布景的根节点在行走面上（地砖顶面 y=0），与甲板顶面直接对齐；其余组件的根节点在底面。
- 砧板换成深色木料，避免和 `FU_COUNTER` 的浅木同色、俯视时看不出切配区。

第一关已把 `Prep`、`GalleyStove`、`AuxBurner` 的 `Visual` 换成组件实例，第二关继承同一场景，因此一并生效。

## 独立 UI 场景

| 页面 | 场景 |
| --- | --- |
| 主页 | `ui/home.tscn` |
| 选关地图 | `ui/level_select.tscn`（地图绘制 `ui/shift_map.gd`，关卡标记 `ui/level_marker.gd`，小车 `ui/level_truck.gd`，底部卡片 `ui/level_card.tscn`） |
| 对局 HUD | `ui/gameplay_hud.tscn` |
| 暂停菜单 | `ui/pause_menu.tscn` |
| 练习结算 | `ui/practice_result.tscn` |
| 正式结算 | `ui/shift_result.tscn` |

每个页面都可以在 Godot 编辑器中打开，并按 F6 单独预览。页面通过信号发出开始、暂停恢复、重开或返回等操作，正式结算和 HUD 接收整理好的显示数据。主页等待玩家选择模式后才实例化厨房，从结算返回时会卸载厨房与 HUD。

选关地图是纯 Control 页面加一个 Node2D 世界层：海面、六边形岛屿、黄色道路和码头由 `ui/shift_map.gd` 程序化绘制——岛屿按 `ISLAND_RADIUS` 取落在圆盘内的六边形格子，先画侧面再画顶面做出厚度，边框格自动换成沙滩色，四角放树、石头或灌木。道路宽度由 `LANE_HALF` 决定，外圈是土路肩、中间是黄色路面、中心有白色虚线，行走判定与绘制用同一组常量。关卡标记按注册顺序落在预设航点上，金币圆牌加旗子，只有停靠的那一关会展开完整标题，其余只显示编号。

小车用加速度积分移动并带轴分离滑动，驶出海面时会被挡住。相机把小车放在屏幕中心偏下 54 像素，给上方的旗子和标题留出空间，靠近世界边缘时贴合边界。标记顺序与卡片顺序一一对应，所以重复 ID 的无效条目也有自己的灰卡。

## 模型和联机接入

替换角色模型时保留 `Avatar/HandAnchor`，角色初始模型正面朝 +Z。替换工位模型时修改 `World/Stations/<工位>/Visual`，按模型大小调整独立的 `Collision`、`reach_size` 和 `ItemAnchor`。已有的拼装件见[关卡组件](#关卡组件)。可在厨房场景的 `item_models` 中指定食材、盘子及成品模型。模型来源和元数据见[素材资料](README.md#素材资料)。

本地输入与房主汇集的远端输入都由 `Kitchen.step_shift` 处理。本地场景测试可继续调用 `Kitchen.start_shift`。联机房主计算 3D 角色和厨房规则，依据房主上的角色位置判断工位可达性。客机按房主发送的班次快照展示角色、手持物、工位、订单和分数。

联机验证时让所有玩家使用同一版本，确认各席位出生位置互不重叠，且每个工位可达。Esc 只打开本机菜单，班次继续计时。客机离开后仍有两人时可以继续，空盘回盘架，装菜的盘子回水槽。正常完赛的联机分数按开局人数单独记入各自本地纪录。房间配置和测试命令见[工作区 README](../README.md#netlink-联调)。

## 验证

在工作区根目录运行以下命令。现有键盘流程测试覆盖第一关和选关切换，都使用单独的存档路径；选关测试还会开动小车、验证海面阻挡、标记聚焦和 E 键开局。新增关卡还需把小车开到该关标记旁，按接入步骤逐项验证。

```sh
godot --headless --path wecook --script res://tests/kitchen_rules_test.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/level_01_flow.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/level_select_flow.gd
```
