extends Control

var sky := ColorRect.new()
var title := Label.new()


func _ready() -> void:
	z_index = 100
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(sky)
	sky.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sky.color = Color("a3e1fa")
	sky.modulate.a = 0
	for i in 24:
		var cloud := Panel.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1,1,1,.68)
		style.set_corner_radius_all(100)
		cloud.add_theme_stylebox_override("panel", style)
		cloud.size = Vector2(340 + (i%4)*65,132)
		cloud.position = Vector2((i*347)%1650-450,(i*131)%910-160)
		sky.add_child(cloud)
		create_tween().tween_property(cloud,"position:x",cloud.position.x+270,3)
	add_child(title)
	title.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",64)
	title.add_theme_color_override("font_outline_color", Color("284769"))
	title.add_theme_constant_override("outline_size",16)
	title.modulate.a = 0


func depart(route, text: String) -> void:
	title.text = text
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(route,"lift",1.0,1.5)
	t.tween_property(sky,"modulate:a",1.0,.7).set_delay(.8)
	t.tween_property(title,"modulate:a",1.0,.45).set_delay(1.05)
	await t.finished


func arrive(route) -> void:
	route.lift = 1.0
	route._camera(1)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(route,"lift",0.0,1.5)
	t.tween_property(sky,"modulate:a",0.0,.8)
	t.tween_property(title,"modulate:a",0.0,.5).set_delay(.3)
	await t.finished
