extends RefCounted
## Read-only assignment of existing food to waiting orders across modes.
static func add(counts:Dictionary,key:String)->void:
	if not key.is_empty():counts[key]=int(counts.get(key,0))+1

static func uncovered(orders:Array,reserved:Dictionary,key_for:Callable)->Array:
	var count:=reserved.duplicate()
	var remaining:Array=[]
	for order in orders:
		var key:Variant=key_for.call(order)
		if int(count.get(key,0))>0:count[key]-=1
		else:remaining.append(order)
	return remaining
