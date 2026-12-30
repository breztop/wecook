# WeCook 素材入口

工程原始资产保存在 `wecook/assets/`，GLB 用 Git LFS，TSCN 组合与Shader可独立编辑。2026-12-27 1f9e4ea的仓库共有762个GLB；它们包含未使用的备用资产，不能按资产数量推断游戏菜谱。

## 素材查询

| 类别 | GLB数 | 目录 |
|---|---:|---|
| 食材状态 | 283 | ingredients/ |
| 菜品及部件 | 235 | dishes/ |
| 厨具 | 48 | equipment/ |
| 半成品/锅内 | 9 | food/ |
| 家具 | 16 | furniture/ |
| 关卡场景 | 21 | scenes/ |
| 拼装模块 | 18 | modules/ |
| 选关模型 | 88 | map/ |
| 原创通用 | 8 | original/ |
| 饮料库 | 36 | cafe/ |

按旧ID可查 [models.json](../../wecook/assets/models.json)；实际运行显示以 [KitchenItemView](../../wecook/kitchen/world/kitchen_item_view.gd) 为准。 [食材、菜品、厨具CSV](../data/README.md)、[旧素材示例归档（Git历史）](https://github.com/breztop/wecook/tree/cf023f6a40567fbbcd0a87ed5f4d024c08e96b38/docs/assets/food)、[装饰资源索引](../data/wecook_map_models.csv) 作为查询入口。旧上游数量、尺寸和面数不是当前所有模型的真实值。

旧素材包的组件记录、catalog、旧食谱索引、独立演示工程和299个TRES已从当前仓库删除。模型检查只读取现行 `wecook/assets/models.json` 并验证实际文件；不依赖旧统计。需要原始历史来源时从Git历史读取。

## 海鲜与饮料

海鲜V3（3a44128）统一活/净龙虾、切/熟螃蟹几何，装盘加明确盘沿及装饰，保留切块。纯美术引用，不改食谱。

饮料V4（1f9e4ea）在 `assets/cafe/` 提供21款成品、6台设备、加工状态和4套门店组件，114运行资源合计6.33MB（36GLB、71TSCN、Shader等）。复用杯型、液体、配料；尚未注册正式玩法、食谱、工位或关卡。设备优化保持零件与锚点，部分纯色模型删除未用UV并精确去重。原始编辑源与旧版本保留于独立美术备份，不加入运行工程。

## 装饰复用

**唯一装饰索引：[wecook_map_models.csv](../data/wecook_map_models.csv)**（372个实际GLB/TSCN；地图旧ID可按文件名检索）。按中文名称、分类筛选；不要遍历整个模型目录或打开完整大场景。示例：`rg '浮标|共享/海岸|桌面' docs/data/wecook_map_models.csv`。索引字段解释见[data/README.md](../data/README.md#装饰资源索引)，[装饰引用视图](../data/wecook_decoration_references.csv) 可追踪显式使用路径及静态世界编号；旧选关说明见[历史入口](map/docs/README.md)。

- 优先使用共享的建筑、海岸、沙漠、空中、桌面组件；共享环境库 `assets/shared/environment/` 内的水面动景（船、浮标、鱼群、莲叶、芦苇）、植被（低模芦苇和漂木）、街道花槽可直接实例化；关卡目录的城墙和其他独立视觉TSCN也可实例化，不复制节点或网格。水、粒子、运动父节点及运行时脚本保持独立。14关威尼斯城市组合有既有合批；不可将内部动态景物直接并入静态批次。
- 桌面阻挡使用 `assets/shared/table_decor/occupied_counter.tscn` 或两个装饰桌变体（有碰撞、`food_blocker`、无ItemAnchor、非工位）。独立 `*_prop.tscn` 为纯视觉摆件，不提供碰撞和放置规则。
- `assets/shared/visual_primitives/`、海岸材质与网格TRES是共享依赖，不作为独立装饰场景索引；地板和礁石参数化组件可复用，禁止引用已迁出的旧场景。
- 共享家具 `assets/shared/furniture/` 可容纳跨模式设备外观。清扫车视觉体仅一套Mesh/材质；小馆工位使用原有规则和状态灯，合作/对抗可使用 `cleaner_cart_decor.tscn` 的静态阻挡包装，不生成工位及真实清扫功能。
- 小馆专用家具和主题外观同样在索引内；布局与舞台仍由其独立场景及映射负责。参见下文“街角小馆”。

## 发行包

源工程保留未来可用的素材库，发行包按当前可达依赖筛选；尚未接入的饮料、食材、厨具、场景和家具不会占用玩家下载空间。接入正式TSCN/脚本引用后自动包含其依赖。对于动态路径或历史索引，使用完整资源回退。

## 模型维护

- 复杂模型使用GLB，重复部件、装饰和菜品组合优先TSCN；材质与液体/蒸汽Shader共用。修改模型必须保留动作枢轴、独立碰撞和物品挂点。
- 先检查现有资源，避免重复LFS；只提交最终运行文件和必要UID，不上传截图、Blender历史及缓存。
- [关卡模型和联机接入](../level_integration.md#模型和联机接入)；[模型验收记录](model_updates.md)；[HUD](hud/README.md)。

## Blender 离线制作

`scripts/blender_kit.py` 复用材质、旋转体、圆角块、曲线和刚体分组等建模基础。Blender生成器只向 `build/authoring/assets/` 写候选GLB，可通过环境变量 `WECOOK_ASSET_OUTPUT` 指定独立的临时目录；路径校验拒绝覆盖Godot项目及越界目标。

示例：`blender -b -t 4 --python-exit-code 1 -P scripts/build_sausage.py`。先检查候选文件的模型挂点、实际画面和大小，再明确替换正式GLB。不要把旧生成脚本当作当前资源的无损重建来源；优化后的TSCN组合、材质与Shader不一定由旧脚本生成。已淘汰的 `build_servings.py` 引用已经改为TSCN的旧GLB，其可复用圆角块函数已迁入工具库。

`build_bao_scenes.py` 和 `build_sounds.py` 同样仅生成候选资源；`build_bao_shop.py` 只输出街景候选至 `build/authoring/scenes/`（`WECOOK_SCENE_OUTPUT` 可改），不再覆盖第37关规则/布置。正式TSCN和GLB才是当前资源真源。

## 街角小馆

素材来源为同工作区 Corner Grill 0.3.0 的 plateup_kit_v1.3。原始包保留在原工程。[运行时映射表](../../wecook/modes/restaurant/world/visuals.gd) 按经营物件 ID 选择资源，并记录与餐厅格距相匹配的缩放。

- 原库 651 个 PU 模型，运行时映射 174 项。其中 86 项直接使用 WeCook 资源，4 项用现有面包、肉、芝士和餐盘组合为 TSCN，84 项保留专属 GLB。共 90 项免于引入原模型，约占 52%。
- 复用 Ember、Tide、接触阴影、字体、操作音效和市场环境声。餐厅专用资源还包含 3 张地面纹理。三四号厨师以色带区分，顾客继续由小馆生成。
- 新增模型、组合场景和纹理共 5,170,179 字节。复用映射另使 49 个库存资源进入导出依赖，共 3,335,722 字节。两项共约 8.51 MB。统计排除导入缓存。单文件或本次累计新增素材超过 10 MB 时先提交用途、替代方案、压缩与体积分析，确认后再引入。
