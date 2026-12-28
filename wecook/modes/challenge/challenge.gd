extends Node
## Standalone local scene. No campaign records, room state, or network protocol.

signal back_requested
signal finished(result: Dictionary)

const Spec := preload("res://modes/challenge/challenge_spec.gd")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
const State := Kitchen.State
const HUD := preload("res://ui/kitchen_hud.gd")
const Presenter := preload("res://ui/kitchen_presenter.gd")
const Touch := preload("res://ui/touch_pad.gd")
const Layout := preload("res://ui/screen_layout.gd")
const InputActions := preload("res://game/local_input.gd")
const HUD_SCENE := preload("res://ui/gameplay_hud.tscn")
const STYLE := preload("res://assets/ui/moon_dock_theme.tres")
const BODY := preload("res://assets/ui/fonts/Lato-Black.ttf")
const DISPLAY := preload("res://assets/ui/fonts/LilitaOne-Regular.ttf")
const CJK := preload("res://assets/ui/fonts/Chinese.otf")
const BOOK_CJK := preload("res://cookbook/cookbook_bookface.otf")
const CJK_SUPPLEMENT := preload("res://modes/challenge/challenge_cjk_supplement.otf")

@export var specs: Array[Resource]
var current: Spec
var kitchen: Kitchen
var hud: HUD
var touch: Touch
var local_duo := false
var result: Dictionary = {}
var _running := false
var _paused := false
var _created_actions: Array[StringName] = []
var _presenter := Presenter.new()
var _overlay_group: Control
var _progress: Label
var _display_time := 0.0
var _local_theme: Theme
var _body_font: FontVariation

@onready var overlay: Control = $OverlayLayer/Overlay

func _ready() -> void:
	for action in InputActions.KEYS:
		if not InputMap.has_action(action):
			_created_actions.append(action)
	# Duplicate only the theme instance and use local fallback wrappers. Never
	# write to another mode's shared FontFile or change TranslationServer.
	_body_font = _font(BODY)
	_local_theme = STYLE.duplicate()
	_local_theme.default_font = _body_font
	for type in [&"Display", &"Button", &"Paper", &"Berry", &"OptionButton"]:
		_local_theme.set_font(&"font", type, _font(DISPLAY))
	overlay.theme = _local_theme
	overlay.resized.connect(_fit_overlay)
	if not specs.is_empty():
		configure(specs[0].id)

func _font(base: Font) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = base
	font.fallbacks = [CJK, BOOK_CJK, CJK_SUPPLEMENT]
	return font

func _exit_tree() -> void:
	for action in _created_actions:
		if InputMap.has_action(action):
			Input.action_release(action)
			InputMap.erase_action(action)

func configure(challenge_id: StringName) -> bool:
	for resource in specs:
		var spec := resource as Spec
		if spec and spec.id == challenge_id:
			current = spec
			result = {}
			if not _mount_kitchen():
				_show_error()
				return false
			_show_selection()
			return true
	return false

func start(challenge_id: StringName, local_co_op := false) -> bool:
	if not is_node_ready():
		return false
	var selected: Spec
	for resource in specs:
		if resource.id == challenge_id:
			selected = resource
			break
	if selected == null:
		return false
	current = selected
	# Touch controls support one local chef; desktop can use the original two sets.
	local_duo = local_co_op and not _is_touch()
	if not _mount_kitchen():
		_show_error()
		return false
	_clear_overlay()
	result = {}
	_running = true
	_paused = false
	kitchen.start_shift(local_duo)
	current.seed(kitchen)
	kitchen.set_view(0 if local_duo else 1, not local_duo)
	kitchen.set_physics_process(true)
	kitchen.camera.make_current()
	hud = HUD_SCENE.instantiate() as HUD
	hud.theme = _local_theme
	$HUDLayer.add_child(hud)
	for card in hud.cards:
		card.theme = _local_theme
	hud.top.get_node("Pause").text = "II"
	hud.top.get_node("Pause").pressed.connect(_pause)
	hud.bottom.get_node("ScoreBadge/Hit").hide()
	if _is_touch():
		touch = Touch.new()
		touch.controls = kitchen.controls
		hud.mobile_layout(1, false)
		hud.add_child(touch)
		touch.enable_zoom(kitchen)
	_make_progress()
	_refresh_hud()
	return true

func _is_touch() -> bool:
	return OS.has_feature("android") or "--touch" in OS.get_cmdline_user_args()

func _mount_kitchen() -> bool:
	_running = false
	_paused = false
	_clear(hud)
	hud = null
	touch = null
	_clear(kitchen)
	kitchen = current.create_kitchen()
	if kitchen == null:
		return false
	add_child(kitchen)
	kitchen.set_physics_process(false)
	current.seed(kitchen)
	kitchen.set_view(0)
	kitchen.set_zoom(3.0)
	kitchen.camera.make_current()
	kitchen.shift_finished.connect(_on_shift_finished)
	return true

func _clear(node: Node) -> void:
	if is_instance_valid(node):
		node.get_parent().remove_child(node)
		node.queue_free()

func _clear_overlay() -> void:
	_clear(_overlay_group)
	_overlay_group = Control.new()
	_overlay_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_group.size = Vector2(1280, 720)
	overlay.add_child(_overlay_group)
	_progress = null
	_fit_overlay()

func _fit_overlay() -> void:
	if not is_instance_valid(_overlay_group):
		return
	var safe := Layout.safe_rect(overlay)
	var scale := minf(safe.size.x / 1280.0, safe.size.y / 720.0)
	_overlay_group.scale = Vector2.ONE * scale
	_overlay_group.position = safe.get_center() - Vector2(640, 360) * scale

func _label(content: String, rect: Rect2, font_size: int, color := Color.WHITE) -> Label:
	var label := Label.new()
	label.text = content
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _body_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color("382337"))
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_group.add_child(label)
	return label

# Same paper dialog as the standard pause and result pages; kitchen remains visible.
func _modal_surface(rect: Rect2) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.10, 0.16, 0.17, 0.35)
	shade.position = -_overlay_group.position / _overlay_group.scale
	shade.size = overlay.size / _overlay_group.scale
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_group.add_child(shade)
	var panel := Panel.new()
	panel.theme_type_variation = &"DialogPanel"
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_group.add_child(panel)

func _modal_label(content: String, rect: Rect2, font_size: int, color := Color("#392f36")) -> Label:
	var label := _label(content, rect, font_size, color)
	label.add_theme_constant_override("outline_size", 0)
	return label

func _button(content: String, rect: Rect2, callback: Callable, icon: Texture2D = null) -> Button:
	var button := Button.new()
	button.text = content
	button.position = rect.position
	button.size = rect.size
	button.icon = icon
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 64)
	button.add_theme_font_override("font", _body_font)
	button.add_theme_font_size_override("font_size", 21)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	_overlay_group.add_child(button)
	return button

func _loc(zh: String, en: String) -> String:
	return zh if TranslationServer.get_locale().begins_with("zh") else en

func _show_selection() -> void:
	_clear_overlay()
	_label(_loc("厨艺挑战", "COOKING CHALLENGES"), Rect2(380, 22, 520, 60), 38)
	_button(_loc("返回", "Back"), Rect2(25, 28, 136, 53), _back).theme_type_variation = &"Paper"
	for i in specs.size():
		var spec: Spec = specs[i]
		var choice := _button(spec.title(), Rect2(156 + 326 * i, 441, 316, 94), configure.bind(spec.id), spec.icon)
		choice.theme_type_variation = &"" if spec == current else &"Paper"
	var brief := _label(current.brief(), Rect2(80, 544, 1120, 48), 24)
	brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label("%d × %s    •    %ds" % [current.recipe_indices.size(), _loc("订单", "orders"), int(current.duration)], Rect2(425, 592, 430, 35), 22)
	_button(_loc("开始挑战", "Start"), Rect2(494, 640, 282, 57), start.bind(current.id, false))

func _show_error() -> void:
	_clear_overlay()
	_label(_loc("关卡资源不完整", "Challenge assets unavailable"), Rect2(280, 250, 720, 74), 30)
	_button(_loc("返回", "Back"), Rect2(515, 390, 250, 65), _back)

func _make_progress() -> void:
	_progress = _label("", Rect2(885, 139, 370, 46), 20)

func _refresh_hud() -> void:
	if not is_instance_valid(hud) or not is_instance_valid(kitchen):
		return
	var view := _presenter.hud_view(kitchen.state, kitchen.focused, _paused, local_duo)
	# A challenge is about completing the goal, not campaign star score.
	view.score = ""
	view.stars = ""
	if is_instance_valid(touch):
		for i in view.hints.size():
			if "WASD" in view.hints[i] or "Arrows" in view.hints[i]:
				view.hints[i] = _loc("移动到厨具，点击交互", "Move to a station and tap Use")
	hud.display(view, current.base_level)
	if hud.top.get_node("LevelBadge").visible:
		hud.top.get_node("LevelBadge/Level").text = "!"
		hud.top.get_node("LevelBadge/Shift").text = _loc("厨艺挑战", "Challenge")
	if is_instance_valid(_progress):
		_progress.text = "%s %d/%d" % [_loc("完成", "Served"), kitchen.state.served, current.recipe_indices.size()]
	if is_instance_valid(touch):
		touch.update_actions(kitchen, 1)

func _process(delta: float) -> void:
	if not _running or _paused:
		return
	_display_time += delta
	if _display_time >= 1.0 / 20.0:
		_display_time = 0
		_refresh_hud()
	# Do not intercept original recipe/interaction rules. A lost order or wasted
	# item ends the challenge rather than letting canonical refill create extras.
	if kitchen.state.missed > 0:
		_complete(false, "expired")
	elif current.no_waste and (kitchen.state.food_discarded > 0 or kitchen.state.food_burned > 0):
		_complete(false, "waste")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause_shift") and not event.is_echo():
		request_back()
		get_viewport().set_input_as_handled()


func request_back() -> void:
	if _running:
		if _paused:
			_resume()
		else:
			_pause()
	elif not result.is_empty():
		configure(current.id)
	else:
		_back()


func suspend_for_background() -> void:
	if _running and not _paused:
		_pause()


func resume_from_background() -> void:
	# A timed challenge resumes only on explicit player confirmation.
	pass


func _pause() -> void:
	if not _running:
		return
	_paused = true
	kitchen.set_shift_paused(true)
	if is_instance_valid(touch):
		touch.hide()
	hud.hide()
	_clear_overlay()
	_modal_surface(Rect2(408, 194, 464, 374))
	_modal_label(_loc("挑战暂停", "Paused"), Rect2(350, 225, 580, 64), 38)
	_button(_loc("继续", "Resume"), Rect2(495, 325, 290, 61), _resume)
	_button(_loc("重新挑战", "Retry"), Rect2(495, 399, 290, 61), start.bind(current.id, local_duo)).theme_type_variation = &"Paper"
	_button(_loc("选择挑战", "Challenges"), Rect2(495, 473, 290, 61), configure.bind(current.id)).theme_type_variation = &"Paper"

func _resume() -> void:
	if not _running:
		return
	_clear_overlay()
	_make_progress()
	_paused = false
	kitchen.set_shift_paused(false)
	hud.show()
	if is_instance_valid(touch):
		touch.show()
	_refresh_hud()

func _on_shift_finished() -> void:
	var success := kitchen.state.served == current.recipe_indices.size()
	if current.no_waste and (kitchen.state.food_discarded > 0 or kitchen.state.food_burned > 0):
		_complete(false, "waste")
	elif kitchen.state.missed > 0:
		_complete(false, "expired")
	else:
		_complete(success, "complete" if success else "timeout")

func _complete(success: bool, reason: String) -> void:
	if not _running:
		return
	_running = false
	kitchen.set_shift_paused(true)
	if is_instance_valid(touch):
		touch.hide()
	hud.hide()
	result = {"challenge_id": current.id, "success": success, "reason": reason,
		"served": kitchen.state.served, "target": current.recipe_indices.size(),
		"elapsed": kitchen.state.elapsed, "players": kitchen.actor_ids.size()}
	_clear_overlay()
	_modal_surface(Rect2(294, 200, 692, 350))
	_modal_label(_loc("挑战成功！", "Challenge cleared!") if success else _loc("再试一次", "Try again"),
		Rect2(300, 230, 680, 70), 46, Color("#197b70") if success else Color("#b65c4d"))
	_modal_label("%d / %d   •   %.1fs" % [result.served, result.target, result.elapsed], Rect2(440, 310, 400, 44), 30)
	if not success:
		var hints := {"waste": _loc("有食物被浪费", "Food was wasted"), "expired": _loc("订单超时", "Order expired"), "timeout": _loc("营业时间结束", "Time ran out")}
		_modal_label(hints.get(reason, ""), Rect2(400, 365, 480, 38), 22)
	_button(_loc("再挑战", "Retry"), Rect2(350, 455, 275, 66), start.bind(current.id, local_duo))
	_button(_loc("返回列表", "Challenges"), Rect2(655, 455, 275, 66), configure.bind(current.id)).theme_type_variation = &"Paper"
	finished.emit(result.duplicate(true))

func _back() -> void:
	_running = false
	if is_instance_valid(kitchen):
		kitchen.set_shift_paused(true)
	back_requested.emit()
