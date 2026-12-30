extends SceneTree
## Shortest grid route comparison using the actual fixed course layout,
## including all occupied furniture cells and two-cell sink.
const Rules:=preload("res://modes/restaurant/rules/restaurant.gd")
const L:=Rules.Layout
const M:=Rules.Map
var checks:=0
var errors:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:errors+=1;push_error(why)
func distance(rows:Array,a:Dictionary,b:Dictionary)->int:
	var occupied:=M.occupied(rows)
	var starts:Array=[]
	var ends:Dictionary={}
	for cell in M.blocks(a):
		for d in M.DIRECTIONS:
			if M.BOUNDS.has_point(cell+d) and not occupied.has(cell+d):starts.append(cell+d)
	for cell in M.blocks(b):
		for d in M.DIRECTIONS:
			if M.BOUNDS.has_point(cell+d) and not occupied.has(cell+d):ends[cell+d]=true
	var queue:Array=starts.duplicate()
	var seen:Dictionary={}
	for pos in queue:seen[pos]=0
	var cursor:=0
	while cursor<queue.size():
		var pos:Vector2i=queue[cursor];cursor+=1
		if ends.has(pos):return seen[pos]
		for d in M.DIRECTIONS:
			var next:Vector2i=pos+d
			if M.BOUNDS.has_point(next) and not occupied.has(next) and not seen.has(next):
				seen[next]=seen[pos]+1;queue.append(next)
	return 999
func run():
	var keys:=Rules.Menu.required_for([Rules.Menu.I.FRIES_DISH])+["counter","counter","rack","sink","trash"]
	for flip in [-1,1]:
		var rows:=L._lesson(2,keys,flip)
		check(not rows.is_empty() and M.accessible(rows,L.SPAWNS),"actual mirrored layout all four chef starts accessible")
		var sink:=rows.find_custom(func(m):return m.kind=="sink")
		var fryer:=rows.find_custom(func(m):return m.kind=="fryer")
		var trash:=rows.find_custom(func(m):return m.kind=="trash")
		var old:=rows.duplicate(true)
		old[sink].cell=Vector2i(-6*flip-(1 if flip==-1 else 0),-1)
		old[trash].cell=Vector2i(-6*flip,-3)
		check(M.accessible(old,L.SPAWNS),"original layout valid")
		check(M.blocks(rows[sink]).size()==2 and M.blocks(old[sink]).size()==2,"same true sink footprint")
		check(rows.size()==old.size(),"same stations")
		var after_sum:=0
		var before_sum:=0
		for i in rows.size():
			if rows[i].kind!="table":continue
			after_sum+=distance(rows,rows[i],rows[sink])
			before_sum+=distance(old,old[i],old[sink])
		check(after_sum==12 and before_sum==24,"all guest-to-sink steps 24 -> 12")
		check(distance(rows,rows[fryer],rows[trash])==0 and distance(old,old[fryer],old[trash])==10,"hot discard from same adjacent square, originally 10 steps")
		for x in [-4,-3,-2,2,3,4]:
			check(not M.occupied(rows).has(Vector2i(x,0)) and not M.occupied(rows).has(Vector2i(x,-1)),"same six doorway and inner aisle cells")
		print("FRY ROUTE flip=",flip," guest steps ",before_sum," -> ",after_sum," fryer to trash 10 -> common adjacent square")
	print("FRY LAYOUT ",checks," checks ",errors," failures")
	quit(int(errors>0))
