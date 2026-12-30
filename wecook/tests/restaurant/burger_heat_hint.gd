extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
const ThemeRes:=preload("res://assets/ui/moon_dock_theme.tres")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func hint(r,token:String)->void:
	var msg:=Tutorial.hint(r.s)
	check(msg.contains(token),"actual burger hint: "+msg+" wanted "+token)
	for ch in msg:check(ThemeRes.default_font.has_char(ch.unicode_at(0)),"glyph "+ch)

func run():
	for players in [1,2]:
		var r:=Rules.new(players,"quick",0,0,0,1,"standard",12,4)
		# Target day two for this isolated guidance test; the full solo and
		# duo service tests independently play all three real days.
		r.s.day=2
		check(r.advance(Rules.Layout.SPAWNS.slice(0,players))=="开始营业","start day two")
		var guest:Dictionary={}
		for i in 900:
			r.tick(.1)
			for g in r.s.guests:
				if g.state=="order" and g.dish==Menu.key(I.CHEESEBURGER_DISH):
					r.use(0,g.table);guest=g;break
			if not guest.is_empty():break
		check(not guest.is_empty(),"actual deluxe guest waiting")
		if guest.is_empty():continue
		use(r,"raw");use(r,"board");process(r,"board",Menu.rules(r.s.family).chop_time);use(r,"board");use(r,"grill")
		var grill:=find(r,"grill")
		check(Rules.Cooking.processing(r.s,r.s.stations[grill])>0,"actual beef heating")
		hint(r,"煎肉时切芝士" if players==1 else "一人取净盘")
		if players==2:
			r.use(1,find(r,"rack"));hint(r,"另一人切芝士")
		use(r,"cheese");use(r,"board");process(r,"board",Menu.rules(r.s.family).chop_time);use(r,"board")
		if Rules.Cooking.processing(r.s,r.s.stations[grill])>0:hint(r,"芝士先放空桌")
		use(r,"counter")
		Rules.Cooking.tick(r.s,[],Menu.rules(r.s.family).cook_time+.01)
		var actor:int=players-1
		if players==1:r.use(actor,find(r,"rack"))
		r.use(actor,grill);r.use(actor,find(r,"bun"))
		check(r.s.hands[actor]==Menu.key(I.BURGER_DISH),"actual base burger")
		hint(r,"芝士与汉堡组合")
		r.use(actor,find(r,"counter"))
		check(r.s.hands[actor]==Menu.key(I.CHEESEBURGER_DISH),"actual combined deluxe burger")
		hint(r,"送到已点餐")
		check(r.use(actor,guest.table)=="上菜","actual deluxe served")
	print("BURGER HEAT ",checks," checks ",errors," failures")
	quit(int(errors>0))
