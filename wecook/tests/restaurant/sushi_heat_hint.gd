extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
const ThemeRes:=preload("res://assets/ui/moon_dock_theme.tres")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func hint(r,token:String)->void:
	var msg:=Tutorial.hint(r.s)
	check(msg.contains(token),"actual sushi hint: "+msg+" wanted "+token)
	for ch in msg:check(ThemeRes.default_font.has_char(ch.unicode_at(0)),"glyph "+ch)

func run():
	for players in [1,2]:
		var r:=Rules.new(players,"quick",0,0,0,1,"standard",12,5)
		r.s.day=2
		check(r.advance(Rules.Layout.SPAWNS.slice(0,players))=="开始营业","start day two")
		var guest:Dictionary={}
		for i in 900:
			r.tick(.1)
			for g in r.s.guests:
				if g.state=="order" and g.dish==Menu.key(I.FISH_ROLL):
					r.use(0,g.table);guest=g;break
			if not guest.is_empty():break
		check(not guest.is_empty(),"actual sushi order")
		if guest.is_empty():continue
		var hot:int=players-1
		r.use(hot,find(r,"rice"));r.use(hot,find(r,"stove"))
		check(Rules.Cooking.processing(r.s,r.s.stations[find(r,"stove")])>0,"rice really heating")
		hint(r,"煮饭时切鱼装盘" if players==1 else "另一人切鱼装盘")
		use(r,"catch");use(r,"board");process(r,"board",Menu.rules(r.s.family).chop_time)
		use(r,"rack");use(r,"board")
		check(r.s.hands[0]==Menu.key(I.FISH_PLATE),"actual fish plate")
		hint(r,"先取海苔")
		if players==1:
			use(r,"nori")
			check(r.s.hands[0]==Menu.key(I.FISH_NORI),"actual partial sushi")
			if Rules.Cooking.processing(r.s,r.s.stations[find(r,"stove")])>0:hint(r,"米饭正在煮")
			Rules.Cooking.tick(r.s,[],Menu.rules(r.s.family).boil_time+.05)
			hint(r,"米饭已熟")
			use(r,"stove")
		else:
			# The same real graph also supports the reverse assembly order.
			Rules.Cooking.tick(r.s,[],Menu.rules(r.s.family).boil_time+.05)
			use(r,"stove")
			check(r.s.hands[0]==Menu.key(I.FISH_RICE),"actual rice-first partial sushi")
			hint(r,"将海苔加入鱼肉米饭盘")
			use(r,"nori")
		check(r.s.hands[0]==Menu.key(I.FISH_ROLL),"actual roll")
		hint(r,"送到已点餐")
		check(r.use(0,guest.table)=="上菜","actual sushi served")
	print("SUSHI HEAT ",checks," checks ",errors," failures")
	quit(int(errors>0))
