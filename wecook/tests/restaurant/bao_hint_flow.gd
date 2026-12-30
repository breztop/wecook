extends "res://tests/restaurant/shared_cooking.gd"
const Course:=preload("res://modes/restaurant/data/tutorial_course.gd")
const Language:=preload("res://modes/restaurant/ui/language.gd")
const ThemeRes:=preload("res://assets/ui/moon_dock_theme.tres")
var checks:=0
func check(ok:bool,why:String):
	checks+=1;super.check(ok,why)
func hint(r,token:String):
	var msg:=Course.hint(r.s)
	check(msg.contains(token),"bao advice "+msg+" expected "+token)
	for ch in msg:check(ThemeRes.default_font.has_char(ch.unicode_at(0)),"glyph "+ch)
	TranslationServer.set_locale("en")
	var english:=Course.hint(r.s,true)
	check(not english.is_empty() and english.to_utf8_buffer().size()==english.length(),"translated guidance "+english)
	TranslationServer.set_locale("zh_CN")
func take(r,p:int,kind:String):
	var result:String=r.use(p,find(r,kind))
	check(result in ["拿取","放下"],"real use "+kind+": "+result)
func work(r,p:int,kind:String,seconds:float):
	r.workers[p]=find(r,kind)
	Rules.Cooking.tick(r.s,r.workers,seconds)
	r.workers[p]=-1
func setup(players:int,pork:bool)->Array:
	var r:=Rules.new(players,"quick",0,0,0,1,"standard",12,8)
	r.s.day=2 if pork else 1
	hint(r,"新增猪肉包" if pork else "和面发酵")
	check(r.advance(Rules.Layout.SPAWNS.slice(0,players))=="开始营业","open real bao courtyard")
	var wanted:=I.PORK_BAO_DISH if pork else I.MANTOU_DISH
	var guest:Dictionary={}
	for i in 2500:
		r.tick(.1)
		for g in r.s.guests:
			if g.state=="order" and Menu.item_id(g.dish)==wanted:
				check(r.use(0,g.table)=="已点餐","take real order");guest=g;break
		if not guest.is_empty():break
	check(not guest.is_empty(),"actual unlocked recipe order")
	return [r,guest]
func shape(r,players:int,pork:bool):
	var p:=players-1
	hint(r,"取面粉")
	take(r,0,"flour");hint(r,"和面台")
	take(r,0,"bao_mix");hint(r,"按住工作键和面")
	work(r,0,"bao_mix",Menu.rules(10).mix_time+.02)
	hint(r,"和面完成")
	take(r,0,"bao_mix");hint(r,"放发酵台")
	take(r,0,"bao_proof")
	if pork:
		hint(r,"发酵时切猪肉" if p==0 else "另一位切肉")
		take(r,p,"pork");hint(r,"砧板")
		take(r,p,"board");work(r,p,"board",Menu.rules(10).chop_time+.02);take(r,p,"board")
		hint(r,"切肉先放空桌");take(r,p,"counter")
	else:hint(r,"发酵中")
	Rules.Cooking.tick(r.s,r.workers,Menu.State.BAO_PROOF_TIME+.02)
	hint(r,"发酵完成")
	take(r,0,"bao_proof");hint(r,"擀皮台" if pork else "成形台")
	if pork:
		take(r,0,"bao_roll");hint(r,"按住工作键擀皮")
		work(r,0,"bao_roll",Menu.State.BAO_ROLL_TIME+.02)
		hint(r,"擀皮完成");take(r,0,"bao_roll");hint(r,"皮放成形台")
		take(r,0,"bao_form");hint(r,"切肉")
		take(r,p,"counter");hint(r,"肉加入成形台")
		take(r,p,"bao_form")
	else:take(r,0,"bao_form")
	hint(r,"还未完成成形")
	work(r,0,"bao_form",Menu.State.BAO_FORM_TIME-.1)
	hint(r,"还未完成成形")
	r.use(0,find(r,"bao_form"))
	check(r.s.hands[0]=="","premature raw bun pickup refused")
	work(r,0,"bao_form",.12)
	hint(r,"成形已完成")
	take(r,0,"bao_form");hint(r,"放蒸笼")
	if players>1:
		take(r,0,"counter");hint(r,"成形已完成");take(r,p,"counter")
	take(r,p,"steam")
	hint(r,"蒸制中")
func run():
	Language.install("zh_CN")
	for id in [I.PORK,I.CUT_PORK,I.BAO_KNEADED,I.BAO_PROOFED,I.BAO_WRAPPER,I.RAW_MANTOU,I.HOT_MANTOU,I.MANTOU_DISH,I.RAW_PORK_BAO,I.HOT_PORK_BAO,I.PORK_BAO_DISH,I.BAO_BURNT]:
		var label:=str(TranslationServer.translate(Menu.ITEMS[Menu.key(id)][0]))
		check(label.to_utf8_buffer().size()>label.length(),"localized actual bao item "+label)
		for ch in label:check(ThemeRes.default_font.has_char(ch.unicode_at(0)),"item glyph "+ch)
	for players in [1,2]:
		for pork in [false,true]:
			var fixture:=setup(players,pork)
			var r=fixture[0]
			var guest:Dictionary=fixture[1]
			if guest.is_empty():continue
			shape(r,players,pork)
			Rules.Cooking.tick(r.s,r.workers,Menu.rules(10).steam_time+.02)
			hint(r,"面点已蒸熟")
			take(r,players-1,"rack");hint(r,"手持净盘")
			take(r,players-1,"steam");hint(r,"送到已点餐")
			check(r.s.hands[players-1]==guest.dish,"canonical plated recipe")
			check(r.use(players-1,guest.table)=="上菜","actual order served")
			var burn_fixture:=setup(players,pork)
			var burnt=burn_fixture[0]
			if burn_fixture[1].is_empty():continue
			shape(burnt,players,pork)
			Rules.Cooking.tick(burnt.s,burnt.workers,Menu.rules(10).steam_time+Menu.rules(10).burn_grace+.1)
			check(burnt.s.stations[find(burnt,"steam")].item==Menu.key(I.BAO_BURNT),"real steamed food burnt")
			hint(burnt,"烧焦了")
			take(burnt,players-1,"steam");hint(burnt,"丢进垃圾桶")
			take(burnt,players-1,"trash")
			check(burnt.s.hands[players-1]=="" and burnt.s.stations[find(burnt,"steam")].item=="","actual discard and reusable steam station")
	print("BAO HINT ",checks," checks ",errors," failures")
	quit(int(errors>0))
