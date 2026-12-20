# 全部关卡接入指南

本指南覆盖关卡场景、规则资源、主页选关、存档和验证。路径以 `wecook/` 为项目根目录。用 Godot 导入 `wecook/project.godot`，按 F5 从主页进入关卡。

## 新关卡接入步骤

1. 在 `levels/level_XX/` 建立 `kitchen.tscn` 和 `level_XX.tres`。可以像第二关一样继承已有厨房场景，覆盖工位和起点的位置，或按同样的节点接口搭建独立场景。
2. 给场景指定 `level_rules`。场景使用 `kitchen/world/kitchen.gd`，并提供 `World/Stations`、`World/Camera`、`World/Cook`、`World/Cook2`、`World/Spawn` 和 `World/Spawn2`。每个工位配置唯一的 `station_id`、工位类型及适用的食材。
3. 在规则资源配置班次时长、订单有效期、盘子数量、加工时间、菜谱和星级阈值。`order_schedule` 每项用 `Vector2i(出单秒数, 菜谱下标)` 表示，按时间排序，菜谱下标从 0 开始。当前练习流程要求首项菜谱为红椒，订单栏最多同时显示 4 张订单。主页通过 `validation_error()` 检查资源的配置。
4. 在 `levels/catalog.gd` 按顺序注册名称并补充翻译。在 ui/map_layout.gd 配置区域和停车点，更新战役星数、关卡数、联机地图数据长度和预览图。同步更新服务端公开房间及日志范围，调整联机版本后验证新旧客户端隔离。
5. 从主页选择新关，分别确认练习、单人、同屏双人和局域网双人能使用正确的布局与规则。走通关键工位和出餐链，核对暂停、重开、结算、返回主页及纪录的读取。

## 现有关卡示例

| 关卡 | 时长、订单与最低交付 | 每单时限、烧焦宽限与星级分数 |
| --- | --- | --- |
| 01 星环码头 | 165 秒，7 张订单，至少 3 单 | 每单 47 秒，出锅后 16 秒烧焦，星级 340／560／780 |
| 02 繁花集市 | 150 秒，6 张订单，至少 3 单 | 每单 44 秒，出锅后 16 秒烧焦，星级 340／560／740 |
| 03 水晶湾 | 165 秒，7 张订单，至少 3 单 | 每单 46 秒，出锅后 16 秒烧焦，星级 360／620／860 |
| 04 茶香庭院 | 165 秒，7 张订单，至少 4 单 | 每单 45 秒，出锅后 15 秒烧焦，星级 420／650／900 |
| 05 双灯塔 | 175 秒，8 张订单，至少 4 单 | 每单 44 秒，出锅后 15 秒烧焦，星级 440／690／940 |
| 06 花灯长街 | 175 秒，8 张订单，至少 4 单 | 每单 43 秒，出锅后 14 秒烧焦，星级 460／710／980 |
| 07 极光驿站 | 185 秒，9 张订单，至少 5 单 | 每单 43 秒，出锅后 14 秒烧焦，星级 520／760／1020 |
| 08 翡翠港 | 185 秒，9 张订单，至少 5 单 | 每单 42 秒，出锅后 13 秒烧焦，星级 540／790／1080 |
| 09 流星航线 | 190 秒，10 张订单，至少 5 单 | 每单 41 秒，出锅后 12 秒烧焦，星级 560／820／1120 |
| 10 海岛盛宴 | 225 秒，11 张订单，至少 6 单 | 每单 40 秒，出锅后 12 秒烧焦，星级 650／910／1200 |

## 操作与第一关流程示例

| 操作 | 键位 |
| --- | --- |
| 单人移动与交互 | WASD 或方向键移动，E 或空格交互 |
| 同屏双人 | P1 用 WASD 和 E／空格，P2 用方向键和 /（斜杠）或数字键盘 0 |
| 开局、暂停、重开 | 靠旗按 Enter 或 E 开局，单人测试页按 T 练习，Esc 暂停或继续，R 重开当前模式 |

拿取食材并在砧板放下，空手按住交互直到切好。松开后再按一次取回，下锅烤制。拿空盘到炉台取出熟菜，再送到出餐口。拼盘需要将烤红椒和烤月菇分别加入同一个盘子，装盘顺序任意。

出餐后盘子进入水槽，空手长按交互可洗回盘架。烧焦的食物可空手从炉台取出再扔掉。倒掉已经装盘的菜会把盘子送回水槽。备餐台可以暂存食材和盘子，也可供双人交接。

第一关至少交付 3 道菜并取得 340 分即可通关。订单逾期扣 15 分并重置连单，结算会列出到关门时仍开放的订单。单人、同屏双人和局域网双人分别保存最高分及星级。

## 世界地图与进度

地图地表由 `ui/map_terrain.gd` 的六角网格生成。调整区域轮廓和台地时，使用 XZ 平面的坐标对，顶面吸附到整格。土层、路面、高台和水域共用同一份高度表，餐车按中心与周边四个点采样，跨区通行由桥梁控制。修改后运行 world_map_flow 测试，检查格边、道路、停车点与机关。

同屏与房主共用 user://campaign.cfg。初次运行从各关旧纪录迁移同屏和联机最高星数，忽略单人成绩。迁移后客机只保存个人纪录。每关最多计三星，全图共 30 星。餐车靠旗 2 米内显示信息卡，离开 2.5 米后收起。

| 入口 | 前置关 | 累计星数 | 机关 |
|---|---|---|---|
| 水晶森林 | 02 | 3 | 红 |
| 灯火海岸 | 04 | 7 | 黄 |
| 极地群岛 | 06 | 11 | 蓝 |
| 庆典王国 | 08 | 16 | 绿 |
| 海岛盛宴 | 09 | 20 | 无 |

在有图形环境的工作区根目录执行 `godot --path wecook --resolution 768x432 --script res://tests/render_previews.gd`，用实际厨房重新渲染十张 384×216 WebP，再执行 Godot 导入。地图运行时只加载缩略图。参考截图压缩包位于 docs/level/，由 Git 忽略。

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

替换角色时保留 Head、ArmL、ArmR、BootL、BootR、Tail 节点及其动作枢轴，保留 `Avatar/HandAnchor`，角色初始模型正面朝 +Z。替换工位模型时修改 `World/Stations/<工位>/Visual`，按模型大小调整独立的 `Collision`、`reach_size` 和 `ItemAnchor`。可在厨房场景的 `item_models` 中指定食材、盘子及成品模型。模型来源和元数据见[素材资料](README.md#素材资料)。

[局域网模式](network/README.md)下，房主负责推进 3D 角色和 `KitchenState`，通过角色位置校验站点可达性。短按操作经 `Kitchen.try_interact(actor_id, station_id)` 处理。持续加工时，将通过距离校验的玩家和工位 ID 传给 `KitchenState.advance(delta, held_work)`。同步的数据包括角色位置、手持物、工位、订单、计分和班次阶段。

## 验证

在工作区根目录运行以下命令。键盘流程测试使用独立存档。前两个流程分别覆盖第 1、2 关，campaign_flow 检查十关选关和练习入口，并从第 3 关连续完成至第 10 关。

```sh
python3 scripts/check_models.py
godot --headless --path wecook --import
godot --headless --path wecook --quit-after 5
godot --headless --path wecook --script res://tests/kitchen_rules_test.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/level_01_flow.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/level_02_flow.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/world_map_flow.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/campaign_flow.gd
godot --headless --path wecook --script res://tests/session_test.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/model_flow.gd
python3 scripts/test_lan.py
python3 scripts/test_lan.py --weak
```

在有图形显示的环境中，先用 `mkdir -p build` 创建输出目录，再用 `godot --path wecook --fixed-fps 60 --script res://tests/model_flow.gd -- --capture` 保存主页、大厅、选关和两关双人画面到 `build/`。
