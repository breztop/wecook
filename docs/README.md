# WeCook 文档入口

当前源码版本为 [0.7.1](releases/0.7.1.md)，兼容协议 28，使用 Godot 4.8。合作世界 44 关，街角小馆支持四人，对抗赛场支持双人。首页增加独立厨艺挑战、自由厨房与布局编辑器；统一全局2D UI；单人镜头跟随、街角小馆/对抗分区与共享触控维护。当前采用测试存档模式。饮料美术已经入库，但仍待玩法接入。

## 工作区目录

| 要做什么 | 入口 |
|---|---|
| 版本号、兼容协议与升版检查 | [版本号规范](releases/README.md) |
| 安装、启动、导出与操作 | [项目README](../README.md) |
| 代码架构、联机和交互 | [架构](architecture/README.md)、[新增联机玩法](architecture/README.md#新增联机玩法)、[联机](network/README.md) |
| 新关卡、站点、模型、检查 | [接入指南](level_integration.md) |
| 现有食材、菜谱、厨具、关卡 | [CSV清单](data/README.md) |
| 素材路径、模型来源、维护 | [素材索引](assets/README.md) |
| 候选料理、食材、设备与素材复用设计 | [设计与素材规划](design/README.md) |
| 地图美术 | [地图计划](map_art_plan.md) |
| 旧版原图、原版食谱 | [历史参考](reference/README.md) |
| 资源限制、导出优化 | [静态合批](performance/static_batching.md)、[资源缓存](performance/resource_cache.md)、[增量方案](incremental_updates.md) |
| 已有状态与待办 | [TODO](TODO.md) |
| 后续功能与开发路线 | [路线图](ROADMAP.md)、[1v1/2v2对抗设计](design/versus_mode.md) |

## 查询方式

源码为唯一真源，列表CSV是对应版本快照。需要旧数据时使用历史索引；不要将早期素材包示例当成新游戏规则。按标题查询正文：
`python3 scripts/doc.py docs/level_integration.md 工位与节奏`。食材、菜谱和厨具查 data/ 中的对应CSV，不复制长表进Markdown。
