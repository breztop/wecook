extends SceneTree
## One real occupied-cell route audit; all seven original layout fixtures and
## their independent expected distances are retained. No production changes.
const Rules := preload("res://modes/restaurant/rules/restaurant.gd")
const Menu := Rules.Menu
const I := Menu.I
const L := Rules.Layout
const M := Rules.Map
const Map := Rules.Map
var checks := 0
var errors := 0
func _initialize(): run.call_deferred()
func check(ok: bool, why: String):
	checks += 1
	if not ok: errors += 1; push_error(why)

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
	return -1

func salad_layout_route():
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

func fries_layout_route():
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

func burger_route_audit():
	var keys:Array=Menu.required_for([I.BURGER_DISH,I.CHEESEBURGER_DISH])+["counter","counter","rack","sink","trash"]
	for flip in [-1,1]:
		var rows:Array=Rules.Layout._lesson(3,keys,flip)
		check(not rows.is_empty() and Map.accessible(rows,Rules.Layout.SPAWNS),"actual mirrored reachable layout")
		var grill:Dictionary=rows.filter(func(m):return m.kind=="grill")[0]
		var bin:Dictionary=rows.filter(func(m):return m.kind=="trash")[0]
		check(bin.cell==Vector2i(6*flip,-4),"new trash close to grill")
		var improved:=distance(rows,grill,bin)
		var old_rows:Array=rows.duplicate(true)
		var old_grill:Dictionary=old_rows.filter(func(m):return m.kind=="grill")[0]
		var old_bin:Dictionary=old_rows.filter(func(m):return m.kind=="trash")[0]
		old_bin.cell=Vector2i(-6*flip,-2)
		check(Map.accessible(old_rows,Rules.Layout.SPAWNS),"baseline reachable layout")
		var previous:=distance(old_rows,old_grill,old_bin)
		check(improved>=0 and improved<previous,"burn recovery walking distance reduced")
		print("BURGER ROUTE mirror=",flip," old=",previous," new=",improved," round trip=",2*previous," -> ",2*improved)

func sushi_route_audit():
	var keys:Array=Menu.required_for([I.FISH_PLATE,I.FISH_ROLL])+["counter","counter","rack","sink","trash"]
	for flip in [-1,1]:
		var rows:Array=Rules.Layout._lesson(4,keys,flip)
		var results:Array=[]
		for pos in [Vector2i(2,-1),Vector2i(0,-3)]:
			var plan:Array=rows.duplicate(true)
			var stations:=func(kind):return plan.filter(func(m):return m.kind==kind)
			var handoff:Dictionary=stations.call("counter")[1];handoff.cell=Vector2i(pos.x*flip,pos.y)
			check(Map.fits(plan,handoff,plan.find(handoff)) and Map.accessible(plan,Rules.Layout.SPAWNS),"actual mirrored safe handoff")
			var a:=distance(plan,stations.call("board")[0],handoff)
			var b:=distance(plan,stations.call("stove")[0],handoff)
			var c:=distance(plan,stations.call("sink")[0],handoff)
			var d:=distance(plan,stations.call("counter")[0],handoff)
			check(mini(mini(a,b),mini(c,d))>=0,"real reachable neighbor paths")
			results.append([a,b,c,d])
			print("SUSHI ROUTE ",flip," ",pos," board ",a," stove ",b," sink ",c," pass ",d," total ",a+b+c+d)
		check(results[1][0]<results[0][0] and results[1][1]==results[0][1] and results[1][3]<results[0][3],"shorter fish and handoff paths without extending stove route")
		check(results[1].reduce(func(a,b):return a+b,0)<results[0].reduce(func(a,b):return a+b,0),"aggregate actual path improved")

func pizza_route_audit():
	var keys:Array=Menu.required_for([I.PIZZA_DISH,I.SALAMI_PIZZA_DISH,I.CHICKEN_PIZZA_DISH])+["counter","counter","rack","sink","trash","board","tray","oven","dough","cheese","redfruit","rack"]
	for flip in [-1,1]:
		var rows:Array=Rules.Layout._lesson(5,keys,flip)
		var results:Array=[]
		for pos in [Vector2i(4,-1),Vector2i(4,-2)]:
			var plan:Array=rows.duplicate(true)
			var stations:=func(kind):return plan.filter(func(m):return m.kind==kind)
			var counters:Array=stations.call("counter")
			for i in 2:counters[i].cell=Vector2i(pos.x*flip*(-1 if i==0 else 1),pos.y)
			check(Map.fits(plan,counters[0],plan.find(counters[0])) and Map.fits(plan,counters[1],plan.find(counters[1])) and Map.accessible(plan,Rules.Layout.SPAWNS),"actual mirrored safe staging")
			var total:=0
			for i in 2:
				var board:=distance(plan,stations.call("board")[i],counters[i])
				var oven:=distance(plan,stations.call("oven")[i],counters[i])
				var rack:=distance(plan,stations.call("rack")[i],counters[i])
				check(mini(mini(board,oven),rack)>=0,"all actual adjacent work positions reachable")
				total+=board+oven+rack
				print("PIZZA ROUTE ",flip," ",pos," side=",i," board ",board," oven ",oven," rack ",rack)
			results.append(total)
		check(results==[10,4],"both local prep/oven/rack handoff distances improved")

func pasta_route_audit():
	var keys:Array=Menu.required_for([I.TOMATO_PASTA_DISH,I.BEEF_PASTA_DISH,I.MUSHROOM_PASTA_DISH])+["counter","counter","rack","sink","trash"]
	for flip in [-1,1]:
		var rows:Array=Rules.Layout._lesson(6,keys,flip)
		var results:Array=[]
		for pos in [Vector2i(2,-1),Vector2i(4,-2)]:
			var plan:Array=rows.duplicate(true)
			var stations:=func(kind):return plan.filter(func(m):return m.kind==kind)
			var handoff:Dictionary=stations.call("counter")[1];handoff.cell=Vector2i(pos.x*flip,pos.y)
			check(Map.fits(plan,handoff,plan.find(handoff)) and Map.accessible(plan,Rules.Layout.SPAWNS),"actual mirrored safe handoff")
			var a:=distance(plan,stations.call("board")[0],handoff)
			var b:=distance(plan,stations.call("grill")[0],handoff)
			var c:=distance(plan,stations.call("counter")[0],handoff)
			var d:=distance(plan,stations.call("rack")[0],handoff)
			check(mini(mini(a,b),mini(c,d))>=0,"real reachable neighbor paths")
			results.append([a,b,c,d])
			print("PASTA ROUTE ",flip," ",pos," board ",a," grill ",b," pass ",c," rack ",d," total ",a+b+c+d)
		check(results==[[3,4,2,5],[0,1,3,6]],"actual source and grill paths reduced; total 14 to 10")

func bao_route_audit():
	var keys:Array=Menu.required_for([I.MANTOU_DISH,I.PORK_BAO_DISH])+["counter","counter","rack","sink","trash"]
	for flip in [-1,1]:
		var rows:Array=Rules.Layout._lesson(7,keys,flip)
		var results:Array=[]
		for pos in [Vector2i(4,-1),Vector2i(4,-3)]:
			var plan:Array=rows.duplicate(true)
			var stations:=func(kind):return plan.filter(func(m):return m.kind==kind)
			var handoff:Dictionary=stations.call("counter")[1];handoff.cell=Vector2i(pos.x*flip,pos.y)
			check(Map.fits(plan,handoff,plan.find(handoff)) and Map.accessible(plan,Rules.Layout.SPAWNS),"actual mirrored safe handoff")
			var a:=distance(plan,stations.call("board")[0],handoff)
			var b:=distance(plan,stations.call("steam")[0],handoff)
			var c:=distance(plan,stations.call("bao_form")[0],handoff)
			var d:=distance(plan,stations.call("rack")[0],handoff)
			check(mini(mini(a,b),mini(c,d))>=0,"all actual neighboring work positions reachable")
			results.append([a,b,c,d])
			print("BAO ROUTE ",flip," ",pos," board ",a," steam ",b," form ",c," rack ",d," total ",a+b+c+d)
		check(results==[[2,2,6,3],[0,0,4,1]],"actual work paths reduced from 13 to 5")

func run():
	var fixtures: Array[Callable] = [salad_layout_route, fries_layout_route, burger_route_audit, sushi_route_audit, pizza_route_audit, pasta_route_audit, bao_route_audit]
	for fixture in fixtures:
		var previous := checks
		var failed := errors
		fixture.call()
		print(fixture.get_method(), " ", checks-previous, " checks ", errors-failed, " failures")
	print("COURSE ROUTE AUDIT ", checks, " checks ", errors, " failures")
	quit(int(errors>0))
