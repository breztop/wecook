extends SceneTree
const C:=preload("res://cookbook/cooking_catalog.gd")
const Copy:=preload("res://cookbook/recipe_copy.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("_run")
func check(value:bool,message:String)->void:
	checks+=1
	if not value:failures+=1;print("FAIL: ",message)
func _search(book,value:String)->void:
	book.get_node("%Search").text=value
	book.get_node("%Search").text_changed.emit(value)
func _run()->void:
	TranslationServer.set_locale("zh_CN")
	var game=load("res://game/game.tscn").instantiate()
	root.add_child(game);current_scene=game
	await process_frame;await process_frame
	check(game.page.has_node("Briefing/Cookbook"),"home entry")
	game.page.get_node("Briefing/Cookbook").pressed.emit()
	await process_frame;await process_frame
	var book=game.page
	check(book.name=="Cookbook" and game.kitchen==null and not game.lan.active,"independent library route")
	check(book.mode=="shelf" and book.catalog.recipes.size()==46 and book.groups.size()==9 and book.get_node("%Bookcase").volumes.size()==9,"nine real physical volumes, 46 immediately browseable dishes")
	var all_descriptions_valid:bool=Copy.DESCRIPTIONS.data.size()==book.catalog.recipes.size()
	for row in book.catalog.recipes:
		var name_key:=str(C.I.find_key(row.item))
		var description:Dictionary=Copy.DESCRIPTIONS.data.get(name_key,{})
		all_descriptions_valid=all_descriptions_valid and not str(description.get("zh_CN","")).is_empty() and not str(description.get("en","")).is_empty()
	check(all_descriptions_valid,"all 46 real-world descriptions are external bilingual JSON keyed by item symbol")
	check(Copy.method(C.I.STEAMED_LOBSTER_DISH)=="清洗龙虾，整只或切半蒸熟，装盘后调味。","JSON text reaches current locale")
	var groups={}
	for row in book.catalog.recipes:groups[row.book]=groups.get(row.book,0)+1
	check(groups.size()==9 and groups["japanese"]==6 and groups["seafood"]==6 and groups["dough"]==9,"natural nine cuisine groups")
	check(not book.portrait and not book.get_node("%Orientation").visible,"shelf locked to landscape, no toggle")
	book.get_node("%Orientation").pressed.emit()
	check(not book.portrait,"shelf ignores orientation request")
	var shelf=book.get_node("%Bookcase")
	check(shelf.shelves.size()==2 and is_equal_approx(shelf.shelves[1].root.position.x,shelf.SPACING),"two persistent world-space bookcases")
	var original=shelf.shelves[0].volumes[0]
	shelf.motion_enabled=true
	shelf.moving=true
	shelf._apply_pose(Vector3(0,shelf.ENTRY_ANGLE,1.18))
	shelf._update_input()
	check(is_equal_approx(shelf.camera_yaw,-45.0) and not shelf.get_node("TouchTargets").visible,"entrance begins at 45 degrees with book input locked")
	shelf._intro()
	await create_timer(.65).timeout
	check(shelf.camera_yaw>-45.0 and shelf.camera_yaw<0.0 and shelf.moving,"actual entrance tween interpolates camera angle")
	await shelf.transition_finished
	check(not shelf.moving and absf(shelf.camera_yaw)<.001 and shelf.get_node("TouchTargets").visible,"frontal entrance settles and enables book hits")
	shelf.select_shelf(1)
	await create_timer(.50).timeout
	check(shelf.camera_x>0.0 and shelf.camera_x<shelf.SPACING and absf(shelf.camera_yaw)<.001 and shelf.moving,"actual lateral camera tween, not shelf replacement")
	await shelf.transition_finished
	check(is_equal_approx(shelf.camera_x,shelf.SPACING) and shelf.volumes.size()==30 and shelf.shelves[0].volumes[0]==original,"pan reaches neighboring physical shelf and preserves prior books")
	shelf.motion_enabled=false
	shelf.select_shelf(0)

	book._open_category("japanese");await process_frame
	check(book.mode=="index" and book.filtered.size()==6 and book._recipe_buttons.size()==6,"physical volume routes to category index")
	check(not book.portrait and not book.get_node("%Orientation").visible,"directory has no orientation toggle")
	book.get_node("%Orientation").pressed.emit()
	check(not book.portrait,"directory ignores orientation request")
	book._recipe_buttons[C.I.FISH_ROLL].pressed.emit();await process_frame
	check(book.get_node("%Orientation").visible,"detail provides orientation toggle")
	check(book.mode=="detail" and book.chosen.item==C.I.FISH_ROLL and book.get_node("%FoodPreview")._shown==[C.I.FISH_ROLL],"click recipe opens real 3D hero")
	book.get_node("%Steps").get_child(0).pressed.emit()
	check(book.get_node("%FoodPreview")._shown.size()>0 and not book.get_node("%ShowDish").disabled,"step preview active")
	book.get_node("%ShowDish").pressed.emit()
	check(book.get_node("%FoodPreview")._shown==[C.I.FISH_ROLL],"return to finished model")
	book.get_node("%Back").pressed.emit()
	check(book.mode=="index" and book.group_filter=="japanese","back to book index")
	book.get_node("%Back").pressed.emit()
	check(book.mode=="shelf" and not book.get_node("%Book").visible,"back to library")
	book.get_node("%IngredientIndex").pressed.emit();await process_frame
	check(book.shelf_kind=="ingredient" and book.ingredient_index.entries.size()==30 and shelf.volumes.size()==30,"all ingredient spines in one physical bookcase")
	var fish_key:="ingredient:"+str(C.I.FISH)
	check(book.ingredient_index.matches(fish_key,C.I.FISH_ROLL) and book.ingredient_index.matches(fish_key,C.I.STEAMED_FISH_DISH) and not book.ingredient_index.matches(fish_key,C.I.PIZZA_DISH),"fish reverse lookup crosses cuisines and excludes unrelated dishes")
	var sorted:=true
	for i in range(1,book.ingredient_index.entries.size()):
		sorted=sorted and not Copy.name_less(book.ingredient_index.entries[i].title,book.ingredient_index.entries[i-1].title)
	check(sorted,"ingredient volume names sorted")
	check(not book.has_node("%ShelfNext") and not book.has_node("%ShelfPrevious"),"no shelf page controls")
	var layout:Array=shelf._spine_layout(book.ingredient_index.entries,15)
	var grouped_gap:float=layout[1].x-layout[0].x
	var same_gap:float=layout[2].x-layout[1].x
	check(grouped_gap>same_gap*1.20,"alphabet group boundaries have more physical spacing")
	book._open_category(fish_key);await process_frame
	check(book.filtered.size()>=2 and book.mode=="index","ingredient book lists dishes")
	book.get_node("%Back").pressed.emit();await process_frame
	check(book.shelf_kind=="ingredient" and shelf.active_index==1,"return keeps continuous ingredient shelf")
	book.get_node("%CuisineIndex").pressed.emit();await process_frame
	check(book.shelf_kind=="cuisine" and shelf.active_index==0,"switch back to cuisine shelves")
	_search(book,"lobster");await process_frame
	check(book.mode=="index" and book.filtered.size()==1,"global search from bookcase")
	book.get_node("%RecipesLeft").get_child(0).pressed.emit()
	check(book.chosen.item==C.I.STEAMED_LOBSTER_DISH,"lobster model")
	book.get_node("%Orientation").pressed.emit();await process_frame
	check(book.portrait and book.get_node("%BookSurface").single_page and book.get_node("%DetailPages").vertical,"portrait single book page and stacked content")
	check(book.chosen.item==C.I.STEAMED_LOBSTER_DISH,"orientation preserves selected recipe")
	book.get_node("%Orientation").pressed.emit();await process_frame
	check(not book.portrait and not book.get_node("%BookSurface").single_page and not book.get_node("%DetailPages").vertical,"landscape returns two-page spread")
	book.get_node("%Orientation").pressed.emit();await process_frame
	check(book.portrait,"portrait before leaving detail")
	book.get_node("%Back").pressed.emit();await process_frame
	check(book.mode=="index" and not book.portrait and not book.get_node("%Orientation").visible and not book.get_node("%BookSurface").single_page,"returning from portrait restores landscape directory")
	_search(book,"rice + nori")
	check(book.filtered.size()>=3,"multiple ingredient search")
	_search(book,"steam + crab")
	check(book.filtered.size()==1,"ingredient and process search")
	book.get_node("%Back").pressed.emit()
	book._open_category("dough");await process_frame
	check(book.mode=="index" and book.group_filter=="dough" and book.filtered.size()==9,"dumplings and bao volume")
	book.get_node("%Next").pressed.emit()
	check(book.index_page==1 and book._recipe_buttons.size()==1,"page turns preserve category")
	book.get_node("%Previous").pressed.emit()
	check(book.index_page==0 and book._recipe_buttons.size()==8,"index previous page")
	for row in book.filtered:
		if row.item==C.I.GREEN_BAO_DISH:book._select(row);break
	check(book.get_node("%Steps").get_child_count()>2,"bao assembly")
	book.get_node("%Back").pressed.emit();book.get_node("%Back").pressed.emit();book.get_node("%Back").pressed.emit()
	await process_frame
	check(game.page.has_node("Briefing/Cookbook") and game.kitchen==null and not game.lan.active,"return home without gameplay")
	game.page.get_node("Briefing/Cookbook").pressed.emit();await process_frame
	check(game.page.mode=="shelf" and game.page.chosen.is_empty() and not game.page.portrait and not game.page.get_node("%Orientation").visible,"no persisted selection or orientation")
	# Capacity check: a synthetic 120-ingredient catalog extends the same
	# 3D aisle, then changes position by a real drag instead of a page button.
	var samples:Array=[]
	var reference=game.page.ingredient_index.entries
	var font:Font=game.page._heading_font
	for i in 120:
		var entry:Dictionary=reference[i%reference.size()].duplicate()
		entry.key="virtual:"+str(i)
		samples.append(entry)
	var pages:Array=[game.page._book_entries]
	for start in range(0,samples.size(),36):pages.append(samples.slice(start,mini(start+36,samples.size())))
	game.queue_free();await process_frame
	var fixture=load("res://cookbook/library_bookcase.tscn").instantiate()
	root.add_child(fixture)
	await process_frame
	fixture.configure_library(pages,font)
	fixture.select_shelf(1)
	check(fixture.shelves.size()==5 and fixture.shelves[4].volumes.size()==12,"120 ingredients extend into continuous physical aisle")
	var clicks=[0]
	fixture.opened.connect(func(_key):clicks[0]+=1)
	var down:=InputEventMouseButton.new()
	down.button_index=MOUSE_BUTTON_LEFT;down.pressed=true;down.position=Vector2(fixture.size.x*.96,fixture.size.y*.65)
	fixture._input(down)
	var drag:=InputEventMouseMotion.new()
	drag.position=Vector2(fixture.size.x*.04,down.position.y)
	fixture._input(drag)
	fixture._open(0)
	check(fixture.moving and fixture.camera_x>fixture.SPACING and clicks[0]==0,"drag pans along continuous aisle and prevents accidental book selection")
	down.pressed=false;down.position=drag.position;fixture._input(down)
	await fixture.transition_finished
	check(fixture.active_index==2 and not fixture.moving,"drag settles at neighbouring bookcase without page control")
	fixture.queue_free();await process_frame
	print("COOKBOOK_UI_RESULT ",checks-failures,"/",checks)
	quit(1 if failures else 0)
