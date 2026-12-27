extends Control
## An actual book spread with cover, stacked paper edges, and a
## quiet seam. All art is vector drawing; no baked screenshots.
var single_page := false
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
func set_single(value:bool) -> void:
	single_page = value
	queue_redraw()
func _draw() -> void:
	var r := Rect2(Vector2(10,8),size-Vector2(20,20))
	if r.size.x <= 40 or r.size.y <= 40:return
	var cover := StyleBoxFlat.new()
	cover.bg_color=Color("#493821");cover.set_corner_radius_all(20)
	cover.shadow_color=Color(0,0,0,.45);cover.shadow_size=14;cover.shadow_offset=Vector2(0,9)
	draw_style_box(cover,r)
	var page := r.grow(-10)
	for i in 4:
		var paper := StyleBoxFlat.new()
		paper.bg_color=Color("#c5af86").lightened(i*.11)
		paper.set_corner_radius_all(10)
		draw_style_box(paper,Rect2(page.position+Vector2(i*1.5,i*1.5),page.size-Vector2(i*3,5-i)))
	var sheet := StyleBoxFlat.new()
	sheet.bg_color=Color("#fff3d7");sheet.set_corner_radius_all(10)
	draw_style_box(sheet,page.grow(-6))
	if not single_page:
		var cx := page.get_center().x
		var top := page.position.y+6;var bottom := page.end.y-6
		for j in range(18):
			var alpha := .105*pow(1.0-float(j)/18.0,2)
			draw_rect(Rect2(cx-j,top,1,bottom-top),Color(.28,.17,.07,alpha))
			draw_rect(Rect2(cx+j,top,1,bottom-top),Color(.28,.17,.07,alpha))
		draw_line(Vector2(cx,top),Vector2(cx,bottom),Color("#b2976a"),1.3,true)
	# Fine top and bottom print rules, kept outside content.
	var line_color := Color("#ceb88e")
	for y in [page.position.y+15,page.end.y-15]:
		draw_line(Vector2(page.position.x+21,y),Vector2(page.end.x-21,y),line_color,1,true)
