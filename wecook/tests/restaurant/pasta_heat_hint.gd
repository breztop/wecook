extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
const ThemeRes:=preload("res://assets/ui/moon_dock_theme.tres")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func hint(r,token:String)->void:
	var msg:=Tutorial.hint(r.s)
	check(msg.contains(token),"pasta advice "+msg+" expected "+token)
	for ch in msg:check(ThemeRes.default_font.has_char(ch.unicode_at(0)),"glyph "+ch)
func run():
	for players in [1,2]:
		for day in [1,2,3]:
			var r:=Rules.new(players,"quick",0,0,0,1,"standard",12,7)
			r.s.day=day
			if players==1:hint(r,["先煮意面","新增牛肉","新增蘑菇"][day-1])
			check(r.advance(Rules.Layout.SPAWNS.slice(0,players))=="开始营业","open real bistro")
			var wanted:int=[I.TOMATO_PASTA_DISH,I.BEEF_PASTA_DISH,I.MUSHROOM_PASTA_DISH][day-1]
			var guest:Dictionary={}
			for i in 2500:
				r.tick(.1)
				for g in r.s.guests:
					if g.state=="order" and Menu.item_id(g.dish)==wanted:
						r.use(0,g.table);guest=g;break
				if not guest.is_empty():break
			check(not guest.is_empty(),"real unlocked order")
			if guest.is_empty():continue
			var source: String=["redfruit","raw","cap"][day-1]
			if players==1:
				use(r,"noodles");use(r,"stove")
				hint(r,"煮意面时切配料")
				use(r,source);use(r,"board");process(r,"board",Menu.rules(r.s.family).chop_time);use(r,"board");use(r,"grill")
				if r.s.stations[find(r,"stove")].item==Menu.key(I.PASTA_RAW):hint(r,"同时加热")
				Rules.Cooking.tick(r.s,r.workers,Menu.rules(r.s.family).boil_time+.05)
				use(r,"rack");hint(r,"用净盘取出")
				use(r,"stove")
				use(r,"counter");hint(r,"交接桌上的意面盘");use(r,"counter")
				hint(r,"加入热配料")
				use(r,"grill")
			else:
				# Cook topping first, then combine onto that real plated
				# topping, exercising the reverse shared hand plan.
				use(r,"noodles");use(r,"stove")
				hint(r,"另一人切配料")
				use(r,source);use(r,"board");process(r,"board",Menu.rules(r.s.family).chop_time);use(r,"board");use(r,"grill")
				Rules.Cooking.tick(r.s,r.workers,Menu.rules(r.s.family).cook_time+.05)
				use(r,"rack");use(r,"grill")
				if r.s.stations[find(r,"stove")].item==Menu.key(I.PASTA_RAW):
					hint(r,"保留配料盘")
					Rules.Cooking.tick(r.s,r.workers,Menu.rules(r.s.family).boil_time+.05)
				hint(r,"加入煮好的意面")
				use(r,"stove")
			check(r.s.hands[0]==guest.dish,"actual canonical pasta")
			hint(r,"送到已点餐")
			check(r.use(0,guest.table)=="上菜","actual guest served")
			# The next real customer is ordered before deliberately burning
			# a batch, so the test doesn't hold a burnt pan through a fire.
			for j in 1000:
				r.tick(.1)
				var found:=false
				for g in r.s.guests:
					if g.state=="order":
						r.use(0,g.table);found=true;break
				if found:break
			use(r,source);use(r,"board");process(r,"board",Menu.rules(r.s.family).chop_time);use(r,"board");use(r,"grill")
			Rules.Cooking.tick(r.s,r.workers,Menu.rules(r.s.family).cook_time+Menu.rules(r.s.family).burn_grace+.1)
			check(r.s.stations[find(r,"grill")].item==Menu.key(I.PAN_BURNT),"real burnt topping")
			hint(r,"取出烧焦食物")
			use(r,"grill");hint(r,"丢弃烧焦食物");use(r,"trash")
			check(r.s.hands[0]==Menu.key(I.SKILLET),"trash retains actual empty skillet")
			hint(r,"空锅放回");use(r,"grill")
			check(r.s.hands[0]=="" and r.s.stations[find(r,"grill")].item==Menu.key(I.SKILLET),"actual cookware returned")
	print("PASTA HEAT ",checks," checks ",errors," failures")
	quit(int(errors>0))
