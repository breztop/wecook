extends Resource
class_name KitCookware
## 厨具 / 工作站：能接哪道工序、能装几件、占几格。
##
## 数据源 dist/food/meta/catalog.json（kind = cookware，26 件），
## 由 gen_res.py 生成 resources/cookware/*.tres。
## 加一件厨具 = 加一个资源，不改引擎代码。

@export var id: String = ""
@export var cn: String = ""
@export var en: String = ""
## station 工作站 / container 容器 / plate 盘组 / tool 手持 / dispenser 取料 / belt 传送
@export var role: String = ""
## 占地格数，**小数格**（0.5、1.83 …）。格点协议只对整数格的模块有效，厨具不受它约束。
@export var cells: Vector2 = Vector2.ONE
## 实际尺寸（米）
@export var size: Vector3 = Vector3.ZERO
## 能同时装几件（盘堆 6，锅 4，单件位 1）
@export var capacity: int = 1
## 接受哪些工序（KitProcess.id），空 = 纯承放
@export var accepts: PackedStringArray = PackedStringArray()


func can_do(process_id: String) -> bool:
	return accepts.has(process_id)


## 厨具模型名词（= id）。不存路径。
func model_name() -> String:
	return id


func model() -> PackedScene:
	return KitModels.load_scene(id)


func has_model() -> bool:
	return KitModels.has(id)


func is_multi_cell() -> bool:
	return cells.x != float(int(cells.x)) or cells.y != float(int(cells.y))
