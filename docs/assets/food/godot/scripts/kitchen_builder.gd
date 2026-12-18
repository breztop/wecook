extends RefCounted
class_name KitchenBuilder
## 按 first_kitchen.json 摆场：地砖、矮墙、台面、站位。
##
## 所有尺寸和站位都来自 meta，不在这里写死坐标 —— Demo 想换布局只改 json。
## 站位节点统一落在台面上表面（y = room.counterTop），旋转只作用在道具上，
## 台面本身保持格子对齐。

const CELL := 0.6
const WALL_DEPTH_HALF := 0.2925

static var _models := {}
## 本次装配真实调用过的模型名词。--check 按它验，不靠配置猜。
static var seen := {}


# ---------------------------------------------------------------- 资源
## 模型名词 → 路径。统一走 KitModels，本文件不出现目录字面量。
static func model_path(cid: String) -> String:
	return KitModels.path_of(cid)


static func model(cid: String) -> PackedScene:
	if _models.has(cid):
		return _models[cid]
	if not KitModels.has(cid):
		push_error("模型未就位：%s（KitModels.dir() = %s）" % [cid, KitModels.dir()])
		_models[cid] = null
		return null
	var ps := load(KitModels.path_of(cid)) as PackedScene
	_models[cid] = ps
	return ps


static func spawn(cid: String, parent: Node3D, pos := Vector3.ZERO,
		rot_y := 0.0) -> Node3D:
	seen[cid] = true
	var ps := model(cid)
	if ps == null or parent == null:
		return null
	var n := ps.instantiate() as Node3D
	n.name = cid
	parent.add_child(n)
	n.position = pos
	n.rotation.y = deg_to_rad(rot_y)
	return n


# ---------------------------------------------------------------- 坐标
static func cell_to_world(gx: int, gy: int, grid: Array) -> Vector3:
	var cx := (float(grid[0]) - 1.0) * 0.5
	var cz := (float(grid[1]) - 1.0) * 0.5
	return Vector3((gx - cx) * CELL, 0.0, (gy - cz) * CELL)


static func room_bounds(grid: Array) -> Rect2:
	var w := float(int(grid[0])) * CELL
	var d := float(int(grid[1])) * CELL
	return Rect2(-w * 0.5, -d * 0.5, w, d)


# ---------------------------------------------------------------- 房间
static func build_room(root: Node3D, room: Dictionary) -> Node3D:
	var grid: Array = room['grid']
	var cols := int(grid[0])
	var rows := int(grid[1])
	var node := Node3D.new()
	node.name = "Room"
	root.add_child(node)

	var floors := Node3D.new()
	floors.name = "Floors"
	node.add_child(floors)
	var tiles: Array = room['floor']
	for gy in rows:
		for gx in cols:
			var cid: String = tiles[(gx + gy) % tiles.size()]
			spawn(cid, floors, cell_to_world(gx, gy, grid))

	var walls := Node3D.new()
	walls.name = "Walls"
	node.add_child(walls)
	var r := room_bounds(grid)
	var back: String = room.get('wall', room['wallLow'])
	var low: String = room.get('wallLow', room['wall'])
	for gx in cols:
		var p := cell_to_world(gx, 0, grid)
		spawn(back, walls, Vector3(p.x, 0.0, r.position.y - WALL_DEPTH_HALF), 180)
	for gy in rows:
		var p := cell_to_world(0, gy, grid)
		spawn(low, walls,
			Vector3(r.position.x - WALL_DEPTH_HALF, 0.0, p.z), 90)
		spawn(low, walls,
			Vector3(r.position.x + r.size.x + WALL_DEPTH_HALF, 0.0, p.z), -90)
	return node


# ---------------------------------------------------------------- 标签
static func make_label(text: String, node_name := "Label") -> Label3D:
	var l := Label3D.new()
	l.name = node_name
	l.text = text
	l.font_size = 28
	l.pixel_size = 0.0030
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 10
	l.outline_modulate = Color(0, 0, 0, 0.55)
	l.modulate = Color(1, 1, 1, 0.95)
	l.render_priority = 2
	return l


# ---------------------------------------------------------------- 站位
static func build_stations(root: Node3D, data: Dictionary) -> Dictionary:
	var grid: Array = data['room']['grid']
	var top_y: float = data['room']['counterTop']
	var counters := Node3D.new()
	counters.name = "Counters"
	root.add_child(counters)
	var stations := Node3D.new()
	stations.name = "Stations"
	root.add_child(stations)

	var pitch: float = data['plate']['pitch']
	var idx := {}
	for s in data['stations']:
		var p := cell_to_world(s['gx'], s['gy'], grid)
		spawn(data['room']['counter'], counters, p)
		var top := Vector3(p.x, top_y, p.z)
		var kind: String = s['kind']
		if kind == 'plate_stack':
			idx[s['id']] = _plate_stack(s, top, pitch, stations)
		elif kind == 'container':
			idx[s['id']] = _container(s, top, stations)
		elif kind == 'crate':
			idx[s['id']] = _crate(s, top, stations)
		else:
			idx[s['id']] = _holder(s, top, stations)
	return idx


static func _plate_stack(s: Dictionary, top: Vector3, pitch: float,
		parent: Node3D) -> PlateStack:
	var ps := PlateStack.new()
	ps.name = s['id']
	ps.plate_scene = model(s['plate'])
	ps.dirty_plate_scene = model(s['plate'])
	ps.dirty = bool(s.get('dirty', false))
	ps.capacity = int(s['capacity'])
	ps.start_count = int(s['count'])
	ps.pitch = pitch
	ps.show_label = true
	ps.label_prefix = str(s.get('label', ''))
	ps.position = top
	var l := make_label(ps.label_text(), "CountLabel")
	l.position = Vector3(0.0, 0.30, 0.0)
	ps.add_child(l)          # 先挂标签再进树，_ready 才拿得到
	parent.add_child(ps)
	return ps


static func _container(s: Dictionary, top: Vector3, parent: Node3D) -> Node3D:
	var st := Node3D.new()
	st.name = s['id']
	st.position = top
	st.rotation.y = deg_to_rad(float(s.get('rot', 0)))
	parent.add_child(st)

	var body := spawn(s['asset'], st)
	var lid := body.find_child("%s_lid" % s['asset'], true, false) as Node3D
	if lid != null:
		st.set_meta('lid', lid)
		st.set_meta('lid_open', false)
		st.set_meta('lid_theta', 0.0)
	var sock := find_socket(body, s['asset'])
	if sock != null:
		var states: Array = s['states']
		var cur := spawn(states[int(s.get('shown', 0))], sock)
		st.set_meta('content', cur)
	st.set_meta('kind', 'container')
	st.set_meta('states', s['states'])
	st.set_meta('state_i', int(s.get('shown', 0)))
	st.set_meta('socket', sock)
	st.set_meta('asset', s['asset'])
	st.set_meta('label', str(s.get('label', '')))

	var l := make_label(str(s.get('label', '')))
	l.position = Vector3(0.0, 0.62, 0.0)
	st.add_child(l)
	return st


## 容器上的内容物挂点：GLB 里是个空节点，名字就是 meta 里的 socket
static func find_socket(body: Node3D, asset: String) -> Node3D:
	if body == null:
		return null
	var n := body.find_child("%s_content" % asset, true, false) as Node3D
	if n == null:
		n = body.find_child("content", true, false) as Node3D
	return n


static func _crate(s: Dictionary, top: Vector3, parent: Node3D) -> Node3D:
	var st := Node3D.new()
	st.name = s['id']
	st.position = top
	parent.add_child(st)

	var body := spawn(s['asset'], st)
	var liner := spawn(s['liner'], st, Vector3(0.0, 0.030, 0.0))
	var lid := body.find_child("%s_lid" % s['asset'], true, false) as Node3D
	var contents := body.find_child("%s_contents" % s['asset'], true, false) as Node3D

	var stock: Array = s.get('stock', [])
	var spots := [Vector3(-0.095, 0.0, -0.085), Vector3(0.005, 0.0, -0.100),
		Vector3(0.100, 0.0, -0.060), Vector3(-0.010, 0.0, 0.045)]
	for i in stock.size():
		var pos: Vector3 = spots[i % spots.size()]
		pos.y = 0.030
		spawn(stock[i], st, pos, float(i) * 47.0)

	st.set_meta('kind', 'crate')
	st.set_meta('asset', s['asset'])
	st.set_meta('body', body)
	st.set_meta('liner', liner)
	st.set_meta('lid', lid)
	st.set_meta('contents', contents)
	st.set_meta('stock', stock)
	st.set_meta('lid_open', false)
	st.set_meta('lid_theta', 0.0)
	st.set_meta('label', str(s.get('label', '')))

	var l := make_label(str(s.get('label', '')))
	l.position = Vector3(0.0, 0.46, 0.0)
	st.add_child(l)
	return st


static func _holder(s: Dictionary, top: Vector3, parent: Node3D) -> Node3D:
	var st := Node3D.new()
	st.name = s['id']
	st.position = top
	parent.add_child(st)

	var items: Array = s.get('items', [])
	var cur: Node3D = null
	if items.size() > 0:
		cur = spawn(items[0], st)
	st.set_meta('kind', 'holder')
	st.set_meta('items', items)
	st.set_meta('item_i', 0)
	st.set_meta('item', cur)
	st.set_meta('accepts', str(s.get('accepts', '')))
	st.set_meta('label', str(s.get('label', '')))

	var l := make_label(str(s.get('label', '')))
	l.position = Vector3(0.0, 0.42, 0.0)
	st.add_child(l)
	return st
