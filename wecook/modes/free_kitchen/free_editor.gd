extends Control
## Independent layout editor; this scene renders over the same 3D kitchen.
signal changed(layout: Array)
signal play_requested(layout: Array)
signal preset_requested(preset: StringName)
signal load_requested(preset: StringName, layout: Array)
signal back_requested
signal layout_saved(record: Dictionary)

const Presets := preload("res://modes/free_kitchen/free_presets.gd")
const Layout := preload("res://modes/free_kitchen/free_layout.gd")
const State := preload("res://kitchen/rules/kitchen_state.gd")
const IngredientIcons := preload("res://ui/ingredient_icons.gd")
const FreeSkin := preload("res://modes/free_kitchen/free_kitchen_skin.gd")
const History := preload("res://kitchen/layout/edit_history.gd")
const INK := Color("#392438")
const IVORY := Color("#fffcf2")
var world: Node3D
var draft: Array = []
var preset := &"fresh"
var selected := -1
var adding := false
var palette: Array = []
var _palette: OptionButton
var _category: OptionButton
var _undo_button: Button
var _redo_button: Button
var edits := History.new()
var _preset: OptionButton
var _play: Button
var _rotate: Button
var _remove: Button
var _add_button: Button
var _status: Label
var _selection: Label
var _storage: PanelContainer
var _name: LineEdit
var _saved: OptionButton
var _feedback: Label
var _private_sync: CheckButton
var _next_id := 1
var _grid_projection: Array = []


func _ready() -> void:
	_build_ui()
	set_process(false)


func bind(kitchen: Node3D, items: Array, value: StringName, keep_history := false) -> void:
	if not keep_history or preset != value or draft != items:
		edits.clear()
	world = kitchen
	draft = items.duplicate(true)
	preset = value
	selected = -1
	adding = false
	_preset.select(Presets.IDS.find(preset))
	_storage.hide()
	_grid_projection.clear()
	set_process(true)
	_refresh()
	show()


func unbind() -> void:
	world = null
	_grid_projection.clear()
	set_process(false)
	queue_redraw()
	hide()


func _t(zh: String, en: String) -> String:
	return zh if TranslationServer.get_locale().begins_with("zh") else en


func _build_ui() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(top)
	top.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	top.offset_left = 20; top.offset_right = -20; top.offset_top = 8; top.offset_bottom = 62
	var title := _label(_t("自由厨房 · 布局编辑", "Free Kitchen · Layout"), 27)
	top.add_child(title)
	var stretch := Control.new()
	stretch.size_flags_horizontal = SIZE_EXPAND_FILL
	stretch.mouse_filter = MOUSE_FILTER_IGNORE
	top.add_child(stretch)
	_preset = OptionButton.new()
	_preset.focus_mode = FOCUS_NONE
	_preset.custom_minimum_size = Vector2(155, 44)
	for key in Presets.IDS:
		_preset.add_item(_t(Presets.TITLES[key], Presets.EN_TITLES[key]))
	_style(_preset)
	top.add_child(_preset)
	top.add_child(_button(_t("应用模板", "Preset"), _apply_preset))
	top.add_child(_button(_t("保存布局", "Layouts"), func(): _storage.visible = not _storage.visible; _refresh_saved()))
	_play = _button(_t("开始做菜", "Cook"), func():
		if Presets.cooking_error(draft).is_empty():
			play_requested.emit(draft.duplicate(true)))
	_style(_play, &"Button")
	top.add_child(_play)
	top.add_child(_button(_t("返回", "Back"), func(): back_requested.emit()))
	_status = _label("", 19)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(_status)
	_status.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	_status.offset_left = 20; _status.offset_right = 355
	_status.offset_top = 65; _status.offset_bottom = 98
	_selection = _label("", 20)
	_selection.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_selection)
	_selection.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_selection.offset_top = -112; _selection.offset_bottom = -75
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 10)
	bottom.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bottom)
	bottom.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	bottom.offset_left = 24; bottom.offset_right = -24; bottom.offset_top = -68; bottom.offset_bottom = -13
	_category = OptionButton.new()
	_category.focus_mode = FOCUS_NONE
	_category.custom_minimum_size = Vector2(96, 46)
	_category.add_item(_t("厨具", "Tools"))
	_category.add_item(_t("食材", "Food"))
	_style(_category)
	bottom.add_child(_category)
	_palette = OptionButton.new()
	_palette.custom_minimum_size = Vector2(210, 48)
	_palette.fit_to_longest_item = false
	_palette.focus_mode = FOCUS_NONE
	_style(_palette)
	_category.item_selected.connect(_fill_palette)
	_fill_palette(0)
	bottom.add_child(_palette)
	_add_button = _button(_t("添加", "Add"), func(): adding = true; selected = -1; _refresh())
	_style(_add_button, &"Button")
	bottom.add_child(_add_button)
	_rotate = _button(_t("旋转", "Rotate"), rotate_selected)
	bottom.add_child(_rotate)
	_remove = _button(_t("删除", "Delete"), delete_selected)
	_style(_remove, &"Berry")
	bottom.add_child(_remove)
	_undo_button = _button(_t("撤销", "Undo"), undo)
	bottom.add_child(_undo_button)
	_redo_button = _button(_t("重做", "Redo"), redo)
	bottom.add_child(_redo_button)
	bottom.add_child(_button(_t("取消", "Cancel"), func(): adding = false; selected = -1; _refresh()))
	_build_storage()


func _fill_palette(category: int) -> void:
	palette.clear()
	_palette.clear()
	if category == 0:
		for type in Presets.TYPES:
			if type in ["crate", "catch"]:
				continue
			palette.append({"type":type,"stock":0})
			_palette.add_item(_t(Presets.TYPES_ZH[type], Presets.TYPES_EN[type]))
	else:
		for item in Presets.all_stocks():
			var type := "catch" if item in Presets.LIVE else "crate"
			palette.append({"type":type,"stock":item})
			var icon := IngredientIcons.for_item(item)
			if icon:
				_palette.add_icon_item(icon, tr(State.ITEM_NAMES[item]))
			else:
				_palette.add_item(tr(State.ITEM_NAMES[item]))
	if not palette.is_empty():
		_palette.select(0)


func _apply_preset() -> void:
	var next: StringName = Presets.IDS[_preset.selected]
	if draft == Presets.default_layout(preset):
		preset_requested.emit(next)
		return
	var confirm := preload("res://ui/game_prompt.gd").new()
	confirm.configure(_t("应用模板", "Apply preset"), _t("将替换当前布局，请先保存需要保留的布局。", "This replaces the current layout. Save it first if you want to keep it."), _t("应用", "Apply"), _t("取消", "Cancel"), true)
	add_child(confirm)
	confirm.confirmed.connect(func(): confirm.queue_free(); preset_requested.emit(next))
	confirm.canceled.connect(confirm.queue_free)
	confirm.open()


func _snapshot() -> Dictionary:
	return {"layout": draft.duplicate(true), "selection": str(draft[selected].id) if selected >= 0 and selected < draft.size() else ""}


func _remember() -> void:
	edits.remember(_snapshot())

func _restore(snapshot: Dictionary) -> void:
	draft = snapshot.layout.duplicate(true)
	selected = -1
	adding = false
	for i in draft.size():
		if draft[i].id == snapshot.selection:
			selected = i
			break
	_emit_change()


func undo() -> void:
	var next := edits.step(_snapshot(),false)
	if not next.is_empty(): _restore(next)


func redo() -> void:
	var next := edits.step(_snapshot(),true)
	if not next.is_empty(): _restore(next)

func _build_storage() -> void:
	_storage = PanelContainer.new()
	_storage.add_theme_stylebox_override("panel", FreeSkin.dark_panel(12.0))
	add_child(_storage)
	_storage.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_storage.offset_left = -425; _storage.offset_right = -20
	_storage.offset_top = 72; _storage.offset_bottom = 372
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	_storage.add_child(box)
	box.add_child(_label(_t("本机布局", "Local layouts"), 24))
	_name = LineEdit.new()
	_name.placeholder_text = _t("布局名称", "Layout name")
	_name.max_length = 32
	_name.text = "layout_1"
	box.add_child(_name)
	_private_sync = CheckButton.new()
	_private_sync.text = _t("未来私有同步（可关闭）", "Future private sync (optional)")
	_private_sync.add_theme_color_override("font_color", IVORY)
	_private_sync.add_theme_color_override("font_hover_color", IVORY)
	_private_sync.add_theme_color_override("font_pressed_color", IVORY)
	_private_sync.button_pressed = true
	_private_sync.tooltip_text = _t("本版仅本机保存，不会上传", "This version saves locally only; nothing is uploaded")
	box.add_child(_private_sync)
	box.add_child(_button(_t("保存到本机", "Save locally"), _save))
	_saved = OptionButton.new()
	_saved.focus_mode = FOCUS_NONE
	_style(_saved)
	box.add_child(_saved)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	row.add_child(_button(_t("加载", "Load"), _load))
	row.add_child(_button(_t("删除存档", "Delete saved"), _confirm_delete))
	row.add_child(_button(_t("关闭", "Close"), _storage.hide))
	_feedback = _label("", 17)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_feedback)
	_storage.hide()


func _refresh_saved() -> void:
	_saved.clear()
	for name in Layout.names():
		_saved.add_item(name)
	_saved.disabled = _saved.item_count == 0


func _save() -> void:
	var ret := Layout.save_named(_name.text.strip_edges(), preset, draft, Layout.DIR, _private_sync.button_pressed)
	if ret == OK:
		layout_saved.emit(Layout.load_named(_name.text.strip_edges()))
	_feedback.text = _t("已保存", "Saved") if ret == OK else _t("保存失败，名称仅支持字母数字与中文", "Save failed: use letters, digits, Chinese, - or _.")
	_refresh_saved()


func _load() -> void:
	if _saved.selected < 0:
		return
	var value := Layout.load_named(_saved.get_item_text(_saved.selected))
	if value.is_empty() or StringName(value.preset) not in Presets.IDS or not Presets.validate(value.stations).is_empty():
		_feedback.text = _t("布局文件无效", "Invalid layout file")
		return
	_private_sync.button_pressed = bool(value.get("private_sync", true))
	_name.text = _saved.get_item_text(_saved.selected)
	load_requested.emit(StringName(value.preset), value.stations)


func _confirm_delete() -> void:
	if _saved.selected < 0:
		return
	var name := _saved.get_item_text(_saved.selected)
	var dialog := preload("res://ui/game_prompt.gd").new()
	dialog.configure(_t("删除存档", "Delete saved layout"), name, _t("删除", "Delete"), _t("取消", "Cancel"), true)
	add_child(dialog)
	dialog.confirmed.connect(func(): Layout.delete_named(name); _refresh_saved(); dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.open()


func select_cell(cell: Vector2i) -> bool:
	if not Layout.inside(cell):
		return false
	var at := Layout.occupied(draft, cell)
	if adding:
		if at >= 0 or not Layout.can_place(draft, cell) or _palette.selected < 0:
			_selection.text = _t("该处无法放置", "Cell unavailable")
			return false
		var choice: Dictionary = palette[_palette.selected]
		return add_at(choice.type, int(choice.stock), cell)
	var plan := Layout.edit_plan(draft, selected, at, cell, false)
	match plan.action:
		Layout.Core.Edit.SELECT:
			selected = Layout.Core.commit_plan(draft,plan)
			_refresh()
			return true
		Layout.Core.Edit.MOVE:
			_remember()
			selected = Layout.Core.commit_plan(draft,plan)
			_emit_change()
			return true
	if selected >= 0:
		_selection.text = _t("该处无法放置", "Cell unavailable")
	return false


func add_at(type: String, stock: int, cell: Vector2i) -> bool:
	if not Layout.can_place(draft, cell):
		return false
	var used := {}
	for item in draft:
		used[item.id] = true
	while used.has("custom_%d" % _next_id):
		_next_id += 1
	var r := Layout.record("custom_%d" % _next_id, type, stock, cell)
	var candidate := draft.duplicate(true)
	candidate.append(r)
	var invalid := Presets.validate(candidate)
	if not invalid.is_empty():
		return false
	_remember()
	draft.append(r)
	_next_id += 1
	selected = draft.size()-1
	adding = false
	_emit_change()
	return true


func rotate_selected() -> void:
	if selected < 0:
		return
	var plan := Layout.edit_plan(draft, selected, -1, Layout.cell_of(draft[selected]), true)
	if plan.action != Layout.Core.Edit.ROTATE:
		return
	_remember()
	selected = Layout.Core.commit_plan(draft,plan)
	_emit_change()


func delete_selected() -> void:
	if selected < 0:
		return
	_remember()
	draft.remove_at(selected)
	selected = -1
	_emit_change()


func _emit_change() -> void:
	changed.emit(draft.duplicate(true))
	_refresh()


func _refresh() -> void:
	var error := Presets.cooking_error(draft)
	_status.text = _t("可开始 · %d 道菜", "Ready · %d recipes") % Presets.available_recipes(draft).size() if error.is_empty() else _t("检查通道与设备", "Check route and equipment")
	_status.tooltip_text = _t("中间保留入口", "Keep entry clear") if error.is_empty() else error
	_status.modulate = Color.WHITE if error.is_empty() else Color("#ffbe96")
	_play.disabled = not error.is_empty()
	_rotate.disabled = selected < 0
	_remove.disabled = selected < 0
	_undo_button.disabled = edits.past.is_empty()
	_redo_button.disabled = edits.future.is_empty()
	if adding:
		_selection.text = _t("选择空格放置设备", "Tap an empty tile to place")
	elif selected >= 0:
		_selection.text = _t("选择空格移动 · 已选中 ", "Tap empty tile to move · ") + _station_name(draft[selected])
	else:
		_selection.text = _t("点击设备选中，点击空格移动或添加", "Tap equipment to select; tap empty tile to move/add")
	queue_redraw()


func _station_name(r: Dictionary) -> String:
	if int(r.stock):
		return tr(State.ITEM_NAMES[int(r.stock)])
	return _t(Presets.TYPES_ZH.get(r.type, r.type), Presets.TYPES_EN.get(r.type, r.type))


func _unhandled_input(event: InputEvent) -> void:
	if world == null or not is_visible_in_tree() or _storage.visible:
		return
	var clicked: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	clicked = clicked or (event is InputEventScreenTouch and event.pressed)
	if not clicked:
		return
	var screen: Vector2 = event.position
	var camera: Camera3D = world.camera
	var origin := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	if absf(direction.y) < .0001:
		return
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 50.0, 1)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(query)
	var cell := Layout.cell_at(origin + direction * (-origin.y / direction.y))
	if hit.has("collider"):
		var collider: Object = hit.collider
		var station_id: Variant = collider.get("station_id") if collider is StaticBody3D else null
		if station_id != null:
			for r in draft:
				if r.id == String(station_id):
					cell = Layout.cell_of(r)
					break
	if Layout.inside(cell):
		select_cell(cell)
		get_viewport().set_input_as_handled()


func _draw() -> void:
	if not is_instance_valid(world):
		return
	var camera: Camera3D = world.camera
	var occupied_cells := {}
	for item in draft:
		occupied_cells[Layout.cell_of(item)] = true
	var selected_cell := Layout.cell_of(draft[selected]) if selected >= 0 else Vector2i(-1,-1)
	for z in Layout.ROWS:
		for x in Layout.COLS:
			var cell := Vector2i(x,z)
			var chosen := selected_cell == cell
			if occupied_cells.has(cell) and not chosen:
				continue
			var p := Layout.point(cell) + Vector3.UP * (.84 if chosen else .025)
			var points := PackedVector2Array()
			for corner in [Vector3(-.54,0,-.54),Vector3(.54,0,-.54),Vector3(.54,0,.54),Vector3(-.54,0,.54)]:
				points.append(camera.unproject_position(p + corner))
			var color := Color("#fff4bdde") if chosen else Color("#fffcf270")
			if cell in Layout.RESERVED:
				color = Color("#ffc44780")
			elif not chosen and (adding or selected >= 0):
				color = Color("#76e4dc9a")
			draw_colored_polygon(points, Color(color, .12 if chosen or adding or selected >= 0 else .055))
			points.append(points[0])
			draw_polyline(points, color, 3.5 if chosen else 1.2, true)


# Selection/layout changes already call _refresh(). Only project the grid
# again when the camera or the viewport actually changes, not at idle FPS.
func _update_grid_projection() -> bool:
	if not is_instance_valid(world) or not is_visible_in_tree():
		return false
	var camera: Camera3D = world.camera
	var projection := [camera.get_instance_id(), camera.global_transform, camera.projection,
		camera.fov, camera.size, camera.frustum_offset, camera.h_offset, camera.v_offset,
		camera.keep_aspect, camera.get_viewport().get_visible_rect(), get_global_transform_with_canvas()]
	if projection == _grid_projection:
		return false
	_grid_projection = projection
	queue_redraw()
	return true


func _process(_delta: float) -> void:
	_update_grid_projection()


func _label(value: String, size_px: int) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", IVORY)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label


func _style(button: BaseButton, variant := &"Paper") -> void:
	# OptionButton has its own shared dropdown styling, arrows and padding.
	# All ordinary buttons inherit the existing Button/Paper/Berry variations.
	button.theme_type_variation = &"" if button is OptionButton or variant == &"Button" else variant


func _button(title: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size = Vector2(78, 46)
	_style(b)
	b.pressed.connect(action)
	return b
