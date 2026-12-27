extends SceneTree
const Catalog := preload("res://cookbook/cooking_catalog.gd")
func _initialize() -> void:
	var data := Catalog.new()
	var count := 0
	var fail := 0
	for row in data.recipes:
		var plan := data.plan(row.item)
		if plan.is_empty():
			print("NO PLAN ",row);fail += 1
			continue
		var inventory: Array[int] = []
		for step in plan:
			if step.verb == "Take":
				if step.out not in data.sources:
					fail += 1
				inventory.append(step.out)
				continue
			if step not in data.actions_for(Array(step.inputs,TYPE_INT,"",null)):
				fail += 1;break
			for input in step.inputs:
				if input not in inventory:
					print("MISSING ",row.title,step,input);fail += 1;break
				inventory.erase(input)
			inventory.append(step.out)
		if row.item not in inventory:
			print("NOT COMPLETE ",row.title);fail += 1
		elif data.path_for(row.item).is_empty() or not ResourceLoader.exists(data.path_for(row.item)):
			print("MISSING MODEL ",row.title);fail += 1
		else:
			count += 1
			print("PASS ",row.title," steps=",plan.size())
	print("COOKBOOK_GRAPH_RESULT ",count,"/",data.recipes.size()," edges=",data.edges.size()," failures=",fail)
	quit(0 if fail==0 and count==data.recipes.size() else 1)
