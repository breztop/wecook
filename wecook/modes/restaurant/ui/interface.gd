extends CanvasLayer
const Seed := preload("res://modes/restaurant/data/restaurant_seed.gd")
const Language = preload("res://modes/restaurant/ui/language.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const INK = Color("273c40")
const PAPER = Color("fff7e6")
const MINT = Color("76e4cc")
const SUN = Color("ffd278")
const ORANGE = Color("f2a354")
const UI_THEME = preload("res://assets/ui/moon_dock_theme.tres")
signal command(action: String, arg: String)
signal view_changed(value: float)
var view_value := 3.0
var individual_view := false
var embedded := false
var party_size := 0
var root = Control.new()
var font: Font = UI_THEME.default_font
var page = ""
const Layout = preload("res://modes/restaurant/building/layout.gd")
const Tutorial := preload("res://modes/restaurant/data/tutorial_course.gd")
const Day = preload("res://modes/restaurant/rules/day.gd")
const Economy = preload("res://modes/restaurant/rules/economy.gd")
const Service = preload("res://modes/restaurant/customers/service.gd")
var store
var controls
var players = 1
var family = 0
var theme_index = 0
var layout_index = 0
var tutorial_chapter := 1
var seed_value = 1
var seed_notice := ""
const RUN_VARIANTS := ["timed", "timed", "endless", "seeded"]
const RUN_LENGTHS := [10, 20, 12, 12]
var run_variant := 3
var slot = 1
var binding = []
var progress_bar
var touch_enabled = OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()
var market_status
var market_feedback := ""
var market_scroll: ScrollContainer
var market_offers: Array = []
var ambience = .5
var status: Label
var stats: Label
var reputation: Label
var served_count: Label
var queue_summary: Label
var balance: Label
var toast: Label
var status_cards: Array[Panel] = []
var _status_cache := {}
var status_strip: Control
var until = 0
var settings = ConfigFile.new()
var _tutorial: Label
var _tutorial_panel: Panel
var _edit_controls: HBoxContainer
var _hud_shop: Control
var _hud_right: Control


func _ready():
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UI_THEME
	root.resized.connect(_position_hud_sides)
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
	_tutorial = null
	_tutorial_panel = null
	_hud_shop = null
	_edit_controls = null
	_hud_right = null
	status_cards.clear()
	_status_cache.clear()
	status_strip = null
	queue_summary = null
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
	label(col, "%02d  %s" % [tutorial_chapter,tr(Tutorial.NAMES[tutorial_chapter-1])], 28)
	label(col,tr(Tutorial.LESSONS[tutorial_chapter-1]),18)
	var days: int=Tutorial.CUSTOMERS[tutorial_chapter-1].size()
	if tutorial_chapter==1:
		label(col,"2 guests/day · 3 days · 6 salads" if english() else "每天2客 · 共3天 · 6份沙拉",16)
	else:
		label(col," / ".join(Tutorial.CUSTOMERS[tutorial_chapter-1].map(func(n): return str(n))) + "  ·  " + (("%d days" if english() else "%d天") % days),16)
	if tutorial_chapter==6:label(col,"~20 min · 3 pizzas · groups & takeaway" if english() else "约20分 · 三种披萨 · 团体与外带",16)
	if tutorial_chapter==9:label(col,"~18 min · crab & lobster · two steamers" if english() else "约18分 · 螃蟹与龙虾 · 双蒸笼",16)
	if tutorial_chapter==10:label(col,"~20 min · three wraps · rice & fillings" if english() else "约20分 · 三种卷饼 · 米饭与配料",16)
	if store and store.profile.get("lesson_records",{}) is Dictionary:
		var record:Dictionary=store.profile.get("lesson_records",{}).get(str(Tutorial.stop_for_chapter(tutorial_chapter)),{})
		if not record.is_empty():
			var total:=Tutorial.total_customers(tutorial_chapter)
			label(col,("Completed · %d/%d" if english() else "已完成 · %d/%d")%[record.served,total],16)
	if party_size:
		players = party_size
		label(col, "%dP" % players)
	else:
		pick(col, ["1 人", "2 人", "3 人", "4 人"], players-1, func(i): players = i+1)
	action(col, "开始营业 ↵", "quick", "", ORANGE)
	button(col, "返回", home)


func _hud_ticket(parent: Control, width: float, variation: StringName, size: int) -> Label:
	var ticket := PanelContainer.new()
	ticket.theme_type_variation = variation
	ticket.custom_minimum_size = Vector2(width, 46)
	parent.add_child(ticket)
	var content := label(ticket, "", size, INK)
	content.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return content


func hud(s: Dictionary, owner: bool, mode: String, actor := -1):
	clear("hud")
	# Match the campaign HUD's separate paper tickets and yellow score
	# badge, rather than a full dark-green status banner.
	var top_cards := HBoxContainer.new()
	root.add_child(top_cards)
	top_cards.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top_cards.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top_cards.add_theme_constant_override("separation", 8)
	top_cards.position.y = 10
	stats = _hud_ticket(top_cards, 226, &"Ticket", 19)
	# The beginner cannot purchase equipment; its scarce clean plates
	# matter for the next action, not its cash balance.
	var opening:bool=s.mode=="quick" and s.chapter==1
	balance = _hud_ticket(top_cards, 112, &"Honey", 18 if opening else 21)
	reputation = _hud_ticket(top_cards, 108, &"Ticket", 18)
	served_count = _hud_ticket(top_cards, 110, &"Ticket", 18)
	status_strip = Control.new()
	status_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(status_strip)
	var ids := [actor] if actor >= 0 else range(s.players)
	for p in ids:
		var card := preload("res://ui/player_status.tscn").instantiate() as Panel
		status_strip.add_child(card)
		card.get_node("Player").text = "P%d" % (p + 1)
		if p > 0:
			card.get_node("Player").add_theme_color_override("font_color",Color("#d34d3a"))
		status_cards.append(card)
	_layout_status()
	toast = label(root, "", 20, SUN)
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.position.y = 65
	toast.add_theme_color_override("font_outline_color", INK)
	toast.add_theme_constant_override("outline_size", 4)
	if s.mode == "quick":
		# Existing paper-ticket palette, without an interactive control.
		_tutorial_panel = Panel.new()
		_tutorial_panel.theme_type_variation = &"Ticket"
		_tutorial_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(_tutorial_panel)
		_tutorial = label(_tutorial_panel,"",20,INK)
		_tutorial.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		_tutorial.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tutorial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tutorial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_tutorial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var safe := preload("res://ui/screen_layout.gd").safe_rect(root)
	var upper_left := safe.position + Vector2(12, 60)
	var upper_right := Vector2(safe.end.x - root.size.x - 12, safe.position.y + 66)
	if s.phase == "prep":
		# Keep the equipment controls above the shared following joystick's touch zone.
		var shop = panel(
			upper_left if touch_enabled else Vector2(32, 0),
			294 if touch_enabled else 174, PAPER,
			Control.PRESET_TOP_LEFT if touch_enabled else Control.PRESET_CENTER_LEFT
		)
		_hud_shop = shop.get_parent()
		# The first lesson is only moving one decor and serving two guests
		# per day; player purchase choices start in the next lesson.
		var first_lesson:bool=s.mode=="quick" and s.get("chapter",1)==1
		label(shop, "准备营业" if first_lesson else "设备商店", 19)
		var offers = shop
		if touch_enabled and not first_lesson:
			offers = GridContainer.new()
			offers.columns = 2
			offers.add_theme_constant_override("h_separation", 8)
			offers.add_theme_constant_override("v_separation", 8)
			shop.add_child(offers)
		var shortcut_count := 2 if touch_enabled and s.mode != "quick" else 4
		for key in ([] if first_lesson else s.offers.slice(0, shortcut_count)):
			var title = "净盘 ×2" if key == "plates" else Menu.MACHINES[key][0]
			action(offers, "%s   $%d" % [tr(title), Economy.price(s, key)], "buy", key, SUN)
		if not first_lesson and s.mode == "quick" and s.offers.size() > shortcut_count:
			var all_offers:Button = action(shop, "全部设备", "shop")
			all_offers.name = "ShopAllOffers"
		if s.mode != "quick":
			action(shop, "采购 / 研究", "shop")
			var manage = row(shop) if touch_enabled else shop
			action(manage, "卖出目标", "sell")
			action(manage, "升级目标", "upgrade")
		if owner and s.mode != "quick":
			# Keep undo/redo out of the shop/joystick column. The upper-left
			# top strip has room without moving the three main action buttons.
			_edit_controls = row(root)
			_edit_controls.position = Vector2(12,8)
			for button in [action(_edit_controls,"撤销","undo_layout"),action(_edit_controls,"重做","redo_layout")]:
				button.custom_minimum_size = Vector2(76,42)
		if owner:
			action(shop, "开始营业 ↵", "advance", "", ORANGE)
	var right = panel(
		upper_right if touch_enabled else Vector2(-32, 0), 164, PAPER,
		Control.PRESET_TOP_RIGHT if touch_enabled else Control.PRESET_CENTER_RIGHT
	)
	_hud_right = right.get_parent()
	label(right, mode, 17)
	if Day.DAILY.has(s.get("daily", "")):
		label(right, tr(Day.DAILY[s.daily]).split("·")[0].strip_edges(), 15, ORANGE)
	if individual_view:
		var view_row = row(right)
		label(view_row, "View", 16)
		var slider := HSlider.new()
		slider.name = "RestaurantView"
		slider.min_value = 0
		slider.max_value = 3
		slider.step = .1
		slider.value = view_value
		slider.custom_minimum_size.y = 36
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		view_row.add_child(slider)
		slider.value_changed.connect(func(value):
			view_value = value
			view_changed.emit(value)
		)
	if not touch_enabled:
		label(right, "WASD 移动\nE / 空格 交互\nQ 投掷 / 旋转\nShift 冲刺", 15)
	if not touch_enabled and mode.begins_with("同屏"):
		label(right, "P2  方向键\n/ 或 0 交互\n. 投掷 / 旋转", 15)
	if s.phase == "prep":
		if not touch_enabled:
			label(right, "Q 旋转家具", 15)
		if s.mode != "quick":
			action(right, "抓取过滤", "filter")
			action(right, "复制目标", "copy")
	else:
		progress_bar = ProgressBar.new()
		progress_bar.max_value = s.total
		progress_bar.show_percentage = false
		progress_bar.custom_minimum_size.y = 12
		right.add_child(progress_bar)
		queue_summary = label(right, "", 15)
	action(right, "菜谱" if touch_enabled else "菜谱  Tab", "guide")
	action(right, "暂停" if owner else "退出房间", "pause" if owner else "leave", "", SUN)

	if touch_enabled:
		for control in right.get_children():
			if control is Button:
				control.custom_minimum_size.y = 42
		var touch = preload("res://modes/restaurant/ui/touch.gd").new()
		controls.touch = touch
		touch.prep = s.phase == "prep"
		var preferences := ConfigFile.new()
		preferences.load(preload("res://ui/preferences.gd").FILE)
		touch.sensitivity = clampi(preferences.get_value("game", "sensitivity", 1), 0, 2)
		root.add_child(touch)
		touch.pressed.connect(func(key): command.emit("touch", key))
	_position_hud_sides.call_deferred()


func _layout_status() -> void:
	if not is_instance_valid(status_strip) or status_cards.is_empty():
		return
	var safe := preload("res://ui/screen_layout.gd").safe_rect(root)
	var width := 390.0 * status_cards.size() - 8.0
	var factor := minf(1.0, (safe.size.x * (.70 if touch_enabled else .96)) / width)
	status_strip.scale = Vector2.ONE * factor
	status_strip.position = Vector2(safe.get_center().x - width * factor * .5, safe.end.y - 78 * factor)
	for i in status_cards.size():
		status_cards[i].position = Vector2(390 * i, 0)


func _position_hud_sides() -> void:
	if not is_instance_valid(root) or not root.is_inside_tree():return
	_layout_status()
	if page != "hud":
		return
	var safe := preload("res://ui/screen_layout.gd").safe_rect(root)
	if is_instance_valid(_edit_controls): _edit_controls.position = safe.position + Vector2(12,8)
	if touch_enabled:
		if is_instance_valid(_hud_shop):
			_hud_shop.position = safe.position + Vector2(12, 60)
		if is_instance_valid(_hud_right):
			_hud_right.position = Vector2(safe.end.x - 12 - _hud_right.size.x, safe.position.y + 66)
	if is_instance_valid(_tutorial):
		var left := safe.position.x + 12.0
		var right := safe.end.x - 12.0
		if touch_enabled and is_instance_valid(_hud_shop):
			left = maxf(left,_hud_shop.position.x+_hud_shop.size.x+8)
		if touch_enabled and is_instance_valid(_hud_right):
			right = minf(right,_hud_right.position.x-8)
		var available := maxf(150.0,right-left)
		var desired := font.get_string_size(_tutorial.text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x + 42.0
		var width := minf(minf(650.0,available),maxf(200.0,desired))
		var height := 54.0 if desired > width else 38.0
		_tutorial_panel.position = Vector2((left+right-width)*.5,safe.position.y+94)
		_tutorial_panel.size = Vector2(width,height)
		_tutorial.position = Vector2(14,2)
		_tutorial.size = Vector2(width-28,height-4)


func update(s: Dictionary, contexts: Array):
	if is_instance_valid(_tutorial):
		var message := Tutorial.hint(s,true)
		if s.phase=="prep" and contexts.any(func(c):return c.get("route_blocked",false)):
			message=tr("通道受阻 · 营业前调整")
		if _tutorial.text != message:
			_tutorial.text = message
			_position_hud_sides()
			_position_hud_sides.call_deferred()

	if page != "hud":
		return
	var progress = "准备开店"
	if s.phase == "open":
		progress_bar.value = s.spawned
		var waiting: Vector4i = Service.queue_summary(s)
		if is_instance_valid(queue_summary):
			var summary := (
				"Queue %dG/%dP\nOrder %d · Serve %d" if english()
				else "排队 %d组/%d人\n待点 %d · 待餐 %d"
			) % [waiting.x, waiting.y, waiting.z, waiting.w]
			if queue_summary.text != summary:
				queue_summary.text = summary
				queue_summary.add_theme_color_override("font_color", Color("b94937") if waiting.y > 0 else INK)
		progress = (
			"收尾"
			if s.spawned >= s.total
			else "到店 %d/%d · %s %ds" % [s.spawned, s.total, "预约" if s.get("reserved_table", -1) >= 0 else "下批", ceili(s.next)]
		)
	var day_label := str(s.day)
	var opening:bool=s.mode=="quick" and s.chapter==1
	if s.mode == "quick" or s.get("variant", "standard") in ["timed", "seeded"]:
		day_label = "%d/%d" % [s.day, s.limit]
	if english():
		var day_progress := "Prep" if s.phase == "prep" else ("Closing" if s.spawned >= s.total else "%d/%d · %s%ds" % [s.spawned,s.total,"Book " if s.get("reserved_table",-1)>=0 else "",maxi(0,ceili(s.next))])
		stats.text = "Day %s · %s" % [day_label,day_progress]
		reputation.text = "Rep %d" % s.rep
		if not opening:
			balance.text = "$%d" % s.money
			served_count.text = "Served %d" % s.served
	else:
		stats.text = "第%s天 · %s" % [day_label, progress]
		reputation.text = "信誉 %d" % s.rep
		if not opening:
			balance.text = "$%d" % s.money
			served_count.text = "已服务 %d" % s.served
	# Use the same number of tickets; no extra small-screen clutter.
	if opening:
		var total:=Tutorial.total_customers(1)
		balance.text=("Plates %d/%d" if english() else "净盘 %d/%d")%[s.stock,s.plates]
		var ink:=Color("b94937") if s.stock<=0 else INK
		if balance.get_theme_color("font_color")!=ink:
			balance.add_theme_color_override("font_color",ink)
		served_count.text=("Served %d/%d" if english() else "已服务 %d/%d")%[s.served,total]
	for i in mini(status_cards.size(), contexts.size()):
		var card := status_cards[i]
		var data: Dictionary = contexts[i]
		if _status_cache.get(i,{}) != data:
			card.call("display_status", data.held, data.hint, data.icon, data.preview)
			_status_cache[i] = data.duplicate()
	if Time.get_ticks_msec() > until:
		toast.text = ""


func notify(message: String):
	if page == "market" and is_instance_valid(market_status):
		market_feedback = tr(message)
		market_status.text = market_feedback
	if page == "hud" and message != "":
		toast.text = tr(message)
		until = Time.get_ticks_msec() + 1900


func overlay(s: Dictionary, owner: bool):
	clear("overlay", true)
	var col = panel(Vector2.ZERO, 430, PAPER, Control.PRESET_CENTER)
	var title = (
		"暂停营业"
		if s.paused
		else {"won": "三日挑战成功", "lost": "信誉耗尽", "summary": "今日打烊"}.get(s.phase, "准备中")
	)
	if s.phase == "won" and Day.finale(s):title="Five-day challenge complete" if english() else "五日挑战成功"
	if s.phase == "won" and s.mode == "career":
		match s.get("variant", "standard"):
			"timed": title = "限时经营结束"
			"seeded": title = "种子挑战成功"
			_: title = "十二日经营成功"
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
	if s.mode=="quick" and s.chapter==1:
		label(col,("Course progress: %d/%d guests" if english() else "课程进度：%d/%d位顾客")%[s.served,Tutorial.total_customers(1)],18)
	if s.mode == "career":
		label(col, ("Tips $%d  Net spend $%d  Profit $%d" if english() else "小费 $%d    净支出 $%d    净收入 $%d") % [s.tips, s.cost, s.income - s.cost], 16)
		var open_account: bool = s.get("accounted_day", 0) < s.day
		var revenue: int = s.get("total_income", 0) + (s.income if open_account else 0)
		var costs: int = s.get("total_cost", 0) + (s.cost if open_account else 0)
		label(col, ("Total revenue $%d  Costs $%d\nProfit $%d" if english() else "累计收入 $%d    总成本 $%d\n累计净利 $%d") % [revenue, costs, revenue - costs], 18)
		if s.get("variant", "standard") == "seeded":
			label(col, ("Seed %08d" if english() else "种子 %08d") % s.seed, 15)
		if s.get("accounting_start_day", 1) > 1:
			label(col, ("Accounting from day %d" if english() else "账目自第 %d 天起累计") % s.accounting_start_day, 14)
		if owner and s.phase == "won" and s.get("variant", "standard") == "timed":
			var record_key := "%d/%d/%d" % [s.limit, s.players, s.family]
			var best: int = store.profile.timed_records.get(record_key, revenue - costs)
			label(col, ("Best profit $%d" if english() else "同人数同菜系最高净利 $%d") % best, 16)
	if owner:
		if s.paused:
			action(col, "继续", "pause", "", SUN)
		elif s.phase == "summary":
			if s.pending:
				label(col, "选择明日经营策略" if s.get("variant", "standard") == "timed" else "为餐厅选一项长期改变", 18)
				for key in s.pending:
					var choice = action(col, Day.DAILY.get(key, Day.EVENTS.get(key, Day.REPEAT.get(key, ""))), "choose", key)
					if Day.DAILY.has(key) and Day.daily_fee(key) > s.money:
						choice.disabled = true
			else:
				action(col, "准备下一天", "advance", "", SUN)
		elif s.phase == "won" and s.mode == "career" and s.get("variant", "standard") == "standard":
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
		"variant": RUN_VARIANTS[run_variant] if mode == "career" else "standard",
		"days": RUN_LENGTHS[run_variant],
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
	label(col, "餐厅总部   /   经营模式", 27)
	label(
		col,
		(
			(
				"Best day %d   ·   Wins %d   ·   Menus %d/11"
				if english()
				else "最佳第 %d 天    ·    通关 %d 次    ·    已经营 %d / 11 种菜系"
			)
			% [store.profile.best, store.profile.wins, store.profile.menus.size()]
		),
		16
	)
	label(col, "长期经营继承奖励，限时和种子挑战从同一基础开店。", 15)
	var line = row(col)
	pick(line, ["10日限时", "20日限时", "长期经营", "种子挑战"], run_variant, func(i): run_variant = i)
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
	line = row(col)
	label(line, "种子", 17)
	var seed_field = field(line, "%08d" % seed_value, "种子", 8)
	seed_field.name = "SeedField"
	seed_field.custom_minimum_size.x = 133
	seed_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	seed_field.text_changed.connect(func(v):
		var clean := Seed.digits(v)
		if v != clean:
			seed_field.text = clean
			seed_field.caret_column = clean.length()
		seed_value = int(clean)
	)
	seed_field.focus_exited.connect(func(): seed_field.text = "%08d" % seed_value)
	button(line, "随机种子", func():
		seed_value = randi_range(0, Seed.LIMIT-1)
		seed_field.text = "%08d" % seed_value
	)
	var copy_button = button(line, "复制开局码", func():
		DisplayServer.clipboard_set(current_run_code())
		seed_notice = "已复制开局码"
		show_seed_notice()
	)
	copy_button.name = "CopyRunCode"
	var paste_button = button(line, "粘贴开局码", func():
		if import_run_code(DisplayServer.clipboard_get()):
			seed_notice = "已载入开局码"
			headquarters()
		else:
			seed_notice = "开局码无效或人数与房间不一致"
			show_seed_notice()
	)
	paste_button.name = "PasteRunCode"
	var notice = label(col, seed_notice if not seed_notice.is_empty() else "开局码含菜系、户型、装修、人数和玩法。", 15)
	notice.name = "SeedNotice"
	seed_notice = ""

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
					"%d  %s · %s · D%d · %dP $%d"
					if english()
					else "%d  %s · %s · 第%d天 · %d人 $%d"
				)
				% [i, tr(Day.run_name(saved)), tr(Menu.Book.FAMILIES[saved.family]), saved.day, saved.players, saved.money]
			)
		var text = label(line, title, 17, INK, false)
		text.custom_minimum_size = Vector2(370, 42)
		if saved:
			action(line, "继续", "load", str(i)).disabled = party_size > 0 and saved.players != party_size

	line = row(col)
	button(line, "键盘设置", bindings)
	button(line, "返回", home)


func current_run_code() -> String:
	return Seed.run_code(seed_value,family,layout_index,theme_index,players,run_variant)


func import_run_code(value: String) -> bool:
	var config := Seed.parse_code(value,Menu.Book.FAMILIES.size(),Layout.NAMES.size(),Layout.TITLES.size())
	if config.is_empty() or (party_size > 0 and config.players != party_size):
		return false
	seed_value = config.seed
	family = config.family
	layout_index = config.layout
	theme_index = config.theme
	players = config.players
	run_variant = config.variant_index
	return true


func show_seed_notice() -> void:
	var notice := root.find_child("SeedNotice",true,false) as Label
	if notice:
		notice.text = tr(seed_notice)
	seed_notice = ""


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
	var ids = Day.arrival_menu(s) if s.mode == "quick" else Day.menu(s)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0,380 if s.mode != "quick" else 230)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var recipes := VBoxContainer.new()
	recipes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(recipes)
	for id in ids:
		label(recipes, tr(Menu.ITEMS[id][0]) + "   $" + str(Menu.PRICES[id]), 18, INK, false)
		var desc = label(recipes, Menu.guide(id), 16, INK, false)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(col, "厨房共用合作模式食谱与厨具，按菜谱步骤完成。", 16)
	action(col, "返回餐厅", "back")


func market(s):
	# A purchase/discount/host reply can rebuild the market. Preserve the
	# latest feedback and the user's position while the offer list is the same.
	var same_page: bool = page == "market"
	var offset := market_scroll.scroll_vertical if same_page and is_instance_valid(market_scroll) and market_offers == s.offers else 0
	if not same_page: market_feedback = ""
	market_offers = s.offers.duplicate()
	clear("market", true)
	# Use the landscape width for two columns of larger touch targets.
	# Keep a scroll area for the longer practice catalogue.
	var safe := preload("res://ui/screen_layout.gd").safe_rect(root)
	var columns := 2 if safe.size.x >= 1000.0 else 1
	var col = panel(Vector2.ZERO, minf(1180.0 if columns == 2 else 730.0, safe.size.x-32.0), PAPER, Control.PRESET_CENTER)
	label(
		col,
		(
			("Market   /   $%d    ·    %s" if english() else "每日采购   /   $%d    ·    %s")
			% [s.money, tr(Layout.TITLES[s.theme])]
		),
		26
	)
	var scroll = ScrollContainer.new()
	scroll.name = "MarketOfferScroll"
	market_scroll = scroll
	scroll.custom_minimum_size.y = clampf(ceilf(float(s.offers.size())/columns)*64.0+6.0,140.0,390.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var cards = GridContainer.new()
	cards.name = "MarketOffers"
	cards.columns = columns
	cards.add_theme_constant_override("h_separation", 22)
	cards.add_theme_constant_override("v_separation", 6)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cards)
	for key in s.offers:
		var line = row(cards)
		line.name = "Offer_" + str(key)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_text = "净盘 ×2" if key == "plates" else Menu.MACHINES[key][0]
		var title := label(line, name_text, 20, INK, false)
		title.custom_minimum_size.x = 166
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var purchase: Button = action(
			line, ("Buy $%d" if english() else "购买  $%d") % Economy.price(s, key), "buy", key, SUN
		)
		purchase.name = "Purchase"
		purchase.custom_minimum_size.y = 58
		if s.mode != "quick":
			var reserve: Button = action(line, "取消保留" if s.hold == key else "留到明天", "hold", key)
			reserve.name = "Reserve"
			reserve.custom_minimum_size.y = 58
	if s.mode != "quick":
		var tools = row(col)
		action(tools, "刷新 $5", "refresh")
		action(tools, "更换主题 $10", "theme")
		action(tools, "研究折扣 $15", "discount")
		label(col, "升级需研究台；复制含材料费及15金币，面向目标操作。", 16)
	market_status = label(col, ("" if s.mode == "quick" else "抓取臂从背后取物并沿箭头投放，组合器等配料齐再输出。") if market_feedback.is_empty() else market_feedback, 16)
	market_scroll.set_deferred("scroll_vertical",offset)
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
