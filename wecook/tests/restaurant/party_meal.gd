extends RefCounted
## Test-only analog input, fed through the same direction/work methods used by
## keyboard, gamepad and touch. No pose teleport or remote state injection.
const Map := preload("res://modes/restaurant/levels/corner.gd")
const Menu := preload("res://modes/restaurant/data/menu.gd")
class TestInput extends "res://modes/restaurant/game/local_input.gd":
	var axis := Vector2.ZERO
	var working := false
	func direction(_p): return axis
	func work(_p): return working

var tree: SceneTree
var restaurant
var input := TestInput.new()
var p := 0

func _init(t:SceneTree, game):
	tree = t
	restaurant = game
	p = game.link.local_slot
	input.count = 1
	game.controls = input
	game.ui.controls = input

func state(): return restaurant.rules.s
func actor(): return restaurant.room.chefs[p]
func pose() -> Vector2: return Vector2(actor().position.x,actor().position.z)
func station(kind:String) -> int:
	for i in state().stations.size():
		if state().stations[i].kind == kind: return i
	return -1

func wait_for(predicate:Callable, label:String, seconds := 12.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds*1000)
	while is_instance_valid(restaurant):
		if predicate.call(): return true
		if Time.get_ticks_msec() >= end:
			print("MEAL diagnostic ",p," ",label," pos=",pose()," focus=",restaurant.room.aim(p,state()).id," hands=",state().hands," phase=",state().phase)
			push_error("meal %d: %s" % [p,label])
			input.axis = Vector2.ZERO
			input.working = false
			return false
		await tree.physics_frame
	return false

func path_to(id:int) -> Array:
	var m=state().stations[id]
	var occupied:=Map.occupied(state().stations)
	var start:=Map.grid(actor().position)
	var queue: Array[Vector2i]=[start]
	var parent:Dictionary={start:start}
	var step:=0
	var end:=Vector2i(999,999)
	while step < queue.size():
		var c := queue[step]
		step += 1
		if Map.DIRECTIONS.any(func(d):return c+d==m.cell):
			end=c
			break
		for d in Map.DIRECTIONS:
			var nxt:Vector2i=c+d
			if Map.BOUNDS.has_point(nxt) and not occupied.has(nxt) and not parent.has(nxt):
				parent[nxt]=c
				queue.append(nxt)
	if end.x==999: return []
	var path: Array=[end]
	while end!=start:
		end=parent[end]
		path.push_front(end)
	return path

func walk_to(cell:Vector2i) -> bool:
	var target := Vector2(cell)*Map.PITCH
	var deadline := Time.get_ticks_msec()+6000
	while pose().distance_to(target)>.16:
		if Time.get_ticks_msec() >= deadline:
			push_error("meal %d blocked on %s at %s" % [p,cell,pose()])
			input.axis=Vector2.ZERO
			return false
		input.axis=((target-pose())*1.7).limit_length(.85)
		await tree.physics_frame
	input.axis=Vector2.ZERO
	return true

func approach(id:int) -> bool:
	if id<0: return false
	var path:=path_to(id)
	if path.is_empty(): return false
	for c in path:
		if not await walk_to(c): return false
	# Turn without walking into the appliance. The server also gets this input.
	input.axis=(Vector2(state().stations[id].cell)*Map.PITCH-pose()).normalized()*.18
	await tree.create_timer(.18).timeout
	input.axis=Vector2.ZERO
	await tree.create_timer(.30).timeout
	return await wait_for(func():return restaurant.room.aim(p,state()).id==id,"focus %s"%state().stations[id].kind,2)

func use(id:int, predicate:Callable,label:String) -> bool:
	if not await approach(id): return false
	restaurant.local_action(0,"use")
	return await wait_for(predicate,label,5)

func gap(cell:Vector2i) -> bool:
	# Retreat from the service aisle to allow the other cook to use it.
	return await walk_to(cell)

func cook() -> bool:
	var lettuce:=station("lettuce")
	var board:=station("board")
	var rack:=station("rack")
	var sink:=station("sink")
	var chopped:=Menu.key(Menu.I.CUT_LETTUCE)
	var salad:=Menu.key(Menu.I.SALAD_DISH)
	var initial_stock:int=state().stock
	if p==1:
		if not await use(lettuce,func():return state().hands[p]=="lettuce","guest pick lettuce"):return false
		if not await use(board,func():return state().stations[board].item=="lettuce","guest place lettuce"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stations[board].item==chopped,"guest work/chop"):return false
		input.working=false
		print("MEAL guest chopped via network")
		if not await gap(Vector2i(-4,-2)):return false
		if not await wait_for(func():return state().served>=1,"host serve",45):return false
		var table:int=-1
		for i in state().stations.size():
			if state().stations[i].kind=="table" and state().stations[i].item=="dirty":table=i;break
		if table<0:
			push_error("meal no dirty plate")
			return false
		if not await use(table,func():return state().hands[p]=="dirty","guest collect dirty plate"):return false
		if not await use(sink,func():return state().stations[sink].item=="dirty","guest deposit dirty plate"):return false
		input.working=true
		restaurant.local_action(0,"use")
		if not await wait_for(func():return state().stock==initial_stock,"guest wash shared plate"):return false
		input.working=false
		print("MEAL guest washed via network")
	else:
		if not await wait_for(func():return state().guests.any(func(g):return g.state=="order"),"customer seated",22):return false
		var g=state().guests.filter(func(v):return v.state=="order")[0]
		var table:int=g.table
		if not await use(table,func():return state().guests.any(func(v):return v.state=="wait"),"host take order"):return false
		if not await wait_for(func():return state().stations[board].item==chopped,"guest chopped",30):return false
		if not await use(rack,func():return state().hands[p]=="plate","host take plate"):return false
		if not await use(board,func():return state().hands[p]==salad,"host assemble guest's lettuce"):return false
		if not await use(table,func():return state().hands[p]=="","host serve salad"):return false
		print("MEAL host plated and served")
		if not await wait_for(func():return state().served>=1,"payment",12):return false
		if not await wait_for(func():return state().stock==initial_stock,"guest clean plate",28):return false
	if state().served!=1 or state().stock!=initial_stock or state().hands!=["",""]:
		push_error("meal mismatched payment or plate conservation")
		return false
	print("MEAL RESULT served=%d stock=%d income=%d" % [state().served,state().stock,state().income])
	return true
