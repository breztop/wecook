extends Resource
class_name KitTheme
## 关卡主题：一块 5×5 的整块场景，带 floor / backdrop / props / sign 四个节点。
##
## 数据源 dist/food/meta/components.json（kind = theme，21 件）。
## 主题是**整块场景**，比布局还大 —— 不往布局里摆，只按关卡引用。
## 换主题不动几何：材质槽由 GLB 自带，见 MOD_KIT.md。

@export var id: String = ""
@export var cn: String = ""
@export var en: String = ""
## 归属世界，例如 "World 1"
@export var world: String = ""
## 占地格数（约 5×5，小数格）
@export var cells: Vector2 = Vector2.ONE
## 整块场景的最高点（背景板顶，米）。**不是台面高**，台面高看 floor_z 与组件包围盒
@export var scene_height: float = 0.0
## 地面高度（米），主题模型的落位面
@export var floor_z: float = 0.0
@export var materials: PackedStringArray = PackedStringArray()


func node_name(part: String) -> String:
	return "%s_%s" % [id, part]


## 整块主题模型名词（= id）。5×5 场景，含地面/背景/道具/招牌四个子节点。
func model_name() -> String:
	return id


func model() -> PackedScene:
	return KitModels.load_scene(id)


func has_model() -> bool:
	return KitModels.has(id)
