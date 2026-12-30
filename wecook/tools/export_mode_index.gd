extends SceneTree
const Course := preload("res://modes/restaurant/data/tutorial_course.gd")
const District := preload("res://ui/district.gd")
const Preview := preload("res://ui/level_preview.gd")
const Arena := preload("res://modes/versus/arena_catalog.gd")
const Match := preload("res://modes/versus/versus_match.gd")

func _initialize() -> void:
	export_index.call_deferred()

func export_index() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Usage: godot --headless --path wecook --script tools/export_mode_index.gd -- /absolute/output.csv")
		quit(1)
		return
	var csv := FileAccess.open(args[0], FileAccess.WRITE)
	if csv == null:
		quit(1)
		return
	csv.store_csv_line(PackedStringArray(["mode", "level_number", "name", "entry_id", "scene_or_stage", "rules_path", "days", "customers_by_day", "arrival_intervals_s", "base_patience_s", "menu", "round_durations_s", "description", "room_mode", "local_scene_path", "arena_ticket_interval_s", "arena_ticket_lifetime_s","district_stop","solo_intervals_s"]))
	for i in Course.NAMES.size():
		var chapter := i+1
		var menu := PackedStringArray()
		for dish in Course.menu(chapter):
			menu.append(str(dish))
		var guests := PackedStringArray()
		var intervals := PackedStringArray()
		var patience := PackedStringArray()
		var solo := PackedStringArray()
		for day in range(1,Course.CUSTOMERS[i].size()+1):
			guests.append(str(Course.CUSTOMERS[i][day-1]))
			var shared:float=Course.daily_value(chapter,day,"interval",Course.INTERVAL[i])
			intervals.append(str(shared))
			solo.append(str(Course.daily_value(chapter,day,"solo_interval",shared)))
			patience.append(str(Course.daily_value(chapter,day,"patience",Course.PATIENCE[i])))
		csv.store_csv_line(PackedStringArray(["restaurant", str(chapter), Course.NAMES[i], "chapter_" + str(chapter), "res://assets/restaurant/stage/restaurant_stage.tscn", "res://modes/restaurant/data/tutorial_course.gd", str(guests.size()), ";".join(guests), ";".join(intervals), ";".join(patience), ";".join(menu), "", Course.LESSONS[i], "", "", "", "",str(Course.stop_for_chapter(chapter)),";".join(solo)]))
	if District.ARENA_NAMES.size() != Preview.ARENA_SCENES.size() or Arena.NAMES.size()!=Arena.LOCAL_SCENES.size() or Arena.NAMES.size()!=Arena.MODES.size() or Arena.NAMES.size()!=Arena.SOURCES.size() or Arena.NAMES.size()!=Arena.BRIEFS.size():
		push_error("arena entry and scene list differ")
		quit(1)
		return
	for i in District.ARENA_NAMES.size():
		var scene: String = Arena.SCENES[i]
		var source = load(Arena.SOURCES[i])
		var recipes:=PackedStringArray()
		for recipe in source.recipes:recipes.append(recipe.title)
		if not ResourceLoader.exists(scene) or not ResourceLoader.exists(Arena.LOCAL_SCENES[i]) or not ResourceLoader.exists(Arena.SOURCES[i]) or not ResourceLoader.exists("res://modes/%s/mode.gd"%Arena.MODES[i]):
			push_error("missing arena scene: " + scene)
			quit(1)
			return
		var durations := PackedStringArray()
		for seconds in Match.DURATIONS: durations.append(str(seconds))
		csv.store_csv_line(PackedStringArray(["arena", str(i+1), District.ARENA_NAMES[i], "district_stop_" + str(i), scene, Arena.SOURCES[i], "", "", "", "", ";".join(recipes), ";".join(durations), Arena.BRIEFS[i], str(Arena.MODES[i]), Arena.LOCAL_SCENES[i], str(source.duel_interval), str(source.duel_ticket_lifetime),str(i),""]))
	csv.close()
	quit()
