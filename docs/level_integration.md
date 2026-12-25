# 全部关卡接入指南

本指南覆盖关卡场景、规则资源、主页选关、存档和验证。路径以 `wecook/` 为项目根目录。用 Godot 导入 `wecook/project.godot`，按 F5 从主页进入关卡。

## 新关卡接入步骤

1. 在 `levels/level_XX/` 建立 `kitchen.tscn` 和 `level_XX.tres`。每关单独布置房间，背景和小组件可以复用。参考前三关的场景分层。
2. 给场景指定 `level_rules`。场景使用 `kitchen/world/kitchen.gd`，并提供 `World/Stations`、`World/Camera`、`World/Cook`、`World/Cook2`、`World/Spawn` 和 `World/Spawn2`。每个工位配置唯一的 `station_id`、工位类型及适用的食材。
3. 在规则资源配置班次时长、订单有效期、盘子数量、加工时间、菜谱和星级阈值。`order_schedule` 每项用 `Vector2i(出单秒数, 菜谱下标)` 表示，按时间排序，菜谱下标从 0 开始。练习使用首项菜谱，订单栏最多同时显示 4 张订单。主页通过 `validation_error()` 检查资源的配置。
4. 在 `levels/catalog.gd` 按顺序注册名称并补充翻译。在 ui/map_layout.gd 配置区域和停车点，更新战役星数、关卡数和联机地图数据长度。同步更新服务端公开房间及日志范围，调整联机版本后验证新旧客户端隔离。
5. 从主页选择新关，分别确认练习、单人、同屏双人和局域网双人能使用正确的布局与规则。走通关键工位和出餐链，核对暂停、重开、结算、返回主页及纪录的读取。

## 现有关卡示例

下表列出单人基础分数。双人共享 [difficulty.tres](../wecook/levels/shared/difficulty.tres)，单关可给 `duo` 指定不同资源。三、四人预留 `trio` 和 `quartet`，当前只支持最多两名玩家。

双人星级按基础分分别乘 2、2.5、3。三星超过满连击总分的 90% 时，三档同比缩小，分数向下取 5 的倍数。修改 `multipliers`、`cap`、`reward_scale`、`combo_bonus`、`combo_limit`、`expiry_penalty` 可调整倍率、上限、菜价、连击及超时扣分。调整后同步更新双人阈值测试。

| 关卡 | 时长、订单与最低交付 | 每单时限、烧焦宽限与星级分数 |
| --- | --- | --- |
| 01 刺身小街 | 135 秒，14 张订单，至少 3 单 | 每单 46 秒，无炉灶，星级 340／560／780 |
| 02 运河寿司 | 160 秒，12 张订单，至少 3 单 | 每单 60 秒，煮熟后继续加热 16 秒烧焦，星级 360／600／840 |
| 03 茶屋 | 175 秒，14 张订单，至少 3 单 | 每单 60 秒，煮熟后继续加热 16 秒烧焦，星级 360／620／860 |
| 04 茶香庭院 | 197 秒，14 张订单，至少 4 单 | 每单 75 秒，煮熟后继续加热 18 秒烧焦，星级 420／650／900 |
| 05 双灯塔 | 222 秒，16 张订单，至少 4 单 | 每单 75 秒，煮熟后继续加热 18 秒烧焦，星级 440／690／940 |
| 06 花灯长街 | 213 秒，16 张订单，至少 4 单 | 每单 72 秒，煮熟后继续加热 18 秒烧焦，星级 460／710／980 |
| 07 极光驿站 | 227 秒，18 张订单，至少 5 单 | 每单 69 秒，煮熟后继续加热 18 秒烧焦，星级 520／760／1020 |
| 08 翡翠港 | 346 秒，18 张订单，至少 5 单 | 每单 105 秒，煮熟后继续加热 24 秒烧焦，星级 540／790／1080 |
| 09 流星航线 | 305 秒，20 张订单，至少 5 单 | 每单 84 秒，煮熟后继续加热 24 秒烧焦，星级 560／820／1120 |
| 10 海岛盛宴 | 345 秒，22 张订单，至少 6 单 | 每单 87 秒，煮熟后继续加热 24 秒烧焦，星级 650／910／1200 |

## 工位与节奏

### 加工时间与补单

- 默认切菜 4.6 秒，煎炒和油炸 6.5 秒，煮饭和意面 11 秒。可在关卡资源中分别修改 `chop_time`、`cook_time`、`boil_time`。
- 订单栏满四单时，后续订单排队，显示后才开始计时。正式局清空订单栏时立即提前发下一单，从实际发单时开始倒计时。排期耗尽后按原顺序补漏单，完成排期规定的交付数或时间到就结算。练习仍只发一单。

### 洗盘与沥水

- `plate_stock` 是全关净盘初始总数，多座盘架均分，余数按注册顺序分配。前两关各有两只，出餐后自动回架。设置 `auto_plates = true` 和 `plate_stock = 0` 可启用无限盘架，常显六只。往垃圾桶倒菜后，空净盘仍在手里。
- 手洗关卡另放一个 `kitchen/components/returns.tscn`（工位名 `returns`）。出餐后脏盘叠在收集台，空手一次取走整摞，可在空工作台暂放。送到水槽后长按交互逐只清洗。移动平台上的收集台也要登记到平台。

- 第 3 至 10 关直接放置一个 `kitchen/components/sink.tscn`，占 1×2 格。水槽 `sink` 是原点，沥水架 `drain` 在本地 +X 方向 1.18 米处，旋转根节点即可改变朝向。进入关卡时两个碰撞体会转为同级，移动平台需同时登记两个站点。洗好的盘子只能从沥水架取走。

### 锅具与装盘

- 空锅、加热中、煮熟或烧焦的煮锅和煎锅都可以端到空工作台，离火暂停计时，放回对应灶台继续。煮锅加热时合盖，煮熟后开盖。烧焦后端锅去垃圾桶倒掉食物，保留空锅。熟食须用盘子盛取，也可端锅对准盘子装盘，再把空锅放回灶台。海苔先放在盘上再加饭。炸锅固定，熟食直接用盘子取。

### 食材箱与出餐口

- 从 `kitchen/components/stock/` 选择具体食材场景，为实例分配独立站点 ID。出餐口使用 `pass.tscn`，`pass_style` 选 Bell 或 Conveyor。单格用 Single。双格沿本地 +X 相隔 1.18 放置 Start 和 End，朝向相同，分别设置站点 ID。Start 绘制完整台面，两个格子都能交付。

## 前三关的房间分层

直接打开 `levels/level_01/kitchen.tscn`、`levels/level_02/kitchen.tscn` 或 `levels/level_03/kitchen.tscn`。十关各自保存厨房场景。第 1 关的 `World/Interior` 引用 `art/market.tscn`，包含店面、招牌、出餐窗和地面镶边。`World/Street` 引用 `art/harbor.tscn`，包含水面、码头、小船和远景。可双击对应子场景编辑。下表中的独立装饰分层适用于第 2、3 关。第 4 至 10 关通过 `World/Motion` 管理机关。

| World 下的节点 | 调整内容 |
| --- | --- |
| Structure/Tiles、Walls、FloorTrim | 地砖、边墙与地板包边。改房间尺寸时同步更新根节点的 bounds 半径、墙碰撞与全景相机。 |
| Stations、Spawn、Spawn2 | 工位和两名厨师的起点。各工位按 1.18 米网格摆放，移动实例时模型、交互锚点和碰撞一起移动。 |
| Interior、Signage、Props | 窗框、帘子、店铺图案和小陈设。鱼市挂鱼牌、运河店用浪纹和系船桩、茶屋摆茶碗和杯子。 |
| Decor、Street、Foreground、Skyline | 沿街摊位、栈道、近景和远处店铺。可以分层隐藏，不影响工位判定。 |
| Lighting、Environment、Camera | 主光、补光、环境和默认全景。联机跟随以这台相机为基准。 |

工位组件位于 `kitchen/components/`。修改组件会影响所有使用它的房间。只改一关时，在对应房间调整实例和导出属性，保留唯一的 station_id。桌面物品、加工进度和高亮由运行时状态驱动。

## 操作与第一关流程示例

| 操作 | 键位 |
| --- | --- |
| 单人移动与交互 | WASD 或方向键移动，E 或空格交互 |
| 同屏双人 | P1 用 WASD 和 E／空格，P2 用方向键和 /（斜杠）或数字键盘 0 |
| 开局、暂停、重开 | 靠旗按 Enter 或 E 开局，单人测试页按 T 练习，Esc 暂停或继续，R 重开当前模式 |

1. 刺身小街从左侧箱子拿鱼或虾，放在两座备餐岛的砧板上，按住交互切好。松开再按取回，去右下角盘架装盘，送到右侧任一出餐口。前两关自动回盘。
2. 运河寿司在下排四个灶台煮米，中央长台切鱼，拿鱼片、熟饭、海苔装在同一只盘子里。可以交换半成品、换锅或端锅离火暂停加热。烧焦后去垃圾桶倒掉，锅可复用。
3. 茶屋由纵向传菜台分隔，左右两边可绕行。按订单做黄瓜寿司或虾刺身。出餐后从收集台端起脏盘，送到左侧水槽并长按洗盘，去水槽旁的沥水架取净盘。练习要完成出餐和洗盘。

联机跟随本机厨师，滚轮或右上角菜单中的「视野」可切到全景。单人测试、练习和同屏双人使用全景。全屏默认开启并适应横屏比例。

点击分数可查看通关还差的上菜数和分数。暂停菜单可调整音量和静音。联机客机打开菜单时对局继续。

点右上角表情按钮，再选「嘲笑」。只能空手使用，客户端冷却 1 秒。暂停后可返回选关，房主可带全队保留房间返回。中途离开不保存本局成绩。

手持盘子的食材可以和台面盘中的食材合成同一菜谱时，交互后手里保留合并结果，台面留下空盘。相邻台面交界两侧各约一成台宽无法开始新交互。落地食材默认 300 秒清理，可调整 `floor_lifetime`。

05、07、08、09、10 关启用 `allow_falls`。离开平台后等待 `respawn_seconds`（默认 5 秒）回到出生点，食材丢失，餐具和锅具清空，脏盘数量保留。暂停冻结计时。

第一关至少交付 3 道菜，单人一星 340 分，双人三档为 545、1125、1880 分。订单逾期单人扣 15 分、双人扣 30 分并重置连单，结算会列出到关门时仍开放的订单。单人、同屏双人和局域网双人分别保存最高分及星级。

### 披萨烤盘

第 13、15、34、36 关的 `PIZZA_TRAY` 工位在开局时放置可搬运的烤盘。第 13 关有两个，其余各一个。拿走后不会自动补充。擀好的面团、切好的番茄和芝士、可选的单种肉类可以任意顺序加入。普通工作台和筏上的烤盘均可加料，也能端着烤盘收集台面或砧板上的配料。底部玩家栏显示手持组合食物的实际配料，空手靠近时可预览。

配齐后端入烤箱，烤熟用净餐盘装盘，再空手从烤箱取回空烤盘。烤焦后空手清炉取回烤盘。丢弃或落水只清空配料。烤盘不能投掷。

第 13 关左岛 A 高 1.8 米，提供面团、番茄、芝士、出餐和清洗。中岛 B 集中两块砧板和两个初始烤盘。右岛 C 供应肉类、番茄和芝士，设两台烤箱。三个净餐盘开局分布在 A 两个、B 一个。传送门常开，前 10 秒从 A 到 B，此后每 10 秒互换方向，进入金色入口才触发。食材可从 A 向 B 抛下。B 和 C 通过 2×3 竹筏运输，筏上两张工作台对角放置，中排可通行。

## 世界地图与进度

调整地图观感时，参照[选关地图美术精修计划](map_art_plan.md)分轮对比首区实机画面。

地图地表由 `ui/map_terrain.gd` 的六角网格生成。调整区域轮廓和台地时，使用 XZ 平面的坐标对，顶面吸附到整格。土层、路面、高台和水域共用同一份高度表，餐车按中心与周边四个点采样，跨区通行由桥梁控制。修改后运行 world_map_flow 测试，检查格边、道路、停车点与机关。

### 存档与解锁

目前存档处于测试模式，测试档不做兼容。每次重启从头开始，回到地图或主页仍可继续本次进度。启动时只清理 `user://` 根目录的 `campaign.cfg`、`level_01.cfg` 至 `level_10.cfg` 及其 .tmp 文件，保留设置和发布档。

在 `project.godot` 的 [application] 段将 `config/save_mode` 从 `test` 改为 `release` 后，才在 `user://release/` 保存进度并开始维护发布档兼容性。此开关独立于调试或导出类型。联机以房主进度为准，客机只记录个人成绩。每关最多计三星，全图共 132 星。01–44 关共用一张地图，每个区域两个停车点。前四座桥需开启机关。后续道路由陆路和跨区桥组成，通行不消耗星星。第 10 关取得至少一星后开放风车丘陵（11–14）。每组内所有关卡各得至少一星后，整组开放下一段，依次为赤岩峡谷（15–20）、湖心盆地（21–26）、椰林群岛（27–32）、雪松山脊（33–38）、火山环道（39–44）。餐车靠旗 2 米内显示信息卡，离开 2.5 米后收起。

| 入口 | 前置关 | 累计星数 | 机关 |
|---|---|---|---|
| 水晶森林 | 02 | 3 | 红 |
| 灯火海岸 | 04 | 8 | 黄 |
| 极地群岛 | 06 | 12 | 蓝 |
| 庆典王国 | 08 | 16 | 绿 |
| 海岛盛宴 | 09 | 18 | 无 |

### 选关预览

首页分帧预建地图。餐车进入旗帜 6 米范围后，后台预加载最近的厨房，超过 8 米或切到全图后释放。选关卡片使用独立的 320×180 视口，以每秒最多 8 帧显示角色和机关，隐藏时停止绘制。预览不启用阴影、交互和部分装饰。修改关卡后无需生成预览图。

## 批量渲染

在仓库根目录运行以下命令。工具会先用 Godot 4.8 导入变更的素材，再按 `levels/catalog.gd` 的顺序加载关卡。默认使用双人开局镜头，隐藏 HUD，导出 1920×1080 的 PNG。游戏内的实时预览无需这些文件。

```sh
python3 scripts/render_levels.py
python3 scripts/render_levels.py --overview
python3 scripts/render_levels.py --level 3 --hud --resolution 1280x720
python3 scripts/render_levels.py --map --overview
python3 scripts/render_levels.py --world --resolution 3840x2160
python3 scripts/render_levels.py --both -j 3
```

- `--world` 只生成一张无界面的世界地图全景。`scripts/map_overview.png` 链接到 `build/levels/world/overview.png`。全景同时展示 44 个旗帜，追加 `--level 11` 可把餐车停到第 11 关。
- `--both` 一次生成世界地图全景、厨房和选关两套截图及拼图。默认并发 4 个 Godot 进程，`-j 3` 改为 3 个，显存有限时用 `-j 1`。每次只导入一次素材，输出按关卡编号排序。
- 默认输出到 `build/levels/level_01.png` 等文件。`--level` 从 1 开始，只更新指定关卡。
- `--hud` 保留开局界面，写入 `build/levels/hud/`。`--map` 导出餐车停在各关旗帜旁的选关页，写入 `build/levels/map/`。两者互斥。地图使用内存中的全三星示例进度，不写入战役存档。
- `--overview` 在对应目录生成 `overview.png`，仅包含本次渲染的关卡，会覆盖之前的总览。此选项需要 Pillow 9.1 或更新版本。
- 默认从 PATH 查找 `godot`，也可以通过环境变量 `GODOT` 指定可执行文件路径。无桌面的 Linux 需要 `xvfb` 和 `xauth`，工具会自动启动虚拟显示器。

如需导出静态图用于对照，在有图形环境的仓库根目录执行 `godot --path wecook --resolution 768x432 --script res://tests/render_previews.gd`。输出位于 `build/previews/`，游戏不会读取此目录。

## 工程入口

下表及 UI 场景表中的路径相对于 `wecook/`。

| 文件 | 负责内容 |
| --- | --- |
| `levels/level_XX/level_XX.tres` | 各关卡的菜谱、出单时间、分数目标和各工位计时。 |
| `kitchen/rules/kitchen_state.gd` | 物品流转、菜谱匹配、工位加工、排单、计分和结算。 |
| `game/game.tscn` / `game/game.gd` | 项目入口、页面切换、关卡加载与卸载。 |
| `kitchen/world/kitchen.gd` | 班次模拟、玩家注册、位置校验和 3D 工位更新。 |
| `ui/kitchen_presenter.gd` / `ui/kitchen_coach.gd` | 把对局状态和提示整理成 UI 显示数据。 |
| `game/kitchen_record.gd` | 单人、同屏双人和局域网双人纪录的本地读写。 |
| `levels/level_XX/kitchen.tscn` / `actors/cook.tscn` | 可编辑的厨房关卡和可复用的 3D 角色场景。 |

## 独立 UI 场景

| 页面 | 场景 |
| --- | --- |
| 主页 | `ui/home.tscn` |
| 世界地图 | `ui/level_select.tscn` |
| 局域网大厅 | `ui/network_lobby.tscn` |
| 对局 HUD | `ui/gameplay_hud.tscn` |
| 暂停菜单 | `ui/pause_menu.tscn` |
| 练习结算 | `ui/practice_result.tscn` |
| 正式结算 | `ui/shift_result.tscn` |

每个页面都可以在 Godot 编辑器中打开，并按 F6 单独预览。页面通过信号发出开始、暂停恢复、重开或返回等操作，正式结算和 HUD 接收整理好的显示数据。主页等待玩家选择模式后才实例化厨房，从结算返回时会卸载厨房与 HUD。

## 模型和联机接入

替换角色时保留 Head、ArmL、ArmR、BootL、BootR、Tail 节点及其动作枢轴，保留 `Avatar/HandAnchor`，角色初始模型正面朝 +Z。替换工位模型时修改 `World/Stations/<工位>/Visual`，按模型大小调整独立的 `Collision`、`reach_size` 和 `ItemAnchor`。可在厨房场景的 `item_models` 中指定食材、盘子及成品模型。模型来源和元数据见[素材资料](assets/README.md#素材查询)。

[局域网模式](network/README.md)下，房主负责推进 3D 角色和 `KitchenState`，通过角色位置校验站点可达性。短按操作经 `Kitchen.try_interact(actor_id, station_id)` 处理。持续加工时，将通过距离校验的玩家和工位 ID 传给 `KitchenState.advance(delta, held_work)`。同步的数据包括角色位置、手持物、工位、订单、计分和班次阶段。

## 验证

在工作区根目录运行以下命令。测试模式的键盘流程使用内存进度。前两个流程分别覆盖第 1、2 关，campaign_flow 检查全部 44 关选关和练习入口，并从第 3 关连续完成至第 44 关。

### 模型导入与启动

```sh
python3 scripts/check_models.py
godot --headless --path wecook --import
godot --headless --path wecook --quit-after 5
```

### 规则与关卡流程

```sh
godot --headless --path wecook --script res://tests/kitchen_rules_test.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/level_01_flow.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/level_02_flow.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/campaign_flow.gd
```

### 操作与地图

```sh
godot --headless --fixed-fps 60 --path wecook --script res://tests/action_flow.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/motion_flow.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/overhaul_flow.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/mobile_flow.gd -- --touch
godot --headless --fixed-fps 60 --path wecook --script res://tests/world_map_flow.gd
```

### 会话与联机

```sh
godot --headless --path wecook --script res://tests/session_test.gd
python3 scripts/test_lan.py
python3 scripts/test_lan.py --weak
```

### 模型与视野

```sh
godot --headless --fixed-fps 60 --path wecook --script res://tests/model_flow.gd
```

在有图形显示的环境中，先用 `mkdir -p build` 创建输出目录，再用 `godot --path wecook --fixed-fps 60 --script res://tests/model_flow.gd -- --capture` 保存主页、大厅、选关和前三关双人和跟随画面到 `build/`。

用 `godot --path wecook --resolution 1600x720 --script res://tests/room_views.gd -- --touch --capture` 可在 20:9、16:9 和 4:3 下检查前三关的全景、跟随和视野切换，并在 `build/` 保存画面。
