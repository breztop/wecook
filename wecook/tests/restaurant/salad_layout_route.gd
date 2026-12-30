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
	var keys:=Rules.Menu.required_for([Rules.Menu.I.SALAD_DISH,Rules.Menu.I.TOMATO_SALAD_DISH])+["counter","counter","rack","sink","trash"]
	for flip in [-1,1]:
		var rows:=L._lesson(1,keys,flip)
		check(not rows.is_empty() and M.accessible(rows,L.SPAWNS),"actual mirrored layout all four chef starts accessible")
		var sink_id:=rows.find_custom(func(m):return m.kind=="sink")
		var board_id:=rows.find_custom(func(m):return m.kind=="board")
		var old:=rows.duplicate(true)
		old[sink_id].cell=Vector2i(flip-(1 if flip==-1 else 0),-4)
		check(M.accessible(old,L.SPAWNS),"original layout valid")
		check(M.blocks(rows[sink_id]).size()==2 and M.blocks(old[sink_id]).size()==2,"same true sink footprint")
		check(rows.size()==old.size(),"same stations")
		var after_sum:=0
		var before_sum:=0
		for i in rows.size():
			if rows[i].kind!="table":continue
			var after:=distance(rows,rows[i],rows[sink_id])
			var before:=distance(old,old[i],old[sink_id])
			check(after<before,"each actual guest table has a shorter wash route")
			after_sum+=after;before_sum+=before
		check(after_sum==22 and before_sum==34,"all guest-to-sink steps 34 -> 22")
		check(distance(rows,rows[board_id],rows[sink_id])==2 and distance(old,old[board_id],old[sink_id])==6,"board to washer 6 -> 2")
		# The four cells in the open partition remain exactly the same.
		for x in range(-2,2):
			check(M.occupied(rows).has(Vector2i(x,0))==M.occupied(old).has(Vector2i(x,0)),"unchanged doorway opening")
		print("SALAD ROUTE flip=",flip," guest steps ",before_sum," -> ",after_sum," board 6 -> 2")
	print("SALAD LAYOUT ",checks," checks ",errors," failures")
	quit(int(errors>0))
