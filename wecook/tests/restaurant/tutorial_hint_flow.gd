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
	for ch in range(1,7):
		var r := Rules.new(2,"quick",0,0,0,1,"standard",12,ch)
		var s := r.s
		var first_hint := Tutorial.hint(s)
		check(first_hint.contains("花艺"),"lesson %d basic placement"%ch)
		text_ok(first_hint)
		var dec := find(r,"decor")
		r.arrange(0,dec,Vector2i.ZERO,false,Rules.Layout.SPAWNS.slice(0,2))
		var moving_hint := Tutorial.hint(s)
		check(moving_hint.contains("旋转"),"moving decoration prompt")
		text_ok(moving_hint)
		# Place back where it was so the actual course remains unmodified.
		r.arrange(0,-1,s.stations[dec].cell,false,Rules.Layout.SPAWNS.slice(0,2))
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
		var start := ["lettuce","lettuce","potato","raw","catch","dough"][ch-1] as String
		# First active action is drawn from the actual guest's plan. Some
		# lessons share ingredients between recipes; this is their common one.
		use(r,start)
		var held_hint := Tutorial.hint(s)
		check(held_hint.contains("砧板"),"lesson %d held ingredient: %s"%[ch,held_hint])
		text_ok(held_hint)
		use(r,"board")
		var board_hint := Tutorial.hint(s)
		check(board_hint.contains("工作"),"lesson %d board work: %s"%[ch,board_hint])
		text_ok(board_hint)
		process(r,"board",Menu.rules(s.family).chop_time)
		use(r,"board")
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
