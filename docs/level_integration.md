# 全部关卡接入指南

本指南覆盖关卡场景、规则资源、主页选关、存档和验证。路径以 `wecook/` 为项目根目录。用 Godot 导入 `wecook/project.godot`，按 F5 从主页进入关卡。

## 新关卡接入步骤

1. 在 `levels/level_XX/` 建立 `kitchen.tscn` 和 `level_XX.tres`。可以像第二关一样继承已有厨房场景，覆盖工位和起点的位置，或按同样的节点接口搭建独立场景。
2. 给场景指定 `level_rules`。场景使用 `kitchen/world/kitchen.gd`，并提供 `World/Stations`、`World/Camera`、`World/Cook`、`World/Cook2`、`World/Spawn` 和 `World/Spawn2`。每个工位配置唯一的 `station_id`、工位类型及适用的食材。
3. 在规则资源配置班次时长、订单有效期、盘子数量、加工时间、菜谱和星级阈值。`order_schedule` 每项用 `Vector2i(出单秒数, 菜谱下标)` 表示，按时间排序，菜谱下标从 0 开始。当前练习流程要求首项菜谱为红椒，订单栏最多同时显示 4 张订单。主页通过 `validation_error()` 检查资源的配置。
4. 在 `ui/level_select.tscn` 和 `ui/level_select.gd` 添加关卡按钮并在 `ui/network_lobby.gd` 加入同一关卡，在 `ui/route_map.gd` 添加对应的地图站点及标记，在 `game/game.gd` 将同一关卡索引绑定到厨房场景、规则资源和单独的 `user://` 纪录路径。当前 `KITCHEN_PATHS` 与 `_load_level()` 按两关接线，加入第三关时要一起扩展场景、规则和纪录的索引逻辑。
5. 从主页选择新关，分别确认练习、单人、同屏双人和局域网双人能使用正确的布局与规则。走通关键工位和出餐链，核对暂停、重开、结算、返回主页及纪录的读取。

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

拿取食材并在砧板放下，空手按住交互直到切好。松开后再按一次取回，下锅烤制。拿空盘到炉台取出熟菜，再送到出餐口。拼盘需要将烤红椒和烤月菇分别加入同一个盘子，装盘顺序任意。

出餐后盘子进入水槽，空手长按交互可洗回盘架。烧焦的食物可空手从炉台取出再扔掉。倒掉已经装盘的菜会把盘子送回水槽。备餐台可以暂存食材和盘子，也可供双人交接。

第一关至少交付 3 道菜并取得 340 分即可通关。订单逾期扣 15 分并重置连单，结算会列出到关门时仍开放的订单。单人、同屏双人和局域网双人分别保存最高分及星级。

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
| 双岛选关 | `ui/level_select.tscn` |
| 局域网大厅 | `ui/network_lobby.tscn` |
| 对局 HUD | `ui/gameplay_hud.tscn` |
| 暂停菜单 | `ui/pause_menu.tscn` |
| 练习结算 | `ui/practice_result.tscn` |
| 正式结算 | `ui/shift_result.tscn` |

每个页面都可以在 Godot 编辑器中打开，并按 F6 单独预览。页面通过信号发出开始、暂停恢复、重开或返回等操作，正式结算和 HUD 接收整理好的显示数据。主页等待玩家选择模式后才实例化厨房，从结算返回时会卸载厨房与 HUD。

## 模型和联机接入

替换角色时保留 Head、ArmL、ArmR、BootL、BootR、Tail 节点及其动作枢轴，保留 `Avatar/HandAnchor`，角色初始模型正面朝 +Z。替换工位模型时修改 `World/Stations/<工位>/Visual`，按模型大小调整独立的 `Collision`、`reach_size` 和 `ItemAnchor`。可在厨房场景的 `item_models` 中指定食材、盘子及成品模型。模型来源和元数据见[素材资料](README.md#素材资料)。

[局域网模式](network/README.md)下，房主负责推进 3D 角色和 `KitchenState`，通过角色位置校验站点可达性。短按操作经 `Kitchen.try_interact(actor_id, station_id)` 处理。持续加工时，将通过距离校验的玩家和工位 ID 传给 `KitchenState.advance(delta, held_work)`。同步的数据包括角色位置、手持物、工位、订单、计分和班次阶段。

## 验证

在工作区根目录运行以下命令。现有键盘流程测试覆盖两关，并使用单独的存档路径。新增关卡还需在联机大厅、握手范围及 HUD 关卡名中注册，并从主页选中该关，按接入步骤逐项验证。

```sh
python3 scripts/check_models.py
godot --headless --path wecook --import
godot --headless --path wecook --quit-after 5
godot --headless --path wecook --script res://tests/kitchen_rules_test.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/level_01_flow.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/level_02_flow.gd
godot --headless --path wecook --script res://tests/session_test.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/model_flow.gd
python3 scripts/test_lan.py
python3 scripts/test_lan.py --weak
```

在有图形显示的环境中，先用 `mkdir -p build` 创建输出目录，再用 `godot --path wecook --fixed-fps 60 --script res://tests/model_flow.gd -- --capture` 保存主页、大厅、选关和两关双人画面到 `build/`。
