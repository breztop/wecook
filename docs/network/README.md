# WeCook 多人联机

当前联机协议36，见 `network/party_session.gd` 的 VERSION。房主权威，全员使用同一版本。上菜模式内部帧版本10，各模式共用PlayerMotion/NetLink输入预测，以及共同KitchenFields、SnapshotPacket；0.10.6起餐厅客机先校验KitchenFields，再直接写入持久State/Slot，最后发布一次经营UI字典，保留工作位与可靠基线；旧版本尚未发行，不保留旧协议兼容。协议35曾扩展位置范围至±32m。

## 公网连接

公网联机无需账号。进入 Multiplayer，使用预填房间号或输入五位字母数字组合。点击 Host game 后分享房间号。
PIN 留空时房间公开，填写 1～12 位数字时仅能凭房间号和 PIN 加入。
客机可输入房间号后点击 Join game，或点击 Public rooms 刷新并选择公开房间。房主选择 2–4 人，成员到齐后进入世界地图。
等待中的房间十分钟过期。任意一方离开即结束双人会话。

客户端在 Godot 日志中用 `WECOOK_ROOM` 标记建房、加入、连接、进入地图、加载、开局、结算和关闭。每条记录包含角色、上一步、连接方式和本端从发起连接开始的毫秒数，关闭时附带原因分类。开局的 match 对应结算报告。房间号、PIN、地址和 ICE 凭据不写入这些记录。中途退出可查客户端日志，不生成虚假的结算报告。

启用房间日志的 bregame_relay 会在服务日志中输出 `wecook_room`。用 `journalctl --user -u bregame-relay -g wecook_room` 查看 create、join、reject、close。成功建房后用随机 session 关联同一房间，paired 只表示双方信令配对。拒绝事件仅记录请求类型、协议和服务端原因，不关联有效房间。此项需部署更新后的服务端。

Settings → Network 接受 IPv4 地址及可选端口，默认 HTTPS 入口为 https://8.163.2.89 。
客户端通过 /relay/v1/rooms 获取公开房间，通过 WSS 的 /relay/v1/ws 与 bregame_relay 交换信令。
NetLink 使用 WebRTC 直连，必要时使用服务端提供的临时 TURN 凭据。游戏状态仍由房主计算。
更换服务器需为该 IP 配置匹配的可信证书及相同路径。

## 公网验收

在仓库根执行 `python3 scripts/test_lan.py --online`。两进程通过正式信令，第一关点击公开列表，第二关使用房间号和 PIN。
`python3 scripts/test_lan.py --relay` 仅发送 TURN 候选。测试实际建房。结束后信令房间会关闭，TURN 分配可能等到租期结束才释放。测试服总分配上限为 64，每份凭据最多 4 个。出现 TURN 486 时可先核对正在使用的 UDP 中继端口数量。
`godot --headless --path wecook --script res://tests/mobile_flow.gd -- --touch` 检查设置、关于、摇杆、交互和暂停释放。

## 双人局域网

1. 两台设备使用相同版本，在同一局域网打开 主页的 **Multiplayer → LAN co-op**。
2. 房主确认端口后点击 **Host game**。把显示的局域网 IPv4 地址和 UDP 端口告诉队友，默认端口为 27200。
3. 队友输入房主地址及相同端口，点击 **Join game**。在同一台电脑开两个进程时可以使用 `127.0.0.1`。
4. 房主开车靠近旗帜并确认，双方加载完成后自动开局。P1 为房主，P2 为客机。两台设备均用 WASD 或方向键移动，用 E 或空格交互，按住切菜和洗盘。
5. 房主用 Esc 暂停或继续，R 重开。客机按 Esc 离开。任一人离开即结束本局，另一人回到大厅。连接失败时检查主机地址、UDP 端口、局域网隔离以及防火墙设置。

## NetLink 联调

修改 NetLink 时，在 `deps/netlink/` 创建开发分支并编辑 `addons/netlink/` 下的源码。每次修改后，在工作区根目录运行 `python3 scripts/sync_netlink.py`。同步使用当前源码工作区，包含未提交的改动，并按源目录更新 `wecook/addons/netlink/`。Godot 在该目录加载 NetLink 并注册 `NLNetwork`。

依赖变更先提交并推送到 NetLink，再在 wecook 更新 `deps/netlink` 的子模块指针。构建环境按[初始化命令](../../README.md#启动)检出固定提交并生成插件目录。

## 世界地图协议

连接后由房主下发地图状态，客机只保存会话内副本；房主确认关卡后 LOAD / READY / START。DRIVE 同步餐车，MAP 和 GATE 管理进度与机关。每局使用独立epoch，返回地图和重开复用会话，旧局消息丢弃。实际字段以 `network_session.gd`、`kitchen_sync.gd` 为准，不能复用早期十关长度或旧协议包结构。

## 同步方式

协议 29 沿用 READY 和 START。房主收到 READY 后等待客机一份更新且通过 NetLink 校验的移动输入，静止时零方向也有效。优先在帧差不超过 8 时开局。等待满 1 秒后允许持续高延迟连接使用 NetLink 的 32 帧接收范围，仍沿用原加载超时。选边关卡在确认输入后进入选边，直接重开沿用当前连接。

客机在发送 READY 前或检测到轮询间隔达到 200 毫秒时，主动重新校时。恢复时立即探测，之后每约 100 毫秒探测一次，最多连续发送 5 次，收到合格回包后恢复正常频率。连续 3 个回包超过旧 RTT 阈值时，取这组的最低 RTT 重新计算阈值，再检查当前回包。通过校验的偏差超过 8 帧时一次校正，并清空跨越跳帧的移动预测。房主用已有包序号区分回拨后的新方向和乱序旧包，仍拒绝超出 32 帧范围的输入。

局域网使用 ENet。应用层握手检查游戏协议版本和空位。房主确定关卡，双方按相同的工位 ID 顺序、菜谱顺序加载。改变工位、菜谱索引或网络字段时应同步更新 `NetworkSession.VERSION`。

- `PlayerSync` 将平面坐标映射到 3D 的 XZ 平面，使用 NetLink 的移动预测与插值。移动重演不触发厨房操作。
- `KitchenSync` 按发送者确定厨师，房主按局号、工位版本、距离和当前规则处理按下和释放。双人同时持有工作键时，每个工位每帧仍只计算一次。
- 完整厨房快照使用 DEFLATE 压缩，接收上限为 1200 字节，解压后上限为 4096 字节。镜头和缩放档位保留在本机。房主每四个逻辑帧发送完整厨房状态，默认每秒 15 次。处理工位按下请求后会额外发送一次。暂停、恢复、重开与结算走可靠通道。客机丢弃旧局和乱序状态，读取房主的计时、分数、订单和工位变化。

## 客机交互排查

现行交互经 `Kitchen.try_interact_result` 和 `KitchenState.resolve_hand_plan`，区分拒绝、合法持续工作、实际改变和无变化。只有实际变化才更新工位Revision。房主校验epoch、发送者、距离、站点及版本，客机预表现不改权威库存。旧动作和旧快照丢弃；实际错误原因以脚本回执为准。

### 对局日志上传

手机和桌面端默认在每次正常结算时向设置中的服务器异步 POST 一次 `/relay/v1/wecook/matches`。单人、练习和同屏双人上传结算摘要和性能统计，联机双方分别附带最近 256 条交互事件。中途退出或重开不上传未结算的对局。请求超时为 8 秒，失败即放弃，无本地缓存和补传。无界面自动化测试默认不上传，避免混入实际试玩数据。用 `python3 scripts/test_lan.py --relay --touch --report` 验证两端上传，输出中的 REPORT 包含对局编号。

测试服文件位于 `~/bregame_relay/wecook-matches/YYYY-MM-DD/`，按 UTC 日期分目录，写入新日期时清理七天前的日志。同局文件以同一个编号开头，后缀分别为 `-host.json`、`-guest.json` 或 `-local.json`。服务只提供写入接口，使用 SSH 查询。

### 整局性能与卡顿定位

所有常规客户端都在同一份报告中附带 Performance。Total 统计整局，Windows 保留最近 60 个有数据的 10 秒窗口，时间为各端开局后经过的毫秒。暂停时停止帧间隔采样。两端开局时间可能有偏差，可结合快照序号和事件交叉确认。原有 256 条事件独立保留，正常结算时一次上传，服务器请求体上限 96 KiB。

| 数据 | 读法 |
| --- | --- |
| Frames、FrameMs、MaxFrame、MaxFrameAt | 主循环平均 FPS 为 Frames × 1000 / FrameMs，最长一帧对应的瞬时 FPS 约为 1000 / MaxFrame。分母为零时无样本。Over50、Over100、Over250 是超过对应毫秒数的帧数 |
| Snapshots、MaxGap、MaxGapAt | 房主统计发布间隔，客机统计有效快照应用间隔。Over150、Over450、Over800 是超过阈值的次数。At 表示间隔结束时刻 |
| Skipped、LossSamples、LossSumBp、MaxLossBp | 客机已应用快照的序号缺口，可能包含乱序或被更新快照覆盖。整局跳号率用 Skipped / (Skipped + Snapshots)。每秒采样的比例按万分之一计，无法据此确定实际链路丢包率 |
| RttSamples、RttSum、MaxRtt、MaxJitter | 每秒读取可用的连接统计，样本为零表示无数据，WebRTC 房主可能没有 RTT。平均 RTT 用总和除以样本数 |
| Actions、ActionMs、MaxAction、SlowActions | 用 Request 匹配本端 send 和 action，记录耗时总和、最大值和超过 220 毫秒的次数 |
| Route、FpsCap | 兼容旧版上报的连接模式为 local、lan、turn_only（强制中继测试）、webrtc_unknown（普通公网）。实际路径见下表。帧率上限取开局设置 |

为兼容旧版服务端的字段校验，结算时追加下列 `Kind=snapshot` 摘要，共用最近 256 条事件的上限。分析脚本自动解读，新旧报告均可读取。

| Result | 含义 |
| --- | --- |
| input_stats | 房主统计客机上行。Frame 是等待有效输入的毫秒数，Before 和 Seq 分别是开局前和局内拒收包数，Hand 和 Revision 分别是两个阶段拒收时绝对值最大的有符号帧差（客机减房主）。拒收包含格式错误，不包含未到达的包 |
| correction_stats | 客机在收到新移动确认后采样重演前后位置差。Seq 是采样数，Frame 是至少 0.1 个世界单位的次数，Revision 是最大差值乘 1000 取整 |
| route_direct、route_turn、route_mixed、route_unknown | 开局及有性能采样时读取实际选中的 ICE 候选对。任一端为 relay 则记中继，两个已知类型都非 relay 则记直连。两种路径均观测到记 mixed，缺少可用样本记 unknown |

在仓库根目录运行下列命令，替换日期和编号。默认显示整局和异常窗口，加 `--all` 列出所有窗口。也可在本地直接把 JSON 文件传给脚本。

```sh
ssh zsc_gz 'python3 - ~/bregame_relay/wecook-matches/YYYY-MM-DD/编号-*.json' < scripts/analyze_match.py
godot --headless --path wecook --script res://tests/match_performance_test.gd
```

优先查同一时段房主长帧和发布间隔是否一起升高，再对照客机长帧、快照跳号和交互回执。只凭一次间隔不能判定网络或设备故障。

### 测试设置：设备性能（默认关闭）

设置首页顶部 → 测试分页，一次进入；勾选性能监测并保存。全游戏无交互遮挡的FPS、帧间隔、CPU主循环/物理耗时、RSS/引擎内存/显存、Draw Call和图元数读数每秒更新。RSS来自本进程的Linux/Android `/proc/self/status`，不可用时显示横杠；引擎内存并不等于进程RSS，CPU耗时不代表整机CPU占用率。

开启后每5秒捕获一组读数，每30秒异步向设置的服务器原有 `/relay/v1/wecook/matches` 路径提交独立测试窗口。沿用已有JSON封包及snapshot数值字段，以 `monitor_v1` 标记区分正常结算，独立随机报告ID，分数和完成单数为0且不用于正式比赛。无新增API字段、设备ID、账号、房间号或输入内容；关闭即取消请求、丢弃未发送采样。网络失败不积攒、不补传，显示失败状态。未开启或无界面自动化运行不采集。

| Result | Frame | Revision | Before | Hand | Seq |
| --- | --- | --- | --- | --- | --- |
| monitor_frame | FPS×100 | 平均帧间隔μs | 主循环耗时μs | 物理耗时μs | 最长帧间隔μs |
| monitor_memory | RSS MiB | 引擎内存MiB | RSS峰值MiB | 显存MiB | 纹理MiB |
| monitor_render | Draw Call | 渲染图元数 | 节点数 | 资源数 | 缓冲区MiB |

`monitor_menu/map/kitchen/restaurant/local/duel` 标明采样窗口末尾场景。值0表示监测器无可用数值或真实零。使用 `scripts/analyze_match.py` 查看诊断窗口；服务端仍须通过实际部署验收，不能以HTTP本机模拟替代公网验证。

### 交互事件与延迟

- 对照客机 `send` 和房主 `resolve` 的 `Actor=2`、`Seq`、`Station` 和 `Down`。位置为厨房内的 XZ 坐标，Ms 为本端开局后的毫秒数。
- 客机用 `Request` 匹配 `action` 回执。房主的 `out_of_range` 表示无法触及目标或正在冲刺，`station_changed` 表示工位版本已变化。
- 客机的 `snapshot` 记录实际收到的 P2 手持物变化。切菜等持续工作还要核对按下和松开的间隔。

客机超过 220 毫秒未收到交互回执时显示等待提示。运行中超过 800 毫秒未收到有效快照时，网络状态显示等待房主。恢复时记录超过 450 毫秒的快照间隔，事件为 `Kind=snapshot` 和 `Result=gap`，此时 `Revision` 表示间隔毫秒数。用同端 `send` 与 `action` 的 `Ms` 差计算交互请求耗时。

官方 WebRTC 插件可直接联机，实际路径显示为 `unknown`。0.4.10 已发布的测试包使用了本机扩展，详见[可选路径统计与移除方法](webrtc_route.md)。

## 房间内切换玩法

房间统一使用 wecook 目录。ROSTER（116）同步成员和座位编号。房主在地图右上角选择目标，双人可前往合作世界、街角小馆和对抗赛场，三至四人只能进入小馆。餐厅营业期间需先返回小馆地图。

0.8.0 的小馆加载子协议从 1 升到 3。多人房间可以直接进入小馆，玩法切换检查无法覆盖所有入口。房间握手升级至 29，所有成员需同步更新。

经营模式通过同一 NetLink 连接处理加载、准备、移动、操作和状态同步（181–188）。房主按发送者分配操作权限，每三帧发送状态，增量基于最近的可靠快照。局内掉线保留其余玩家的厨师编号，回收离开者的餐具。用 `python3 scripts/test_restaurant.py` 测试局域网，优先用 `--players 2` 跑双人流程，三人和四人做基础检查，可附加 `--transport online` 或 `--transport relay` 创建临时私密房间。

可靠命令 SWITCH（115）携带提议序号、玩法版本和 ID。客机仅从本地目录匹配脚本，双方都检查当前阶段和目标关卡。全员准备完成后房主发送提交消息，各端才卸载旧玩法。客机拒绝或房主等待超过 5 秒时取消提议，房主收到 `switch_failed`，原玩法和连接保留。首次入房沿用既有在线目录和 HELLO，切换无需重新建房。

切换后 MODE（114）会携带已提交的提议序号，局号和地图序号继续递增，隔离迟到的旧消息。运行 `python3 scripts/test_lan.py --switch-modes` 可验证客机缺少关卡时继续保留原地图，以及同一对端从合作到对抗再回合作两次，期间保持连接、队员身份和战役进度。

## 1v1 对抗

- 双人房间在3D对抗赛场选择两个地点，房主选5/10/15分钟，双方准备后同步倒计时。
- 刺身竞速（versus子模式2）：每端独立本机厨房，不注册对手厨师或同步厨房快照；MODE发送比赛配置、时钟、比分订单摘要、可靠结算。房主认输后等待客端确认结果，最长两秒。熟人派对，非防作弊排名。
- 街市攻防（versus_shared）：房主权威共享厨房、两个独立订单账本，双方可跨区干扰。复用原UPDATE/BARRIER与两位厨师同步，快照附加对手比分、已完成单数及对方四组实际订单字段（32字节），出餐按口的队伍而非玩家计分；对抗第2关模式版本3：工厂每30秒一个、障碍放后30秒消失、双方同键长按3秒清除；工厂和清除计时源自主机工位状态，56字节定长模式扩展记录carry、障碍网格及剩余寿命，满载实测522/1200字节。旧固定开关与阵营锁方案已移除。
- 使用`python3 scripts/test_lan.py --versus --minutes 5`、`--shared-duel --minutes 5 --weak --rtt 100 --loss 0.03` 验证。详细玩法见[对抗模式](../design/versus_mode.md)。

## 验证

- `python3 scripts/test_lan.py --touch --cook` 额外在第一关测试客机取鱼、切片、装盘、出餐和自动回盘。房主把客机角色定位到工位附近，操作经触屏事件和联机请求完成，路线由单机关卡流程另行验证。
- `python3 scripts/test_lan.py --touch --weak --rtt 200 --loss 0.10` 可调整模拟往返延迟（毫秒）和单向丢包概率。弱网代理仅适用于局域网模式。
- `python3 scripts/test_lan.py --touch --stall --weak --rtt 200 --loss 0.10` 在第一次 READY 前让客机停顿 1650 毫秒，随后分两局让客机和房主各停顿 850 毫秒。检查开局输入等待少于 1.5 秒，局内停顿后 1.5 秒内连续 4 份新输入的帧差都不超过 8。日志中的恢复耗时按房主计时估算，包含两端启动停顿测试的时间差。
- `godot --headless --fixed-fps 60 --path wecook --script res://tests/mobile_flow.gd -- --touch` 覆盖取消投掷、暂停、退出确认及连续重开 20 次。
- `godot --headless --fixed-fps 60 --path wecook --script res://tests/hud_sizes.gd -- --touch` 检查四张订单、分数、时钟、暂停键的边界。真机还需确认异形屏安全区、多指手感、30/60 FPS 帧时间与连续 30 分钟内存变化。

在工作区根目录运行 `python3 scripts/test_lan.py`。附加 `--weak` 后使用 NetLink 的 UDP 代理加入 120 毫秒往返延迟和双向各 8% 丢包。测试独立启动两个 Godot 进程，检查两关的加入、移动、连续拿盘和还盘、松开工位、暂停、重开、结算、退出与再次建房。为缩短用时，测试在重开后注入已装盘菜品并推进至结算。

用以下命令验证真实中继和完整出餐流程。两端各自上传一份日志，按 REPORT 编号核对服务器记录。

```sh
python3 scripts/test_lan.py --relay --touch --report --lead host
python3 scripts/test_lan.py --relay --touch --report --lead guest
python3 scripts/test_lan.py --relay --touch --report --finale
```

前两条由指定玩家独立完成前两关全部订单。移动使用方向输入，工位使用触屏事件，另一端验证同步和结算。追加 `--second-only` 可单独复测第二关。最后一条在第 10 关验证公开列表、客机拿盘与快速结算，再重建第 2 关私密房。

旧插件版本对比数据已不作为当前性能结论；完整历史见 [旧网络说明](https://github.com/breztop/wecook/blob/1f9e4ea9e9c331f163037257dcc798b7883b73f6/docs/network/README.md)。实际验证以关联流程、日志与设备实测为准。
