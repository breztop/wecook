extends SceneTree
const Game = preload("res://modes/restaurant/game/game.tscn")
const Seed = preload("res://modes/restaurant/data/restaurant_seed.gd")
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")
var checks := 0
var errors := 0

func _initialize(): run.call_deferred()

func check(ok: bool, detail: String):
	checks += 1
	if not ok:
		errors += 1
		push_error(detail)

func run():
	root.size = Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	game.store = preload("res://modes/restaurant/game/store.gd").new("user://seed-code-tests/")
	game.ui.store = game.store
	var ui = game.ui
	TranslationServer.set_locale("zh_CN")
	ui.headquarters()
	var input = ui.root.find_child("SeedField",true,false)
	input.text = "0x1234"
	input.text_changed.emit(input.text)
	check(input.text == "01234" and ui.seed_value == 1234,"digits filtered")
	for seed in [0,1,12345678,99999999]:
		for variant in range(4):
			var code := Seed.run_code(seed,2,3,4,2,variant)
			check(ui.import_run_code(code),"valid complete code")
			check(ui.current_run_code() == code,"canonical round trip")
			var opts: Dictionary = ui.options()
			var r = Rules.new(2,"career",opts.family,opts.layout,opts.theme,opts.seed,opts.variant,opts.days)
			var again = Rules.new(2,"career",opts.family,opts.layout,opts.theme,opts.seed,opts.variant,opts.days)
			check(r.s.stations == again.s.stations and r.s.offers == again.s.offers and Rules.Day.menu(r.s) == Rules.Day.menu(again.s),"same seed and configuration")
			check(r.s.seed == seed and r.s.variant == opts.variant and r.s.layout == 3 and r.s.theme == 4,"exact option mapping")
	var previous: String = ui.current_run_code()
	for malformed in ["", "W2-1-02-3-4-2-3","W1-00000001-02-3-4-2-3","W2-00000001-99-3-4-2-3","W2-00000001-02-%d-4-2-3"%Rules.Layout.NAMES.size(),"W2-00000001-02-3-%d-2-3"%Rules.Layout.THEMES.size(),"W2-00000001-02-3-4-0-3","W2-00000001-02-3-4-2-9"]:
		check(not ui.import_run_code(malformed) and ui.current_run_code() == previous,"invalid code leaves options unchanged")
	ui.party_size = 2
	check(not ui.import_run_code(Seed.run_code(8,2,3,4,4,3)),"cannot change room player count")
	check(ui.import_run_code(Seed.run_code(8,2,3,4,2,3)),"matching room code")
	ui.party_size = 0
	for locale in ["zh_CN","en"]:
		TranslationServer.set_locale(locale)
		for size in [Vector2i(1280,720),Vector2i(844,390)]:
			root.size = size
			ui.headquarters()
			await process_frame
			await process_frame
			check(ui.root.find_child("CopyRunCode",true,false) != null and ui.root.find_child("PasteRunCode",true,false)!=null,"share controls present")
			for child in ui.root.get_children():
				if child is PanelContainer:
					check(ui.root.get_rect().grow(1).encloses(child.get_rect()),"HQ bounds %s %s %s" % [locale,ui.root.get_rect(),child.get_rect()])
	if DisplayServer.get_name() != "headless":
		ui.headquarters()
		var original: String = ui.current_run_code()
		ui.root.find_child("CopyRunCode",true,false).pressed.emit()
		check(DisplayServer.clipboard_get() == original,"real clipboard copy")
		var alternative := Seed.run_code(888,3,1,2,2,1)
		DisplayServer.clipboard_set(alternative)
		ui.root.find_child("PasteRunCode",true,false).pressed.emit()
		check(ui.current_run_code() == alternative,"real clipboard paste updates selectors")
		DisplayServer.clipboard_set("invalid")
		ui.root.find_child("PasteRunCode",true,false).pressed.emit()
		check(ui.current_run_code() == alternative,"invalid paste does not alter configuration")
		ui.import_run_code(original)
	# Seeded summary displays the seed without changing gameplay or saved data.
	game.begin(2,ui.options())
	var state = game.rules.s
	state.phase = "summary"
	ui.overlay(state,true)
	await process_frame
	await process_frame
	var found := false
	for l in ui.root.find_children("*","Label",true,false):
		found = found or l.text.contains("%08d" % state.seed)
	check(found,"seed present in summary")
	game.queue_free()
	await process_frame
	print("Seed code: %d checks, %d failures" % [checks,errors])
	quit(int(errors>0))
