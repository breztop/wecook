# WeCook 双人联机

## 公网连接

公网联机无需账号。进入 Multiplayer，使用预填房间号或输入五位字母数字组合。点击 Host game 后分享房间号。
PIN 留空时房间公开，填写 1～12 位数字时仅能凭房间号和 PIN 加入。
客机可输入房间号后点击 Join game，或点击 Public rooms 刷新并选择公开房间。连接后双方自动进入房主的世界地图。
等待中的房间十分钟过期。任意一方离开即结束双人会话。

Settings → Advanced 接受 IPv4 地址及可选端口，默认 HTTPS 入口为 https://8.163.2.89 。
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

## 世界地图协议 v14

v14 增加复活剩余毫秒、表情动作请求及表现事件计数。房主验证局号、发送者与空手状态，冷却只在发起端执行。地面食材过期由房主清理。双方继续同步工位和玩家携带的盘子数量，按各自盘架计算净盘库存。MAP 末尾保留一个 32 位整数，标记房主是否开放所有关卡。双方需使用同一版本。

组队时房间的 level 固定为 0，列表显示世界地图。HELLO 后房主通过可靠 MAP 消息发送地图轮次、最近关卡、机关位和十关的星数与分数。客机只维护会话内副本。DRIVE 每四个物理帧同步餐车位置、朝向、速度和当前旗帜，按地图轮次与序号过滤。机关走可靠 GATE 消息。

房主确认后发送 LOAD，客机加载相同关卡并回传 READY，房主自动发送 START。暂停或结算后房主可重开或通过 MAP 带双方返回地图，保留连接和递增局号。重新进入厨房时重建同步器。任意一方退出时关闭会话。部署前检查服务端房间列表、信令和战报服务是否支持 v14，并用同版本客户端验收。

## 同步方式

局域网使用 ENet。应用层握手检查游戏协议版本和空位。房主确定关卡，双方按相同的工位 ID 顺序、菜谱顺序加载。改变工位、菜谱索引或网络字段时应同步更新 `NetworkSession.VERSION`。

- `PlayerSync` 将平面坐标映射到 3D 的 XZ 平面，使用 NetLink 的移动预测与插值。移动重演不触发厨房操作。
- `KitchenSync` 按发送者确定厨师，房主按局号、工位版本、距离和当前规则处理按下和释放。双人同时持有工作键时，每个工位每帧仍只计算一次。
- v14 的完整厨房快照使用 DEFLATE 压缩，接收上限为 1200 字节，解压后上限为 4096 字节。镜头和缩放档位保留在本机。房主每四个逻辑帧发送完整厨房状态，默认每秒 15 次。处理工位按下请求后会额外发送一次。暂停、恢复、重开与结算走可靠通道。客机丢弃旧局和乱序状态，读取房主的计时、分数、订单和工位变化。

## 客机交互排查

协议 v22 更新第 13 关工位和四个披萨关的烤盘物品枚举。玩家手持与工位物品字段同步空盘、半成品和烤焦状态。传送方向由对局时钟计算，双方需要同步升级。

协议 v21 新增两张随筏移动的工作台。协议 v20 更新第 13 关岛屿工位和移动平台，传送门与竹筏共用对局时钟。协议 v19 调整披萨关工位、食材状态及第 13 关菜谱顺序，沿用工位快照字段。联机双方需同步升级。

协议 v18 起测试服支持 44 关，LOAD 使用 0～43，结算报告使用 1～44。v6～17 最多十关，更早版本最多两关。双方需要使用相同的协议版本。

自协议第 5 版起，房主将实际工作玩家的位掩码加入快照，防止仅靠近砧板或水槽的队友也播放工作动作。由房主为每局生成随机编号，开局时同步给客机，双方都要更新。交互键按下和松开分开发送。客机暂时没有预测到目标时，房主按该玩家的位置和朝向选择工位，仍校验距离和客机已知的工位版本。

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
| Route、FpsCap | local、lan、turn_only（强制中继测试）、webrtc_unknown（普通公网未暴露选中路径）。帧率上限取开局设置 |

在仓库根目录运行下列命令，替换日期和编号。默认显示整局和异常窗口，加 `--all` 列出所有窗口。也可在本地直接把 JSON 文件传给脚本。

```sh
ssh zsc_gz 'python3 - ~/bregame_relay/wecook-matches/YYYY-MM-DD/编号-*.json' < scripts/analyze_match.py
godot --headless --path wecook --script res://tests/match_performance_test.gd
```

优先查同一时段房主长帧和发布间隔是否一起升高，再对照客机长帧、快照跳号和交互回执。只凭一次间隔不能判定网络或设备故障。

### 交互事件与延迟

- 对照客机 `send` 和房主 `resolve` 的 `Actor=2`、`Seq`、`Station` 和 `Down`。位置为厨房内的 XZ 坐标，Ms 为本端开局后的毫秒数。
- 客机用 `Request` 匹配 `action` 回执。房主的 `out_of_range` 表示无法触及目标或正在冲刺，`station_changed` 表示工位版本已变化。
- 客机的 `snapshot` 记录实际收到的 P2 手持物变化。切菜等持续工作还要核对按下和松开的间隔。

客机超过 220 毫秒未收到交互回执时显示等待提示。运行中超过 800 毫秒未收到有效快照时，网络状态显示等待房主。恢复时记录超过 450 毫秒的快照间隔，事件为 `Kind=snapshot` 和 `Result=gap`，此时 `Revision` 表示间隔毫秒数。用同端 `send` 与 `action` 的 `Ms` 差计算交互请求耗时。

## 验证

- `python3 scripts/test_lan.py --touch --cook` 额外在第一关测试客机取鱼、切片、装盘、出餐和自动回盘。房主把客机角色定位到工位附近，操作经触屏事件和联机请求完成，路线由单机关卡流程另行验证。
- `python3 scripts/test_lan.py --touch --weak --rtt 200 --loss 0.10` 可调整模拟往返延迟（毫秒）和单向丢包概率。弱网代理仅适用于局域网模式。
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

本机 Godot 4.8 无头短测，旧版仅适配配置接口。每版各运行一次双关双进程测试，切换关卡也计入采样。结果用于回归排查，不代表目标设备渲染帧率。

| NetLink | 房主物理帧中位 / P95 | 客机物理帧中位 / P95 | 房主发送速率采样 |
| --- | --- | --- | --- |
| 027f8ab | 0.900 / 18.945 ms | 1.105 / 22.901 ms | 6.5–8.1 kB/s |
| d92e02c | 0.905 / 21.993 ms | 0.659 / 23.086 ms | 6.5–7.5 kB/s |

客机中位耗时下降，房主中位接近，两端 P95 均有上升。插件 node3d 单轮弱网测试的延迟由 66.7 增至 116.7 ms，两版均通过插件阈值。样本量不足以确认整体提速。
