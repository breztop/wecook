extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
const ThemeRes:=preload("res://assets/ui/moon_dock_theme.tres")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)

func hint(r,token:String)->void:
	var msg:=Tutorial.hint(r.s)
	check(msg.contains(token),"actual fryer hint: "+msg+" wanted "+token)
	for ch in msg:check(ThemeRes.default_font.has_char(ch.unicode_at(0)),"glyph "+ch)

func load_fryer(r)->void:
	use(r,"potato");use(r,"board");process(r,"board",Menu.rules(r.s.family).chop_time)
	use(r,"board");use(r,"fryer")
	check(Rules.Cooking.processing(r.s,r.s.stations[find(r,"fryer")])>0,"real loaded fryer")

func run():
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,3)
	check(r.advance(Rules.Layout.SPAWNS.slice(0,2))=="开始营业","start")
	for i in 800:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order":r.use(0,g.table)
		if r.s.guests.filter(func(g):return g.state=="wait").size()>=2:break
	check(r.s.guests.filter(func(g):return g.state=="wait").size()>=2,"two actual waiting orders")
	load_fryer(r);hint(r,"先取净盘")
	r.use(1,find(r,"rack"));hint(r,"另一人先切")
	use(r,"potato");use(r,"board");process(r,"board",Menu.rules(r.s.family).chop_time);use(r,"board")
	# Heat may finish during chopping. On a fresh load, the valid stage
	# decision is tested before the heat timer advances.
	var fryer:=find(r,"fryer")
	var rules:=Menu.rules(r.s.family)
	if Rules.Cooking.processing(r.s,r.s.stations[fryer])>0:
		hint(r,"先放空桌")
	else:
		check(Menu.item_id(r.s.stations[fryer].item)==I.HOT_POTATO,"first batch ready during chopping")
	use(r,"counter")
	Rules.Cooking.tick(r.s,[],rules.cook_time+.01)
	hint(r,"薯条已炸好")
	r.use(1,fryer)
	check(r.s.hands[1]==Menu.key(I.FRIES_DISH),"real plate from fryer")
	var waiting:Array=r.s.guests.filter(func(g):return g.state=="wait")
	check(r.use(1,waiting[0].table)=="上菜","serve first")
	use(r,"counter");use(r,"fryer")
	check(Rules.Cooking.processing(r.s,r.s.stations[fryer])>0,"staged next batch loaded")
	Rules.Cooking.tick(r.s,[],rules.cook_time+rules.burn_grace+1.0)
	check(Menu.item_id(r.s.stations[fryer].item) in State.BURNT,"actual burned batch")
	hint(r,"空手取出")
	use(r,"fryer");hint(r,"丢进垃圾桶")
	use(r,"trash");check(r.s.hands[0]=="" and r.s.stations[fryer].item=="","actual discard and cleared appliance")
	load_fryer(r)
	Rules.Cooking.tick(r.s,[],rules.cook_time+.01)
	hint(r,"立即取净盘")
	use(r,"rack");use(r,"fryer")
	check(r.s.hands[0]==Menu.key(I.FRIES_DISH),"actual recovered dish")
	check(r.use(0,waiting[1].table)=="上菜","second service after recovery")
	print("FRYER HEAT ",checks," checks ",errors," failures")
	quit(int(errors>0))
