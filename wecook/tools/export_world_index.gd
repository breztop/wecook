extends SceneTree
const Order=preload("res://levels/world_order.gd")
const Catalog=preload("res://levels/catalog.gd")
func _initialize():export_index.call_deferred()
func export_index():
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1:
		push_error("Usage: godot --headless --path wecook --script tools/export_world_index.gd -- /absolute/output.csv")
		quit(1);return
	var csv:=FileAccess.open(args[0],FileAccess.WRITE)
	if csv==null:quit(1);return
	csv.store_csv_line(PackedStringArray(["world_number","stable_scene","name","scene_path","rules_path","duration_s","minimum_deliveries","plate_stock","recipe_names","order_count","training","star_scores","duo_star_scores"]))
	for world in range(1,Order.IDS.size()+1):
		var id:int=Order.IDS[world-1]
		var rules=Catalog.rules(id)
		var folder:=Catalog.folder(id)
		var duo_goals:Vector3i=rules.resolved(2).star_scores
		var recipes:Array[String]=[]
		for recipe in rules.recipes:recipes.append(recipe.title)
		csv.store_csv_line(PackedStringArray([str(world),"level_%02d"%(id+1),Catalog.NAMES[id],folder+"kitchen.tscn",folder+"level_%02d.tres"%(id+1),str(rules.duration),str(rules.minimum_deliveries),str(rules.plate_stock),"; ".join(recipes),str(rules.order_schedule.size()),"yes" if Order.tutorial(id) else "no","%d;%d;%d"%[rules.star_scores.x,rules.star_scores.y,rules.star_scores.z],"%d;%d;%d"%[duo_goals.x,duo_goals.y,duo_goals.z]]))
	csv.close()
	quit()
