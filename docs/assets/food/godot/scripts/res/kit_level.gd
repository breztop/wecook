extends Resource
class_name KitLevel
## 关卡规则：这一关做什么（订单池、主题、新增菜），**不含布局**。
##
## 数据源 wecook/assets/scenes/themes/reference.json（44 关本体 + 95 关 DLC），由 gen_res.py 生成。
## 布局用 tscn 手搓，这里只留规则 —— 按你的要求，不放布局路径。

@export var id: String = ""
## 关卡号，例如 "1-3"；DLC 关号会重复，靠 id 的 dlc 前缀区分
@export var code: String = ""
## "世界1" 或 DLC 名
@export var world: String = ""
## base / dlc
@export var kind: String = ""
## DLC 名，本体为空
@export var dlc: String = ""
## 主题资源 id（KitTheme.id），不是路径
@export var theme_id: String = ""
## exact 该主题专属 / reuse 复用最接近的一套
@export var theme_match: String = ""
## 本关全部菜品（D_* 资产 id）
@export var dishes: PackedStringArray = PackedStringArray()
## 本关首次出现的菜名（原文，未解析成 id）
@export var new_text: String = ""
## 首次出现的菜品数量（本体关有，DLC 关无）
@export var new_count: int = 0
## 数值口径：菜品级 / 粗估
@export var precision: String = ""
@export var note: String = ""


func theme_path() -> String:
	return "res://resources/themes/%s.tres" % theme_id
