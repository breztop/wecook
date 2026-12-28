extends Control
## An independent 3D culinary library and read-only recipe book. Only
## asset references and canonical food/assembly rules are shared.
signal back
const Catalog := preload("res://cookbook/cooking_catalog.gd")
const Copy := preload("res://cookbook/recipe_copy.gd")
const IngredientIndex := preload("res://cookbook/ingredient_index.gd")
const Art := preload("res://cookbook/recipe_art.gd")
const BOOK_FACE := preload("res://cookbook/cookbook_bookface.otf")
const BODY_FONT := preload("res://assets/ui/fonts/Lato-Black.ttf")
const CJK_FONT := preload("res://assets/ui/fonts/Chinese.otf")
const INK := Color("#483923")
const GREEN := Color("#365742")
const MUTED := Color("#887657")
const GOLD := Color("#d7b575")
const PAPER := Color("#fff3d7")
const I := Catalog.I
const BOOKS := [
	["japanese","Japanese","日式料理","#38675b",Catalog.Food.Recipe.FISH_ROLL],
	["seafood","Seafood","海鲜","#315d76",Catalog.Food.Recipe.STEAMED_LOBSTER],
	["dough","Dim sum","中式面点","#9a7542",Catalog.Food.Recipe.GREEN_BAO],
	["pasta","Pasta","意大利面","#a05b39",Catalog.Food.Recipe.TOMATO_PASTA],
	["burger","Burgers & wraps","汉堡卷饼","#8a4d40",532480],
	["pizza","Pizza","披萨","#a66a37",2097152],
	["fried","Fried snacks","炸物小吃","#6e593f",Catalog.Food.Recipe.COMBO],
	["salad","Salads","蔬果沙拉","#51724a",Catalog.Food.Recipe.GARDEN_SALAD],
	["dessert","Desserts","烘焙甜点","#775676",67108864],
]
var catalog: Catalog
var group_filter := ""
var chosen: Dictionary = {}
var groups: Array[String] = []
var _recipe_buttons: Dictionary = {}
var _step_buttons: Array[Button] = []
var _search_index: Dictionary = {}
var _book_names: Dictionary = {}
var _book_entries: Array = []
var ingredient_index:IngredientIndex
var shelf_kind:="cuisine"
var ingredient_bay:=0
const INGREDIENTS_PER_BAY:=36
var filtered: Array[Dictionary] = []
var mode := "shelf"
var portrait := false
var index_page := 0
var _animation: Tween
var _suppress_search := false
var _heading_font: Font

func _ready() -> void:
	catalog = Catalog.new()
	theme = _theme()
	_heading_font = theme.default_font
	for book in BOOKS:
		var title := Copy.text(book[1],book[2])
		groups.append(book[0]);_book_names[book[0]]=title
		_book_entries.append({"key":book[0],"title":title,"color":book[3],"icon":Art.ICONS.get(book[4])})
	_book_entries.sort_custom(func(a,b):return Copy.name_less(a.title,b.title))
	ingredient_index=IngredientIndex.new(catalog)
	for entry in ingredient_index.entries:
		_book_names[entry.key]=entry.title
	for row in catalog.recipes:
		var book_key := _classify(row.item)
		row["book"] = book_key
		_search_index[row.item] = _keywords(row) + " "+_book_names[book_key].to_lower()
	%Back.pressed.connect(_back_requested)
	%Orientation.pressed.connect(_toggle_orientation)
	%Search.text_changed.connect(_search_changed)
	%Search.placeholder_text = Copy.text("Find a dish, ingredient, or step","查找料理 / 食材 / 工序")
	%ShowDish.pressed.connect(_show_dish)
	%Previous.pressed.connect(_previous)
	%Next.pressed.connect(_next)
	%Bookcase.opened.connect(_open_category)
	%CuisineIndex.pressed.connect(_set_shelf_kind.bind("cuisine"))
	%IngredientIndex.pressed.connect(_set_shelf_kind.bind("ingredient"))
	%Bookcase.transition_finished.connect(_shelf_position_changed)
	%CuisineIndex.text=Copy.text("By cuisine","按料理")
	%IngredientIndex.text=Copy.text("By ingredient","按食材")
	%IngredientsTitle.text = Copy.text("Ingredients","基础食材")
	%RealTitle.text = Copy.text("Real-world preparation","现实做法")
	%StepHint.text = Copy.text("Tap a step to see its result","点选步骤查看对应模型")
	for b in [%Back,%Orientation,%CuisineIndex,%IngredientIndex]:
		_header_button(b)
	for l in [%Title,%Hint]:
		l.add_theme_color_override("font_color",INK)
	for l in [%DishCategory,%StepHint,%PageLabel]:
		l.add_theme_color_override("font_color",MUTED)
	for l in [%DishTitle,%IndexTitle,%RightTitle,%StepsTitle,%IngredientsTitle,%RealTitle]:
		l.add_theme_color_override("font_color",GREEN)
	if OS.has_feature("android"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
	resized.connect(_layout)
	_layout()
	var pages:Array=[_book_entries]
	for start in range(0,ingredient_index.entries.size(),INGREDIENTS_PER_BAY):
		pages.append(ingredient_index.entries.slice(start,mini(start+INGREDIENTS_PER_BAY,ingredient_index.entries.size())))
	%Bookcase.configure_library(pages,_heading_font)
	_shelf(false)

func _exit_tree() -> void:
	if OS.has_feature("android") and portrait:
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)

func _classify(id:int) -> String:
	if id in [I.FISH_PLATE,I.SHRIMP_PLATE,I.FISH_ROLL,I.CUCUMBER_ROLL,I.DELUXE_ROLL_DISH,I.SHRIMP_SUSHI_DISH]:return "japanese"
	if id in [I.STEAMED_CRAB_DISH,I.STEAMED_LOBSTER_DISH,I.CLAM_SOUP_DISH,I.GARLIC_SCALLOPS_DISH,I.GRILLED_SQUID_DISH,I.STEAMED_FISH_DISH]:return "seafood"
	if id in [I.MANTOU_DISH,I.PORK_BAO_DISH,I.GREEN_BAO_DISH,I.BEEF_CARROT_BAO_DISH,I.SHRIMP_BAO_DISH,I.SCALLION_ROLL_DISH,I.BEEF_DUMPLINGS_DISH,I.CARROT_DUMPLINGS_DISH,I.SHRIMP_DUMPLINGS_DISH]:return "dough"
	if id in [I.TOMATO_PASTA_DISH,I.BEEF_PASTA_DISH,I.SEAFOOD_PASTA_DISH,I.MUSHROOM_PASTA_DISH]:return "pasta"
	if id in [I.BEEF_WRAP_DISH,I.MUSHROOM_WRAP_DISH,I.CHICKEN_WRAP_DISH,I.BURGER_DISH,I.CHEESEBURGER_DISH,I.GREEN_BURGER_DISH,I.GARDEN_BURGER_DISH]:return "burger"
	if id in [I.PIZZA_DISH,I.SALAMI_PIZZA_DISH,I.CHICKEN_PIZZA_DISH]:return "pizza"
	if id in [I.FRIES_DISH,I.NUGGETS_DISH,I.COMBO_DISH]:return "fried"
	if id in [I.SALAD_DISH,I.TOMATO_SALAD_DISH,I.GARDEN_SALAD_DISH]:return "salad"
	return "dessert"

func _flat(color: Color, radius:=10, margin:=8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=color;s.set_corner_radius_all(radius)
	s.content_margin_left=margin;s.content_margin_right=margin
	s.content_margin_top=margin;s.content_margin_bottom=margin
	return s
func _theme() -> Theme:
	var t:=preload("res://assets/ui/moon_dock_theme.tres").duplicate() as Theme
	var font:=FontVariation.new()
	font.base_font=BOOK_FACE;font.fallbacks=[BODY_FONT,CJK_FONT]
	t.default_font=font
	t.set_font("font","Button",font)
	t.set_font("font","Paper",font)
	t.set_font("font","LineEdit",font)
	t.default_font_size=24
	for typ in ["Label","Button","LineEdit"]:
		t.set_color("font_color",typ,INK);t.set_color("font_hover_color",typ,GREEN)
		t.set_color("font_pressed_color",typ,GREEN);t.set_color("font_focus_color",typ,INK)
		t.set_color("font_disabled_color",typ,Color("#a69374"))
	t.set_stylebox("normal","Button",t.get_stylebox("normal","BookButton"))
	t.set_stylebox("hover","Button",t.get_stylebox("hover","BookButton"))
	t.set_stylebox("pressed","Button",t.get_stylebox("pressed","BookButton"))
	t.set_stylebox("disabled","Button",_flat(Color(0,0,0,0)))
	t.set_stylebox("focus","Button",t.get_stylebox("focus","BookButton"))
	t.set_stylebox("normal","LineEdit",_flat(Color("#f5e8c9"),14,10))
	t.set_stylebox("focus","LineEdit",_flat(Color("#fff4d9"),14,10))
	t.set_color("font_placeholder_color","LineEdit",MUTED)
	for typ in ["VScrollBar","HScrollBar"]:
		t.set_stylebox("scroll",typ,_flat(Color(0,0,0,0),6,4))
		t.set_stylebox("grabber",typ,_flat(Color("#b39b70"),6,4))
	return t
func _header_button(b:Button) -> void:
	b.add_theme_color_override("font_color",INK)
	b.add_theme_color_override("font_hover_color",Color("#9a4e29"))
	b.add_theme_color_override("font_pressed_color",Color("#9a4e29"))
	b.focus_mode=Control.FOCUS_NONE

func _toggle_orientation() -> void:
	if mode != "detail":return
	_set_portrait(not portrait)
	_layout()

# Only a recipe's detail page may request portrait. Leaving it resets
# to landscape before the next page is laid out, including delayed rotation.
func _set_portrait(value:bool) -> void:
	if portrait==value:return
	portrait=value
	if OS.has_feature("android"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT if portrait else DisplayServer.SCREEN_LANDSCAPE)

func _layout() -> void:
	if not is_node_ready() or size.x<1:return
	# Native rotation is requested on Android. A desktop/Web window can
	# also preview the chosen layout using centered logical page geometry.
	var actual_portrait := size.y>size.x
	var factor := size.x/760.0 if actual_portrait else 1.0
	var region := size
	if actual_portrait!=portrait:
		var logical := Vector2(760,1360) if portrait else Vector2(1280,720)
		factor=minf(size.x/logical.x,size.y/logical.y)
		region=logical*factor
	var origin := (size-region)*.5
	%Canvas.position=origin
	%Canvas.scale=Vector2.ONE*factor
	%Canvas.size=region/factor
	%Orientation.visible=mode=="detail"
	%Orientation.text=Copy.text("Landscape" if portrait else "Portrait","横屏" if portrait else "竖屏")
	%Bookcase.position=origin
	%Bookcase.size=region
	%BookSurface.set_single(portrait)
	%Margin.offset_left=52 if mode!="shelf" else 30
	%Margin.offset_right=-52 if mode!="shelf" else -30
	%Margin.offset_top=32 if mode!="shelf" else 12
	%Margin.offset_bottom=-30 if mode!="shelf" else -10
	%DetailPages.vertical=portrait
	%DetailPages.add_theme_constant_override("separation",22 if portrait else 76)
	%Detail.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO if portrait else ScrollContainer.SCROLL_MODE_DISABLED
	%Hero.custom_minimum_size.y=525 if portrait else 0
	if mode=="detail":_fit_steps()
func _fit_steps() -> void:
	%StepScroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED if portrait else ScrollContainer.SCROLL_MODE_AUTO
	if portrait:
		var h:=0.0
		for child in %Steps.get_children():h+=child.custom_minimum_size.y+2
		%StepScroll.custom_minimum_size.y=h
	else:%StepScroll.custom_minimum_size.y=0

func _show_book(value:bool) -> void:
	%Book.visible=value
	%BookSurface.visible=value
	%Dim.visible=false
	%Bookcase.visible=not value
	%Bookcase.set_interactive(not value)
	%CuisineIndex.visible=not value
	%IngredientIndex.visible=not value
	for b in [%Back,%Orientation]:
		b.add_theme_color_override("font_color",INK)
		b.add_theme_color_override("font_hover_color",GREEN if value else Color("#9a4e29"))
	for l in [%Title,%Hint]:
		l.add_theme_color_override("font_color",INK)
	if value:
		if _animation!=null and _animation.is_valid():_animation.kill()
		%Book.modulate.a=0.2
		_animation=create_tween()
		_animation.tween_property(%Book,"modulate:a",1.0,.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_layout()
func _shelf(clear_search:=true) -> void:
	mode="shelf";chosen={};group_filter="";index_page=0
	_set_portrait(false)
	if clear_search:
		_suppress_search=true;%Search.clear();_suppress_search=false
	%Title.text=Copy.text("Culinary library","料理图书馆")
	%Back.text=Copy.text("< Return","< 返回")
	_refresh_shelf()
	%SearchLine.show()
	%FoodPreview.set_active(false)
	_show_book(false)

func _shelf_entries() -> Array:
	return ingredient_index.entries if shelf_kind=="ingredient" else _book_entries

func _shelf_count() -> int:
	return _shelf_entries().size()

func _refresh_shelf() -> void:
	var entries:=_shelf_entries()
	var last_bay:=maxi(0,ceili(float(ingredient_index.entries.size())/INGREDIENTS_PER_BAY)-1)
	ingredient_bay=clampi(ingredient_bay,0,last_bay)
	%Bookcase.select_shelf(0 if shelf_kind=="cuisine" else ingredient_bay+1)
	%CuisineIndex.add_theme_color_override("font_color",INK if shelf_kind=="cuisine" else Color("#8b7056"))
	%IngredientIndex.add_theme_color_override("font_color",INK if shelf_kind=="ingredient" else Color("#8b7056"))
	%Hint.text=Copy.text("%d volumes · %d dishes"%[entries.size(),catalog.recipes.size()],"%d 册 · %d 道料理"%[entries.size(),catalog.recipes.size()])

func _set_shelf_kind(kind:String) -> void:
	if mode!="shelf" or kind==shelf_kind:return
	shelf_kind=kind;ingredient_bay=0
	_refresh_shelf()
	_show_book(false)

func _shelf_position_changed(index:int) -> void:
	if shelf_kind=="ingredient" and index>0:ingredient_bay=index-1

func _open_category(book_key:String) -> void:
	if mode!="shelf":return
	group_filter=book_key;index_page=0
	_suppress_search=true;%Search.clear();_suppress_search=false
	_open_index()
func _open_index() -> void:
	mode="index"
	_set_portrait(false)
	%Title.text=_book_names.get(group_filter,Copy.text("Library index","图书目录"))
	%Back.text=Copy.text("< Library","< 书柜")
	%SearchLine.show()
	%Index.show();%Detail.hide()
	%FoodPreview.set_active(false)
	_fill_list()
	_show_book(true)
func _search_changed(_query:String) -> void:
	if _suppress_search:return
	index_page=0
	if mode=="shelf":
		if %Search.text.strip_edges().is_empty():return
		group_filter="";_open_index()
	elif mode=="index":_fill_list()
func _back_requested() -> void:
	match mode:
		"detail":_open_index()
		"index":_shelf()
		_:back.emit()
func _clear(node:Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
func _name(id:int) -> String:return Copy.food(id,catalog.name_of(id))
func _keywords(row:Dictionary) -> String:
	var words:PackedStringArray=[_name(row.item),row.title,Copy.group(row.group),row.group]
	for step in catalog.plan(row.item):
		words.append(_name(step.out))
		words.append(Catalog.Food.ITEM_NAMES[step.out])
		words.append(step.verb);words.append(Copy.action(step.verb))
	return " ".join(words).to_lower()

func _fill_list() -> void:
	filtered.clear()
	var query:String=%Search.text.strip_edges().to_lower().replace("，"," ").replace(","," ").replace("+"," ").replace("、"," ")
	var terms:=query.split(" ",false)
	for row in catalog.recipes:
		if group_filter.begins_with("ingredient:"):
			if not ingredient_index.matches(group_filter,row.item):continue
		elif group_filter!="" and row.book!=group_filter:continue
		var matches:=true
		for term in terms:
			if not term in _search_index[row.item]:matches=false;break
		if matches:filtered.append(row)
	filtered.sort_custom(func(a,b):return Copy.name_less(_name(a.item),_name(b.item)))
	_render_index()
func _page_size() -> int:return 8
func _render_index() -> void:
	_clear(%RecipesLeft);_clear(%RecipesRight);_recipe_buttons.clear()
	var per_page:=_page_size()
	var pages:=maxi(1,ceili(float(filtered.size())/per_page))
	index_page=clampi(index_page,0,pages-1)
	%IndexTitle.text=Copy.text("Dishes using this ingredient","可做的料理") if group_filter.begins_with("ingredient:") else Copy.text("Contents","目录")
	%RightTitle.text=Copy.text("Contents","续页")
	%Hint.text=Copy.text("%d dishes"%filtered.size(),"%d 道料理"%filtered.size())
	var begin:=index_page*per_page
	for j in range(begin,mini(begin+per_page,filtered.size())):
		var row:Dictionary=filtered[j]
		var target:VBoxContainer=%RecipesLeft if (j-begin)<4 else %RecipesRight
		_add_index_row(target,row,j)
	if filtered.is_empty():
		var label:=Label.new();label.text=Copy.text("No matching recipes","没有找到对应料理");label.autowrap_mode=3
		%RecipesLeft.add_child(label)
	%PageLabel.text="%02d / %02d"%[index_page+1,pages]
	%Previous.text=Copy.text("< Previous page","< 上一页")
	%Next.text=Copy.text("Next page >","下一页 >")
	%Previous.disabled=index_page==0;%Next.disabled=index_page>=pages-1
func _add_index_row(parent:VBoxContainer,row:Dictionary,no:int) -> void:
	var b:=Button.new()
	b.custom_minimum_size.y=106
	b.focus_mode=Control.FOCUS_NONE
	b.pressed.connect(_select.bind(row))
	parent.add_child(b);_recipe_buttons[row.item]=b
	var box:=HBoxContainer.new()
	box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left=4;box.offset_right=-4;box.offset_top=6;box.offset_bottom=-6
	box.add_theme_constant_override("separation",14)
	b.add_child(box)
	var picture:=TextureRect.new()
	picture.texture=Art.ICONS.get(row.mask)
	picture.custom_minimum_size=Vector2(82,82)
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	box.add_child(picture)
	var col:=VBoxContainer.new();col.mouse_filter=Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL;col.alignment=BoxContainer.ALIGNMENT_CENTER
	box.add_child(col)
	var name_:=Label.new();name_.text=_name(row.item);name_.autowrap_mode=3
	name_.mouse_filter=Control.MOUSE_FILTER_IGNORE;name_.add_theme_font_size_override("font_size",26)
	col.add_child(name_)
	var sub:=Label.new();sub.text=_book_names[row.book] if group_filter=="" or group_filter.begins_with("ingredient:") else Copy.text("Recipe %02d"%(no+1),"料理 %02d"%(no+1))
	sub.add_theme_font_size_override("font_size",18);sub.add_theme_color_override("font_color",MUTED);sub.mouse_filter=Control.MOUSE_FILTER_IGNORE
	col.add_child(sub)
	var arrow:=Label.new();arrow.text=">";arrow.vertical_alignment=1
	arrow.add_theme_color_override("font_color",MUTED);arrow.mouse_filter=Control.MOUSE_FILTER_IGNORE
	box.add_child(arrow)
func _previous() -> void:
	if mode=="index":index_page-=1;_render_index()
	elif mode=="detail":
		var i:=filtered.find(chosen)
		if i>0:_select(filtered[i-1])
func _next() -> void:
	if mode=="index":index_page+=1;_render_index()
	elif mode=="detail":
		var i:=filtered.find(chosen)
		if i>=0 and i+1<filtered.size():_select(filtered[i+1])

func _select(row:Dictionary) -> void:
	chosen=row;mode="detail"
	%Title.text=""
	%Back.text=Copy.text("< Contents","< 目录")
	%SearchLine.hide()
	%Index.hide();%Detail.show()
	%DishTitle.text=_name(row.item)
	%DishCategory.text=_book_names.get(row.book,Copy.group(row.group))
	%RealMethod.text=Copy.method(row.item)
	_clear(%Ingredients);_clear(%Steps);_step_buttons.clear()
	var guide:Array[Dictionary]=catalog.plan(row.item)
	var raw_counts:Dictionary={}
	var process_steps:Array[Dictionary]=[]
	for step in guide:
		if step.verb=="Take":
			if step.out not in [I.PLATE,I.POT,I.SKILLET,I.BOWL,I.TRAY_0]:
				raw_counts[step.out]=raw_counts.get(step.out,0)+1
		else:process_steps.append(step)
	for item in raw_counts:
		var chip:=Button.new()
		chip.text=_name(item)+(" ×%d"%raw_counts[item] if raw_counts[item]>1 else "")
		chip.custom_minimum_size.y=44
		chip.add_theme_font_size_override("font_size",21)
		chip.add_theme_stylebox_override("normal",_flat(Color(.57,.48,.31,.085),9,6))
		chip.focus_mode=Control.FOCUS_NONE
		chip.pressed.connect(_show_ingredient.bind(item));%Ingredients.add_child(chip)
	%StepsTitle.text=Copy.text("How to cook · %d"%process_steps.size(),"游戏合成 · %d 步"%process_steps.size())
	for i in process_steps.size():_add_step(i,process_steps[i])
	%StepScroll.scroll_vertical=0;%Detail.scroll_vertical=0
	%FoodPreview.set_active(true)
	_show_dish()
	var current_index:=filtered.find(row)
	%PageLabel.text="%02d / %02d"%[maxi(1,current_index+1),maxi(1,filtered.size())]
	%Previous.text=Copy.text("< Previous dish","< 上一道");%Next.text=Copy.text("Next dish >","下一道 >")
	%Previous.disabled=current_index<=0;%Next.disabled=current_index<0 or current_index>=filtered.size()-1
	_fit_steps();_show_book(true)
func _add_step(index:int,step:Dictionary) -> void:
	var card:=Button.new();card.custom_minimum_size.y=87
	card.focus_mode=Control.FOCUS_NONE;card.toggle_mode=true
	card.pressed.connect(_show_step.bind(index,step))
	%Steps.add_child(card);_step_buttons.append(card)
	var box:=HBoxContainer.new()
	box.mouse_filter=Control.MOUSE_FILTER_IGNORE;box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left=4;box.offset_right=-6;box.offset_top=5;box.offset_bottom=-5
	box.add_theme_constant_override("separation",16);card.add_child(box)
	var num:=Label.new();num.text="%02d"%(index+1);num.custom_minimum_size.x=40;num.vertical_alignment=1
	num.add_theme_font_size_override("font_size",27);num.add_theme_color_override("font_color",Color("#ab8850"))
	num.mouse_filter=Control.MOUSE_FILTER_IGNORE;box.add_child(num)
	var col:=VBoxContainer.new();col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.alignment=BoxContainer.ALIGNMENT_CENTER;col.mouse_filter=Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation",4);box.add_child(col)
	var h:=Label.new();h.text=Copy.action(step.verb);h.add_theme_font_size_override("font_size",23)
	h.add_theme_color_override("font_color",GREEN);h.mouse_filter=Control.MOUSE_FILTER_IGNORE;col.add_child(h)
	var cap:=Label.new();var parts:PackedStringArray=[]
	for input in step.inputs:parts.append(_name(input))
	var output:=_name(step.out)
	if step.verb=="Plate" and output in parts:output+=Copy.text(" (plated)"," (装盘)")
	cap.text=" + ".join(parts)+"  →  "+output
	cap.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;cap.add_theme_font_size_override("font_size",21)
	cap.mouse_filter=Control.MOUSE_FILTER_IGNORE;col.add_child(cap)
func _clear_step_selection() -> void:
	for b in _step_buttons:b.set_pressed_no_signal(false)
func _show_dish() -> void:
	_clear_step_selection()
	if chosen.is_empty():return
	%FoodPreview.show_items(catalog,[int(chosen.item)])
	%ShowDish.text=Copy.text("Finished dish","成品")
	%ShowDish.disabled=true
func _show_ingredient(item:int) -> void:
	_clear_step_selection();%FoodPreview.show_items(catalog,[item])
	%ShowDish.text=Copy.text("< Finished dish","< 查看成品");%ShowDish.disabled=false
func _show_step(index:int,step:Dictionary) -> void:
	_clear_step_selection();_step_buttons[index].set_pressed_no_signal(true)
	var ids:Array[int]=[]
	if not catalog.path_for(step.out).is_empty():ids.append(step.out)
	else:
		for item in step.inputs:
			if not catalog.path_for(item).is_empty():ids.append(item)
	if ids.is_empty():ids.append(chosen.item)
	%FoodPreview.show_items(catalog,ids)
	%ShowDish.text=Copy.text("< Finished dish","< 查看成品");%ShowDish.disabled=false
