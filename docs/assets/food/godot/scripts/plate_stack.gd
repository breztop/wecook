extends Node3D
class_name PlateStack
## 盘堆：固定容量、按 pitch 落位、只显示前 count 只。
##
## 设计口径：
## - 盘堆不新做网格，全部实例化 K_PLATE / K_PLATE_DIRTY；
## - 盘高 0.035、盘心台面 0.017，pitch 取 0.022 —— 盘沿刚好咬住下一只盘的
##   外裙，看起来是「摞」；pitch 给到 0.035 就会变成一根盘子柱；
## - 第 i 只盘的本地 y = i * pitch，顶盘 = (count-1) * pitch；
## - take() 取走顶盘并隐藏，put() 把盘放回第 count 层；
## - 数量标签同步显示 count / capacity。

signal count_changed(count: int, capacity: int)
signal plate_taken(plate: Node3D, count: int)
signal plate_put(plate: Node3D, count: int)

@export var plate_scene: PackedScene
@export var dirty_plate_scene: PackedScene
@export_range(1, 12, 1) var capacity: int = 6
@export var pitch: float = 0.022
@export var start_count: int = 6
@export var dirty: bool = false
@export var show_label: bool = true
@export var label_prefix: String = ""

var count: int = 0

var _plates: Array[Node3D] = []
var _label: Label3D


func _ready() -> void:
	_label = get_node_or_null("CountLabel") as Label3D
	_rebuild()


func _scene() -> PackedScene:
	if dirty and dirty_plate_scene != null:
		return dirty_plate_scene
	return plate_scene


func _rebuild() -> void:
	for p in _plates:
		if is_instance_valid(p):
			p.queue_free()
	_plates.clear()
	var ps := _scene()
	if ps == null:
		push_error("PlateStack %s: plate_scene 未指定" % name)
		return
	for i in capacity:
		var p := ps.instantiate() as Node3D
		p.name = "%s_%02d" % [name, i]
		add_child(p)
		p.position = Vector3(0.0, i * pitch, 0.0)
		p.visible = i < start_count
		_plates.append(p)
	count = clampi(start_count, 0, capacity)
	_sync()


func _sync() -> void:
	for i in _plates.size():
		var p := _plates[i]
		if not is_instance_valid(p):
			continue
		p.visible = i < count
		p.position = Vector3(0.0, i * pitch, 0.0)
	if _label != null:
		_label.visible = show_label
		_label.text = label_text()
	count_changed.emit(count, capacity)


func label_text() -> String:
	var s := "%d / %d" % [count, capacity]
	if count == 0:
		s = "空 " + s
	elif count == 1:
		s = "1 只 " + s
	if label_prefix == "":
		return s
	return "%s\n%s" % [label_prefix, s]


func set_count(n: int) -> void:
	count = clampi(n, 0, capacity)
	_sync()


func take() -> Node3D:
	if count <= 0:
		return null
	var p := _plates[count - 1]
	count -= 1
	_sync()
	plate_taken.emit(p, count)
	return p


func put(plate: Node3D) -> bool:
	if plate == null or count >= capacity:
		return false
	if plate.get_parent() != null:
		plate.get_parent().remove_child(plate)
	var slot := _plates[count]
	if is_instance_valid(slot) and slot != plate:
		slot.queue_free()
	_plates[count] = plate
	add_child(plate)
	plate.position = Vector3(0.0, count * pitch, 0.0)
	plate.rotation = Vector3.ZERO
	plate.visible = true
	count += 1
	_sync()
	plate_put.emit(plate, count)
	return true


func top_position() -> Vector3:
	if count <= 0:
		return global_position
	return _plates[count - 1].global_position


func top_plate() -> Node3D:
	if count <= 0:
		return null
	return _plates[count - 1]
