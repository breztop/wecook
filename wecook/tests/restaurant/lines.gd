extends SceneTree
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")
const Menu = Rules.Menu
const Cook = Rules.Cooking
var errors := 0

func _initialize(): run.call_deferred()
func check(ok: bool, why: String):
	if not ok:
		errors += 1
		push_error(why)
func add(state,kind,x,y,rot:=1) -> Dictionary:
	var m = Rules.Layout.machine(kind,Vector2i(x,y),rot)
	state.stations.append(m)
	return m
func run():
	var r := Rules.new(1,"practice",2)
	var state := r.s
	state.phase="open"
	state.stations.clear()
	var board := add(state,"board",-2,0)
	add(state,"grab",-1,0)
	var combo := add(state,"combine",0,0)
	var end := add(state,"counter",1,0)
	board.item = Menu.key(Menu.I.LETTUCE)
	combo.item = "plate"
	r.workers[0]=0
	Cook.tick(state,r.workers,Menu.rules(2).chop_time+.01)
	r.workers[0]=-1
	for i in 20:
		Rules.Automation.step(state)
	check(end.item == Menu.key(Menu.I.SALAD_DISH),"automation uses canonical plate assembly")
	state.stations.clear()
	var ret := add(state,"return",0,0)
	add(state,"grab",1,0)
	add(state,"washer",2,0)
	add(state,"grab",3,0)
	add(state,"rack",4,0)
	ret.item = "dirty"
	ret.units = 1
	state.stock = 0
	for i in 50:
		Cook.tick(state,[],.2)
		Rules.Automation.step(state)
	check(state.stock==1,"shared wash and transport")
	state.stations.clear()
	for i in 4:
		add(state,"belt",[0,1,1,0][i],[0,0,1,1][i],[1,0,3,2][i])
	state.stations[0].item="plate"
	for i in 30: Rules.Automation.step(state)
	check(state.stations.filter(func(m):return m.item=="plate").size()==1,"no duplicated plate in transport ring")
	print("Shared production lines: ",errors," failures")
	quit(int(errors!=0))
