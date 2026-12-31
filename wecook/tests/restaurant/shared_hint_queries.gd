extends "res://tests/restaurant/shared_cooking.gd"
const Guide:=preload("res://modes/restaurant/data/service_guide.gd")
const Course:=preload("res://modes/restaurant/data/tutorial_course.gd")
const Bao:=preload("res://kitchen/rules/bao_demand.gd")
const Demand:=preload("res://kitchen/rules/order_demand.gd")
var checks:=0
func check(ok:bool,why:String):
	checks+=1
	super.check(ok,why)

func run():
	# Same canonical slot duration / signed clock, with restaurant choosing
	# to clamp negative time for an exhausted rescue window.
	for entry in [[3,"fryer",I.HOT_POTATO],[6,"oven",I.HOT_PIZZA],[8,"steam",I.HOT_MANTOU],[9,"steam",I.HOT_STEAMED_CRAB]]:
		var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,entry[0])
		var id:=find(r,entry[1])
		var m:Dictionary=r.s.stations[id]
		m.item=Menu.key(entry[2])
		var c:=State.new(Menu.rules(r.s.family))
		var slot:State.Slot=Rules.Cooking.slot_for(r.s,m)
		for seconds in [0.0,1.1,c.heat_time(slot),c.heat_time(slot)+c.rules.burn_grace+0.1]:
			m.time=seconds;slot.timer=seconds
			check(is_equal_approx(c.remaining_heat(slot),c.heat_time(slot)-seconds),"canonical heat clock")
			check(is_equal_approx(Guide._heat_window(r.s,m),maxf(0,c.remaining_heat(slot,true))),"restaurant/campaign same rescue clock")
	# Shared allocation consumes only virtual counts, not requested dishes.
	var mantou:=State.Recipe.new();mantou.components=State.Recipe.MANTOU
	var pork:=State.Recipe.new();pork.components=State.Recipe.PORK_BAO
	var orders:Array=[State.Ticket.new(mantou,10),State.Ticket.new(pork,11),State.Ticket.new(mantou,12)]
	var reserved:Dictionary={State.Recipe.MANTOU:1}
	var remain:=Bao.uncovered(orders,reserved)
	check(remain==[orders[1],orders[2]] and reserved[State.Recipe.MANTOU]==1,"race canonical ticket allocation nonmutating")
	var guests:Array=[{"dish":Menu.key(I.MANTOU_DISH)},{"dish":Menu.key(I.PORK_BAO_DISH)},{"dish":Menu.key(I.MANTOU_DISH)}]
	var count:Dictionary={Menu.key(I.MANTOU_DISH):1}
	check(Demand.uncovered(guests,count,func(g):return g.dish)==[guests[1],guests[2]],"restaurant same allocation with string dish identifiers")
	check(count[Menu.key(I.MANTOU_DISH)]==1,"restaurant count unchanged")
	for chapter in range(1,11):
		var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,chapter)
		check(Course.service_step(r.s).is_empty(),"no marker before real opening")
		r.advance(Rules.Layout.SPAWNS.slice(0,2))
		var state_before:=r.s.duplicate(true)
		var guide:=Course.service_step(r.s)
		check(is_same(guide,Course.service_step(r.s)),"same cached result for marker and banner")
		check(r.s==state_before,"guide cannot mutate actual food or guests")
		check(not Course.hint(r.s).is_empty(),"fallback preserved when no marker needed")
		r.s.paused=true
		check(Course.service_step(r.s).is_empty(),"paused hides guide marker")
	print("SHARED HINT QUERIES ",checks," checks ",errors," failures")
	quit(int(errors>0))
