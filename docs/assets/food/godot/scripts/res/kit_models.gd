extends RefCounted
class_name KitModels
## 模型访问的**唯一入口**。资源库只存「模型名词」（资产 id），不存路径。
##
## 为什么只有这一个文件知道目录：
##   名词是数据（F_TOMATO_CUT / K_STOVE / S_CITY_STREET_FOOD），路径是部署细节。
##   把路径写进 .tres 或散在 7 个资源类里，换一次目录就要全量重写资源。
##   这里留一个根目录常量，整理好模型后改这一行，全场生效。
##
## DIR 为空 = **不带模型的交付**（纯文本包）：名词照旧全校验，加载一律返回 null，
## 调用方用 `has()` / 返回值判空降级，不报错。

## 模型根目录，不带结尾斜杠。为空表示模型未就位。
## 交付包保持为空：代码里不出现任何具体路径。
const DIR := ""

## 运行期覆盖（命令行 --models=res://some/dir）。只给本地验证用，不进交付包。
static var override_dir := ""


## 扩展名。GLB 是唯一交付格式（Draco 关闭，Godot 4.x 读不了）
const EXT := "glb"


static func dir() -> String:
	return override_dir if override_dir != "" else DIR


## 名词 → 路径。名词为空或 DIR 未配置时返回 ""。
static func path_of(model_name: String) -> String:
	var d := dir()
	if d == "" or model_name == "":
		return ""
	return "%s/%s.%s" % [d.trim_suffix("/"), model_name, EXT]


## 模型是否就位（DIR 未配置恒为 false，不是错误）
static func has(model_name: String) -> bool:
	var p := path_of(model_name)
	return p != "" and ResourceLoader.exists(p)


## 加载模型。未就位返回 null，调用方自己降级。
static func load_scene(model_name: String) -> PackedScene:
	var p := path_of(model_name)
	if p == "" or not ResourceLoader.exists(p):
		return null
	return load(p) as PackedScene


## 名词是否合法：大写字母开头，只含大写字母 / 数字 / 下划线。
## 这是唯一对「模型名词」本身的约束 —— 名词是资产 id，不是文件名，不进路径。
static func is_name(model_name: String) -> bool:
	if model_name == "" or model_name.length() > 64:
		return false
	var head := model_name.unicode_at(0)
	if head < 65 or head > 90:          # A-Z
		return false
	for i in model_name.length():
		var c := model_name.unicode_at(i)
		var ok := (c >= 65 and c <= 90) or (c >= 48 and c <= 57) or c == 95
		if not ok:
			return false
	return true


## 名词前缀 → 类别，用来挡住「名词拼对了但指错类」这类错。
static func kind_of(model_name: String) -> String:
	for pair in [["F_", "ingredient"], ["K_", "cookware"], ["D_", "dish"],
			["PC_", "prep"], ["H_", "prep"], ["S_", "theme"], ["M_", "mechanism"],
			["FU_", "furniture"], ["T_", "module"], ["W_", "module"],
			["C_", "module"], ["P_", "module"]]:
		if model_name.begins_with(str(pair[0])):
			return str(pair[1])
	return ""
