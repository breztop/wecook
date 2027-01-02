extends "res://tests/restaurant/shared_cooking.gd"
const Tutorial := preload("res://modes/restaurant/data/tutorial_course.gd")
const Stage := preload("res://assets/restaurant/stage/restaurant_stage.tscn")
const FontTheme := preload("res://assets/ui/moon_dock_theme.tres")
var checks := 0

func check(ok: bool,why:String):
	checks+=1
	super.check(ok,why)

func text_ok(message: String):
	check(not message.is_empty(),"nonempty tutorial guidance")
	for k in message.length():
		check(FontTheme.default_font.has_char(message.unicode_at(k)), "tutorial glyph "+message[k])

func run():
	var stage := Stage.instantiate()
	root.add_child(stage)
	for ch in range(1,Tutorial.NAMES.size()+1):
		var r := Rules.new(2,"quick",0,0,0,1,"standard",12,ch)
		var s := r.s
		var first_hint := Tutorial.hint(s)
		check(first_hint.contains("蛤蜊") if ch==12 else first_hint.contains("双炸锅") if ch==11 else first_hint.contains("米饭") if ch==10 else first_hint.contains("清洗") if ch in [9,12] else first_hint.contains("发酵") if ch==8 else first_hint.contains("意面") if ch == 7 else first_hint.contains("基础披萨") if ch == 6 else first_hint.contains("生菜") if ch == 2 else first_hint.contains("土豆") if ch == 3 else first_hint.contains("煎牛肉") if ch == 4 else first_hint.contains("切鱼") if ch == 5 else first_hint.contains("花艺"),"lesson %d prep guidance"%ch)
		text_ok(first_hint)
		if ch==12:
			var locale:=TranslationServer.get_locale()
			TranslationServer.set_locale("zh_CN")
			check(Tutorial.hint(s,true).contains("蛤蜊"),"Chinese lesson 12 guidance")
			TranslationServer.set_locale("en")
			check(Tutorial.hint(s,true).contains("Rinse clams"),"English lesson 12 guidance")
			TranslationServer.set_locale(locale)
		if ch>=6:
			for day in range(2,Tutorial.CUSTOMERS[ch-1].size()+1):text_ok(Tutorial.prep_hint(ch,day,true))
		var dec := find(r,"decor")
		r.arrange(0,dec,Vector2i.ZERO,false,Rules.Layout.SPAWNS.slice(0,2))
		var moving_hint := Tutorial.hint(s)
		check(moving_hint.contains("标记") if ch==1 else moving_hint.contains("旋转"),"moving decoration prompt")
		text_ok(moving_hint)
		# First lesson requires an actual move for its completion hint.
		# Other lessons keep their existing in-place furniture confirmation.
		r.arrange(0,-1,s.stations[dec].cell,false,Rules.Layout.SPAWNS.slice(0,2))
		if ch==1:
			check(Tutorial.hint(s).contains("花艺"),"cancelled flower stays in teaching step")
			r.arrange(0,dec,Vector2i.ZERO,false,Rules.Layout.SPAWNS.slice(0,2))
			check(r.arrange(0,-1,Vector2i(-5,2),false,Rules.Layout.SPAWNS.slice(0,2))=="已放置","actual beginner flower placement")
		check(Tutorial.hint(s).contains("开始营业"),"placed decoration prompt")
		check(r.advance(Rules.Layout.SPAWNS.slice(0,2))=="开始营业","start lesson")
		for _step in 300:
			r.tick(.1)
			if not s.guests.is_empty() and s.guests[0].state=="order":break
		check(Tutorial.hint(s).contains("点餐"),"guest order prompt")
		if s.guests.is_empty():
			check(false,"actual guest")
			continue
		var guest = s.guests[0]
		r.use(0,guest.table)
		var start := ["lettuce","lettuce","potato","raw","catch","dough","redfruit","flour","dirty_crab","raw","potato","dirty_clam"][ch-1] as String
		# First active action is drawn from the actual guest's plan. Some
		# lessons share ingredients between recipes; this is their common one.
		use(r,start)
		var held_hint := Tutorial.hint(s)
		check(held_hint.contains("清洗台") if ch in [9,12] else held_hint.contains("和面台") if ch==8 else held_hint.contains("砧板"),"lesson %d held ingredient: %s"%[ch,held_hint])
		text_ok(held_hint)
		var prep_kind:="rinse" if ch in [9,12] else "bao_mix" if ch==8 else "board"
		use(r,prep_kind)
		var board_hint := Tutorial.hint(s)
		check(board_hint.contains("长按交互键"),"lesson %d board work: %s"%[ch,board_hint])
		text_ok(board_hint)
		process(r,prep_kind,Menu.State.FoodRules.RINSE_TIME if ch in [9,12] else Menu.rules(s.family).mix_time if ch==8 else Menu.rules(s.family).chop_time)
		use(r,prep_kind)
		var chopped_hint := Tutorial.hint(s)
		text_ok(chopped_hint)
		if ch == 1: check(chopped_hint.contains("装盘"),"salad plate prompt")
		if ch in [3,4]: check(chopped_hint.contains("加热"),"heat processing prompt")
		if ch == 6: check(chopped_hint.contains("组合"),"pizza assembly prompt")
		# Stage art contains only non-interactive decoration. All six venues
		# share the same reusable entrance component, not duplicate meshes.
		stage.configure(ch-1,s.theme)
		check(stage.current_layout==ch-1 and stage.art.find_children("*","CollisionObject3D",true,false).is_empty(),"no extra collisions")
		check(stage.art.find_child("StorefrontTerrace",true,false)!=null,"shared terrace")
		check(stage.art.find_child("EntryRug",true,false)!=null,"shared rug")
		await process_frame
	stage.queue_free()
	await process_frame
	print("Tutorial guidance and visual component checks: %d, %d failures"%[checks,errors])
	quit(int(errors!=0))
