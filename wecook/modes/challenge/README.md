# 厨艺挑战 · 本地模式

基于 WeCook main `ce5e336964e3547bb9d020f36bbeac096a4df5f9`，仅增加 `wecook/modes/challenge/` 和 `wecook/tests/challenge/`。不修改既有厨房场景、食谱、联机模式路由、协议、插件、战役存档或角色逻辑；不包含GLB、安装包、截图或缓存。

已按 main `c52034a` 的独立模式目录接入，主页由本地模式登记器实例化，房间自动发现保持不变。

## 运行

项目根目录为 `wecook/`。Godot 4.8：

```sh
godot --path wecook res://modes/challenge/challenge.tscn
godot --headless --path wecook --fixed-fps 60 --script res://tests/challenge/test_challenge.gd --quit-after 25000
```

## 未来接口

在现有模式管理器卸载/暂停当前游戏并让出视口后，实例化 `res://modes/challenge/challenge.tscn`，加入场景树后可以：
- `configure(challenge_id: StringName) -> bool`：选择并展示实景与挑战目标；未知ID拒绝。
- `start(challenge_id: StringName, local_co_op := false) -> bool`：开启独立回合，重新创建厨房与规则副本，重置全部初始成分。桌面可请求同屏双人；移动触控仅单人。默认从菜单选择。
- `finished(result: Dictionary)`：每次回合一次，包含 challenge_id、success、reason、served、target、elapsed、players；reason 为 complete、timeout、expired 或 waste。仅内存结果，由外层决定如何记录成就。
- `back_requested`：外层可卸载场景并恢复入口。应在重新启用宿主之前先移除本模块。
- 单独运行支持 WASD/方向键、E/Space、Shift、Q；Android 或 --touch 使用原触屏控制器。仅补充缺失的已有输入映射，退出删除自己创建的映射，未修改原映射；横屏由宿主负责。

```gdscript
var mode = preload("res://modes/challenge/challenge.tscn").instantiate()
mode.back_requested.connect(func(): mode.queue_free()) # 宿主随后恢复自己的入口
mode.finished.connect(func(result): print(result))
add_child(mode)
# 可用默认选择画面；或 mode.start(&"last_sashimi")
```

## 数据及资源

| ID | 原关卡 | 目标 | 限制 |
|---|---|---|---|
| last_sashimi | 01 | 2鱼刺身+1虾刺身/100s | 两个原料箱替换为原有码头桌，三份真实库存；一份原鱼待切 |
| single_stove | 02 | 2鱼寿司/145s | 两个炉位替换为空桌，唯一炉子煮饭 |
| harbor_service | 21 | 2蒸蟹+1蒸龙虾/175s | 一台蒸笼、自动回盘，沿用捕捞清洗处理 |

三个挑战均无食物烧焦或丢弃容错。使用原关卡厨房节点、标准交互站、KitchenState、真实食谱、UI、图标及触控，无新增模型。附带三个可编辑TRES配置（使用符号食材ID而非人工映射）。运行时按配置加载关卡，替换指定站位并使用规则副本，不改源关卡。有限库存以真实普通桌上的单份食材表达，不依赖对原料箱取货逻辑的改写。

本地单人与桌面双人共用现有厨房节点，尚未验证线上、真实Android或四人同步；不要直接将本模块接入正在开发的联机模式状态机。导出时需保留这三个现有源关卡资源（现有全资源导出已包含）。

## 验收

`test_challenge.gd` 继承原有键盘导航辅助，真实走位和E键交互，覆盖限定食材完成三单、单炉寿司一单、丢弃失败、暂停与恢复、重启、第三场景站位、超时、返回信号和输入清理。仅走通流程，不进行多轮跑分。

字库：本模块通过本地FontVariation复用已有Lato/Lilita、Chinese与料理图鉴CJK字库；仅新增缺失的8个汉字字形 `challenge_cjk_supplement.otf`（Noto Sans CJK SC Bold，Adobe 2014–2021，SIL OFL 1.1；仓库已有完整授权文本 `wecook/cookbook/cookbook_cjk_OFL.txt`）。不改变全局语言或共享字体资源。
