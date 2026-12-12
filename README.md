# WeCook · Godot 3D 烹饪游戏

WeCook 是一个 Godot 3D 烹饪游戏。两张厨房地图支持不限时练习、单人挑战、同屏双人和 2–4 人联机。玩法、键位和新增关卡流程见[关卡接入指南](docs/level_integration.md)。

## 工作区目录

| 路径 | 用途 |
| --- | --- |
| `wecook/` | Godot 工程根目录，`res://` 从这里开始。 |
| `wecook/game/` | 启动场景、页面与关卡切换、本地输入和纪录。 |
| `wecook/levels/`、`wecook/actors/` | 关卡场景与配置、可复用的厨师场景。 |
| `wecook/kitchen/` | `rules/` 管理厨房状态、菜谱与计分，`world/` 管理 3D 工位、交互和物品显示。 |
| `wecook/ui/`、`wecook/tests/` | UI 场景和显示逻辑、规则与流程测试。 |
| `wecook/assets/` | 558 个按类别和子类归档的 GLB，使用 Git LFS。第一关当前仍使用工程内的占位模型。 |
| `deps/netlink/`、`scripts/` | NetLink 源码子模块和插件同步脚本。 |
| `docs/` | 关卡接入指南、素材说明和并行开发计划。见[文档索引](docs/README.md)。 |
| `backup/`、`build/` | 本地原始压缩包、构建输出，均由 Git 忽略。 |

## 启动

从 Git 克隆后，在工作区根目录初始化 Git LFS 和 NetLink，再生成 Godot 使用的插件目录。

```sh
git lfs install --local
git submodule update --init -- deps/netlink
python3 scripts/sync_netlink.py
```

运行 `git lfs pull` 获取 GLB 素材。

用 Godot 4.7.2 的项目管理器导入 `wecook/project.godot`。首次打开时等待资源导入，按 F5 进入主页。

## NetLink 联调

修改 NetLink 时，在 `deps/netlink/` 创建开发分支并编辑 `addons/netlink/` 下的源码。每次修改后，在工作区根目录运行 `python3 scripts/sync_netlink.py`。同步使用当前源码工作区，包含未提交的改动，并按源目录更新 `wecook/addons/netlink/`。Godot 在该目录加载 NetLink 并注册 `NLNetwork`。

依赖变更先提交并推送到 NetLink，再在 WeCook 更新 `deps/netlink` 的子模块指针。构建环境按上面的初始化命令检出固定提交并生成插件目录。

主页点 **Online** 进入联机。局域网默认使用 UDP 7790，房主选择人数并创建房间，客机填房主地址和同一端口。房主选关，等所有人加载后开始。

桌面邀请码房间需要把 WebRTC native 扩展装到 `wecook/addons/webrtc_native/`，服务使用当前 NetLink 子模块中的信令。把生产信令的 `wss://` 地址写入项目设置 `wecook/online/signal_url`，或用 `WECOOK_SIGNAL_URL` 设置联调地址。本机可使用 `ws://127.0.0.1:8080`。信令与 TURN 的部署步骤见 [NetLink 公网部署](deps/netlink/docs/coop.md)。

## 验证

在工作区根目录运行以下命令。流程测试使用独立的测试存档。联机测试启动多个进程，默认覆盖 2、3、4 人局域网。启动本地信令并安装 WebRTC 扩展后，可加 `--signal-url ws://127.0.0.1:8080` 跑邀请码流程。用 `--players 2 --mismatch` 验证关卡配置不一致时的处理。

```sh
godot --headless --path wecook --import
godot --headless --path wecook --script res://tests/kitchen_rules_test.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/level_01_flow.gd
godot --headless --fixed-fps 60 --path wecook --script res://tests/level_select_flow.gd
python3 scripts/test_online.py --godot godot
```

开发时先看[工作区协作约定](AGENTS.md)。
