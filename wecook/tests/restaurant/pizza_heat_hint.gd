extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
const ThemeRes:=preload("res://assets/ui/moon_dock_theme.tres")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func hint(r,token:String)->void:
	var msg:=Tutorial.hint(r.s)
	check(msg.contains(token),"pizza hint: "+msg+" wanted "+token)
	for ch in msg:check(ThemeRes.default_font.has_char(ch.unicode_at(0)),"glyph "+ch)
func nth(r,kind:String,n:int)->int:
	for i in r.s.stations.size():
		if r.s.stations[i].kind!=kind:continue
		if n==0:return i
		n-=1
	return -1
func checked_use(r,id:int,p:=0)->void:
	var result:String=r.use(p,id)
	check(result in ["拿取","放下"],"actual hand plan "+str(id)+": "+result)
func make_tray(r,side:int,dish:int)->void:
	var board:=nth(r,"board",side);var tray:=nth(r,"tray",side)
	var ingredients:=["dough","redfruit","cheese"]
	if dish==I.SALAMI_PIZZA_DISH:ingredients.append("link")
	if dish==I.CHICKEN_PIZZA_DISH:ingredients.append("hen")
	for raw in ingredients:
		checked_use(r,nth(r,raw,side if raw in ["dough","redfruit","cheese"] else 0))
		checked_use(r,board)
		r.workers[0]=board;Rules.Cooking.tick(r.s,r.workers,Menu.rules(r.s.family).chop_time+.05);r.workers[0]=-1
		checked_use(r,board);checked_use(r,tray)
	checked_use(r,tray)
	hint(r,"配料齐全")
func run():
	for players in [1,2]:
		for day in [1,2,3]:
			var r:=Rules.new(players,"quick",0,0,0,1,"standard",12,6)
			r.s.day=day
			if players==1:hint(r,["靠近客人","新增香肠","新增鸡肉"][day-1])
			check(r.advance(Rules.Layout.SPAWNS.slice(0,players))=="开始营业","start pizza day")
			var guest:Dictionary={}
			var menu:=Rules.Day.arrival_menu(r.s)
			var wanted:int=Menu.item_id(menu[-1]) if menu[-1] is String else menu[-1]
			# The last unlocked recipe actually arrives in the day schedule.
			for i in 2500:
				r.tick(.1)
				for g in r.s.guests:
					if g.state=="order" and Menu.item_id(g.dish)==wanted:
						var target:int=g.pickup if g.pickup>=0 else g.table
						r.use(0,target);guest=g;break
				if not guest.is_empty():break
			check(not guest.is_empty(),"actual ordered pizza "+str(wanted))
			if guest.is_empty():continue
			var side:int=players-1;var oven:=nth(r,"oven",side)
			make_tray(r,side,wanted)
			checked_use(r,oven)
			check(Rules.Cooking.processing(r.s,r.s.stations[oven])>0,"actual oven heating")
			var pending:bool=r.s.guests.any(func(g):return g.state=="order")
			hint(r,"先接" if pending else "先准备净盘")
			Rules.Cooking.tick(r.s,r.workers,Menu.rules(r.s.family).bake_time+.05)
			hint(r,"先取净盘")
			checked_use(r,nth(r,"rack",side));hint(r,"用净盘取出")
			checked_use(r,oven)
			check(r.s.hands[0]==guest.dish,"actual matching baked pizza")
			hint(r,"送到已点餐")
			check(r.use(0,guest.pickup if guest.pickup>=0 else guest.table) in ["上菜","外带已交付"],"actual serving")
			checked_use(r,oven);checked_use(r,nth(r,"tray",side))
			# An actual second pizza is left until the shared oven burns;
			# no fixture or hand injection. Empty tray recovery is canonical.
			make_tray(r,side,wanted);checked_use(r,oven)
			Rules.Cooking.tick(r.s,r.workers,Menu.rules(r.s.family).bake_time+Menu.rules(r.s.family).burn_grace+.1)
			check(r.s.stations[oven].item==Menu.key(I.BURNT_TRAY),"actual burnt tray")
			hint(r,"取回空烤盘")
			checked_use(r,oven);check(r.s.hands[0]==Menu.key(I.TRAY_0),"actual empty tray recovered")
			checked_use(r,nth(r,"tray",side))
	print("PIZZA HEAT ",checks," checks ",errors," failures")
	quit(int(errors>0))
