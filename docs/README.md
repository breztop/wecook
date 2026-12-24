# WeCook 文档入口

Godot 4.8，一张世界地图，44 关。支持单人练习、同屏双人、公网和局域网联机。测试模式重启清进度、保留设置。新对话可直接给出「关卡或页面、期望行为、验收方式」，续接任务再补充上次结果和未解决项。

## 工作区目录

从仓库根运行命令，`res://` 对应 `wecook/`。按任务选一处开始，关卡参数以 `wecook/levels/level_XX/` 的资源为准。

| 任务 | 阅读入口 |
| --- | --- |
| 安装、启动、安卓打包 | [启动](../README.md#启动) · [Android](../README.md#android) |
| 减少更新下载量 | [Android 和 Windows 增量更新方案（待评估）](incremental_updates.md) |
| 找代码、页面、状态流转 | [工程入口](level_integration.md#工程入口) · [UI](level_integration.md#独立-ui-场景) · [架构](architecture/README.md) |
| 加关、菜谱、工位、难度 | [接入步骤](level_integration.md#新关卡接入步骤) · [十关参数](level_integration.md#现有关卡示例) · [工位与节奏](level_integration.md#工位与节奏) |
| 选关、存档、地图美术 | [进度](level_integration.md#世界地图与进度) · [精修计划](map_art_plan.md#工程落点) |
| 联机、同步、日志 | [连接](network/README.md) · [同步](network/README.md#同步方式) · [排查](network/README.md#客机交互排查) |
| 验收、截图 | [测试](level_integration.md#验证) · [联机测试](network/README.md#验证) · [渲染](level_integration.md#批量渲染) |
| 找改进项 | [待办与已覆盖需求](TODO.md) |

## 素材资料

[01–20 关原图位置](reference/level_positions_01_20.md) · [现版差异与重做验收](reference/level_differences_01_20.md) · [本地双图对照页](reference/level_review_01_20.html)（依赖本机的 `docs/level/2` 与 `build/levels`）

[模型优化与成品接入清单](assets/model_updates.md)

[模型与来源](assets/README.md#素材查询) · [角色与工位挂点](level_integration.md#模型和联机接入) · [HUD](assets/hud/README.md)

[配方手册](reference/recipes.md)的 44 关、95 条扩展记录及 144 个变体仅供设计参考。原表在本地 `backup/reference/`。

## 按需读取

只给文件名列目录，标题重名时用行号。`--row` 精确匹配单元格，可限定章节。

```sh
python3 scripts/doc.py docs/level_integration.md 工位与节奏
python3 scripts/doc.py docs/reference/recipes.md 本体逐关订单 --row 1-3
python3 scripts/doc.py docs/reference/recipes.md --row sushi_fish
python3 scripts/doc.py docs/assets/kitchen-and-scenes.md --row K_PAN
```
