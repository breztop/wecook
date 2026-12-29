extends SceneTree

const View := preload("res://kitchen/world/kitchen_item_view.gd")
const ROOT := "res://assets/shared/environment/"
const MODELS := [
	"water_life/boat.tscn", "water_life/buoy.tscn",
	"water_life/fish_school.tscn", "water_life/fish_school_02.tscn", "water_life/fish_school_03.tscn",
	"water_life/lily_flower.tscn", "water_life/lily_pad_1.tscn", "water_life/lily_pad_2.tscn",
	"water_life/lily_pad_3.tscn", "water_life/lily_pad_4.tscn",
	"water_life/reed_clump.tscn", "water_life/reed_clump_b.tscn",
	"vegetation/reed_patch_low.tscn", "vegetation/driftwood.tscn", "urban/planter_box.tscn"]
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _run() -> void:
	for model in MODELS:
		var scene := load(ROOT + model) as PackedScene
		check(scene != null, model + " loads")
		if scene == null:
			continue
		var node := scene.instantiate() as Node3D
		root.add_child(node)
		var bounds := View.model_bounds(node)
		check(bounds.has_volume(), model + " valid visual bounds")
		check(node.find_children("*", "CollisionObject3D", true, false).is_empty(), model + " visual only")
		if node.has_method("seek"):
			node.call("seek", 3.2)
		if not model.begins_with("water_life/"):
			var faces := 0
			for part: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				faces += part.mesh.get_faces().size() / 3
			check(faces <= 400, model + " bounded triangle count")
			print("ENV_MODEL ", model, " ", bounds.size, " ", bounds.position.y, " ", faces)
		node.free()
	for level in [14,17,18,19,20,24,25,26,27,28]:
		var scene := load("res://levels/level_%02d/kitchen.tscn" % level) as PackedScene
		check(scene != null, "level %02d loads" % level)
		if scene == null:
			continue
		var room := scene.instantiate()
		root.add_child(room)
		await process_frame
		check(room.is_inside_tree(), "level %02d constructs" % level)
		room.free()
		await process_frame
	print("ENV_REUSE checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
