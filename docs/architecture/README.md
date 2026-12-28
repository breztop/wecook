# wecook 对局架构

## 一局游戏如何运行

`Game` 管理主页、选关、联机大厅、厨房、暂停及结算。主页与大厅共用 `menu_stage.gd` 搭建的海边餐台和双厨师近景。地图、餐台、厨房分别持有相机，UI 场景通过 `Interface` 画布覆盖整个视口。选定模式后才生成厨房。联机时先隐藏双方厨房，注册同步对象，等客机确认加载完成后再由房主开始。

| 层 | 职责 |
| --- | --- |
| `game` | 关卡与页面生命周期、键盘输入和各模式本地纪录 |
| `modes/<id>` | 联机和本地玩法各自的入口、状态与专用界面（联机模式另有专用消息） |
| `kitchen/rules` | 订单、工位、食材、盘子、计分与星级的唯一规则实现 |
| `kitchen/world` | 3D 移动、交互范围、朝向、持续工作和物品表现 |
| `network` | 建房与握手、角色预测、可靠交互请求和厨房状态复制 |
| `ui` | Presenter 生成显示数据，HUD 复用四张卡片和两块玩家面板 |

本地模式从物理帧读取输入。联网模式由 NetLink 的逻辑帧推进，关闭本地重复模拟。角色移动与交互分别经过 `drive_actor` 和 `try_interact_result`，统一使用 `KitchenState.resolve_hand_plan` 的HandAction和FoodOp判定，同一结果用于可用性、提示和实际执行；拒绝、合法hold与实际变更分开。所有持续操作都经过 `advance_work`，检查锁定工位是否仍在距离内。离开工位需重新按键。

单人、同屏和联机成绩分别使用 `solo`、`co_op`、`lan`。练习不存分。房主决定战役进度，双方按确认的结算记录个人成绩。测试档清理和发布档路径见[世界地图与进度](../level_integration.md#世界地图与进度)。

## 新增联机玩法

一个 2–4 人房间可依次运行符合人数要求的玩法。`network/party_session.gd` 持有连接和队员身份，`network/network_session.gd` 提供厨房加载、输入、快照和回合管理。每次进入玩法都会创建新的 `RoomMode` 实例。切换时卸载旧页面和厨房，保留原连接及房主战役进度。

1. 在 `wecook/modes/<id>/mode.gd` 继承 [room_mode.gd](../../wecook/modes/room_mode.gd)。目录名是稳定的协议 ID，使用合法标识符，最多 64 字节。[目录扫描](../../wecook/modes/mode_catalog.gd) 会自动发现入口。各开发者可以在自己的目录内分别维护脚本、场景和配置。
2. 在 `_init()` 中设置 `title`、`online_title`、`lan_title`、`help` 和玩法版本。通过 `min_players` 和 `max_players` 声明房间人数范围。统一大厅先组队，地图通过 `ui/district.gd` 登记目的地。经营使用独立的规则和状态同步，共用房间与角色。
3. 通过 `host_enter()` 定义入口。直接进入厨房时设置 `entry_level`，房主通过 `send()` 通知客机，双方分别调用 `session.prepare_kitchen(entry_level)`。专用消息由 `receive()` 解析，校验阶段、长度和局号。复用标准厨房时沿用默认的同步与开局流程。可参考[合作战役](../../wecook/modes/adventure/mode.gd)和[独立厨房对抗](../../wecook/modes/versus/versus_session.gd)。
4. 在 `can_switch()` 限定安全的切换时机。专属 HUD、菜单和结算由玩法维护。仅战役玩法启用 `uses_campaign`。玩法自行创建的外部资源在 `exit()` 中释放并调用 `super.exit()`，连接由房间统一关闭。
5. 在 `wecook/tests/` 下用独立脚本覆盖玩法，再运行 `python3 scripts/test_lan.py --switch-modes` 检查[队伍保留与切换失败](../network/README.md#房间内切换玩法)。

## 独立本地玩法

本地玩法场景放入 `modes/<id>/`，由 [local_mode_catalog.gd](../../wecook/modes/local_mode_catalog.gd) 进行本地入口登记。主页通过 `Game._open_local_activity` 实例化场景；模式自行控制厨房、输入、UI、计时和存档，通过 `back_requested` 返回主页，并接收系统返回及前后台通知。本地模式不包含 `mode.gd`，因此不会出现在房间玩法目录，不新增握手或联机消息。

- [厨艺挑战](../../wecook/modes/challenge/README.md)：复用已有关卡、规则副本与三项独立TRES目标。
- [自由厨房](../../wecook/modes/free_kitchen/README.md)：网格编辑和JSON布局使用现有厨具、实际烹饪状态；本地存档与战役隔离，私有同步仅保留明确的后续接口。
- 验证入口：`godot --headless --path wecook --script res://tests/local_modes/entry_flow.gd`。

## 规则与美术拆分

`KitchenState` 保持原有访问入口、枚举编号和字段，通过内部catalog、订单状态与food rules划分职责；已有06/28关的订单重写、packet字段与上层调用保持不变。处理具体菜品时，仅查 `kitchen_food_catalog.gd` 的对应Item和状态映射，再根据需要读 `kitchen_food_rules.gd`；美术路径集中于 `food_visual_catalog.gd`，无需读网络或整套UI。共享铺地组件只改变代码组织，不改变网格、碰撞和随机种子。

## 内容接入评估

- [工程入口](../level_integration.md#工程入口)列出脚本与资源分工。新增关卡先配置规则和布局，再接入地图、UI 与测试。修改同步字段或菜谱顺序时检查[联机协议](../network/README.md#同步方式)。
- [配方手册](../reference/recipes.md)和[素材包](../assets/README.md#素材查询)记录上游数据。139 条关卡参考只提供主题与配方映射。接入新菜要实现加工状态和配方匹配，再绑定模型及图标。旧上游 Godot 样例已移出当前主仓。
- [选关包](../assets/map/)含 88 个模型、道具契约与 129 个散布实例。实际地图由六角地形、桥梁和餐车组成，按[地图工程落点](../map_art_plan.md#工程落点)定位脚本。

## 3D 表现

- 上游厨房素材以米计，拼装格距 0.60，台面高 0.39，物品落点高 0.425。游戏场景独立设置碰撞和交互范围，替换后检查[挂点、遮挡和相邻工位可达性](../level_integration.md#模型和联机接入)。
- `kitchen_deck.gd` 负责地块与护栏。关卡房间、主题背景和工位的分层见[前三关示例](../level_integration.md#前三关的房间分层)。
- 厨师的头、四肢和尾巴各有独立枢轴。通过渲染帧的水平位移驱动步态，工位计时驱动备菜和洗盘。模型动作不会调用规则接口。角色编号和手持物独立于角色网格。
- `KitchenItemView` 复用手持与工位显示。原料箱可覆盖默认陈列，见[第一关海港鱼市](../assets/README.md#第一关海港鱼市)，盘架和水槽按库存显示盘堆。双拼在同一只盘子上组合两个熟食模型。当前规则把所有烧焦食物归为同一状态，因此两种原料烧焦后共用焦块模型。
