extends Node3D
## 关卡装配场景：读一个 KitLevel，把该关主题摆出来，并把订单菜品按 KitDish 解一遍。
##
##   Godot --headless --path projects/food/godot --scene res://scenes/level_kit.tscn -- --check
##   Godot --headless --path ... --scene ... -- --check --level=LV_W6_6_4
##   Godot --path ... --scene ... -- --shot=/tmp/level.png
##
## 这个场景存在的理由：资源库（299 个 .tres + 226 个枚举）必须有一处真的在用，
## 否则「能接进引擎」这句话无法验证。这里是最小的可用证明。
##
## 模型是可选的：资源库只存模型**名词**，加载统一走 KitModels。
## 不带模型的交付（KitModels.DIR 为空）里，这里照样跑通全部资源校验，
## 只是不实例化几何；要连模型一起验，用 --with-models。

const LEVELS_DIR := "res://resources/levels"
const DEFAULT_LEVEL := "LV_W1_1_1"

var lv: KitLevel
var theme: KitTheme
var _fails: Array = []
var _shot_path := ""
var _level_id := DEFAULT_LEVEL
## 是否要求模型就位。默认跟随 KitModels.DIR + --with-models 参数
var _need_models := false
var cam: Camera3D
var hud: Label
var _bounds := AABB()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--level"):
			_level_id = a.split("=", true, 1)[1] if a.contains("=") else _level_id
		elif a.begins_with("--shot"):
			_shot_path = a.split("=", true, 1)[1] if a.contains("=") else "user://level.png"
		elif a == "--with-models":
			_need_models = true
		elif a.begins_with("--models"):
			KitModels.override_dir = a.split("=", true, 1)[1] if a.contains("=") else ""
			_need_models = true
	if _need_models and KitModels.DIR == "":
		push_warning("--with-models 但 KitModels.DIR 为空，模型无从加载")

	lv = _load_level(_level_id)
	if lv == null:
		_fails.append("关卡 %s 加载失败" % _level_id)
		_report_and_quit()
		return

	theme = load(lv.theme_path()) as KitTheme
	if theme == null:
		_fails.append("主题资源 %s 加载失败" % lv.theme_id)
		_report_and_quit()
		return

	_build_theme()
	var dishes := _build_dishes()
	_build_camera()
	var in_check := "--check" in args
	if not in_check:
		_build_hud(dishes)

	if in_check:
		_check(dishes)
		_report_and_quit()
		return
	if _shot_path != "":
		_take_shot()


# ---------------------------------------------------------------- 装配
func _load_level(id: String) -> KitLevel:
	var p := "%s/%s.tres" % [LEVELS_DIR, id]
	if not ResourceLoader.exists(p):
		return null
	return load(p) as KitLevel


func _build_theme() -> void:
	var name_ok := KitModels.is_name(theme.model_name())
	if not name_ok:
		_fails.append("主题 %s 的模型名词不合法：%s" % [theme.id, theme.model_name()])
	var ps := theme.model()
	if ps == null:
		if _need_models:
			_fails.append("主题 %s 缺模型 %s" % [theme.id, theme.model_name()])
		else:
			print("KITLEVEL 模型未就位（KitModels.DIR 为空），跳过主题几何：%s"
					% theme.model_name())
		_bounds = AABB(Vector3(-2.5, 0.0, -2.5), Vector3(5.0, 1.2, 5.0))
		return
	var node := ps.instantiate()
	node.name = "theme"
	add_child(node)
	_bounds = AABB(Vector3(-2.5, 0.0, -2.5), Vector3(5.0, 1.2, 5.0))
	print("KITLEVEL 主题 %s「%s」高 %.2f m  地面 %.2f m  占地 %.1f×%.1f"
			% [theme.id, theme.cn, theme.scene_height, theme.floor_z,
			theme.cells.x, theme.cells.y])


func _build_dishes() -> Array:
	var out: Array = []
	var cols := 10
	var i := 0
	for raw in lv.dishes:
		var key := String(raw)
		var d := KitDish.from_key(key)
		var info := {"key": key, "enum": d, "node": null}
		if d < 0:
			_fails.append("菜品 %s 不在 KitDish 枚举里" % key)
			out.append(info)
			continue
		if not KitModels.is_name(key):
			_fails.append("菜品模型名词不合法：%s" % key)
		var ps: PackedScene = KitModels.load_scene(key)
		if ps == null:
			if _need_models:
				_fails.append("菜品 %s 缺模型" % key)
			out.append(info)
			continue
		var n := ps.instantiate()
		var col := i % cols
		var row := i / cols
		n.position = Vector3(-2.35 + col * 0.58, 0.02, 3.15 + row * 0.66)
		n.name = "dish_%d" % i
		add_child(n)
		var tag := Label3D.new()
		tag.text = KitDish.cn(d)
		tag.font_size = 28
		tag.pixel_size = 0.0030
		tag.position = Vector3(0, 0.26, 0)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		n.add_child(tag)
		info["node"] = n
		out.append(info)
		i += 1
	print("KITLEVEL 订单菜品 %d 道，摆出去 %d 道" % [lv.dishes.size(), i])
	return out


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.position = Vector3(0.0, 5.4, 6.9)
	cam.look_at(Vector3(0.0, 0.20, 1.45), Vector3.UP)
	cam.current = true
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.16, 0.17, 0.20)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.78, 0.80, 0.86)
	env.environment.ambient_light_energy = 1.15
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_energy = 1.9
	add_child(sun)


func _build_hud(dishes: Array) -> void:
	hud = Label.new()
	hud.position = Vector2(18, 14)
	hud.add_theme_font_size_override("font_size", 20)
	hud.text = "%s（%s） · %s\n%d 道菜" % [lv.id, lv.code, lv.theme_id, dishes.size()]
	var layer := CanvasLayer.new()
	layer.add_child(hud)
	add_child(layer)


# ---------------------------------------------------------------- 自检
func _check(dishes: Array) -> void:
	if String(lv.id) == "":
		_fails.append("关卡 id 为空")
	if theme.id == "" or theme.cn == "":
		_fails.append("主题缺 id 或中文名")
	if theme.scene_height <= 0.0:
		_fails.append("主题 %s 场景高度 %.3f，应为正" % [theme.id, theme.scene_height])
	if not KitModels.is_name(theme.model_name()):
		_fails.append("主题 %s 模型名词不合法" % theme.id)
	if _need_models and not theme.has_model():
		_fails.append("主题 %s 缺模型" % theme.id)
	if lv.dishes.size() == 0:
		_fails.append("关卡没有菜品")
	if lv.new_count > lv.dishes.size():
		_fails.append("new_count %d > dishes %d" % [lv.new_count, lv.dishes.size()])

	var with_recipe := 0
	var combos := 0
	for info in dishes:
		var d: int = info["enum"]
		if d < 0:
			continue
		if KitDish.key(d) != String(info["key"]):
			_fails.append("%s 的 key 往返不一致" % info["key"])
		if KitDish.cn(d) == "":
			_fails.append("%s 没有中文名" % info["key"])
		if not KitDish.has_recipe(d):
			continue
		var r: KitRecipe = KitDish.recipe(d)
		var v: KitRecipeVariant = KitDish.variant(d)
		if r == null or v == null:
			_fails.append("%s 有配方却解不出变体" % info["key"])
			continue
		with_recipe += 1
		if String(v.dish_id) == "":
			combos += 1
		for ing in v.ingredient_ids:
			var ip := "res://resources/ingredients/%s.tres" % ing
			if not ResourceLoader.exists(ip):
				_fails.append("%s 的配料 %s 没有资源" % [info["key"], ing])
		for pid in r.process_ids:
			if not ResourceLoader.exists("res://resources/processes/P_%s.tres" % pid):
				_fails.append("%s 的工序 %s 没有资源" % [info["key"], pid])

	print("KITLEVEL 解出配方 %d 道（其中拼装 %d 道），仅资产 %d 道"
			% [with_recipe, combos, lv.dishes.size() - with_recipe])


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)


func _report_and_quit() -> void:
	if _fails.size() > 0:
		print("KITLEVEL FAIL %d 项" % _fails.size())
		for f in _fails:
			print("  x ", f)
	else:
		print("KITLEVEL OK  全部通过")
	get_tree().quit(_fails.size())


func _take_shot() -> void:
	for i in 10:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(_shot_path)
	print("KITLEVEL 出图 %s err=%d %dx%d"
			% [_shot_path, err, img.get_width(), img.get_height()])
	get_tree().quit(0)
