# wecook 文档

- 新关卡的场景、规则、选关、存档和测试说明见[全部关卡接入指南](level_integration.md)。
- [选关地图美术精修计划](map_art_plan.md)包含首区构图、可复制提示词、实机对比和验收清单。
- 主页、选关、对局界面和独立关卡的分工与联调验收见[并行开发计划](TODO.md)。
- 工程启动见[工作区 README](../README.md)。
- [对局架构和内容评估](architecture/README.md)
- [双人局域网操作及性能测试](network/README.md)

## 工作区目录

路径相对于仓库根目录。

| 路径 | 用途 |
| --- | --- |
| `wecook/` | Godot 工程根目录，`res://` 从这里开始。 |
| `wecook/game/` | 启动场景、页面与关卡切换、本地输入和纪录。 |
| `wecook/levels/`、`wecook/actors/` | 关卡场景与配置、可复用的厨师场景。 |
| `wecook/kitchen/` | `rules/` 管理厨房状态、菜谱与计分，`world/` 管理 3D 工位、交互和物品显示。 |
| `wecook/network/` | NetLink 会话、角色和厨房同步。见[对局架构](architecture/README.md)。 |
| `wecook/ui/`、`wecook/tests/` | UI 场景和显示逻辑、规则与流程测试。 |
| `wecook/assets/` | 655 个 GLB 通过 Git LFS 管理，含 558 个厨房模型、88 个地图模型及 9 个原创模型。 |
| `deps/netlink/`、`scripts/` | NetLink 源码子模块和插件同步脚本。 |
| `docs/` | 关卡指南、架构、素材资料与模型验收记录。 |
| `build/` | 本地构建输出和游戏预览，由 Git 忽略。 |

## 素材资料

[清洁工位建模脚本](../scripts/build_cleanup.py)生成独立的脚踏垃圾桶 WC_PEDAL_BIN 和双格洗碗台 WC_WASH_STATION，替换关卡中的柜台加 K_BIN、小水槽加盘架组合。原始 K_BIN 和 K_SINK 仍保留在素材库。详见[生成与接入](assets/README.md#清洁工位)。

选关卡片直接渲染当前厨房，静态对照图存放在 `build/previews/`。界面图标、字体与许可、主题和翻译集中在 [assets/ui](../wecook/assets/ui/)。菜品图标在原有 SVG 上增加盘沿纹饰和配料细节。出餐铃音为项目合成的 [service_bell.wav](../wecook/assets/audio/service_bell.wav)。

[食材工位](../wecook/kitchen/components/stock/)复用原有食材箱和食材 GLB。[工位装饰](../wecook/kitchen/world/station_trim.gd)用 Godot 几何体为原有柜台增加铃铛、传送带和食材陈列，原模型与素材编号保持不变。

[选关地形细节](assets/README.md#选关地形细节)记录 Blender 组合件 WC_MAP_DETAILS 的来源和重建步骤。[原创地标脚本](../scripts/map_landmarks.py)补充钟楼、店铺、灯塔、树木、街道设施和餐车配件。五区分别布景，替换了重复的七处摆位、简易路面、停车坪和桥板。地形仍按六角网格计算，道具按占地大小留出行车空间。

[原创角色和食材](assets/README.md#wecook-原创模型)记录两名厨师与四态红椒的 Blender 源码、材质导出与验收方法。

| 内容 | 入口 |
| --- | --- |
| 选关模型与布局资料 | [地图资料](assets/map/docs/README.md) |
| HUD 样稿接入 | [局内界面](assets/hud/README.md) |
| 139 关主题与菜品参考 | [关卡素材映射](../wecook/assets/scenes/themes/reference.json) |
| 食材数据与资源定义 | [主清单](assets/food/data/meta/catalog.json) |
| 655 个 GLB 的分类、来源、版本及原创模型生成方法 | [GLB 素材概览](assets/README.md) |
| 食材四态和成品菜逐件说明 | [食材与成品菜](assets/food.md) |
| 厨具、机关、场景、家具和半成品逐件说明 | [厨具与场景模型](assets/kitchen-and-scenes.md) |

本地验收记录存放在 `docs/model_review/`，13 个 Blender 源文件存放在 `docs/assets/food/source/blend/`。这两处沿用本地备份的 Git 忽略规则，克隆后无需这些文件即可运行游戏。
