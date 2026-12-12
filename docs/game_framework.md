# WeCook 单机与联机框架设计

WeCook 的单人挑战、练习、同屏双人和 2–4 人联机共用同一套关卡、厨房交互和计分规则。本地模式由当前进程推进厨房。联机时，房主接收全队输入并计算对局，客机用房主发来的状态更新自己的画面。

## 模块分工

| 模块 | 职责 |
| --- | --- |
| [Game](../wecook/game/game.gd) | 连接页面操作和班次入口，管理主页、选关、房间、对局界面与结算页面。它从班次控制器取得结果，再更新页面和 HUD。 |
| [LevelDefinition](../wecook/game/level_definition.gd) 和 [LevelCatalog](../wecook/game/level_catalog.gd) | 每关用一个定义资源登记 ID、名称、场景和规则。注册表负责校验配置，单条关卡配置无效时，其余关卡仍可选择。 |
| [ShiftController](../wecook/game/shift_controller.gd) | 管理一局的厨房实例、开局、重开、菜单行为和结算。根据模式与阵容决定是否保存纪录。 |
| [LocalInput](../wecook/game/local_input.gd) 和 [CookInput](../wecook/game/cook_input.gd) | 采集本地按键。方向、交互按下和交互持续按住分别有自己的字段，房主把客机的网络输入也整理成这三项。 |
| [Kitchen](../wecook/kitchen/world/kitchen.gd) | 推进厨师移动和碰撞，计算当前可交互的工位，更新手持物和工位在 3D 场景里的显示。 |
| [KitchenState](../wecook/kitchen/rules/kitchen_state.gd) | 保存班次状态，处理排单、物品流转、切配、烤制、洗盘、计分和结算。 |
| [OnlineSession](../wecook/game/online_session.gd) 和 [NetLinkConnection](../wecook/game/netlink_connection.gd) | 房间会话管理成员、席位、关卡加载确认、输入缓冲和班次协议。连接适配器调用 NetLink 建房或加入，并转发邀请、连接和离席事件。 |
| [KitchenSnapshot](../wecook/game/kitchen_snapshot.gd) 和 [KitchenReplication](../wecook/kitchen/world/kitchen_replication.gd) | 快照编解码器在 [KitchenFrame](../wecook/kitchen/kitchen_frame.gd) 和网络字节之间转换。厨房同步层生成关卡签名、采集房主状态，在校验通过后把快照应用到客机厨房。 |
| [KitchenPresenter](../wecook/ui/kitchen_presenter.gd) 和 [KitchenRecord](../wecook/game/kitchen_record.gd) | Presenter 为 HUD 和结算整理显示数据。Record 读取和保存各关各模式的最高分与星级。 |

```mermaid
flowchart LR
    Page["Game 页面"] --> Shift["ShiftController 班次"]
    Local["本地模式键盘"] --> Step["Kitchen 模拟"]
    Connection["NetLinkConnection"] --> Session["OnlineSession 房间"]
    Host["房主键盘"] --> Session
    Guest["客机键盘"] -->|"移动方向与交互按键"| Session
    Session --> Shift
    Shift --> Step
    Step --> Rules["KitchenState 烹饪与计分"]
    Shift --> Result["结算与纪录"]
    Step --> Replication["KitchenReplication 厨房同步"]
    Rules --> Replication
    Replication --> Snapshot["KitchenSnapshot 编解码"]
    Snapshot --> GuestState["客机校验并应用快照"]
    GuestState --> GuestView["客机厨房与 HUD"]
```

## 单机如何推进对局

玩家进关后，`Game` 把关卡定义交给 `ShiftController` 加载厨房。练习和单人启用 P1，同屏双人启用 P1、P2，各用自己的键位。厨房在物理帧读取每位玩家的 `CookInput`，再传给 `Kitchen.step_shift()`。

每步先移动角色，再根据位置和朝向找出可用工位。长按时锁定按键起始的工位，角色走出可达范围后停止加工。随后推进订单和工位计时，最后按席位顺序处理本步的短按交互。两人同时在同一块砧板长按时，砧板这一步只推进一次。

本地暂停会停住班次和加工计时。重开沿用当前关卡和模式，重新开始一场班次，让厨师回到出生点。练习完成后，可以直接开始同一关的单人正式班次。

## 联机如何开局和同步

1. **建房与选关。** 局域网用 NetLink 的 ENet 直连，邀请码房间用 WebRTC。房主建房时选择 2、3 或 4 人，通过房间里的关卡列表选关。连接适配器把建房和断开事件交给房间会话。会话在玩家入房时检查联机协议版本，再分配厨房席位。
2. **加载与确认。** 达到人数后，房主用关卡 ID 和本次班次编号发起加载。各端用自己的注册表加载场景和规则，检查出生点，并核对涵盖菜谱、排单、工位和出生点等配置的关卡签名。全部确认后才能开始。加载失败或配置不一致时，房间结束并显示原因。
3. **开局与结算。** 开局时房主发初始快照，各端进入厨房画面。班次结束后，房主可靠地发送最终状态，各端据此显示相同的局内分数和订单统计。房主可以在结算后重玩或返回房间换关。

网络连接 ID 由传输层分配，P1 到 P4 是厨房席位。房主按收到消息的连接 ID 查找对应席位，再把输入交给同一个 `Kitchen.step_shift()`。例如两人同时去拿架上最后一张盘，房主会先校验两人的可达距离，再依次操作同一个盘架库存。第一人拿走盘子后，第二人的操作会读到更新后的库存。

| 同步内容 | 处理方式 |
| --- | --- |
| 移动方向 | 客机用不可靠消息发送最新方向，丢包后可直接接收下一条。房主用班次编号和输入序号丢弃过期数据。超过 350 毫秒没有收到该席位的输入时，清空移动方向和长按状态。 |
| 交互键按下与松开 | 使用可靠消息。房主在物理帧处理交互，由厨房决定是否够得到工位以及能做什么。 |
| 对局快照 | 房主用不可靠消息每三个物理帧发送一次完整状态，在默认物理帧率下约每秒 20 次。快照包含角色、手持物、工位进度、订单、时钟和分数。客机按快照刷新 HUD，并在显示帧把角色位置平滑到收到的坐标。 |
| 房间、开始与结算 | 使用可靠消息。换关或重开会重新分配班次编号，上一局迟到的输入和快照会被丢弃。 |

快照里的工位按 `station_id` 的文本顺序排列，订单通过规则资源里的菜谱序号还原。客机先解码字段和类型，再核对班次阶段、角色席位和工位等数据，整份快照校验通过后才更新厨房。盘子、分数和工位能随同一份有效状态更新。

## 暂停、掉线和存档

联机按 Esc 打开个人菜单并清空本机输入，全队继续计时。首局开始后房间锁定席位。班次中客机离开，只要队伍还有至少两人，房主就移除离席角色、碰撞、输入和长按，让其余玩家接着玩。空盘回盘架，装菜的盘子回水槽，散装食物计入丢弃。房主离开或队伍少于两人时，班次终止，仍连接的玩家返回联机入口。

纪录默认存到 `user://<关卡 ID>.cfg`。原有的 `solo` 和 `co_op` 对应单人和同屏双人，`online_2`、`online_3`、`online_4` 按联机开局人数记录。练习以及缺员后完成的联机班次会显示结算，最高分和星级只由符合条件的正式班次更新。

## 接入新关卡与验证

新关沿用同一套场景节点和规则资源。给工位填写唯一的 `station_id`，保留 P1、P2 出生点。三人关卡还需要 `World/Spawn3`，四人关卡再加上 `World/Spawn4`。厨房会按出生点创建额外厨师。登记新关后，分别检查本地开局和多人开局，确认各席位能到达关键工位。详见[全部关卡接入指南](level_integration.md)。

已有本地回归覆盖规则、第一关流程和选关流程。联机测试通过独立 Godot 进程覆盖 2、3、4 人 ENet、WebRTC 直连和本机 TURN 中继，包含抢盘、离席后继续、换关和重开。ENet 和 WebRTC 直连也验证了关卡配置不一致时会拒绝开局。实际跨网部署需再验收 WSS、直连和 TURN。连接配置和测试命令见[工作区 README](../README.md#netlink-联调)。
