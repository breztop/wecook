extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial:=preload("res://modes/restaurant/data/tutorial_course.gd")
const Demand:=preload("res://kitchen/rules/bao_demand.gd")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func guide(r,id:int,token:String):
	var step:=Tutorial.service_step(r.s)
	check(step.get("target",-1)==id and step.get("message","").contains(token),"actual guide "+str(step)+" target "+str(id)+" token "+token)
func work(r,p:int,kind:String,seconds:float):
	r.workers[p]=find(r,kind);Rules.Cooking.tick(r.s,r.workers,seconds);r.workers[p]=-1
func dough(r,p:int):
	r.use(p,find(r,"flour"));r.use(p,find(r,"bao_mix"))
	work(r,p,"bao_mix",Menu.rules(10).mix_time+.01)
	r.use(p,find(r,"bao_mix"));r.use(p,find(r,"bao_proof"))
	Rules.Cooking.tick(r.s,[],Menu.State.BAO_PROOF_TIME+.01)
	r.use(p,find(r,"bao_proof"))
	check(r.s.hands[p]==Menu.key(I.BAO_PROOFED),"actual neutral proofed dough")
func run():
	var r:=Rules.new(2,"quick",0,0,0,1,"standard",12,8)
	r.s.day=4;r.advance(Rules.Layout.SPAWNS.slice(0,2))
	var waits:Array=[]
	for i in 1800:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order":r.use(0,g.table)
		waits=r.s.guests.filter(func(g):return g.state=="wait")
		if waits.size()>=2:break
	check(waits.size()==2 and waits[0].dish==Menu.key(I.PORK_BAO_DISH) and waits[1].dish==Menu.key(I.MANTOU_DISH),"actual older pork and later plain")
	var pork:Dictionary=waits[0];var plain:Dictionary=waits[1]
	var form:=find(r,"bao_form");var roll:=find(r,"bao_roll");var steam:=find(r,"steam");var rack:=find(r,"rack")
	var first:=find(r,"counter");var second:int=r.s.stations.find(r.s.stations.filter(func(m):return m.kind=="counter")[1])
	dough(r,0);guide(r,roll,"放擀皮台")
	r.use(0,roll)
	check(Demand.committed_dish(Menu.item_id(r.s.stations[roll].item),Menu.K.BAO_ROLL)==I.PORK_BAO_DISH,"shared classification actual rolling dough")
	work(r,0,"bao_roll",Menu.State.BAO_ROLL_TIME+.01)
	r.use(0,roll);r.use(0,form)
	r.use(1,find(r,"pork"));r.use(1,find(r,"board"))
	work(r,1,"board",Menu.rules(10).chop_time+.01)
	r.use(1,find(r,"board"));r.use(1,form)
	check(r.s.stations[form].item==Menu.key(I.RAW_PORK_BAO),"same id before shaping")
	guide(r,form,"还未完成成形")
	work(r,0,"bao_form",Menu.State.BAO_FORM_TIME-.1)
	guide(r,form,"还未完成成形")
	r.use(0,form)
	check(r.s.hands[0]=="","premature same item pickup rejected")
	work(r,0,"bao_form",.12)
	check(r.s.stations[form].item==Menu.key(I.RAW_PORK_BAO),"same id after shaping")
	guide(r,form,"成形已完成")
	r.use(0,form);r.use(0,first)
	dough(r,0)
	guide(r,form,"做馒头")
	r.use(0,form)
	check(Demand.committed_dish(Menu.item_id(r.s.stations[form].item),Menu.K.BAO_FORM)==I.MANTOU_DISH,"shared classification actual plain mould")
	work(r,0,"bao_form",Menu.State.BAO_FORM_TIME+.01)
	r.use(0,form);r.use(0,second)
	check(r.s.stations[first].item==Menu.key(I.RAW_PORK_BAO) and r.s.stations[second].item==Menu.key(I.RAW_MANTOU),"both actual orders covered by staged raw buns")
	# Third dough is still neutral. Another free cook should load the
	# real reserved bun, not be prompted to make another pork bun.
	dough(r,0)
	guide(r,first,"成形已完成")
	r.use(1,first);r.use(1,steam)
	guide(r,first,"面团先放空桌")
	r.use(0,first)
	check(r.s.stations[first].item==Menu.key(I.BAO_PROOFED),"third real neutral dough preserved")
	r.use(1,rack);Rules.Cooking.tick(r.s,[],Menu.rules(10).steam_time+.1)
	guide(r,steam,"手持净盘")
	r.use(1,steam);guide(r,pork.table,"肉包完成")
	check(r.use(1,plain.table)=="请核对订单" and r.s.hands[1]==pork.dish,"wrong table rejected and preserved")
	check(r.use(1,pork.table)=="上菜","oldest real pork served")
	guide(r,second,"成形已完成")
	r.use(1,second);r.use(1,steam)
	r.use(1,rack);Rules.Cooking.tick(r.s,[],Menu.rules(10).steam_time+.1)
	r.use(1,steam);guide(r,plain.table,"馒头完成")
	check(r.use(1,plain.table)=="上菜","real plain served")
	# The stored dough is still neutral, then can satisfy a real later
	# guest rather than start another flour batch.
	var next:Dictionary={}
	for i in 1200:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order":r.use(0,g.table);next=g;break
		if not next.is_empty():break
	check(not next.is_empty(),"actual new guest")
	guide(r,first,"发酵完成，取面团")
	r.use(0,first)
	guide(r,roll if next.dish==Menu.key(I.PORK_BAO_DISH) else form,"发酵面团放")
	print("BAO PIPELINE ",checks," checks ",errors," failures")
	quit(int(errors>0))
