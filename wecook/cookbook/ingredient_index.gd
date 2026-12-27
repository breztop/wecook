extends RefCounted
## Reverse index derived from the canonical assembly graph. Raw and dirty
## variants of a single seafood ingredient share one volume.
const Catalog := preload("res://cookbook/cooking_catalog.gd")
const Copy := preload("res://cookbook/recipe_copy.gd")
const I := Catalog.I
const CONTAINERS := [I.PLATE,I.POT,I.SKILLET,I.BOWL,I.TRAY_0]
const COLORS := ["#526c53","#745637","#3f6470","#866045","#6d5877"]

var entries:Array[Dictionary]=[]
var by_item:Dictionary={}
var by_recipe:Dictionary={}

func _init(catalog:Catalog) -> void:
	for row in catalog.recipes:
		var source_ids:Array[int]=[]
		for step in catalog.plan(row.item):
			if step.verb!="Take" or step.out in CONTAINERS:continue
			var source:int=Catalog.Food.RINSE_MAP.get(step.out,step.out)
			if source in source_ids:continue
			source_ids.append(source)
			if not by_item.has(source):by_item[source]=[]
			by_item[source].append(row.item)
		by_recipe[row.item]=source_ids
	for item in by_item:
		var title:=Copy.food(item,catalog.name_of(item))
		entries.append({"key":"ingredient:"+str(item),"title":title,"initial":Copy.name_initial(title),"item":item,
			"color":COLORS[item%COLORS.size()],"icon":null,"count":by_item[item].size()})
	entries.sort_custom(func(a,b):return Copy.name_less(a.title,b.title))

func matches(key:String,recipe:int) -> bool:
	return recipe in by_item.get(int(key.trim_prefix("ingredient:")),[])

func keys_for(recipe:int) -> Array:
	return by_recipe.get(recipe,[])
