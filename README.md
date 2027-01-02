# WeCook

原创厨房游戏，包含合作世界的 48 关、街角小馆经营（十二个正式教学营业关）和十个双人对抗赛场。另有独立厨艺挑战、自由厨房和布局编辑器。支持本地游玩及 2–4 人组队，房主负责推进游戏。

当前源码 **0.10.38 / 联机协议 36 / Godot 4.8**。测试模式重启清除战役进度，保留设置。饮料美术库已入仓，尚未接入食谱和关卡。

## 启动

首次克隆后，在仓库根执行：

```sh
git lfs install --local
git lfs pull
git submodule update --init -- deps/netlink wecook/addons/bre_boot_splash
python3 scripts/sync_netlink.py
```

用Godot 4.8打开 [wecook/project.godot](wecook/project.godot)，等待导入后F5。联机两端统一使用协议36；游戏尚未发行，不保留旧版协议兼容。

- 首页厨艺挑战、自由厨房、娱乐关为独立本地玩法，不进入联机房间；自由布局保存在设备本地。
- 本地游玩或联机组队后，在世界地图右上角切换合作世界、街角小馆和对抗赛场。联机由房主驾驶餐车。
- 街角小馆支持 1–4 人本地游玩和 2–4 人联机。三至四人房间默认进入小馆，双人地图暂时禁用。详见[经营操作和存档](docs/releases/0.6.0.md#开店)。
- 在 3D 对抗地图选择刺身竞速、街市攻防、运河热厨竞速、炸物组合竞速、包子蒸笼竞速、披萨烤箱竞速、海鲜蒸制竞速、汉堡煎制竞速、意面竞速或卷饼接力竞速，支持本地分屏和双人联机。可选 5、10、15 分钟。对抗成绩独立于战役。
- 走近旗帜确认进入，M切换全图，餐车复位返回厨房附近。
- 联机个人设置不会暂停队友，只有合作模式的房主房间设置可暂停；视野使用独立滑动调节，分数按钮查看目标/记录。
- 手机横屏：左侧摇杆移动，Use交互与长按，Dash冲刺，Throw拖动瞄准和释放。

## 版本更新

[0.10.38 第61–63轮九关合批](docs/releases/0.10.38.md) · [0.10.37 第62轮三模式巡回](docs/releases/0.10.37.md) · [0.10.36 第61轮三模式巡回](docs/releases/0.10.36.md) · [0.10.35 第58–60轮九关合批](docs/releases/0.10.35.md) · [0.10.34 第59轮三模式巡回](docs/releases/0.10.34.md) · [0.10.33 第58轮港湾汤烤店及两关改进](docs/releases/0.10.33.md) · [0.10.32 第55–57轮三模式合批](docs/releases/0.10.32.md) · [0.10.31 导出包体修复](docs/releases/0.10.31.md) · [0.10.30 第56轮三模式循环](docs/releases/0.10.30.md) · [0.10.29 第55轮三模式循环](docs/releases/0.10.29.md) · [0.10.27 第52–54轮三模式合批](docs/releases/0.10.27.md) · [0.10.26 第53轮与卷饼接力赛](docs/releases/0.10.26.md) · [0.10.24 第52轮三模式循环](docs/releases/0.10.24.md) · [0.10.23 娱乐关及最终海鲜资产](docs/releases/0.10.23.md) · [0.10.20 炸鱼食材几何面数优化](docs/releases/0.10.20.md) · [0.10.21 三模式第49–51轮累计升级](docs/releases/0.10.21.md) · [0.10.17 灯市双人提示、汉堡换盘与焦蒸笼恢复](docs/releases/0.10.17.md) · [0.10.16 海鲜汤锅辨识](docs/releases/0.10.16.md) · [0.10.15 三模式真实黄瓜寿司、薯条换盘和焦披萨归盘](docs/releases/0.10.15.md) · [0.10.14 三轮合批：双锅炸物店与三模式教学提示](docs/releases/0.10.14.md) · [0.10.13 合作寿司指引、首课净盘交换、炸锅恢复提示](docs/releases/0.10.13.md) · [0.10.12 合作首关指导、双锅炸物店、竞技寿司提示](docs/releases/0.10.12.md) · [0.10.11 实际HUD及视野统一](docs/releases/0.10.11.md) · [0.10.10 新增合作48、上菜10和竞技2](docs/releases/0.10.10.md) · [0.10.9 合作47、上菜9与竞技1](docs/releases/0.10.9.md) · [0.10.8 共用料理决策、工位渲染及测试精简](docs/releases/0.10.8.md) · [0.10.7 合作46、上菜8与新增竞技9](docs/releases/0.10.7.md) · [0.10.6 深层料理、快照、教学与本地化复用](docs/releases/0.10.6.md) · [0.10.5 共享厨房与按出餐口计分](docs/releases/0.10.5.md) · [0.10.4 街市攻防障碍箱制造、放置与清除](docs/releases/0.10.4.md)

[0.10.3 顶层共用HUD、相机、教学、存档和生命周期](docs/releases/0.10.3.md)

[0.10.2 三模式共用底座及六关公开更新](docs/releases/0.10.2-public-batch.md)

[0.9.198 三模式第38–40轮公开范围](docs/releases/0.9.198-public-batch.md) · [0.9.198 竞技6](docs/releases/0.9.198.md) · [0.9.197 上菜5](docs/releases/0.9.197.md) · [0.9.196 合作43](docs/releases/0.9.196.md) · [0.9.195 竞技5](docs/releases/0.9.195.md) · [0.9.194 上菜4](docs/releases/0.9.194.md) · [0.9.193 合作42](docs/releases/0.9.193.md) · [0.9.192 竞技4](docs/releases/0.9.192.md) · [0.9.191 上菜3](docs/releases/0.9.191.md) · [0.9.190 合作41](docs/releases/0.9.190.md)

[0.9.189 三模式第35–37轮公开范围](docs/releases/0.9.189-public-batch.md) · [0.9.189 竞技3](docs/releases/0.9.189.md) · [0.9.188 上菜2](docs/releases/0.9.188.md) · [0.9.187 合作40](docs/releases/0.9.187.md) · [0.9.186 竞技2](docs/releases/0.9.186.md) · [0.9.185 上菜1](docs/releases/0.9.185.md) · [0.9.184 合作38](docs/releases/0.9.184.md) · [0.9.183 竞技1](docs/releases/0.9.183.md) · [0.9.182 上菜10](docs/releases/0.9.182.md) · [0.9.181 合作37](docs/releases/0.9.181.md)

[0.9.180 协议35・海鲜盛宴位置范围与联机兼容拒绝](docs/releases/0.9.180.md) · [0.9.179本批公开范围](docs/releases/0.9.179-public-batch.md)。

[0.9.179 竞技08新增汉堡煎制](docs/releases/0.9.179.md) · [0.9.178 上菜09清洗台合法恢复](docs/releases/0.9.178.md) · [0.9.177 合作34云层落物预警](docs/releases/0.9.177.md) · [0.9.176 竞技07真实海鲜动作](docs/releases/0.9.176.md) · [0.9.175 上菜08满台恢复](docs/releases/0.9.175.md) · [0.9.174 合作33传送远端显示](docs/releases/0.9.174.md) · [0.9.173 竞技06真实托盘](docs/releases/0.9.173.md) · [0.9.172 上菜07意面配料](docs/releases/0.9.172.md) · [0.9.170 竞技05真实包子动作](docs/releases/0.9.170.md) · [0.9.169 上菜06生披萨恢复](docs/releases/0.9.169.md) · [0.9.168 合作30实际捕捞焦点](docs/releases/0.9.168.md) · [0.9.167 竞技04切料队列与合换盘](docs/releases/0.9.167.md) · [0.9.166 上菜05停煮米饭锅合法归位](docs/releases/0.9.166.md) · [0.9.165 合作29捕捞/净盘与25–27设计修订](docs/releases/0.9.165.md) · [0.9.164 竞技03洗后净盘与热锅真实期限](docs/releases/0.9.164.md) · [0.9.163 上菜04成品真实订单期限](docs/releases/0.9.163.md) · [0.9.162 合作28捕捞与真实净盘提示](docs/releases/0.9.162.md) · [0.9.161 竞技02真实可按状态与分屏HUD](docs/releases/0.9.161.md) · [0.9.160 上菜03焦锅前成品救援](docs/releases/0.9.160.md) · [0.9.159 合作27海鲜湾四菜协作](docs/releases/0.9.159.md) · [0.9.158 本轮批量发布与竞技1](docs/releases/0.9.158.md) · [0.9.157 上菜2](docs/releases/0.9.157.md) · [0.9.156 合作26](docs/releases/0.9.156.md) · [0.9.155 新增竞技7](docs/releases/0.9.155.md) · [0.9.154 上菜1](docs/releases/0.9.154.md) · [0.9.153 合作25](docs/releases/0.9.153.md) · [0.9.152 竞技6](docs/releases/0.9.152.md) · [0.9.151 新增上菜9](docs/releases/0.9.151.md) · [0.9.150 合作24](docs/releases/0.9.150.md)

历史第24–26轮曾发布九项关卡验收与正式模式所需的已验证基础依赖；合作1、2及稳定38为竞技继承底座，旧五关公开版本保留，当时其他较早的合作巡回候选单独保留。


[0.9.79 世界21与三教学、世界20直达修复](docs/releases/0.9.79.md) · [0.9.78 世界20交会及菜谱](docs/releases/0.9.78.md) · [0.9.77 三教学正式厨房](docs/releases/0.9.77.md) · [0.9.76 移动水槽洗盘](docs/releases/0.9.76.md) · [0.9.46 云层与吊篮动画](docs/releases/0.9.46.md) · [0.9.45 云端厨房与披萨](docs/releases/0.9.45.md) · [0.9.44 浮台与虫洞](docs/releases/0.9.44.md) · [0.9.43 传送带](docs/releases/0.9.43.md) · [0.9.42 浮岛与大宴](docs/releases/0.9.42.md) · [0.9.41 潮汐挑战](docs/releases/0.9.41.md) · [0.9.40 潮汐采集](docs/releases/0.9.40.md) · [0.9.39 海鲜大地图](docs/releases/0.9.39.md) · [0.9.38 大地图视角与接驳](docs/releases/0.9.38.md) · [0.9.37 浮筏四角桌面](docs/releases/0.9.37.md) · [0.9.36 双人浮筏驾驶与关卡排序](docs/releases/0.9.36.md) · [0.9.35 岸线与矿区布局优化](docs/releases/0.9.35.md) · [0.9.34 关卡16–20与教学场景](docs/releases/0.9.34.md) · [0.9.33 教学与地图旗帜](docs/releases/0.9.33.md) · [0.9.32 关卡显示顺序分离](docs/releases/0.9.32.md) · [0.9.30 自动洗碗边界](docs/releases/0.9.30.md) · [0.9.29 跨日库存](docs/releases/0.9.29.md) · [0.9.28 离线席位清理](docs/releases/0.9.28.md) · [0.9.27 自动化食材动效](docs/releases/0.9.27.md) · [0.9.26 火灾动效与清理](docs/releases/0.9.26.md) · [0.9.25 共享餐桌装饰](docs/releases/0.9.25.md) · [0.9.24 实际料理教学](docs/releases/0.9.24.md) · [0.9.23 交互查询与HUD](docs/releases/0.9.23.md) · [0.9.22 污渍交互](docs/releases/0.9.22.md) · [0.9.21 行人广场](docs/releases/0.9.21.md) · [0.9.20 可见队列与视野](docs/releases/0.9.20.md) · [0.9.19 前厅订单提示](docs/releases/0.9.19.md) · [0.9.18 共享顾客模型](docs/releases/0.9.18.md) · [0.9.17 经营交易与市场](docs/releases/0.9.17.md) · [0.9.16 自动化方向与过滤](docs/releases/0.9.16.md) · [0.9.15 食物资源与前厅](docs/releases/0.9.15.md) · [0.9.14 公共厨具与食物锚点](docs/releases/0.9.14.md) · [0.9.13 种子开局码](docs/releases/0.9.13.md) · [0.9.12 统一订单与经营验证](docs/releases/0.9.12.md) · [0.9.11 前厅队列与联机交互](docs/releases/0.9.11.md) · [0.9.10 六场馆差异化门廊](docs/releases/0.9.10.md) · [0.9.9 水槽占格与交互](docs/releases/0.9.9.md) · [0.9.8 教学关功能分区](docs/releases/0.9.8.md) · [0.9.7 公共加工动效与双人验证](docs/releases/0.9.7.md) · [0.9.6 海鲜及设备复用](docs/releases/0.9.6.md) · [0.9.5 教学提示与餐厅装饰](docs/releases/0.9.5.md) · [0.9.4 餐具流转](docs/releases/0.9.4.md) · [0.9.3 弹窗修复](docs/releases/0.9.3.md) · [0.9.2 种子与教学提示](docs/releases/0.9.2.md) · [0.9.1 六关教学](docs/releases/0.9.1.md) · [0.9.0 上菜共享厨房与入门关](docs/releases/0.9.0.md) · [0.8.2 统一房间入口](docs/releases/0.8.2.md) · [0.8.1 分页设置与性能监测](docs/releases/0.8.1.md) · [0.8.0 双人对抗与小馆经营](docs/releases/0.8.0.md)。0.8.0历史联机协议为34；当前版本的兼容协议以顶部为准。

[0.7.3 餐厅美术、个人视角与性能维护](docs/releases/0.7.3.md) · [0.7.2 房间列表人数显示修正](docs/releases/0.7.2.md) · [0.7.1 镜头、分区地图与游戏内UI修复](docs/releases/0.7.1.md) · [0.7.0 本地厨艺挑战、自由厨房与统一UI](docs/releases/0.7.0.md) · [0.6.1 版本维护](docs/releases/0.6.1.md) · [版本号规范](docs/releases/README.md)

[0.6.0 街角小馆与四人房间](docs/releases/0.6.0.md)

[0.5.0 1v1 刺身对抗与同房切换](docs/releases/0.5.0.md)

[0.4.11 料理图书馆与关卡优化](docs/releases/0.4.11.md) · [0.4.10 联机开局与房间日志](docs/releases/0.4.10.md) · [0.4.9 交互架构](docs/releases/0.4.9.md) · [0.4.8 投掷与桌面](docs/releases/0.4.8.md) · [0.4.6 海鲜章节](docs/releases/0.4.6.md)。美术增量见[素材索引](docs/assets/README.md)。

## Android

安装对应Godot 4.8导出模板、SDK/JDK和调试签名。WebRTC原生库使用 `wecook/addons/webrtc_native`，或传入 `WEBRTC_NATIVE` 指向完整库目录。

```sh
bash scripts/export_android.sh
./dist/upload.sh --build-only
```

第一条生成 `dist/wecook-0.10.38.apk` 和对应的 SHA-256 校验文件，第二条生成 Android 与 Windows 双端包。升级版本时同步工程设置与导出预设。实际发布请在明确授权后使用 `dist/upload.sh`。

## 渲染关卡

```sh
python3 scripts/render_levels.py --level 3 --hud --resolution 1280x720
python3 scripts/render_levels.py --world
```

其他参数见[批量渲染](docs/level_integration.md#批量渲染)。

## 验证

```sh
godot --headless --path wecook --editor --import --quit
godot --headless --path wecook --script res://tests/kitchen_rules_test.gd
python3 scripts/test_lan.py
python3 scripts/test_lan.py --versus
python3 scripts/test_lan.py --shared-duel
python3 scripts/test_lan.py --switch-modes
python3 scripts/test_restaurant.py --players 2
# 三、四人房间做基础冒烟测试
python3 scripts/test_restaurant.py --players 3
python3 scripts/test_restaurant.py --players 4
godot --headless --path wecook --fixed-fps 60 --script res://tests/world_travel.gd -- --stress
godot --headless --path wecook --script res://tests/campaign_flow.gd
```

包子关卡 38–42 的布局、食谱及订单集中在 `scripts/bao_level_config.json`，通过 `python3 scripts/build_bao_levels.py` 核对现有 TSCN/TRES；只有显式传入 `--write` 才会重建（可以指定关卡编号）。测试公共流程放在 `wecook/tests/bao_flow_base.gd` 和 `seafood_flow_base.gd`，原有各关测试入口不变。

导出工具按实际场景、脚本及项目设置依赖确定运行资源范围，可用 `python3 scripts/export_resources.py` 检查。尚未接入的饮料、食材、备用厨具、场景、家具及模块只保留在源工程；引用后会自动进入发行包。有动态资源路径或旧资源索引时检查器会报告全量回退，实际导出默认中止以防意外扩大包体；确需完整导出时显式传入 `--full-assets`。优先按关联功能跑短测试，不逐次长跑评分。

[文档入口](docs/README.md) · [项目架构](docs/architecture/README.md) · [关卡接入](docs/level_integration.md) · [联机](docs/network/README.md) · [数据清单](docs/data/README.md) · [候选设计](docs/design/README.md) · [协作约定](AGENTS.md)


第30/32/33轮历史公开范围及第31轮独立通过的上菜7、竞技6见对应版本说明。历史合作31位置范围问题的协议35专项见[0.9.180](docs/releases/0.9.180.md)。当前第58–60轮公开仅含九项已验收范围，显示32/36及编号歧义35/39仍暂缓，未将完整候选或未验收地图覆盖到公开线。
