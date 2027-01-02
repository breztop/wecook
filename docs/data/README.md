# 结构化清单

UTF-8 CSV，可用 Excel、LibreOffice、Python 或数据库读取。区分**当前源码**与**历史参考**，避免把素材库存当作已实装菜谱。

## 最新世界关卡索引

[wecook_world_levels.csv](wecook_world_levels.csv) 从当前 WorldOrder/Catalog/KitchenLevel 实际导出，按地图显示编号提供48关的稳定ID、场景和规则路径、时间、最低订单、盘数、菜名、教学标记以及单人基础/双人实际一至三星分数阈值（以分号分隔）。更新命令：

`godot --headless --path wecook --script tools/export_world_index.gd -- "$(pwd)/docs/data/wecook_world_levels.csv"`

[wecook_other_mode_levels.csv](wecook_other_mode_levels.csv) 从 TutorialCourse、District 与 ArenaCatalog 实际入口导出街角小馆12个教学营业关及双人对抗10个赛场（逐日客数、双人和单人独立到店间隔、基础耐心、菜单、竞技可选时长、房间模式ID、本地场景、竞技出单间隔及耐心；总部、自由练习、市中心经营不计入教学关；显示关号和稳定district_stop独立）。竞技规则路径为实际源规则资源，通用比赛计时/订单生成另见 `res://modes/versus/versus_match.gd`。生成方法：

`godot --headless --path wecook --script tools/export_mode_index.gd -- "$(pwd)/docs/data/wecook_other_mode_levels.csv"`

## 源码清单旧快照（2026-12-27；当时0.4.9 / 协议27）

| 清单 | 内容 | 来源 |
|---|---|---|
| [wecook_items.csv](wecook_items.csv) | 285个Item（含167个显示路径、47个RAW列表条目、切/洗/熟结果）；并非285种基础食材 | KitchenState / KitchenItemView |
| [wecook_recipes.csv](wecook_recipes.csv) | 46种实际关卡菜谱，167次关卡配置；最后一列为关卡:菜谱下标:基础分 | 44个关卡资源 |
| [wecook_levels.csv](wecook_levels.csv) | 44关规则快照；出单时间及下标、基础分数为单人配置，双人按难度资源 | LevelCatalog / KitchenLevel |
| [wecook_station_kinds.csv](wecook_station_kinds.csv) | 27种实际站点类型 | KitchenState.Kind |

当前数值的唯一真源为 `wecook/kitchen/rules/`、`wecook/levels/`、`wecook/kitchen/world/kitchen_item_view.gd`；上述四张清单为2026-12-27的旧源码快照，此后未重新统计这些数值，不应用于反向生成游戏规则。饮料资产当时未接入规则。

## 装饰资源索引

[wecook_map_models.csv](wecook_map_models.csv)：唯一可检索的装饰/场景组件清单（截至0.9.80路径已核验；各资源默认尺寸为对应批次实测，非本轮全量重测），372个资源（198 GLB、174 TSCN；含原88个选关GLB）。先按分类/名称/路径筛选；不要把整张CSV作为每次AI任务的上下文。食材、厨具、运行时规则仍见上表及源码。

- `Godot资源路径`：真实可加载的 `res://` 路径；不是新ID或新接口。选关资产用文件名匹配 models.json 原ID。
- `状态`：静态外观、参数化生成、父级/时钟/自运行/材质动态，或带碰撞/机制的组件。静态外观不自动成为工位；父场景仍可移动它。
- `源文件字节`：单文件实际字节（不含LFS指针/导入缓存，TSCN不累计所引用依赖）。
- `默认视觉XYZ(m)`、`默认底Y(m)`、`初始三角面实例数`：Godot 4.8 原始场景实例递归合并Mesh AABB和三角面，未入树运行脚本，计入初始根变换及重复网格实例；不是碰撞、占格、动态范围或相机实际提交量。364条有视觉尺寸，8条运行时生成、MultiMesh或机制项留空，不能猜测。朝向只记录确认的结构（例如包子铺招牌在局部+Z），实际布局再检查入口、地板高度及旋转。
- 维护：新增/替换装饰时更新同一条索引，按实际资源复核字节、默认视觉尺寸、运动依赖，不复制旧文档。小馆后续新增专属外观也追加到本表；正式经营物件与舞台以运行时代码为准。

[wecook_decoration_references.csv](wecook_decoration_references.csv) 是从同一装饰索引派生的**源码引用视图**，非第二份素材清单。直接引用统计生产场景/脚本中显式完整资源路径；世界编号列由当前关卡场景递归展开静态TSCN/TRES引用所得，不把共享脚本所有候选装饰算到每一关。动态路径、二进制资源内部引用及基于ID动态生成的对象不保证被覆盖；0条直接引用不等于无用，不应据此删除。生成及检查：

`python3 scripts/index_decoration_refs.py` / `python3 scripts/index_decoration_refs.py --check`

## 历史参考（非代码真源）

- [69项基础食材](reference_ingredients.csv)、[173个上游成品模型](reference_dishes.csv)、[26个上游厨具及容器](reference_equipment.csv)：包含旧资产ID、名称、分类与尺寸等，模型当前路径和几何已陆续变化。
- [144种参考食谱变体](reference_recipes.csv)：含34道本体菜的额外加工步骤和建议ID，原资料置信度备注保留。
- [本体44关参考](reference_base_levels.csv)、[DLC 95条参考](reference_dlc_levels.csv)、[12类加工工序与厨具](reference_processes.csv)：旧游戏资料，不代表WeCook关卡设计。现额外包含旧主题、菜品资产ID的映射；[35个主题旧参考](reference_theme_assets.csv)独立列表。
- 旧组件metadata、catalog和演示工程已移出当前主仓，可查 [Git历史](https://github.com/breztop/wecook/tree/cf023f6a40567fbbcd0a87ed5f4d024c08e96b38/docs/assets/food)，不在当前仓库重复维护。
