# 结构化清单

UTF-8 CSV，可用 Excel、LibreOffice、Python 或数据库读取。区分**当前源码**与**历史参考**，避免把素材库存当作已实装菜谱。

## 现行源码（WeCook 0.4.9 / 协议27）

| 清单 | 内容 | 来源 |
|---|---|---|
| [wecook_items.csv](wecook_items.csv) | 285个Item（含167个显示路径、47个RAW列表条目、切/洗/熟结果）；并非285种基础食材 | KitchenState / KitchenItemView |
| [wecook_recipes.csv](wecook_recipes.csv) | 46种实际关卡菜谱，167次关卡配置；最后一列为关卡:菜谱下标:基础分 | 44个关卡资源 |
| [wecook_levels.csv](wecook_levels.csv) | 44关规则快照；出单时间及下标、基础分数为单人配置，双人按难度资源 | LevelCatalog / KitchenLevel |
| [wecook_station_kinds.csv](wecook_station_kinds.csv) | 27种实际站点类型 | KitchenState.Kind |

当前数值的唯一真源为 `wecook/kitchen/rules/`、`wecook/levels/`、`wecook/kitchen/world/kitchen_item_view.gd`；本CSV是2026-12-27已提交1f9e4ea的实际Godot资源快照，不应用于反向生成游戏规则。饮料资产尚未接入规则，不在实际46种菜谱内。

- [地图模型88件](wecook_map_models.csv)：实际GLB字节和三角面及Godot导入AABB，旧设计占格/贴地/接点字段单独标记，不是当前碰撞规则。

## 历史参考（非代码真源）

- [69项基础食材](reference_ingredients.csv)、[173个上游成品模型](reference_dishes.csv)、[26个上游厨具及容器](reference_equipment.csv)：包含旧资产ID、名称、分类与尺寸等，模型当前路径和几何已陆续变化。
- [144种参考食谱变体](reference_recipes.csv)：含34道本体菜的额外加工步骤和建议ID，原资料置信度备注保留。
- [本体44关参考](reference_base_levels.csv)、[DLC 95条参考](reference_dlc_levels.csv)、[12类加工工序与厨具](reference_processes.csv)：旧游戏资料，不代表WeCook关卡设计。现额外包含旧主题、菜品资产ID的映射；[35个主题旧参考](reference_theme_assets.csv)独立列表。
- 旧组件metadata、catalog和演示工程已移出当前主仓，可查 [Git历史](https://github.com/breztop/wecook/tree/cf023f6a40567fbbcd0a87ed5f4d024c08e96b38/docs/assets/food)，不在当前仓库重复维护。
