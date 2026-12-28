extends CanvasLayer
const Language = preload("res://modes/restaurant/ui/language.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const INK = Color("273c40")
const PAPER = Color("fff7e6")
const MINT = Color("76e4cc")
const SUN = Color("ffd278")
const ORANGE = Color("f2a354")
const UI_THEME = preload("res://assets/ui/moon_dock_theme.tres")
signal command(action: String, arg: String)
var embedded := false
var party_size := 0
var root = Control.new()
var font: Font = UI_THEME.default_font
var page = ""
const Layout = preload("res://modes/restaurant/building/layout.gd")
const Day = preload("res://modes/restaurant/rules/day.gd")
const Economy = preload("res://modes/restaurant/rules/economy.gd")
var store
var controls
var players = 1
var family = 0
var theme_index = 0
var layout_index = 0
var seed_value = 1
var slot = 1
var binding = []
var progress_bar
var touch_enabled = OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()
var market_status
var ambience = .5
var status: Label
var stats: Label
var toast: Label
var info: Label
var until = 0
var settings = ConfigFile.new()


func _ready():
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UI_THEME
	settings.load("user://restaurant/settings.cfg")
	Language.install(TranslationServer.get_locale())


func english():
	return TranslationServer.get_locale().begins_with("en")


# Use the shared theme's measured borders and shadows; keep original spacing.
func panel_style(bg: Color) -> StyleBoxFlat:
	var variation := &"Chip" if bg == INK else &"DialogPanel"
	var b := UI_THEME.get_stylebox(&"panel", variation).duplicate() as StyleBoxFlat
	b.content_margin_left = 18
	b.content_margin_right = 18
	b.content_margin_top = 10
	b.content_margin_bottom = 10
	return b


func clear(name_page: String, dim := false):
	if controls:
		controls.touch = null
	page = name_page
	for node in root.get_children():
		root.remove_child(node)
		node.queue_free()
	if dim:
		var wash = ColorRect.new()
		root.add_child(wash)
		wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wash.color = Color(.10, .16, .17, .58)


func panel(pos: Vector2, width: float, bg := PAPER, align := Control.PRESET_TOP_LEFT):
	var base = PanelContainer.new()
	root.add_child(base)
	base.custom_minimum_size.x = width
	base.add_theme_stylebox_override("panel", panel_style(bg))
	base.set_anchors_and_offsets_preset(align)
	base.grow_horizontal = (
		Control.GROW_DIRECTION_BOTH
		if base.anchor_left == .5
		else Control.GROW_DIRECTION_BEGIN if base.anchor_left == 1 else Control.GROW_DIRECTION_END
	)
	base.grow_vertical = (
		Control.GROW_DIRECTION_BOTH
		if base.anchor_top == .5
		else Control.GROW_DIRECTION_BEGIN if base.anchor_top == 1 else Control.GROW_DIRECTION_END
	)
	base.position += pos
	var col = VBoxContainer.new()
	base.add_child(col)
	col.add_theme_constant_override("separation", 9)
	return col


func label(col, value: String, size := 20, tint := INK, center := true) -> Label:
	var l = Label.new()
	l.text = tr(value)
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", tint)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(l)
	return l


func button(col, value: String, fn: Callable, bg := MINT) -> Button:
	var b = Button.new()
	b.text = tr(value).replace("↵", "⏎")
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 45
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 18)
	b.theme_type_variation = &"Paper" if bg == MINT else &""
	b.pressed.connect(fn)
	col.add_child(b)
	return b


func action(col, value: String, key: String, arg := "", color := MINT):
	var control: Button = button(col, value, command.emit.bind(key, arg), color)
	if key in ["leave", "restart", "sell"] or (key == "campaign" and page == "replace"):
		control.theme_type_variation = &"Berry"
	elif key in ["guide", "filter", "copy", "hold", "refresh", "theme", "discount"]:
		control.theme_type_variation = &"Quiet"
	return control


func row(col):
	var r = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	col.add_child(r)
	return r


func field(col, value: String, hint: String, limit := 64):
	var f = LineEdit.new()
	f.text = value
	f.max_length = limit
	f.placeholder_text = tr(hint)
	f.add_theme_font_override("font", font)
	f.add_theme_font_size_override("font_size", 19)
	col.add_child(f)
	return f


func home():
	if embedded:
		command.emit("leave", "")
	else:
		headquarters()


func quick():
	clear("quick", true)
	var col = panel(Vector2.ZERO, 460, PAPER, Control.PRESET_CENTER)
	label(col, "三日快玩", 28)
	pick(col, ["1 人", "2 人", "3 人", "4 人"], players-1, func(i): players = i+1)
	action(col, "开始营业 ↵", "quick", "", ORANGE)
	button(col, "返回", home)


func hud(s: Dictionary, owner: bool, mode: String):
	clear("hud")
	var top = panel(Vector2(0, 10), 680, INK, Control.PRESET_CENTER_TOP)
	stats = label(top, "", 19, SUN)
	var bottom = panel(Vector2(0, -10), 710, INK, Control.PRESET_CENTER_BOTTOM)
	info = label(bottom, "", 16, PAPER)
	toast = label(root, "", 20, SUN)
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.position.y = 65
	toast.add_theme_color_override("font_outline_color", INK)
	toast.add_theme_constant_override("outline_size", 4)
	var safe := preload("res://ui/screen_layout.gd").safe_rect(root)
	var upper_left := safe.position + Vector2(12, 60)
	var upper_right := Vector2(safe.end.x - root.size.x - 12, safe.position.y + 66)
	if s.phase == "prep":
		# Keep the equipment controls above the shared following joystick's touch zone.
		var shop = panel(
			upper_left if touch_enabled else Vector2(12, 0),
			294 if touch_enabled else 174, PAPER,
			Control.PRESET_TOP_LEFT if touch_enabled else Control.PRESET_CENTER_LEFT
		)
		label(shop, "设备商店", 19)
		var offers = shop
		if touch_enabled:
			offers = GridContainer.new()
			offers.columns = 2
			offers.add_theme_constant_override("h_separation", 8)
			offers.add_theme_constant_override("v_separation", 8)
			shop.add_child(offers)
		for key in s.offers.slice(0, 2 if touch_enabled and s.mode != "quick" else 4):
			var title = "净盘 ×2" if key == "plates" else Menu.MACHINES[key][0]
			action(offers, "%s   $%d" % [tr(title), Economy.price(s, key)], "buy", key, SUN)
		if s.mode != "quick":
			action(shop, "采购 / 研究", "shop")
			var manage = row(shop) if touch_enabled else shop
			action(manage, "卖出目标", "sell")
			action(manage, "升级目标", "upgrade")
		if owner:
			action(shop, "开始营业 ↵", "advance", "", ORANGE)
	var right = panel(
		upper_right if touch_enabled else Vector2(-12, 0), 164, PAPER,
		Control.PRESET_TOP_RIGHT if touch_enabled else Control.PRESET_CENTER_RIGHT
	)
	label(right, mode, 17)
	if not touch_enabled:
		label(right, "WASD 移动\nE 拿放 / 点餐\n空格 洗盘\nShift 冲刺", 15)
	if not touch_enabled and mode.begins_with("同屏"):
		label(right, "P2  方向键\n/ 拿放   0 洗盘\n. 旋转", 15)
	if s.phase == "prep":
		label(right, "面向家具旋转" if touch_enabled else "Q 旋转家具", 15)
		if s.mode != "quick":
			action(right, "抓取过滤", "filter")
			action(right, "复制目标", "copy")
	else:
		progress_bar = ProgressBar.new()
		progress_bar.max_value = s.total
		progress_bar.show_percentage = false
		progress_bar.custom_minimum_size.y = 12
		right.add_child(progress_bar)
	action(right, "菜谱" if touch_enabled else "菜谱  Tab", "guide")
	action(right, "暂停" if owner else "退出房间", "pause" if owner else "leave", "", SUN)

	if touch_enabled:
		var touch = preload("res://modes/restaurant/ui/touch.gd").new()
		controls.touch = touch
		touch.prep = s.phase == "prep"
		var preferences := ConfigFile.new()
		preferences.load(preload("res://ui/preferences.gd").FILE)
		touch.sensitivity = clampi(preferences.get_value("game", "sensitivity", 1), 0, 2)
		root.add_child(touch)
		touch.pressed.connect(func(key): command.emit("touch", key))


func update(s: Dictionary, context: String):
	if page != "hud":
		return
	var progress = "准备开店"
	if s.phase == "open":
		progress_bar.value = s.spawned
		progress = (
			"收尾"
			if s.spawned >= s.total
			else "到店 %d/%d · 下批 %ds" % [s.spawned, s.total, ceili(s.next)]
		)
	stats.text = (
		"第 %d / %s 天     ·     %s     ·     $ %d     ·     信誉 %d     ·     已服务 %d"
		% [
			s.day,
			"∞" if s.endless or s.mode == "practice" else str(s.limit),
			progress,
			s.money,
			s.rep,
			s.served
		]
	)
	if english():
		var state_text = (
			"Prep"
			if s.phase == "prep"
			else "%d/%d · Next %ds" % [s.spawned, s.total, maxi(0, ceili(s.next))]
		)
		stats.text = (
			"Day %d   ·   %s   ·   $%d   ·   Reputation %d   ·   Served %d"
			% [s.day, state_text, s.money, s.rep, s.served]
		)
		info.text = "Face a station to interact    ·    Hold Work to clean    ·    Recipes for instructions"
	else:
		info.text = context if not touch_enabled else "面向目标拿放 · 长按工作 · 菜谱查看加工步骤"
	if Time.get_ticks_msec() > until:
		toast.text = ""


func notify(message: String):
	if page == "market" and is_instance_valid(market_status):
		market_status.text = message
	if page == "hud" and message != "":
		toast.text = message
		until = Time.get_ticks_msec() + 1900


func overlay(s: Dictionary, owner: bool):
	clear("overlay", true)
	var col = panel(Vector2.ZERO, 430, PAPER, Control.PRESET_CENTER)
	var title = (
		"暂停营业"
		if s.paused
		else {"won": "三日挑战成功", "lost": "信誉耗尽", "summary": "今日打烊"}.get(s.phase, "准备中")
	)
	if s.phase == "won" and s.mode == "career":
		title = "十二日经营成功"
	label(col, title, 32)
	label(
		col,
		(
			(
				"Day %d   ·   Income $%d\nServed %d   ·   Lost %d\nBalance $%d"
				if english()
				else "第 %d 天   ·   今日收入 $%d\n累计服务 %d 人   ·   流失 %d 人\n余额 $%d"
			)
			% [s.day, s.income, s.served, s.missed, s.money]
		),
		20
	)
	if s.mode == "career":
		label(col, "小费 $%d    采购 $%d    净收入 $%d" % [s.tips, s.cost, s.income - s.cost], 16)
	if owner:
		if s.paused:
			action(col, "继续", "pause", "", SUN)
		elif s.phase == "summary":
			if s.pending:
				label(col, "为餐厅选一项长期改变", 18)
				for key in s.pending:
					action(col, Day.EVENTS.get(key, Day.REPEAT.get(key, "")), "choose", key)
			else:
				action(col, "准备下一天", "advance", "", SUN)
		elif s.phase == "won" and s.mode == "career":
			action(col, "继续无限经营", "endless", "", SUN)
		action(col, "重新开局", "restart", "", SUN)
	else:
		label(col, "等待房主操作", 17)
	action(col, "返回地图" if owner else "退出房间", "leave", "", ORANGE)


func options(mode := "career"):
	return {
		"mode": mode,
		"family": family,
		"layout": layout_index,
		"theme": theme_index,
		"seed": seed_value,
		"slot": slot
	}


func pick(col, titles, selected, callback):
	var b = OptionButton.new()
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 19)
	b.get_popup().add_theme_font_override("font", font)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 42
	for text in titles:
		b.add_item(tr(text))
	b.select(selected)
	b.item_selected.connect(callback)
	col.add_child(b)
	return b


func headquarters():
	clear("hq", true)
	var col = panel(Vector2.ZERO, 710, PAPER, Control.PRESET_CENTER)
	label(col, "餐厅总部   /   十二日经营", 27)
	label(
		col,
		(
			(
				"Best day %d   ·   Wins %d   ·   Menus %d/8"
				if english()
				else "最佳第 %d 天    ·    通关 %d 次    ·    已经营 %d / 8 种菜系"
			)
			% [store.profile.best, store.profile.wins, store.profile.menus.size()]
		),
		16
	)
	label(col, "新分店奖励    第 3 天 +1 净盘    ·    第 6 天 +$10    ·    通关 +1 信誉", 15)
	var line = row(col)
	pick(line, Menu.Book.FAMILIES, family, func(i): family = i)
	pick(line, Layout.NAMES, layout_index, func(i): layout_index = i)
	pick(line, Layout.TITLES, theme_index, func(i): theme_index = i)
	line = row(col)
	if party_size:
		players = party_size
		label(line, "%dP" % players)
	else:
		pick(line, ["1 人", "2 人", "3 人", "4 人"], players - 1, func(i): players = i + 1)
	pick(line, ["存档一", "存档二", "存档三"], slot - 1, func(i): slot = i + 1)
	var seed_field = field(line, str(seed_value), "种子", 8)
	seed_field.custom_minimum_size.x = 133
	seed_field.text_changed.connect(func(v): seed_value = clampi(int(v), 0, 99999999))
	button(
		line,
		"随机种子",
		func():
			seed_value = randi_range(1, 99999999)
			seed_field.text = str(seed_value)
	)
	label(col, "选择菜系、户型、装修和人数。三人及以上同屏需额外手柄。", 16)
	line = row(col)
	button(line, "新开分店", new_run, ORANGE)
	action(line, "自由练习", "practice")
	action(line, "三日快玩", "quick")
	label(col, "继续经营   ·   每天开店前自动保存", 18)
	for i in range(1, 4):
		var saved = store.read("slot_" + str(i))
		line = row(col)
		var title = ("%d   Empty" if english() else "%d    空存档") % i
		if saved:
			title = (
				(
					"%d   %s   ·   Day %d   ·   %dP   $%d"
					if english()
					else "%d    %s   ·   第 %d 天   ·   %d 人    $%d"
				)
				% [i, tr(Menu.Book.FAMILIES[saved.family]), saved.day, saved.players, saved.money]
			)
		var text = label(line, title, 17, INK, false)
		text.custom_minimum_size = Vector2(370, 42)
		if saved:
			action(line, "继续", "load", str(i)).disabled = party_size > 0 and saved.players != party_size

	line = row(col)
	button(line, "键盘设置", bindings)
	button(line, "返回", home)


func new_run():
	if store.read("slot_" + str(slot)).is_empty():
		command.emit("campaign", "")
	else:
		clear("replace", true)
		var col = panel(Vector2.ZERO, 410, PAPER, Control.PRESET_CENTER)
		label(col, "存档 %d 已有分店" % slot, 23)
		action(col, "覆盖并开店", "campaign", "", ORANGE)
		button(col, "返回", headquarters)


func guide(s):
	clear("guide", true)
	var col = panel(Vector2.ZERO, 760, PAPER, Control.PRESET_CENTER)
	label(col, tr(Menu.Book.FAMILIES[s.family]) + "   /   " + tr("菜谱"), 26)
	var ids = Menu.family(s.family)
	for id in ids.slice(0, 2 if s.mode == "quick" else 5):
		label(col, tr(Menu.ITEMS[id][0]) + "   $" + str(Menu.PRICES[id]), 18, INK, false)
		var desc = label(col, Menu.guide(id), 16, INK, false)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(col, "砧板按住工作键，其余设备自动工作。备餐台合并后最后加入净盘。", 16)
	label(col, "牛排出炉后每 2 秒增加一档熟度。营业时查看菜谱，时间照常流逝。", 15)
	action(col, "返回餐厅", "back")


func market(s):
	clear("market", true)
	var col = panel(Vector2.ZERO, 730, PAPER, Control.PRESET_CENTER)
	label(
		col,
		(
			("Market   /   $%d    ·    %s" if english() else "每日采购   /   $%d    ·    %s")
			% [s.money, tr(Layout.TITLES[s.theme])]
		),
		24
	)
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size.y = 304
	col.add_child(scroll)
	var cards = VBoxContainer.new()
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cards)
	for key in s.offers:
		var line = row(cards)
		var name_text = "净盘 ×2" if key == "plates" else Menu.MACHINES[key][0]
		label(line, name_text, 18, INK, false).custom_minimum_size.x = 260
		action(
			line, ("Buy $%d" if english() else "购买  $%d") % Economy.price(s, key), "buy", key, SUN
		)
		action(line, "取消保留" if s.hold == key else "留到明天", "hold", key)
	var tools = row(col)
	action(tools, "刷新 $5", "refresh")
	action(tools, "更换主题 $10", "theme")
	action(tools, "研究折扣 $15", "discount")
	label(col, "研究台支持升级、复制和折扣。面向目标后在准备界面使用。", 16)
	market_status = label(col, "抓取臂从背后取物并沿箭头投放，组合器等配料齐再输出。", 16)
	action(col, "返回餐厅", "back", "", ORANGE)


func bindings():
	clear("bindings", true)
	var col = panel(Vector2.ZERO, 540, PAPER, Control.PRESET_CENTER)
	label(col, "键盘设置   /   P1   ·   P2", 24)
	for i in controls.NAMES.size():
		var line = row(col)
		label(line, controls.NAMES[i], 17).custom_minimum_size.x = 108
		for p in 2:
			button(line, OS.get_keycode_string(controls.keys[p][i]), listen.bind(p, i))
	status = label(col, "点击按键后输入新键，Esc 取消", 16)
	button(col, "返回", headquarters)


func listen(p, i):
	binding = [p, i]
	status.text = "等待新按键…"


func rebind(code):
	if binding.is_empty():
		return
	if (
		code != KEY_ESCAPE
		and code not in [KEY_ENTER, KEY_TAB]
		and not controls.keys[0].has(code)
		and not controls.keys[1].has(code)
	):
		controls.keys[binding[0]][binding[1]] = code
		settings.set_value("controls", "keys", controls.keys)
		settings.save("user://restaurant/settings.cfg")
	binding.clear()
	bindings()
