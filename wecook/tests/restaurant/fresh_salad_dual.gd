extends "res://tests/restaurant/shared_cooking.gd"
const T:=preload("res://modes/restaurant/data/tutorial_course.gd")
const Language:=preload("res://modes/restaurant/ui/language.gd")
const ThemeRes:=preload("res://assets/ui/moon_dock_theme.tres")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func setup(wanted:int,day:int)->Array:
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,2)
	# Focused fixtures begin on a real schedule day; the full three-day
	# progression is separately validated by fresh_salad_touch.gd.
	r.s.day=day
	check(r.advance(Rules.Layout.SPAWNS.slice(0,2))=="开始营业","actual opening")
	var wanted_key:=Menu.key(wanted)
	var guest:Dictionary={}
	for i in 1800:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order" and g.dish==wanted_key:
				check(r.use(0,g.table)=="已点餐","real accepted order");guest=g;break
		if not guest.is_empty():break
	check(not guest.is_empty(),"actual requested guest")
	return [r,guest]
func take(r,p:int,kind:String):
	var result:String=r.use(p,find(r,kind))
	check(result in ["拿取","放下"],"actual "+kind+" action "+result)
func chop(r,p:int,source:String):
	take(r,p,source);take(r,p,"board")
	r.workers[p]=find(r,"board")
	Rules.Cooking.tick(r.s,r.workers,Menu.rules(2).chop_time+.01)
	r.workers[p]=-1;take(r,p,"board")
func advice(r,token:String,kind:String):
	var plan:=T.service_step(r.s)
	check(not plan.is_empty(),"actual decision exists")
	if plan.is_empty():return
	var id:int=plan.target
	check(id>=0 and r.s.stations[id].kind==kind,"correct target kind "+kind)
	check(T.hint(r.s).contains(token),"actual advice "+T.hint(r.s)+" expected "+token)
	for ch in T.hint(r.s):check(ThemeRes.default_font.has_char(ch.unicode_at(0)),"font "+ch)
	TranslationServer.set_locale("en")
	var text:=T.hint(r.s,true)
	check(not text.is_empty() and text.to_utf8_buffer().size()==text.length(),"real English text "+text)
	TranslationServer.set_locale("zh_CN")
func combine_and_serve(r,p:int,g:Dictionary):
	take(r,p,"counter")
	if r.s.hands[p]=="":take(r,p,"counter")
	check(r.s.hands[p]==g.dish,"canonical combined final")
	advice(r,"番茄沙拉完成","table")
	check(T.service_step(r.s).target==g.table,"exact actual waiting table")
	check(r.use(p,g.table)=="上菜","real service")
func run():
	Language.install("zh_CN")
	var first:=setup(I.TOMATO_SALAD_DISH,2)
	var r=first[0];var guest:Dictionary=first[1]
	salad(r,0);chop(r,1,"redfruit")
	check(r.s.hands==[Menu.key(I.SALAD_DISH),Menu.key(I.CUT_TOMATO)],"both cooks genuinely hold compatible parts")
	advice(r,"另一人组合","counter")
	take(r,1,"counter")
	advice(r,"切好的番茄与生菜沙拉组合","counter")
	combine_and_serve(r,0,guest)
	var reverse:=setup(I.TOMATO_SALAD_DISH,2)
	r=reverse[0];guest=reverse[1]
	chop(r,0,"redfruit")
	advice(r,"番茄可先装净盘","rack")
	take(r,0,"rack");chop(r,1,"lettuce")
	check(r.s.hands==[Menu.key(I.TOMATO_DISH),Menu.key(I.CUT_LETTUCE)],"real intermediate and cut lettuce held")
	advice(r,"另一人加入生菜","counter")
	take(r,0,"counter")
	advice(r,"番茄盘与切好的生菜组合","counter")
	combine_and_serve(r,1,guest)
	var stored:=setup(I.TOMATO_SALAD_DISH,2)
	r=stored[0];guest=stored[1]
	salad(r,0);take(r,0,"counter")
	var second_counter:int=r.s.stations.find_custom(func(m):return m.kind=="counter" and m.item=="")
	chop(r,1,"redfruit");check(r.use(1,second_counter)=="放下","stage other part on free counter")
	advice(r,"交接台上的配料","counter")
	take(r,0,"counter")
	advice(r,"组合","counter")
	check(r.use(0,second_counter)=="放下","combine actual staged ingredients")
	if r.s.hands[0]=="":r.use(0,second_counter)
	check(r.s.hands[0]==guest.dish and r.use(0,guest.table)=="上菜","both staged parts actually served")
	var plated:=setup(I.TOMATO_SALAD_DISH,2)
	r=plated[0];guest=plated[1]
	salad(r,0);chop(r,1,"redfruit")
	# Deliberately two cooks both picked up a plate despite sharing parts.
	take(r,1,"rack")
	check(r.s.hands==[Menu.key(I.SALAD_DISH),Menu.key(I.TOMATO_DISH)],"two actual compatible plates held")
	advice(r,"番茄盘先放空桌","counter")
	take(r,1,"counter")
	advice(r,"两盘可组合","counter")
	take(r,0,"counter")
	check(r.s.hands[0]==guest.dish and r.s.stations[find(r,"counter")].item=="plate","canonical merge preserves the extra clean plate")
	check(r.use(0,guest.table)=="上菜","merged dish served")
	take(r,1,"counter")
	check(r.s.hands[1]=="plate","actual spare plate reusable")
	var underway:=setup(I.TOMATO_SALAD_DISH,2)
	r=underway[0]
	take(r,0,"lettuce")
	chop(r,1,"redfruit")
	advice(r,"等生菜沙拉组合","counter")
	take(r,1,"counter")
	check(r.s.stock==4 and r.s.stations[find(r,"counter")].item==Menu.key(I.CUT_TOMATO),"handoff avoided consuming another plate")
	var wrong:=setup(I.SALAD_DISH,1)
	r=wrong[0];guest=wrong[1]
	chop(r,0,"redfruit");take(r,0,"rack")
	check(r.s.hands[0]==Menu.key(I.TOMATO_DISH),"wrong intermediate in actual hands")
	advice(r,"顾客点的是生菜沙拉","counter")
	take(r,0,"counter")
	check(r.s.stations[find(r,"counter")].item==Menu.key(I.TOMATO_DISH),"wrong partial conserved")
	salad(r,0)
	check(T.service_step(r.s).is_empty(),"no first-lesson handholding on ordinary day1 salad")
	check(r.use(0,guest.table)=="上菜","correct plain salad actually served")
	# Unrelated levels, prep and pause have no new visual decision.
	r.s.paused=true;check(T.FreshSalad.step(r.s).is_empty(),"no paused guide")
	for chapter in [1,3,4,5,6,7,8]:
		var unrelated:=Rules.new(2,"quick",0,0,0,1,"standard",12,chapter)
		unrelated.advance(Rules.Layout.SPAWNS.slice(0,2))
		check(T.FreshSalad.step(unrelated.s).is_empty(),"other lesson unwritten")
	print("FRESH DUAL ",checks," checks ",errors," failures")
	quit(int(errors>0))
