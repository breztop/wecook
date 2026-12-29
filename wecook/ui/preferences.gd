extends Control

signal back
const DEFAULT := "https://8.163.2.89"
const FILE := "user://preferences.cfg"
const ScreenLayout := preload("res://ui/screen_layout.gd")
var server := DEFAULT
var language := "zh_CN"
var box: VBoxContainer
var field: LineEdit
var feedback: Label
var audio
var http: HTTPRequest
var zoom := 1.0
var zoom_local := 3.0
var sensitivity := 1
var ui_margin := ScreenLayout.DEFAULT_MARGIN
var vibration := true
var fullscreen := true
var low_power := false
var all_levels := false
var performance_monitor := false
var general: VBoxContainer
var sound_page: VBoxContainer
var graphics: VBoxContainer
var network: VBoxContainer
var tests: VBoxContainer
var tabs: HBoxContainer
var _tab_pages: Dictionary = {}


func load_options(sound) -> void:
	audio = sound
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	zoom = clampf(float(cfg.get_value("game", "zoom", 1)), 0, 3)
	zoom_local = clampf(float(cfg.get_value("game", "zoom_local", 3)), 0, 3)
	sensitivity = clampi(cfg.get_value("game", "sensitivity", 1), 0, 2)
	ui_margin = clampi(int(cfg.get_value("game", "ui_margin", ScreenLayout.DEFAULT_MARGIN)), 0, ScreenLayout.MAX_MARGIN)
	ScreenLayout.user_margin = ui_margin
	vibration = cfg.get_value("game", "vibration", true)
	fullscreen = cfg.get_value("game","fullscreen",true)
	low_power = cfg.get_value("game", "low_power", false)
	all_levels = cfg.get_value("game", "all_levels", false)
	performance_monitor = cfg.get_value("game", "performance_monitor", false)
	language = cfg.get_value("game", "language", "zh_CN")
	server = cfg.get_value("game", "server", DEFAULT)
	audio.muted = cfg.get_value("game", "muted", false)
	audio.adjust(cfg.get_value("game", "volume", 0.8))
	TranslationServer.set_locale(language)
	var chinese := preload("res://assets/ui/fonts/Chinese.otf")
	for font in [preload("res://assets/ui/fonts/LilitaOne-Regular.ttf"), preload("res://assets/ui/fonts/Lato-Black.ttf")]:
		if not font.fallbacks.has(chinese):
			font.fallbacks = [chinese]


func _button(title: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size.y = 56
	b.pressed.connect(fn)
	box.add_child(b)
	return b


func _label(title: String) -> Label:
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	return label


func _page(panel: Panel, title: String) -> VBoxContainer:
	box = VBoxContainer.new()
	box.position = Vector2(40, 30)
	box.size = Vector2(520, 552)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 9)
	panel.add_child(box)
	if title:
		var heading := _label(title)
		heading.theme_type_variation = &"Display"
		heading.add_theme_color_override("font_color", Color("087976"))
		heading.add_theme_font_size_override("font_size", 36)
	return box


func _settings_page(panel: Panel) -> VBoxContainer:
	box = VBoxContainer.new()
	box.position = Vector2(40, 154)
	box.size = Vector2(520, 340)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 15)
	panel.add_child(box)
	return box


func _switch(title: String, key: String, node_name: String) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.name = node_name
	toggle.text = title
	toggle.custom_minimum_size.y = 48
	toggle.add_theme_font_size_override("font_size", 20)
	toggle.add_theme_color_override("font_color", Color("392438"))
	toggle.button_pressed = get(key)
	toggle.toggled.connect(func(value): set(key, value))
	box.add_child(toggle)
	return toggle


func _slider(caption: String, node_name: String, minimum: float, maximum: float, step: float, initial: float, callback: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.name = node_name + "Row"
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var label := Label.new()
	label.text = caption
	label.custom_minimum_size.x = 106
	label.add_theme_font_size_override("font_size", 20)
	row.add_child(label)
	var slider := HSlider.new()
	slider.name = node_name
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = initial
	slider.custom_minimum_size.y = 50
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	slider.value_changed.connect(callback)
	row.add_child(slider)
	return slider


func _add_tab(title: String, node_name: String, target: VBoxContainer, group: ButtonGroup) -> void:
	var button := Button.new()
	button.name = node_name
	button.text = title
	button.theme_type_variation = &"Paper"
	button.toggle_mode = true
	button.button_group = group
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(_show_page.bind(target))
	tabs.add_child(button)
	_tab_pages[button] = target


func build(about: bool) -> void:
	theme = preload("res://assets/ui/moon_dock_theme.tres")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var stage: Node3D = load("res://ui/menu_stage.gd").new()
	add_child(stage)
	var panel := Panel.new()
	panel.theme_type_variation = &"DialogPanel"
	panel.position = Vector2(340, 54)
	panel.size = Vector2(600, 612)
	add_child(panel)
	if about:
		general = _page(panel, "")
		_label("wecook   " + str(ProjectSettings.get_setting("application/config/version"))).add_theme_font_size_override("font_size", 40)
		_label("微风中的快乐").add_theme_font_override("font", preload("res://assets/ui/fonts/Author.otf"))
		_label("Corner Grill   ·   街角小馆   /   Kit 1.3")
		_button("brez.top", OS.shell_open.bind("https://brez.top/"))
		_button("Bilibili", OS.shell_open.bind("https://space.bilibili.com/630698674"))
		_button("Back", back.emit).theme_type_variation = &"Paper"
		return

	var heading := Label.new()
	heading.text = "Settings"
	heading.theme_type_variation = &"Display"
	heading.add_theme_color_override("font_color", Color("087976"))
	heading.add_theme_font_size_override("font_size", 34)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.position = Vector2(40, 20)
	heading.size = Vector2(520, 48)
	panel.add_child(heading)
	tabs = HBoxContainer.new()
	tabs.name = "SettingsTabs"
	tabs.position = Vector2(40, 82)
	tabs.size = Vector2(520, 54)
	tabs.add_theme_constant_override("separation", 6)
	panel.add_child(tabs)
	var tab_group := ButtonGroup.new()

	general = _settings_page(panel)
	_add_tab("General", "GeneralTab", general, tab_group)
	var languages := OptionButton.new()
	languages.name = "Language"
	languages.add_item("语言 · 简体中文")
	languages.add_item("Language · English")
	languages.select(1 if language == "en" else 0)
	languages.item_selected.connect(_language_changed)
	languages.custom_minimum_size.y = 54
	box.add_child(languages)
	var options := OptionButton.new()
	options.name = "Sensitivity"
	for title in ["Stick: Low", "Stick: Medium", "Stick: High"]:
		options.add_item(tr(title))
	options.select(sensitivity)
	options.item_selected.connect(func(i): sensitivity = i)
	options.custom_minimum_size.y = 54
	box.add_child(options)
	_switch("Vibration", "vibration", "Vibration")

	sound_page = _settings_page(panel)
	_add_tab("Sound", "SoundTab", sound_page, tab_group)
	var percent := Label.new()
	percent.custom_minimum_size.x = 60
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	percent.text = "%d%%" % (audio.volume * 100)
	var volume := _slider("Volume", "Volume", 0, 100, 1, audio.volume * 100, func(value):
		audio.adjust(value / 100.0)
		percent.text = "%d%%" % value)
	volume.get_parent().add_child(percent)
	var mute := CheckButton.new()
	mute.name = "Mute"
	mute.text = "Mute"
	mute.custom_minimum_size.y = 48
	mute.button_pressed = audio.muted
	mute.toggled.connect(_mute)
	mute.add_theme_color_override("font_color", Color("392438"))
	box.add_child(mute)

	graphics = _settings_page(panel)
	_add_tab("Graphics", "GraphicsTab", graphics, tab_group)
	_slider("View", "View", 0, 3, 0.1, zoom, func(value):
		zoom = value
		zoom_local = value)
	var margin_value := Label.new()
	margin_value.custom_minimum_size.x = 60
	margin_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	margin_value.text = str(ui_margin)
	var margin_slider := _slider("UI margin", "UiMargin", 0, ScreenLayout.MAX_MARGIN, 4, ui_margin, func(value):
		ui_margin = int(value)
		margin_value.text = str(ui_margin))
	margin_slider.get_parent().add_child(margin_value)
	_switch("30 FPS", "low_power", "LowPower")
	_switch("Full screen", "fullscreen", "Fullscreen")

	network = _settings_page(panel)
	_add_tab("Network", "NetworkTab", network, tab_group)
	_label("Server IP")
	field = LineEdit.new()
	field.text = server
	field.custom_minimum_size.y = 52
	box.add_child(field)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	for action in ["Test connection", "Restore default"]:
		var button := Button.new()
		button.text = action
		button.custom_minimum_size.y = 48
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.theme_type_variation = &"Paper"
		actions.add_child(button)
		if action == "Test connection":
			button.pressed.connect(_test)
		else:
			button.pressed.connect(func(): field.text = DEFAULT)
	feedback = Label.new()
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(feedback)
	http = HTTPRequest.new()
	add_child(http)
	http.timeout = 6
	http.request_completed.connect(_tested)

	tests = _settings_page(panel)
	_add_tab("Test", "TestFeatures", tests, tab_group)
	_switch("Play all levels", "all_levels", "AllLevels")
	_switch("Performance monitor", "performance_monitor", "PerformanceMonitor")
	_label("FPS, memory and frame times · upload every 30s").add_theme_font_size_override("font_size", 18)
	_label("Test runs do not affect campaign progress.").add_theme_font_size_override("font_size", 18)
	var save := Button.new()
	save.name = "SaveSettings"
	save.text = "Save and return"
	save.position = Vector2(40, 526)
	save.size = Vector2(520, 56)
	save.pressed.connect(_save)
	panel.add_child(save)
	_show_page(general)


func _language_changed(index: int) -> void:
	language = "zh_CN" if index == 0 else "en"
	TranslationServer.set_locale(language)


func _show_page(target: VBoxContainer) -> void:
	for tab in _tab_pages:
		var selected: bool = _tab_pages[tab] == target
		_tab_pages[tab].visible = selected
		tab.set_pressed_no_signal(selected)
	box = target


func _mute(value: bool) -> void:
	audio.muted = value
	audio.adjust(audio.volume)


func _address() -> String:
	var host := field.text.strip_edges().trim_prefix("https://").trim_suffix("/")
	var parts := host.split(":")
	if parts.size() <= 2 and parts[0].is_valid_ip_address() and (parts.size() == 1 or (
			parts[1].is_valid_int() and int(parts[1]) >= 1 and int(parts[1]) <= 65535)):
		return "https://" + host
	feedback.text = "Enter an IPv4 address and optional port."
	_show_page(network)
	return ""


func _test() -> void:
	var base := _address()
	if base:
		http.cancel_request()
		feedback.text = "Connecting…"
		if http.request(base + "/relay/health") != OK:
			feedback.text = "Connection failed"


func _tested(_result, code, _headers, body: PackedByteArray) -> void:
	feedback.text = "Connected" if code == 200 and body.get_string_from_utf8() == "ok" else "Connection failed"


func _save() -> void:
	var base := _address()
	if base.is_empty():
		return
	var cfg := ConfigFile.new()
	for key in ["zoom", "zoom_local", "sensitivity", "ui_margin", "vibration", "low_power", "fullscreen", "all_levels", "performance_monitor"]:
		cfg.set_value("game", key, get(key))
	cfg.set_value("game", "language", language)
	cfg.set_value("game", "server", base)
	cfg.set_value("game", "muted", audio.muted)
	cfg.set_value("game", "volume", audio.volume)
	if cfg.save(FILE) == OK:
		back.emit()
	else:
		_show_page(network)
		feedback.text = "Could not save settings"
