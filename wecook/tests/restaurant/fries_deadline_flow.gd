extends "res://tests/restaurant/shared_cooking.gd"
const T:=preload("res://modes/restaurant/data/tutorial_course.gd")
const Fry:=T.FryLesson
const Language:=preload("res://modes/restaurant/ui/language.gd")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func load_batch(r):
	use(r,"potato");use(r,"board");process(r,"board",Menu.rules(8).chop_time);use(r,"board");use(r,"fryer")
func run():
	Language.install("zh_CN")
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,3)
	check(r.advance(Rules.Layout.SPAWNS.slice(0,2))=="开始营业","actual course opens")
	var first:Dictionary={}
	var later:Dictionary={}
	for n in 1500:
		r.tick(.1)
		var order:Array=r.s.guests.filter(func(g):return g.state=="order")
		if order.size()>=2:first=order[0];later=order[1];break
	check(not first.is_empty() and not later.is_empty(),"two actual seated customers")
	if first.is_empty() or later.is_empty():quit(1);return
	# Take the later-arriving order first; the actual updated patience
	# deadlines are then deliberately not the order of the guests array.
	check(r.use(0,later.table)=="已点餐","later guest ordered first")
	r.tick(4.0)
	check(r.use(0,first.table)=="已点餐","older guest accepted later")
	check(later.left<first.left,"actual shorter countdown belongs to second array guest")
	load_batch(r);use(r,"rack")
	Rules.Cooking.tick(r.s,[],Menu.rules(8).cook_time+.01)
	use(r,"fryer")
	check(r.s.hands[0]==Menu.key(I.FRIES_DISH),"actual dish")
	check(Fry.step(r.s).target==later.table,"least remaining time, not first array position")
	check(r.use(0,later.table)=="上菜","serve urgent legitimate guest")
	# Rack now has three real plates; stage each of them without creating
	# any synthetic inventory. The already-served plate remains at a table.
	load_batch(r)
	use(r,"rack");use(r,"counter")
	var second_counter:int=r.s.stations.find_custom(func(m):return m.kind=="counter" and m.item=="")
	use(r,"rack");check(r.use(0,second_counter)=="放下","stage second clean plate")
	use(r,"rack");use(r,"board")
	check(r.s.stock==0 and r.s.hands[0]=="","real depleted rack with staged clean plates")
	Rules.Cooking.tick(r.s,[],Menu.rules(8).cook_time+.01)
	var ready:=Fry.step(r.s)
	check(ready.target==find(r,"counter") and ready.args[0]==16,"actual staged plate selected despite empty rack")
	var msg:=T.hint(r.s,true)
	check(msg.contains("16") and msg.contains("空桌"),"real Chinese dynamic text")
	TranslationServer.set_locale("en")
	msg=T.hint(r.s,true)
	check(msg.contains("16") and msg.to_utf8_buffer().size()==msg.length(),"dynamic countdown translated")
	TranslationServer.set_locale("zh_CN")
	Rules.Cooking.tick(r.s,[],.1)
	check(is_same(ready,Fry.step(r.s)),"same integer countdown uses cached decision")
	Rules.Cooking.tick(r.s,[],1.0)
	check(Fry.step(r.s).args[0]==15 and Fry.step(r.s).target==find(r,"counter"),"real timer invalidates once at displayed second")
	use(r,"counter");use(r,"fryer")
	check(r.s.hands[0]==Menu.key(I.FRIES_DISH) and r.s.stock==0,"actual staged plate used, no new inventory")
	check(r.use(0,first.table)=="上菜","serve remaining guest")
	check(r.s.stations[second_counter].item=="plate" and r.s.stations[find(r,"board")].item=="plate","other two clean plates conserved")
	print("FRY DEADLINE ",checks," checks ",errors," failures")
	quit(int(errors>0))
