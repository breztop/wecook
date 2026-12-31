extends SceneTree
const IO := preload("res://game/save_io.gd")
const Progress := preload("res://game/campaign_progress.gd")
const Record := preload("res://game/kitchen_record.gd")
const Policy := preload("res://game/save_policy.gd")
const State := preload("res://kitchen/rules/kitchen_state.gd")
const Catalog := preload("res://levels/catalog.gd")
const Restaurant := preload("res://modes/restaurant/rules/restaurant.gd")
const Store := preload("res://modes/restaurant/game/store.gd")
const Layout := preload("res://modes/free_kitchen/free_layout.gd")
const Presets := preload("res://modes/free_kitchen/free_presets.gd")
var checks := 0
var failures := 0
var directory := "user://shared-save-qa-%d" % Time.get_ticks_usec()

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(title)

func _run() -> void:
	# The same commit path creates parent directories and checks bounds before
	# touching previous committed bytes. Inject a failed replace as well.
	var plain := directory.path_join("nested/test")
	check(IO.save_bytes(plain, "before".to_utf8_buffer(), 20) == OK, "create new nested file")
	check(IO.save_bytes(plain, "over-limit".to_utf8_buffer(), 3) != OK and FileAccess.get_file_as_string(plain) == "before", "bounded write preserves prior bytes")
	check(IO.read_bounded(plain, 3).is_empty(), "bounded read rejects oversized file")
	var blocked := directory.path_join("blocked")
	DirAccess.make_dir_recursive_absolute(blocked)
	check(IO.save_bytes(blocked, PackedByteArray([1]), 20) != OK and DirAccess.dir_exists_absolute(blocked) and not FileAccess.file_exists(blocked + ".tmp"), "failed replace cleans only attempted temp")

	# Load an existing native ConfigFile, commit an updated record and reload
	# actual campaign/score models rather than validating only the helper.
	var path := directory.path_join("campaign.cfg")
	var progress := Progress.new()
	progress.stars[0] = 2
	progress.scores[0] = 500
	var cfg := ConfigFile.new()
	cfg.set_value("map", "version", 1)
	cfg.set_value("map", "data", progress.data())
	check(cfg.save(path) == OK, "native config fixture")
	var restarted := Progress.new()
	restarted.restore(path)
	check(restarted.data() == progress.data(), "existing campaign record loads without conversion")
	restarted.scores[0] = 550
	restarted.gates = 3
	restarted.save()
	var next := Progress.new()
	next.restore(path)
	check(next.data() == restarted.data(), "campaign save and restart")
	cfg.set_value("map", "data", PackedInt32Array([-1, 99]))
	check(cfg.save(path) == OK, "invalid campaign fixture")
	next.restore(path)
	check(next.data() == restarted.data(), "invalid campaign cannot mutate live progress")

	# Mode scopes remain separate, test state stays in-memory, practice/live
	# shifts cannot accidentally write completed records.
	var score_path := directory.path_join("level.cfg")
	var record := Record.new(score_path)
	check(record.load_from_disk() == OK, "missing score is normal")
	var shift := State.new(Catalog.rules(0))
	shift.score = shift.rules.star_scores[2]+100
	shift.served = shift.rules.minimum_deliveries
	check(record.save_result(shift, false) == OK and not FileAccess.file_exists(score_path), "unfinished score not stored")
	shift.phase = State.Phase.FINISHED
	shift.practice = true
	check(record.save_result(shift, false) == OK and not FileAccess.file_exists(score_path), "practice score not stored")
	shift.practice = false
	check(record.save_result(shift, false) == OK and record.stars(false) == 3, "completed score persisted")
	var best := shift.score
	shift.score -= 40
	check(record.save_result(shift, false) == OK and record.score(false) == best, "lower score cannot reset high score")
	check(record.save_result(shift, true, true) == OK, "LAN mode saved independently")
	var again := Record.new(score_path)
	check(again.load_from_disk() == OK and again.score(false) == best and again.score(true,true) == shift.score and again.score(true) == 0, "score modes after independent reload")
	var memory := Record.new("")
	check(memory.save_result(shift,true) == OK and memory.score(true) == shift.score, "empty path uses test-memory record")

	# Current restaurant schema uses the original size-prefixed Variant
	# record. Use actual rule snapshots and a separately constructed fixture.
	var store := Store.new(directory.path_join("restaurant") + "/")
	var rules := Restaurant.new(2, "career", 2)
	var positions := [Vector3(1,0,2), Vector3(3,0,4)]
	var slot: String = store.base + "slot_1.save"
	check(store.save(1,rules.s,positions), "first restaurant save")
	var first: Dictionary = store.read("slot_1")
	check(first.get("positions") == positions and first.get("stations") == rules.s.stations, "restaurant positions and station records exact")
	var file := FileAccess.open(store.base + "old_fixture", FileAccess.WRITE)
	var payload := var_to_bytes({"version":Store.VERSION, "data":first})
	file.store_32(payload.size())
	file.store_buffer(payload)
	file.close()
	check(store.load_file(store.base+"old_fixture") == first and FileAccess.get_file_as_bytes(slot) == FileAccess.get_file_as_bytes(store.base+"old_fixture"), "original binary format byte-identical")
	rules.s.money += 7
	check(store.save(1,rules.s,positions), "second restaurant save")
	check(store.load_file(slot+".bak") == first, "previous valid backup")
	var second: Dictionary = store.read("slot_1")
	var corrupt := second.duplicate(true)
	corrupt.erase("hands")
	check(IO.save_record(slot, corrupt, Store.VERSION, Store.FILE_LIMIT) == OK, "inject semantic corruption into complete envelope")
	check(Store.new(store.base).read("slot_1") == first, "invalid current payload uses prior valid backup")
	check(not store.write("slot_1", corrupt), "invalid writer refused")
	rules.s.money += 7
	check(store.save(1,rules.s,positions), "replace corrupted primary")
	check(store.load_file(slot+".bak") == first, "invalid primary never overwrites good backup")
	check(Store.new(store.base).read("slot_1").money == rules.s.money, "restaurant restarted on new valid primary")
	check(not FileAccess.file_exists(slot+".bak.tmp") and not FileAccess.file_exists(slot+".tmp"), "atomic backup and primary leave no stale temp")
	check(IO.save_bytes(slot, PackedByteArray([1]), 20) == OK and Store.new(store.base).read("slot_1") == first, "truncated restaurant primary still recovers")

	# Real named layout geometry survives idempotent saves/restart; invalid
	# JSON/content digest isn't returned, and malformed writes are refused.
	var layouts := directory.path_join("layouts")
	var list := Presets.default_layout(&"fresh")
	check(Layout.save_named("actual", &"fresh", list, layouts, false) == OK, "free kitchen actual named layout")
	var saved := Layout.load_named("actual", layouts)
	check(saved.stations == list and saved.private_sync == false and int(saved.revision)==1, "named layout matches after load")
	check(Layout.save_named("actual", &"fresh", list, layouts, false) == OK, "idempotent re-save")
	var same := Layout.load_named("actual", layouts)
	check(same.layout_id == saved.layout_id and same.revision == saved.revision, "stable named ID and revision")
	check(Layout.save_named("actual", &"fresh", [{}], layouts) != OK and Layout.load_named("actual", layouts) == same, "malformed write preserves named record")
	check(Layout.save_named("actual", &"fresh", list, layouts, true) == OK, "private-sync change")
	var changed := Layout.load_named("actual", layouts)
	check(changed.layout_id == same.layout_id and int(changed.revision) == 2 and changed.private_sync, "changed content increments revision")
	changed.stations[0].cell[0] += 1
	check(IO.save_json(layouts.path_join("actual.json"), changed, Layout.FILE_LIMIT) == OK and Layout.load_named("actual", layouts).is_empty(), "tampered digest rejected")
	# Test-mode boot must not erase a file merely because it is an old test
	# record; test progress already avoids disk. This is our isolated HOME.
	var sentinel := "user://campaign.cfg"
	check(IO.save_bytes(sentinel, "unrelated-record".to_utf8_buffer(), 100) == OK, "isolated legacy-path sentinel")
	var prior_mode: Variant = ProjectSettings.get_setting("application/config/save_mode")
	ProjectSettings.set_setting("application/config/save_mode", "test")
	Policy.start()
	check(FileAccess.get_file_as_string(sentinel) == "unrelated-record", "test boot leaves saved files intact")
	ProjectSettings.set_setting("application/config/save_mode", prior_mode)
	print("Shared persistence: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))
