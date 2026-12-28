extends Node
## Integration: instantiate this scene, connect back_requested/finished, then call
## start({"preset": "fresh", "local_co_op": false}) before or after add_child.
signal back_requested
signal finished(result: Dictionary)
signal layout_saved(record: Dictionary)
## Local successful save signal only. Outer application may later attach private sync.

const EditorScene := preload("res://modes/free_kitchen/free_editor.tscn")
const Layout := preload("res://modes/free_kitchen/free_layout.gd")
const OrderCard := preload("res://ui/order_card.gd")
const HUD := preload("res://ui/kitchen_hud.gd")
const Presenter := preload("res://ui/kitchen_presenter.gd")
const HUD_SCENE := preload("res://ui/gameplay_hud.tscn")
const STYLE := preload("res://assets/ui/moon_dock_theme.tres")
const FreeSkin := preload("res://modes/free_kitchen/free_kitchen_skin.gd")
const WorldScene := preload("res://modes/free_kitchen/free_world.tscn")
const Presets := preload("res://modes/free_kitchen/free_presets.gd")
const TouchPad := preload("res://ui/touch_pad.gd")
const LocalInput := preload("res://game/local_input.gd")
const ScreenLayout := preload("res://ui/screen_layout.gd")
const FontMain := preload("res://assets/ui/fonts/Lato-Black.ttf")
const CJKExisting := preload("res://assets/ui/fonts/Chinese.otf")
const CJKBook := preload("res://cookbook/cookbook_bookface.otf")
const INK := Color("#392438")
const IVORY := Color("#fffcf2")

@export var initial_preset: StringName = &"fresh"
@export var local_co_op := false
@export var touch_enabled := false
@export var start_in_editor := true
@export var recovery_directory := "user://free_kitchen_drafts"
@export var recovery_enabled := true

var world: Node3D
var editor: Control
var edit_mode := false
var layout: Array = []
var _menu: Control
var touch: Control
var _preset := &"fresh"
var _added_actions: Array[StringName] = []
var _closed := false
var _pending := {}
var _selector: OptionButton
var _stats: Label
var _hud: HUD
var _presenter := Presenter.new()
var _recipe_button: Button
var _recipe_list: VBoxContainer
var _recipe_panel: PanelContainer
var _was_ready := false
var _paused_for_background := false
var _overlay_time := 0.0
var _recipe_counts: Dictionary = {}

@onready var overlay: Control = $Canvas/Overlay


func _ready() -> void:
	for key: StringName in LocalInput.KEYS:
		if not InputMap.has_action(key):
			_added_actions.append(key)
	_build_ui()
	_was_ready = true
	var initial := _pending if not _pending.is_empty() else _initial_config()
	start(initial)
	_pending.clear()


func _initial_config() -> Dictionary:
	var initial := {"preset": initial_preset, "local_co_op": local_co_op, "touch": touch_enabled, "editor": start_in_editor}
	if recovery_enabled and start_in_editor:
		var recovered := Layout.load_named("recent", recovery_directory)
		if not recovered.is_empty() and StringName(recovered.preset) in Presets.IDS and Presets.validate(recovered.stations).is_empty():
			initial.preset = StringName(recovered.preset)
			initial.layout = recovered.stations
	return initial


func _save_recent() -> void:
	# Recovery is a separate private, local-only draft. Do not emit layout_saved;
	# that signal belongs exclusively to explicit named save/sync consent.
	if recovery_enabled and Layout.save_named("recent", _preset, layout, recovery_directory, false) != OK:
		push_warning("Could not save the recent Free Kitchen draft.")


func start(config: Dictionary = {}) -> bool:
	var target := StringName(config.get("preset", initial_preset))
	if not target in Presets.IDS:
		return false
	var requested: Variant = config.get("layout", Presets.default_layout(target))
	if not Presets.validate(requested).is_empty():
		return false
	var will_edit := bool(config.get("editor", start_in_editor))
	if not will_edit and not Presets.cooking_error(requested).is_empty():
		return false
	if not _was_ready:
		_pending = config.duplicate(true)
		return true
	_closed = false
	local_co_op = bool(config.get("local_co_op", local_co_op))
	touch_enabled = bool(config.get("touch", touch_enabled))
	_preset = target
	layout = requested.duplicate(true)
	edit_mode = will_edit
	_recipe_panel.hide()
	_dispose_world()
	world = WorldScene.instantiate()
	world.configure(_preset, layout)
	add_child(world)
	world.start_shift(false if edit_mode else local_co_op, true)
	world.set_view(0 if edit_mode or local_co_op else 1, not edit_mode and not local_co_op)
	_selector.select(Presets.IDS.find(_preset))
	_menu.visible = not edit_mode
	_stats.visible = not edit_mode
	_hud.visible = not edit_mode
	if edit_mode:
		world.enter_edit()
		editor.bind(world, layout, _preset, bool(config.get("keep_history", false)))
		_save_recent()
	else:
		editor.unbind()
		_rebuild_recipes()
		if touch_enabled or OS.has_feature("android") or "--touch" in OS.get_cmdline_user_args():
			touch = TouchPad.new()
			touch.controls = world.controls
			overlay.add_child(touch)
			overlay.move_child(touch, 0)
			touch.enable_zoom(world)
			_hud.mobile_layout(1, false)
			var zoom_button: Button = touch.get_node("Zoom")
			zoom_button.theme_type_variation = &"Paper"
			zoom_button.text = _t("视角", "View")
		# Native status cards stay in the safe horizontal gutter between
		# joystick and action buttons for touch, or center for desktop solo.
		_hud.players[0].position.x = 247 if local_co_op or is_instance_valid(touch) else 433
		_hud.players[1].position.x = 646
		_update_overlay()
	return true


func edit_current_layout() -> void:
	start({"preset": _preset, "layout": layout, "local_co_op": local_co_op, "touch": touch_enabled, "editor": true, "keep_history": true})


func reset_kitchen() -> void:
	if not is_instance_valid(world) or _closed or edit_mode:
		return
	_recipe_panel.hide()
	world.start_shift(local_co_op, true)
	world.set_view(0 if local_co_op else 1, not local_co_op)
	if is_instance_valid(touch):
		touch._reset_controls()
	_update_overlay()


func result() -> Dictionary:
	if not is_instance_valid(world):
		return {"mode": "free_kitchen"}
	return {"mode": "free_kitchen", "preset": String(_preset),
		"completed": world.state.served, "different_dishes": world.state.served_by_recipe.size(),
		"local_co_op": local_co_op}


func leave() -> void:
	if _closed:
		return
	var summary := result()
	_closed = true
	_dispose_world()
	finished.emit(summary)
	back_requested.emit()


func _dispose_world() -> void:
	if is_instance_valid(_hud):
		_hud.hide()
	if is_instance_valid(editor):
		editor.unbind()
	if is_instance_valid(touch):
		touch.hide() # normal touch_pad release path
		touch._reset_controls()
		overlay.remove_child(touch)
		touch.queue_free()
		touch = null
	if is_instance_valid(world):
		world.set_shift_paused(true)
		remove_child(world)
		world.queue_free()
		world = null


func _exit_tree() -> void:
	# Base world installs standard game controls if absent. Only release/erase the
	# actions introduced by this instance, never someone else's mappings.
	if is_instance_valid(touch):
		touch._reset_controls()
	for key: StringName in _added_actions:
		Input.action_release(key)
		InputMap.erase_action(key)


func _process(_delta: float) -> void:
	if not is_instance_valid(world) or _closed or edit_mode:
		return
	_overlay_time += _delta
	if _overlay_time >= 0.1:
		_overlay_time = 0.0
		_update_overlay()
	if is_instance_valid(touch):
		touch.update_actions(world, 1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause_shift") and not event.is_echo():
		request_back()
		get_viewport().set_input_as_handled()


func request_back() -> void:
	if _closed or not is_instance_valid(world):
		return
	if _recipe_panel.visible:
		_recipe_panel.hide()
	elif edit_mode:
		leave()
	else:
		edit_current_layout()


func suspend_for_background() -> void:
	if is_instance_valid(world) and not world.shift_paused:
		_paused_for_background = true
		if is_instance_valid(touch):
			touch._reset_controls()
		world.set_shift_paused(true)


func resume_from_background() -> void:
	if _paused_for_background and is_instance_valid(world):
		_paused_for_background = false
		if not edit_mode and not _recipe_panel.visible:
			world.set_shift_paused(false)


func _update_overlay() -> void:
	_stats.text = _t("已完成 %d · %d/%d", "%d dishes · %d/%d") % [world.state.served, world.state.served_by_recipe.size(), world.state.rules.recipes.size()]
	# Shared campaign presentation: real held item/component icons and actual
	# contextual hints for each player. Only timed orders/score are sandbox-specific.
	var view := _presenter.hud_view(world.state, world.focused, world.shift_paused, local_co_op)
	view.tickets.clear()
	view.score = ""
	view.stars = ""
	# Only P1 uses this touch pad. A local keyboard partner keeps their
	# authentic controls hint rather than being told to tap P1's button.
	if is_instance_valid(touch) and not view.hints.is_empty() and "WASD" in view.hints[0]:
		view.hints[0] = _t("移动到厨具，点击交互", "Move to a station and tap Use")
	_hud.display(view)
	_hud.bottom.get_node("Feedback").hide()
	for recipe in _recipe_counts:
		var count: int = world.state.served_by_recipe.get(recipe, 0)
		_recipe_counts[recipe].text = "×" + str(count)
		_recipe_counts[recipe].modulate = Color("#76e4dc") if count else Color("#fffcf280")


func _build_ui() -> void:
	var theme := STYLE.duplicate() as Theme
	# Font resources remain immutable globally; local copies disable unavailable
	# system fallback on Web/Android and share the existing packaged font inventory.
	var face: FontFile = FontMain.duplicate()
	face.allow_system_fallback = false
	var cjk: FontFile = CJKExisting.duplicate()
	cjk.allow_system_fallback = false
	var book: FontFile = CJKBook.duplicate()
	book.allow_system_fallback = false
	face.fallbacks = [cjk, book]
	theme.default_font = face
	theme.default_font_size = 21
	for type: StringName in [&"Button", &"Paper", &"Berry", &"Display", &"OptionButton"]:
		theme.set_font(&"font", type, face)
	overlay.theme = theme
	_hud = HUD_SCENE.instantiate() as HUD
	# Keep the actual HUD scene, not copies of the player cards/render logic.
	var hud_theme := STYLE.duplicate() as Theme
	var hud_default := hud_theme.default_font.duplicate() as FontVariation
	hud_default.fallbacks = [cjk, book]
	hud_theme.default_font = hud_default
	var display := STYLE.get_font(&"font", &"Display").duplicate() as FontVariation
	display.fallbacks = [cjk, book]
	hud_theme.set_font(&"font", &"Display", display)
	_hud.theme = hud_theme
	overlay.add_child(_hud)
	_hud.top.hide()
	_hud.orders.hide()
	_hud.bottom.get_node("TimeBadge").hide()
	_hud.bottom.get_node("ScoreBadge").hide()
	_hud.bottom.get_node("ScoreBadge/Hit").hide()
	_hud.bottom.get_node("Feedback").hide()
	_hud.hide()
	var top := HBoxContainer.new()
	_menu = top
	top.name = "Header"
	top.add_theme_constant_override("separation", 10)
	overlay.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24; top.offset_right = -24; top.offset_top = 12; top.offset_bottom = 67
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = _t("自由厨房", "Free Kitchen")
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", IVORY)
	title.add_theme_color_override("font_outline_color", INK)
	title.add_theme_constant_override("outline_size", 4)
	top.add_child(title)
	var caption := Label.new()
	caption.text = _t("不限时", "No timer")
	caption.add_theme_color_override("font_color", IVORY)
	caption.add_theme_color_override("font_outline_color", INK)
	caption.add_theme_constant_override("outline_size", 4)
	top.add_child(caption)
	var flex := Control.new()
	flex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(flex)
	# Retain a hidden selector for preset bookkeeping; layout creation belongs in editor.
	_selector = OptionButton.new()
	for id in Presets.IDS:
		_selector.add_item(_t(Presets.TITLES[id], Presets.EN_TITLES[id]))
	_selector.hide()
	top.add_child(_selector)
	top.add_child(_button(_t("编辑布局", "Edit layout"), edit_current_layout))
	_recipe_button = _button(_t("菜谱", "Recipes"), func(): _recipe_panel.visible = not _recipe_panel.visible)
	top.add_child(_recipe_button)
	top.add_child(_button(_t("重置", "Reset"), reset_kitchen))
	top.add_child(_button(_t("返回", "Back"), leave))
	_stats = Label.new()
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_stats.add_theme_color_override("font_color", IVORY)
	_stats.add_theme_color_override("font_outline_color", INK)
	_stats.add_theme_constant_override("outline_size", 4)
	overlay.add_child(_stats)
	_stats.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_stats.offset_left = 24; _stats.offset_right = 355
	_stats.offset_top = 72; _stats.offset_bottom = 106
	_recipe_panel = PanelContainer.new()
	_recipe_panel.add_theme_stylebox_override("panel", FreeSkin.dark_panel(14.0))
	overlay.add_child(_recipe_panel)
	_recipe_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_recipe_panel.offset_left = -426; _recipe_panel.offset_right = -24
	_recipe_panel.offset_top = 76; _recipe_panel.offset_bottom = 438
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	_recipe_panel.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	_recipe_list = VBoxContainer.new()
	_recipe_list.add_theme_constant_override("separation", 9)
	_recipe_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_recipe_list)
	_recipe_panel.hide()
	_recipe_panel.visibility_changed.connect(func():
		if is_instance_valid(world):
			world.controls.blocked = _recipe_panel.visible
			world.set_shift_paused(_recipe_panel.visible)
			if is_instance_valid(touch):
				touch.visible = not _recipe_panel.visible)
	# Fit buttons to safe area and allow expanding landscape on mobile.
	var fit := func():
		var safe := ScreenLayout.safe_rect(overlay)
		top.offset_left = safe.position.x + 24
		top.offset_right = safe.end.x - overlay.size.x - 24
		top.offset_top = safe.position.y + 12
		top.offset_bottom = safe.position.y + 67
	overlay.resized.connect(fit)
	fit.call()
	editor = EditorScene.instantiate()
	editor.hide()
	overlay.add_child(editor)
	editor.changed.connect(func(items: Array):
		layout = items.duplicate(true)
		world.update_draft(layout)
		_save_recent())
	editor.play_requested.connect(func(items: Array): start({"preset": _preset, "layout": items, "editor": false}))
	editor.preset_requested.connect(func(value: StringName): start({"preset": value, "editor": true}))
	editor.load_requested.connect(func(value: StringName, items: Array): start({"preset": value, "layout": items, "editor": true}))
	editor.back_requested.connect(leave)
	editor.layout_saved.connect(func(record: Dictionary): layout_saved.emit(record))


func _rebuild_recipes() -> void:
	_recipe_counts.clear()
	for child in _recipe_list.get_children():
		_recipe_list.remove_child(child)
		child.queue_free()
	for recipe in world.state.rules.recipes:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var icon := TextureRect.new()
		icon.texture = OrderCard.ICONS.get(recipe.components)
		icon.custom_minimum_size = Vector2(50, 50)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var label := Label.new()
		label.text = tr(recipe.title) + "\n" + tr(recipe.ingredients)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.add_theme_font_size_override("font_size", 19)
		label.add_theme_color_override("font_color", IVORY)
		row.add_child(label)
		var count := Label.new()
		count.text = "×0"
		count.custom_minimum_size.x = 40
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.add_theme_color_override("font_color", IVORY)
		row.add_child(count)
		_recipe_counts[recipe] = count
		_recipe_list.add_child(row)


func _t(chinese: String, english: String) -> String:
	var language := TranslationServer.get_locale()
	return chinese if language.begins_with("zh") else english


func _button(title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(80, 48)
	button.theme_type_variation = &"Paper"
	button.pressed.connect(action)
	return button
