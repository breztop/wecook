# wecook · Godot 3D 烹饪游戏

wecook 是一个 Godot 3D 烹饪游戏。两关均支持不限时练习、单人挑战、同屏双人和[双人局域网直连](docs/network/README.md)。玩法、键位和新增关卡流程见[关卡接入指南](docs/level_integration.md)。

## 工作区目录

| 路径 | 用途 |
| --- | --- |
| `wecook/` | Godot 工程根目录，`res://` 从这里开始。 |
| `wecook/game/` | 启动场景、页面与关卡切换、本地输入和纪录。 |
| `wecook/levels/`、`wecook/actors/` | 关卡场景与配置、可复用的厨师场景。 |
| `wecook/kitchen/` | `rules/` 管理厨房状态、菜谱与计分，`world/` 管理 3D 工位、交互和物品显示。 |
| `wecook/network/` | NetLink 会话、角色和厨房同步。见[对局架构](docs/architecture/README.md)。 |
| `wecook/ui/`、`wecook/tests/` | UI 场景和显示逻辑、规则与流程测试。 |
| `wecook/assets/` | 652 个 GLB 通过 Git LFS 管理，含 558 个厨房模型、88 个地图模型及 6 个原创模型。 |
| `deps/netlink/`、`scripts/` | NetLink 源码子模块和插件同步脚本。 |
| `docs/` | 关卡接入指南、素材说明和并行开发计划。见[文档索引](docs/README.md)。 |
| `backup/`、`build/` | 本地源文件与验收备份、构建输出，均由 Git 忽略。 |

## 启动

从 Git 克隆后，在工作区根目录初始化 Git LFS 和 NetLink，再生成 Godot 使用的插件目录。

```sh
git lfs install --local
git submodule update --init -- deps/netlink
python3 scripts/sync_netlink.py
```

运行 `git lfs pull` 获取 GLB 素材。

用 Godot 4.8（工程配置为 4.7）的项目管理器导入 `wecook/project.godot`。首次打开时等待资源导入，按 F5 进入海边餐台主页。选择 **Play** 进入双岛地图，点击岛屿或用左右方向键选关。选择 **Practice** 练习、**Local duo** 同屏双人或 **Play solo** 单人挑战。主页和地图都可用 Enter 开始单人，T 进入练习。主页的 **LAN co-op** 打开局域网大厅。

## NetLink 联调

修改 NetLink 时，在 `deps/netlink/` 创建开发分支并编辑 `addons/netlink/` 下的源码。每次修改后，在工作区根目录运行 `python3 scripts/sync_netlink.py`。同步使用当前源码工作区，包含未提交的改动，并按源目录更新 `wecook/addons/netlink/`。Godot 在该目录加载 NetLink 并注册 `NLNetwork`。

依赖变更先提交并推送到 NetLink，再在 wecook 更新 `deps/netlink` 的子模块指针。构建环境按上面的初始化命令检出固定提交并生成插件目录。

## 验证

在工作区根目录运行以下命令。对局测试使用独立存档。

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

在有图形显示的环境中，用 `godot --path wecook --fixed-fps 60 --script res://tests/model_flow.gd -- --capture` 保存主页、大厅、选关和两关双人画面到 `build/`。

开发时先看[工作区协作约定](AGENTS.md)。
