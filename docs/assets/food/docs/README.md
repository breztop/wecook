# 旧素材包数据契约与样例

这是早期资产生成包的参考资料，**不是正式 WeCook 关卡或食谱**。当前运行资源以根目录的 [素材索引](../../README.md) 和 [现行清单](../../../data/README.md) 为准。

| 数据 | 文件 |
|---|---|
| 每件模型、节点、尺寸和挂点 | [components.json](../data/meta/components.json) |
| 中英文名、分类、上游模型索引 | [catalog.json](../data/meta/catalog.json) |
| 三套样例厨房 | [layouts.json](../data/meta/layouts.json)、[first_kitchen.json](../data/meta/first_kitchen.json) |
| 食材、成品菜、厨具 CSV | [数据目录](../../../data/README.md) |
| 旧资源生成器及独立工程 | [gen_res.py](../src/gen_res.py)、[示例说明](../godot/README.md) |

上游坐标契约：glTF Y-up；原点底面中心；基础组件格距0.60m、台面0.39m、食材落点0.425m。**游戏内关卡网格和实际交互以关卡自有参数为准，不直接套用旧素材比例。**
四态 RAW/CUT/COOK/BURN 是模型命名约定，不代表每种食材都支持四态。厨具/机关的旋转或移动以实际节点与当前 metadata 为准。保留锅具 contentSocket、备料箱 contents、容器与内容物独立节点。旋转以静止姿势为零。
历史交付说明、模型制作边界、逐件表、验收数及源工程的旧路径已停止在现行文档重复维护；可从 [原索引](https://github.com/breztop/wecook/blob/1f9e4ea9e9c331f163037257dcc798b7883b73f6/docs/assets/food/docs/INDEX.md)、[原契约](https://github.com/breztop/wecook/blob/1f9e4ea9e9c331f163037257dcc798b7883b73f6/docs/assets/food/docs/README.md)、[原构建记录](https://github.com/breztop/wecook/blob/1f9e4ea9e9c331f163037257dcc798b7883b73f6/docs/assets/food/docs/WORKLOG.md) 访问全量历史。
