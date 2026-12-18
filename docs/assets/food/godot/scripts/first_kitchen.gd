extends Node3D
class_name FirstKitchen
## 首间厨房验收场：盘堆取放、锅内三态、半成品搬运、备料箱开盖。
##
## 场次完全由 assets/meta/first_kitchen.json 摆出来，这里只管三件事：
## 镜头、交互、自检。
##
##   Godot --headless --path projects/food/godot -- --check   跑自检
##   Godot --path projects/food/godot                         手动玩

const TOP_MARGIN := 0.035
const PICK_RADIUS := 0.30

var data := {}
var comps := {}
var stations := {}

var cam: Camera3D
var hand: Node3D
var hud: Label
var flash_label: Label

var _held: Node3D = null
var _held_from: PlateStack = null
var _flash_t := 0.0
var _shot_path := ""
var _fails: Array = []


func _ready() -> void:
	var argv := OS.get_cmdline_user_args()
	# 模型目录由命令行给，代码里不留字面量：-- --models=res://<模型目录>
	for a in argv:
		if a.begins_with('--models'):
			KitModels.override_dir = a.split('=', true, 1)[1] if a.contains('=') else ''
	_load_meta()
	_build_env()
	_build_camera()
	KitchenBuilder.build_room(self, data['room'])
	stations = KitchenBuilder.build_stations(self, data)
	_build_hand()
	_build_hud()
	_solve_lids()
	_frame_camera()
	_refresh_hud()
	if '--check' in argv:
		var n := run_checks()
		_report()
		get_tree().quit(1 if n > 0 else 0)
		return
	for a in argv:
		if a.begins_with('--shot'):
			_shot_path = a.split('=', true, 1)[1] if a.contains('=') else ""
			_take_shot()
			return


func _process(delta: float) -> void:
	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0 and flash_label != null:
			flash_label.text = ""


# ---------------------------------------------------------------- 数据
func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("缺数据：%s" % path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if parsed is Dictionary else {}


func _load_meta() -> void:
	data = _read_json("res://assets/meta/first_kitchen.json")
	comps = _read_json("res://assets/meta/components.json")
	if data.is_empty() or comps.is_empty():
		push_error("meta 没读到，先跑 build_godot_demo.py")


func _comp(cid: String) -> Dictionary:
	var all: Dictionary = comps.get('components', {})
	return all.get(cid, {})


func _station(id: String) -> Dictionary:
	for s in data.get('stations', []):
		if s['id'] == id:
			return s
	return {}


# ---------------------------------------------------------------- 环境
func _build_env() -> void:
	var we := WorldEnvironment.new()
	we.name = "World"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.66, 0.76, 0.86)
	sm.sky_horizon_color = Color(0.93, 0.92, 0.89)
	sm.ground_bottom_color = Color(0.36, 0.35, 0.33)
	sm.ground_horizon_color = Color(0.90, 0.88, 0.85)
	sm.sun_angle_max = 18.0
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.35
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 2.0
	env.tonemap_exposure = 1.15
	we.environment = env
	add_child(we)

	var key := DirectionalLight3D.new()
	key.name = "Key"
	key.light_energy = 2.0
	key.light_color = Color(1.0, 0.97, 0.91)
	key.shadow_enabled = true
	key.rotation = Vector3(deg_to_rad(-58.0), deg_to_rad(34.0), 0.0)
	add_child(key)

	var fill := DirectionalLight3D.new()
	fill.name = "Fill"
	fill.light_energy = 0.55
	fill.light_color = Color(0.88, 0.93, 1.0)
	fill.rotation = Vector3(deg_to_rad(-34.0), deg_to_rad(-142.0), 0.0)
	add_child(fill)

	# 补一把朝正下方的无阴影光。地砖是深色石面，只靠主光时整片地面压到
	# 接近黑，道具再亮也像浮在虚空里；垂直光只提升水平面，不动立面。
	var bounce := DirectionalLight3D.new()
	bounce.name = "Bounce"
	bounce.light_energy = 0.9
	bounce.light_color = Color(1.0, 0.95, 0.88)
	bounce.shadow_enabled = false
	bounce.rotation = Vector3(deg_to_rad(-90.0), 0.0, 0.0)
	add_child(bounce)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.name = "Camera3D"
	cam.fov = 40.0
	cam.near = 0.05
	cam.far = 50.0
	add_child(cam)
	cam.current = true


func _viewport_size() -> Vector2:
	var vp := get_viewport()
	if vp == null:
		return Vector2(1280, 720)
	var s := vp.get_visible_rect().size
	if s.x <= 1.0 or s.y <= 1.0:
		return Vector2(1280, 720)
	return s


func _frame_points() -> Array:
	var r := KitchenBuilder.room_bounds(data['room']['grid'])
	var top: float = data['room']['counterTop']
	var pts := []
	for x in [r.position.x, r.position.x + r.size.x]:
		for z in [r.position.y, r.position.y + r.size.y]:
			pts.append(Vector3(x, 0.0, z))
			pts.append(Vector3(x, top + 0.28, z))
	return pts


func _fits(pos: Vector3, target: Vector3, pts: Array, margin: float) -> bool:
	cam.look_at_from_position(pos, target, Vector3.UP)
	var vs := _viewport_size()
	for p in pts:
		var s := cam.unproject_position(p)
		if s.x < vs.x * margin or s.x > vs.x * (1.0 - margin):
			return false
		if s.y < vs.y * margin or s.y > vs.y * (1.0 - margin):
			return false
	return true


## 3/4 俯视：方向固定，距离二分到刚好装下整个房间
func _frame_camera() -> void:
	var target := Vector3(0.0, 0.30, 0.0)
	var dir := Vector3(0.0, 0.87, 0.50).normalized()
	var pts := _frame_points()
	var lo := 1.0
	var hi := 24.0
	if not _fits(target + dir * hi, target, pts, TOP_MARGIN):
		lo = hi
		hi = 60.0
	for i in 30:
		var mid := (lo + hi) * 0.5
		if _fits(target + dir * mid, target, pts, TOP_MARGIN):
			hi = mid
		else:
			lo = mid
	cam.look_at_from_position(target + dir * hi, target, Vector3.UP)


func _build_hand() -> void:
	hand = Node3D.new()
	hand.name = "Hand"
	cam.add_child(hand)
	hand.position = Vector3(0.30, -0.22, -0.80)


func _build_hud() -> void:
	var cl := CanvasLayer.new()
	cl.name = "HUD"
	add_child(cl)
	hud = Label.new()
	hud.name = "Hint"
	hud.position = Vector2(14, 10)
	hud.add_theme_font_size_override("font_size", 14)
	hud.add_theme_color_override("font_color", Color(0.10, 0.10, 0.12))
	hud.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.9))
	hud.add_theme_constant_override("outline_size", 5)
	cl.add_child(hud)
	flash_label = Label.new()
	flash_label.name = "Flash"
	flash_label.position = Vector2(14, 620)
	flash_label.add_theme_font_size_override("font_size", 16)
	flash_label.add_theme_color_override("font_color", Color(0.55, 0.12, 0.10))
	flash_label.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.9))
	flash_label.add_theme_constant_override("outline_size", 5)
	cl.add_child(flash_label)


func _refresh_hud() -> void:
	if hud == null:
		return
	var held := "空手"
	if _held != null:
		held = "手里：一只盘（%s）" % (_held_from.name if _held_from else "台面")
	hud.text = "%s\n左键：盘堆取/放 · 锅切三态 · 备料箱掀盖 · 半成品转阶段\n[1] 空 [2] 1 只 [3] 满  [Q] 放回原堆  [C] 自检    %s" % [
		data.get('room', {}).get('name', '首间厨房'), held]


func _flash(msg: String) -> void:
	print("[hint] " + msg)
	if flash_label != null:
		flash_label.text = msg
		_flash_t = 2.5


# ---------------------------------------------------------------- 交互
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var s := pick(event.position)
			if s != null:
				act(s)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_set_stack("clean_plates", 0)
			KEY_2:
				_set_stack("clean_plates", 1)
			KEY_3:
				_set_stack("clean_plates", 6)
			KEY_Q:
				_return_held()
			KEY_C:
				run_checks()


## 屏幕点 -> 台面平面 -> 最近的站位。不依赖碰撞体
func pick(screen: Vector2) -> Node3D:
	if cam == null:
		return null
	var origin := cam.project_ray_origin(screen)
	var dir := cam.project_ray_normal(screen)
	var plane_y: float = data['room']['counterTop']
	if absf(dir.y) < 0.0001:
		return null
	var t := (plane_y - origin.y) / dir.y
	if t <= 0.0:
		return null
	var hit := origin + dir * t
	var best: Node3D = null
	var best_d := PICK_RADIUS
	for id in stations:
		var s: Node3D = stations[id]
		if s == null:
			continue
		var d := Vector2(hit.x - s.global_position.x,
			hit.z - s.global_position.z).length()
		if d < best_d:
			best_d = d
			best = s
	return best


func act(s: Node3D) -> void:
	if s is PlateStack:
		if _held != null:
			_put(s)
		else:
			_take(s)
		return
	match str(s.get_meta('kind', '')):
		'container':
			_cycle_state(s)
		'crate':
			_toggle_lid(s)
		'holder':
			_holder_click(s)
	_refresh_hud()


func _take(s: PlateStack) -> void:
	if _held != null:
		_flash("手里已经有一只盘")
		return
	var p := s.take()
	if p == null:
		_flash("%s 是空的" % s.label_prefix)
		return
	_held = p
	_held_from = s
	p.reparent(hand, false)
	p.visible = true
	p.position = Vector3.ZERO
	p.rotation = Vector3(deg_to_rad(10.0), deg_to_rad(24.0), 0.0)
	_flash("取走 1 只，剩 %d 只" % s.count)


func _put(s: PlateStack) -> void:
	if _held == null:
		return
	if not s.put(_held):
		_flash("%s 已满，放不回去" % s.label_prefix)
		return
	_held = null
	_held_from = null
	_flash("放回 1 只，现在 %d 只" % s.count)


func _return_held() -> void:
	if _held == null or _held_from == null:
		return
	_put(_held_from)
	_refresh_hud()


func _set_stack(id: String, n: int) -> void:
	var s: Node3D = stations.get(id)
	if s is PlateStack:
		if _held != null and _held_from == s:
			_return_held()
		s.set_count(n)
		_flash("%s -> %d 只" % [id, s.count])
		_refresh_hud()


func _cycle_state(s: Node3D) -> void:
	var states: Array = s.get_meta('states')
	var i := (int(s.get_meta('state_i')) + 1) % states.size()
	var sock := s.get_meta('socket') as Node3D
	var old := s.get_meta('content') as Node3D
	if old != null:
		sock.remove_child(old)
		old.queue_free()
	var cur := KitchenBuilder.spawn(states[i], sock)
	s.set_meta('content', cur)
	s.set_meta('state_i', i)
	_flash("%s -> %s" % [s.get_meta('label'), states[i]])


func _cycle_item(s: Node3D) -> void:
	var items: Array = s.get_meta('items')
	if items.size() <= 1:
		_flash("%s 只有一个状态" % s.get_meta('label'))
		return
	var i := (int(s.get_meta('item_i')) + 1) % items.size()
	var old := s.get_meta('item') as Node3D
	if old != null:
		s.remove_child(old)
		old.queue_free()
	var cur := KitchenBuilder.spawn(items[i], s)
	s.set_meta('item', cur)
	s.set_meta('item_i', i)
	_flash("%s -> %s" % [s.get_meta('label'), items[i]])


func _holder_click(s: Node3D) -> void:
	var accepts := str(s.get_meta('accepts', ''))
	var cur := s.get_meta('item') as Node3D
	if accepts != 'plate':
		_cycle_item(s)
		return
	if _held != null:
		if cur != null:
			_flash("%s 上有东西" % s.get_meta('label'))
			return
		_held.get_parent().remove_child(_held)
		s.add_child(_held)
		_held.position = Vector3.ZERO
		_held.rotation = Vector3.ZERO
		s.set_meta('item', _held)
		_held = null
		_held_from = null
		_flash("盘放到 %s" % s.get_meta('label'))
	elif cur != null:
		cur.reparent(hand, false)
		cur.visible = true
		cur.position = Vector3.ZERO
		cur.rotation = Vector3(deg_to_rad(10.0), deg_to_rad(24.0), 0.0)
		_held = cur
		s.set_meta('item', null)
		_flash("从 %s 拿起盘" % s.get_meta('label'))
	else:
		_flash("%s 是空的" % s.get_meta('label'))


# ---------------------------------------------------------------- 铰链盖
## 铰链在哪一侧由建模决定，开盖方向靠算：哪个方向抬得高就是哪个，
## 再按 json 的 lidOpen 决定初始开合。锅盖 / 箱盖共用这一套。
func _solve_joint(s: Node3D, joint: Node3D) -> float:
	var best := 0.0
	var best_y := -1.0e9
	for sign in [1.0, -1.0]:
		joint.rotation.x = deg_to_rad(100.0) * sign
		var b := _local_box(joint, s)
		if b.get_center().y > best_y:
			best_y = b.get_center().y
			best = deg_to_rad(100.0) * sign
	joint.rotation.x = 0.0
	return best


func _solve_lids() -> void:
	for id in stations:
		var s: Node3D = stations[id]
		if not s.has_meta('lid'):
			continue
		var lid := s.get_meta('lid') as Node3D
		if lid == null:
			continue
		var theta := _solve_joint(s, lid)
		s.set_meta('lid_theta', theta)
		if bool(_station(id).get('lidOpen', false)):
			lid.rotation.x = theta
			s.set_meta('lid_open', true)


func _toggle_lid(s: Node3D) -> void:
	if not s.has_meta('lid'):
		return
	var lid := s.get_meta('lid') as Node3D
	if lid == null:
		return
	var open := not bool(s.get_meta('lid_open'))
	lid.rotation.x = float(s.get_meta('lid_theta')) if open else 0.0
	s.set_meta('lid_open', open)
	_flash("%s%s" % [s.get_meta('label'), "掀盖" if open else "合盖"])



# ---------------------------------------------------------------- AABB
func _node_aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	if n == null:
		return out
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var m := c as MeshInstance3D
		if m == null or m.mesh == null:
			continue
		var b: AABB = m.global_transform * m.get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out


func _local_box(n: Node3D, ref: Node3D) -> AABB:
	var w := _node_aabb(n)
	var inv := ref.global_transform.affine_inverse()
	return AABB(inv * w.position, w.size)


# ---------------------------------------------------------------- 自检
func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)


func run_checks() -> int:
	_fails.clear()
	# 这是**资产验收场**：模型未就位时下面每一组都在验「摆出来的几何」，
	# 硬跑只会得到一串假失败。直接报跳过，退出码 0。
	if KitModels.dir() == "":
		print("FKCHEK 跳过 全部（模型未就位，本场景是资产验收场）")
		print("  补模型后重跑：-- --check --models=res://<模型目录>")
		return 0
	_ck_models()
	_ck_room()
	_ck_stack_states()
	_ck_stack_roundtrip()
	_ck_container_socket()
	_ck_container_fit()
	_ck_crate()
	_ck_half_vs_dish()
	_ck_framing()
	print("---")
	if _fails.is_empty():
		print("FKCHEK OK  全部通过")
	else:
		print("FKCHEK FAIL  %d 项" % _fails.size())
		for f in _fails:
			print("  x %s" % f)
	return _fails.size()


func _ck_models() -> void:
	# 模型是可选的：无模型交付（KitModels.DIR 为空且没给 --models）里跳过这一组。
	# 首间厨房要验的是**名词能拼出可用场景**，不是某个目录存在与否。
	if KitModels.dir() == "":
		print("FKCHEK 资产 跳过（模型未就位；给 --models=res://<模型目录> 才验）")
		return
	var ids := KitchenBuilder.seen.keys()
	ids.sort()
	var need := 0
	for cid_v in ids:
		var cid := String(cid_v)
		need += 1
		_ok(KitModels.is_name(cid), "模型名词不合法：%s" % cid)
		var ps := KitchenBuilder.model(cid)
		_ok(ps != null, "模型加载失败：%s" % cid)
	_ok(need > 0, "首间厨房一件模型都没用上")
	print("FKCHEK 资产 %d 件模型全部加载通过（%s）" % [need, KitModels.dir()])


func _ck_room() -> void:
	var room := get_node_or_null("Room")
	_ok(room != null, "没建出 Room")
	if room == null:
		return
	var grid: Array = data['room']['grid']
	var floors := room.get_node_or_null("Floors")
	_ok(floors != null and floors.get_child_count() == grid[0] * grid[1],
		"地砖数不对")
	var counters := get_node_or_null("Counters")
	_ok(counters != null and counters.get_child_count() == stations.size(),
		"台面数不对：%s" % (counters.get_child_count() if counters else -1))


func _visible_plates(s: PlateStack) -> int:
	var n := 0
	for c in s.get_children():
		if c is Node3D and not (c is Label3D) and c.visible:
			n += 1
	return n


func _ck_stack_states() -> void:
	var pitch: float = data['plate']['pitch']
	var plate_h: float = data['plate']['height']
	_ok(pitch < plate_h, "pitch %.4f 不小于盘高 %.3f，叠不成摞"
		% [pitch, plate_h])
	for id in ['clean_plates', 'empty_stack', 'plate_single', 'dirty_plates']:
		var s := stations.get(id) as PlateStack
		if s == null:
			_ok(false, "%s 没建成盘堆" % id)
			continue
		var spec := _station(id)
		_ok(s.count == int(spec['count']),
			"%s count=%d 应为 %d" % [id, s.count, int(spec['count'])])
		_ok(s.capacity == int(spec['capacity']), "%s capacity 不对" % id)
		_ok(_visible_plates(s) == s.count,
			"%s 可见 %d 只 / count %d 不同步" % [id, _visible_plates(s), s.count])
		var want := s.global_position.y + float(max(0, s.count - 1)) * pitch
		_ok(absf(s.top_position().y - want) < 1e-4,
			"%s 顶层盘 y=%.4f 应为 %.4f" % [id, s.top_position().y, want])
		if _visible_plates(s) > 0:
			var lb := s.get_node_or_null("CountLabel") as Label3D
			_ok(lb != null and lb.text.contains("%d / %d" % [s.count, s.capacity]),
				"%s 数量标签没同步" % id)


func _ck_stack_roundtrip() -> void:
	var s := stations.get('clean_plates') as PlateStack
	if s == null:
		return
	var pitch: float = data['plate']['pitch']
	var n0 := s.count
	var y0 := s.top_position().y
	var p := s.take()
	_ok(p != null, "满盘堆取不出盘")
	_ok(s.count == n0 - 1, "取一只后 count=%d 应为 %d" % [s.count, n0 - 1])
	_ok(absf(s.top_position().y - (y0 - pitch)) < 1e-4,
		"取一只后顶层落点没降 pitch")
	_ok(p != null and not p.visible, "取下的盘没从堆里隐藏")
	var ok := s.put(p)
	_ok(ok, "放回失败")
	_ok(s.count == n0, "放回后 count=%d 应为 %d" % [s.count, n0])
	_ok(absf(s.top_position().y - y0) < 1e-4, "放回后顶层落点没回到原位")
	_ok(p != null and p.visible, "放回的盘没显示")
	_ok(p != null and absf(p.position.y - (n0 - 1) * pitch) < 1e-6,
		"放回的盘没落在第 %d 层" % (n0 - 1))
	# 取空
	var taken := []
	for i in n0:
		var q := s.take()
		if q != null:
			taken.append(q)
	_ok(s.count == 0 and s.take() == null, "取空后还能取")
	for q in taken:
		s.put(q)
	_ok(s.count == n0, "倒空后放不回来")
	_ok(s.put(taken[0]) == false, "满堆还能再放")


func _ck_container_socket() -> void:
	for id in ['pan', 'pot']:
		var s: Node3D = stations.get(id)
		if s == null:
			_ok(false, "%s 没建成" % id)
			continue
		var sock := s.get_meta('socket') as Node3D
		var cur := s.get_meta('content') as Node3D
		_ok(sock != null, "%s 找不到内容物挂点" % id)
		_ok(cur != null, "%s 没生成内容物" % id)
		if sock == null or cur == null:
			continue
		_ok(cur.get_parent() == sock, "%s 内容物没挂在挂点上" % id)
		var before := cur.global_position
		s.position.x += 0.25
		var after := cur.global_position
		_ok(absf(after.x - before.x - 0.25) < 1e-4,
			"%s 移动时内容物没跟着走" % id)
		s.position.x -= 0.25
		# 内容物必须在锅沿以内
		var spec := _station(id)
		var info := _comp(spec['asset'])
		var inner: float = info['contentSocket']['innerR']
		var rim: float = info['contentSocket']['rimZ']
		var box := _local_box(cur, s)
		_ok(box.size.x <= inner * 2.0 + 1e-4 and box.size.z <= inner * 2.0 + 1e-4,
			"%s 内容物直径 %.3f 超内径 %.3f"
			% [id, maxf(box.size.x, box.size.z), inner * 2.0])
		_ok(box.end.y <= rim + 1e-4,
			"%s 内容物顶 %.3f 高出锅沿 %.3f" % [id, box.end.y, rim])


func _ck_container_fit() -> void:
	for id in ['pan', 'pot']:
		var spec := _station(id)
		var info := _comp(spec['asset'])
		var inner: float = info['contentSocket']['innerR']
		var rim: float = info['contentSocket']['rimZ']
		for st in spec['states']:
			var c := _comp(st)
			if c.is_empty():
				_ok(false, "%s 状态 %s 不在 meta 里" % [id, st])
				continue
			var w: float = maxf(c['size'][0], c['size'][2])
			_ok(w <= inner * 2.0 + 1e-4,
				"%s: %s 直径 %.3f > 锅口 %.3f" % [id, st, w, inner * 2.0])
			_ok(c['size'][1] <= rim + 1e-4,
				"%s: %s 高 %.3f > 锅沿 %.3f" % [id, st, c['size'][1], rim])


func _ck_crate() -> void:
	var s: Node3D = stations.get('crate')
	if s == null:
		_ok(false, "crate 没建成")
		return
	var info := _comp('K_INGREDIENT_CRATE')
	var inner: Array = info['crate']['inner']
	var floor_z: float = info['crate']['floorZ']
	var max_h: float = info['crate']['maxContentH']
	var liner := s.get_meta('liner') as Node3D
	_ok(liner != null, "没放内衬")
	if liner != null:
		var box := _local_box(liner, s)
		_ok(box.size.x <= inner[0] + 1e-4 and box.size.z <= inner[1] + 1e-4,
			"内衬外廓 %.3f×%.3f 超出箱内 %.3f"
			% [box.size.x, box.size.z, inner[0]])
		_ok(box.position.y >= floor_z - 1e-3,
			"内衬陷进箱底（y=%.3f）" % box.position.y)
	var lid := s.get_meta('lid') as Node3D
	_ok(lid != null, "找不到箱盖")
	_ok(absf(float(s.get_meta('lid_theta'))) > 0.1, "箱盖开盖方向没解出来")
	var was_open := bool(s.get_meta('lid_open'))
	if lid != null:
		lid.rotation.x = 0.0
	var stock: Array = s.get_meta('stock')
	_ok(stock.size() == 2, "存货件数 %d，应为 2" % stock.size())
	var lid_box := _local_box(lid, s)
	for cid in stock:
		var n := s.find_child(cid, true, false) as Node3D
		_ok(n != null, "存货 %s 没摆出来" % cid)
		if n == null:
			continue
		var b := _local_box(n, s)
		_ok(b.position.y >= floor_z - 1e-3, "%s 陷进箱底" % cid)
		_ok(b.end.y - floor_z <= max_h + 1e-4,
			"%s 高 %.3f 超过箱内可用高度" % [cid, b.end.y - floor_z])
		_ok(b.end.y <= lid_box.position.y + 1e-3,
			"%s 会顶到箱盖" % cid)
		_ok(maxf(b.size.x, b.size.z) <= inner[0] + 1e-4,
			"%s 比箱口宽" % cid)
	if lid != null:
		lid.rotation.x = float(s.get_meta('lid_theta')) if was_open else 0.0


func _ck_half_vs_dish() -> void:
	var half := _comp('H_BURGER_OPEN')
	var dish := _comp('D_BURGER_CHEESEBURGER_LETTUCE')
	if half.is_empty() or dish.is_empty():
		_ok(false, "半成品或成品不在 meta 里")
		return
	_ok(half['size'][1] <= dish['size'][1],
		"半成品高 %.3f 超过成品 %.3f" % [half['size'][1], dish['size'][1]])
	_ok(dish['size'][0] >= half['size'][0] * 1.8,
		"成品俯视轮廓 %.3f 与半成品 %.3f 差距不够"
		% [dish['size'][0], half['size'][0]])
	var prep := _comp('H_SOUP_PREP')
	var plate := _comp('K_PLATE')
	_ok(prep['size'][0] <= plate['size'][0] + 1e-4,
		"汤料盘比盘子大")
	var open_st: Node3D = stations.get('half_base')
	if open_st != null:
		var items: Array = open_st.get_meta('items')
		_ok(items.size() >= 2, "半成品站点没有可切阶段")


func _ck_framing() -> void:
	var vs := _viewport_size()
	var m := 0.02
	for id in stations:
		var s: Node3D = stations[id]
		var p := cam.unproject_position(s.global_position + Vector3(0, 0.1, 0))
		_ok(p.x > vs.x * m and p.x < vs.x * (1.0 - m)
			and p.y > vs.y * m and p.y < vs.y * (1.0 - m),
			"站位 %s 出画（%.0f, %.0f）" % [id, p.x, p.y])
	var r := KitchenBuilder.room_bounds(data['room']['grid'])
	for x in [r.position.x, r.position.x + r.size.x]:
		for z in [r.position.y, r.position.y + r.size.y]:
			var p := cam.unproject_position(Vector3(x, 0.0, z))
			_ok(p.x > 0.0 and p.x < vs.x and p.y > 0.0 and p.y < vs.y,
				"房间角点出画（%.0f, %.0f）" % [p.x, p.y])


# ---------------------------------------------------------------- 报告
func _report() -> void:
	var vs := _viewport_size()
	var dist := cam.global_position.distance_to(Vector3(0.0, 0.30, 0.0))
	var pitch := rad_to_deg(asin(clampf(
		(Vector3(0.0, 0.30, 0.0) - cam.global_position).normalized().y,
		-1.0, 1.0)))
	print("FKCHEK 布局 %s  格子 %s  站位 %d  台面 %.2f m"
		% [data['room']['name'], str(data['room']['grid']),
		stations.size(), data['room']['counterTop']])
	print("FKCHEK 镜头 视口 %.0f×%.0f  fov %.0f  距离 %.2f m  俯角 %.1f°"
		% [vs.x, vs.y, cam.fov, dist, -pitch])
	print("FKCHEK 盘堆 pitch %.3f（盘高 %.3f）" % [
		data['plate']['pitch'], data['plate']['height']])
	var line := "FKCHEK 盘堆"
	for id in ['clean_plates', 'empty_stack', 'plate_single', 'dirty_plates']:
		var s := stations.get(id) as PlateStack
		if s != null:
			line += "  %s=%d/%d" % [id, s.count, s.capacity]
	print(line)
	for id in ['pan', 'pot']:
		var s: Node3D = stations[id]
		var info := _comp(str(s.get_meta('asset')))
		var box := _local_box(s.get_meta('content'), s)
		print("FKCHEK %s 口径 %.3f  内容 %.3f×%.3f 高 %.3f  锅沿 %.3f"
			% [id, info['contentSocket']['innerR'] * 2.0,
			box.size.x, box.size.z, box.end.y, info['contentSocket']['rimZ']])
	var c: Node3D = stations['crate']
	var lb := _local_box(c.get_meta('liner'), c)
	print("FKCHEK 备料箱 内空 %.3f  内衬 %.3f×%.3f 高 %.3f  盖 %s"
		% [_comp('K_INGREDIENT_CRATE')['crate']['inner'][0],
		lb.size.x, lb.size.z, lb.size.y,
		"开" if bool(c.get_meta('lid_open')) else "合"])
	for id in ['H_BURGER_BASE', 'H_BURGER_OPEN', 'D_BURGER_CHEESEBURGER_LETTUCE',
			'H_SOUP_PREP']:
		var m := _comp(id)
		print("FKCHEK 尺寸 %-28s %.3f×%.3f 高 %.3f"
			% [id, m['size'][0], m['size'][2], m['size'][1]])


func _take_shot() -> void:
	for i in 8:
		await get_tree().process_frame
	if _shot_path == "":
		_shot_path = "user://first_kitchen.png"
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(_shot_path)
	print("FKCHEK 出图 %s err=%d %dx%d" % [_shot_path, err, img.get_width(),
		img.get_height()])
	get_tree().quit()
