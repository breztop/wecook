extends "res://tests/restaurant/lesson_service_flow.gd"
## A genuine prep-to-fryer exchange, with a front-service staging counter.
var fries:=0
var twin:bool="--chapter=11" in OS.get_cmdline_user_args()
var cooked:Dictionary={}
var peak_guests:=0
var pipeline:bool="--pipeline" in OS.get_cmdline_user_args()
var overlapping_batches:=0
func lesson_number()->int:return 11 if twin else 3
func expected_customers()->Array:return [5,6,7,8] if twin else [3,4,4]
func detail_dish()->String:return Menu.key(I.COMBO_DISH if twin else I.FRIES_DISH)

func validate_layout()->void:
	if twin:
		check(r.s.layout==10 and game.room.stage.current_layout==10,"new authored twin fryer venue")
		check(r.s.stations.filter(func(m):return m.kind=="fryer").size()==2 and r.s.stations.filter(func(m):return m.kind=="board").size()==2,"two real fryers and boards")
		return
	var fryer:Vector2i=r.s.stations[find_kind("fryer")].cell
	var rack:Vector2i=r.s.stations[find_kind("rack")].cell
	check(absi(fryer.x)==4 and absi(rack.x)==5,"hot zone within service reach, away from outer wall")
	check(r.s.stations[find_kind("counter",0)].cell.y==-3 and r.s.stations[find_kind("counter",1)].cell.y==-2,"distinct preparation and service staging")

func validate_totals()->void:
	if twin:
		check(cooked.size()==3 and cooked.values().reduce(func(a,b):return a+b,0)==26,"all three actual dishes for 26 guests")
		check(peak_guests>=3,"at least three simultaneous arriving/seated/waiting guests")
		print("TWIN FRY ",cooked," peak=",peak_guests)
		return
	check(fries==11 and handoffs==11,"each shared fry recipe prepared and exchanged")
	if pipeline:check(overlapping_batches>0,"actual parallel pre-cut while oil heats")
	print("FRIES: ",fries," served; parallel batches=",overlapping_batches)

func meal(g:Dictionary,render_order:bool)->bool:
	if twin:return await twin_meal(g,render_order)
	var prep:=find_kind("counter",0)
	var finish:=find_kind("counter",1)
	var cutting:=[use_kind("potato"),use_kind("board"),work_kind("board",Menu.rules(r.s.family).chop_time),use_kind("board"),action("use",prep)]
	var buffered:bool=r.s.stations[prep].item==Menu.key(I.CUT_POTATO)
	if not execute([] if buffered else cutting,[action("order",g.table)] if g.state=="order" else []):return false
	check(r.s.stations[prep].item==Menu.key(I.CUT_POTATO) and r.s.hands[0]=="","cut potatoes staged")
	handoffs+=1
	if render_order:await snap("handoff")
	if not execute([],[action("use",prep),use_kind("fryer")]):return false
	var fryer:=find_kind("fryer")
	check(Rules.Cooking.processing(r.s,r.s.stations[fryer])>0.0,"real fryer active")
	if render_order:await snap("frying")
	var served_before:=0
	for day in range(1,r.s.day):served_before+=expected_customers()[day-1]
	var more:bool=r.s.served-served_before+1<r.s.total
	if pipeline and more:
		# Slot is empty after the fryer cook retrieves the first batch.
		# Use both actual actor queues and the same simulated kitchen clock.
		if not execute(cutting,[use_kind("rack"),action("bake",fryer),use_kind("fryer"),action("use",finish)]):return false
		check(r.s.stations[prep].item==Menu.key(I.CUT_POTATO),"next potato genuinely prepared during heat cycle")
		overlapping_batches+=1
	else:
		if not execute([],[use_kind("rack")]):return false
		if not execute([],[action("bake",fryer),use_kind("fryer"),action("use",finish)]):return false
	check(r.s.stations[finish].item==Menu.key(I.FRIES_DISH),"canonical fried and plated potato")
	if not execute([action("use",finish)],[]):return false
	check(r.s.hands[0]==g.dish,"prep cook collects actual order from front counter")
	if render_order:await snap("fries")
	fries+=1
	return execute([action("serve",g.table)],[])


# Same queued movement and authoritative work as the original single-fryer
# lesson. The new lesson makes genuine parallel batches and combines them.
func twin_meal(g:Dictionary,render_order:bool)->bool:
	var dish:=Menu.item_id(g.dish)
	var combo:=dish==I.COMBO_DISH
	var chicken:=dish==I.NUGGETS_DISH
	var first_source:="hen" if chicken else "potato"
	var first:=[use_kind(first_source),use_kind("board"),work_kind("board",Menu.rules(8).chop_time),use_kind("board"),use_kind("fryer")]
	var second:=[]
	if g.state=="order":second.append(action("order",g.table))
	if combo:
		var board2:=find_kind("board",1)
		second.append_array([use_kind("hen"),action("use",board2),action("work",board2,Menu.rules(8).chop_time+DT),action("use",board2),use_kind("fryer",1)])
	if not execute(first,second):return false
	if render_order:await snap("twin_fry")
	var finish:=[use_kind("rack"),action("bake",find_kind("fryer")),use_kind("fryer")]
	if combo:finish.append_array([action("bake",find_kind("fryer",1)),use_kind("fryer",1)])
	finish.append(use_kind("counter"))
	if not execute(finish,[]):return false
	if not execute([],[use_kind("counter")]):return false
	check(r.s.hands[1]==g.dish,"actual matching fry plate including combo")
	handoffs+=1
	cooked[g.dish]=cooked.get(g.dish,0)+1
	if render_order:await snap("twin_combo")
	return execute([],[action("serve",g.table)])


func step_actor(p:int):
	if twin:peak_guests=maxi(peak_guests,r.s.guests.filter(func(g):return g.state in ["enter","queue","order","wait","eat"]).size())
	super.step_actor(p)
