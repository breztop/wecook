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
var tuning: VBoxContainer
var zoom := 1.0
var zoom_local := 3.0
var sensitivity := 1
var ui_margin := ScreenLayout.DEFAULT_MARGIN
var vibration := true
var fullscreen := true
var low_power := false
var all_levels := false
var general: VBoxContainer
var advanced: VBoxContainer
var tests: VBoxContainer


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
	general = _page(panel, "" if about else "Settings")
	if about:
		_label("wecook   " + str(ProjectSettings.get_setting("application/config/version"))).add_theme_font_size_override("font_size", 40)
		_label("微风中的快乐").add_theme_font_override("font", preload("res://assets/ui/fonts/Author.otf"))
		_label("Corner Grill   ·   街角小馆   /   Kit 1.3")
		_button("brez.top", OS.shell_open.bind("https://brez.top/"))
		_button("Bilibili", OS.shell_open.bind("https://space.bilibili.com/630698674"))
		_button("Back", back.emit).theme_type_variation = &"Paper"
	else:
		field = LineEdit.new()
		feedback = Label.new()
		http = HTTPRequest.new()
		var languages := OptionButton.new()
		languages.name = "Language"
		languages.add_item("语言 · 简体中文")
		languages.add_item("Language · English")
		languages.select(1 if language == "en" else 0)
		languages.item_selected.connect(_language_changed)
		languages.custom_minimum_size.y = 48
		box.add_child(languages)
		var sound := HBoxContainer.new()
		sound.add_theme_constant_override("separation", 12)
		box.add_child(sound)
		var caption := Label.new()
		caption.text = "Volume"
		caption.add_theme_font_size_override("font_size", 20)
		sound.add_child(caption)
		var volume := HSlider.new()
		volume.size_flags_horizontal = SIZE_EXPAND_FILL
		volume.custom_minimum_size.y = 48
		volume.value = audio.volume * 100
		sound.add_child(volume)
		var percent := Label.new()
		percent.custom_minimum_size.x = 54
		percent.text = "%d%%" % volume.value
		percent.add_theme_font_size_override("font_size", 19)
		sound.add_child(percent)
		volume.value_changed.connect(func(v):
			audio.adjust(v / 100.0)
			percent.text = "%d%%" % v
		)
		var mute := CheckButton.new()
		mute.text = "Mute"
		mute.add_theme_font_size_override("font_size", 19)
		mute.add_theme_color_override("font_color", Color("392438"))
		mute.button_pressed = audio.muted
		mute.toggled.connect(_mute)
		sound.add_child(mute)
		tuning = VBoxContainer.new()
		tuning.add_theme_constant_override("separation", 10)
		box.add_child(tuning)
		var row := HBoxContainer.new()
		tuning.add_child(row)
		var view_caption := Label.new()
		view_caption.text = "View"
		view_caption.add_theme_font_size_override("font_size", 20)
		row.add_child(view_caption)
		var view := HSlider.new()
		view.min_value = 0.0
		view.max_value = 3.0
		view.step = 0.1
		view.value = zoom
		view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		view.custom_minimum_size.y = 50
		view.value_changed.connect(func(value):
			zoom = value
			zoom_local = value
		)
		row.add_child(view)
		var options := OptionButton.new()
		for title in ["Stick: Low", "Stick: Medium", "Stick: High"]:
			options.add_item(tr(title))
		options.select(sensitivity)
		options.item_selected.connect(func(i): sensitivity = i)
		options.custom_minimum_size = Vector2(210, 50)
		row.add_child(options)
		row = HBoxContainer.new()
		tuning.add_child(row)
		for key in ["vibration", "low_power", "fullscreen"]:
			var toggle := CheckButton.new()
			toggle.add_theme_color_override("font_color", Color("392438"))
			toggle.add_theme_font_size_override("font_size", 19)
			toggle.text = {"vibration":"Vibration","low_power":"30 FPS","fullscreen":"Full screen"}[key]
			toggle.button_pressed = get(key)
			toggle.toggled.connect(func(value): set(key, value))
			toggle.custom_minimum_size = Vector2(164, 48)
			row.add_child(toggle)
		var margin_row := HBoxContainer.new()
		tuning.add_child(margin_row)
		var margin_caption := Label.new()
		margin_caption.text = "UI margin"
		margin_caption.add_theme_font_size_override("font_size", 20)
		margin_row.add_child(margin_caption)
		var margin_slider := HSlider.new()
		margin_slider.name = "UiMargin"
		margin_slider.min_value = 0
		margin_slider.max_value = ScreenLayout.MAX_MARGIN
		margin_slider.step = 4
		margin_slider.value = ui_margin
		margin_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		margin_slider.custom_minimum_size.y = 46
		margin_row.add_child(margin_slider)
		var margin_value := Label.new()
		margin_value.custom_minimum_size.x = 54
		margin_value.text = str(ui_margin)
		margin_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		margin_row.add_child(margin_value)
		margin_slider.value_changed.connect(func(value):
			ui_margin = int(value)
			margin_value.text = str(ui_margin)
		)
		_button("Advanced", _toggle).theme_type_variation = &"Paper"
		_button("Save and return", _save)

		advanced = _page(panel, "Advanced")
		_button("Test features", func(): _show_page(tests)).name = "TestFeatures"
		_label("Server IP")
		field.text = server
		field.custom_minimum_size.y = 52
		box.add_child(field)
		_button("Test connection", _test).theme_type_variation = &"Paper"
		_button("Restore default", func(): field.text = DEFAULT).theme_type_variation = &"Paper"
		box.add_child(feedback)
		feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_button("Back", _toggle).theme_type_variation = &"Paper"
		_button("Save and return", _save)

		tests = _page(panel, "Test features")
		var unlock := CheckButton.new()
		unlock.name = "AllLevels"
		unlock.text = "Play all levels"
		unlock.custom_minimum_size.y = 56
		unlock.add_theme_color_override("font_color", Color("392438"))
		unlock.button_pressed = all_levels
		unlock.toggled.connect(func(value): all_levels = value)
		box.add_child(unlock)
		_label("Choose any kitchen on the world map.")
		_label("In multiplayer, the host chooses.")
		_label("Test runs do not affect campaign progress.")
		_button("Back", func(): _show_page(advanced)).theme_type_variation = &"Paper"
		_button("Save and return", _save)
		_show_page(general)
		add_child(http)
		http.timeout = 6
		http.request_completed.connect(_tested)


func _language_changed(index: int) -> void:
	language = "zh_CN" if index == 0 else "en"
	TranslationServer.set_locale(language)


func _show_page(target: VBoxContainer) -> void:
	for page in [general, advanced, tests]:
		page.visible = page == target
	box = target


func _toggle() -> void:
	_show_page(advanced if box == general else general)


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
	_show_page(advanced)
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
	for key in ["zoom", "zoom_local", "sensitivity", "ui_margin", "vibration", "low_power", "fullscreen", "all_levels"]:
		cfg.set_value("game", key, get(key))
	cfg.set_value("game", "language", language)
	cfg.set_value("game", "server", base)
	cfg.set_value("game", "muted", audio.muted)
	cfg.set_value("game", "volume", audio.volume)
	if cfg.save(FILE) == OK:
		back.emit()
	else:
		_show_page(advanced)
		feedback.text = "Could not save settings"
