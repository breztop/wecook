extends RefCounted
## UI-only reservation classification shared by restaurant and race advice.
## Does not advance work, change food, reserve plates or mutate order ledgers.
const Food:=preload("res://kitchen/rules/kitchen_food_catalog.gd")


static func committed_dish(item:int,kind:int=-1)->int:
	# Risen dough in the form is committed to mantou; risen dough on the
	# rolling board and all wrappers are committed to a filled pork bun.
	# A proof rack or ordinary counter of plain dough is uncommitted.
	if item in [Food.Item.RAW_MANTOU,Food.Item.HOT_MANTOU,Food.Item.MANTOU_DISH] or (kind==Food.Kind.BAO_FORM and item==Food.Item.BAO_PROOFED):
		return Food.Item.MANTOU_DISH
	if item in [Food.Item.RAW_PORK_BAO,Food.Item.HOT_PORK_BAO,Food.Item.PORK_BAO_DISH,Food.Item.BAO_WRAPPER] or (kind==Food.Kind.BAO_ROLL and item==Food.Item.BAO_PROOFED):
		return Food.Item.PORK_BAO_DISH
	return Food.Item.EMPTY


static func committed(item:int,kind:int=-1)->int:
	return int(Food.PLATE_MASK.get(committed_dish(item,kind),0))


static func counts(slots:Dictionary,held:Array=[])->Dictionary:
	var reserved:Dictionary={Food.Recipe.MANTOU:0,Food.Recipe.PORK_BAO:0}
	for slot in slots.values():
		var key:=committed(slot.item,slot.kind)
		if reserved.has(key):reserved[key]+=1
	for item in held:
		var key:=committed(item)
		if reserved.has(key):reserved[key]+=1
	return reserved


# The score-race ticket array is already ordered by release/deadline.
# Return a new array; never consume actual tickets or caller's count map.
static func uncovered(orders:Array,reserved:Dictionary)->Array:
	var remaining:Array=[]
	var count:=reserved.duplicate()
	for order in orders:
		var key:int=order.recipe.components
		if int(count.get(key,0))>0:count[key]-=1
		else:remaining.append(order)
	return remaining
