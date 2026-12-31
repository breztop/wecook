extends "res://tests/restaurant/bao_touch_service.gd"
## Alternative valid workflow: the player prepares the wrapper before the
## filling. Verify that committing the order does not hide its remaining work.
func run():
	root.size=Vector2i(1200,675)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():output_dir=args[0]
	TranslationServer.set_locale("zh_CN")
	game=Game.instantiate();root.add_child(game);game.ui.touch_enabled=true
	game.begin(1,{"mode":"quick","chapter":8})
	game.set_physics_process(false);state=game.rules.s
	await process_frame;await process_frame
	# Day-two fixture skips the day-one menu; all items, guests and work
	# below are produced through the actual service scene and touch pad.
	state.day=2
	game.ui.update(state,game.contexts())
	game.command("advance")
	await process_frame
	var table:=customer()
	check(table>=0,"actual day-two guest")
	if table<0:quit(1);return
	use(table)
	var guest:Dictionary=state.guests.filter(func(g):return g.table==table and g.state=="wait")[0]
	check(guest.dish==Menu.key(Menu.I.PORK_BAO_DISH),"actual pork order")
	_knead()
	_proof()
	var roll:=station("bao_roll")
	var form:=station("bao_form")
	var board:=station("board")
	use(roll);hold_work(roll,Menu.State.BAO_ROLL_TIME);use(roll);use(form)
	await present(station("pork"),"先切猪肉")
	use(station("pork"))
	await present(board,"猪肉放砧板","wrapper_raw")
	use(board)
	await present(board,"长按交互键切配","wrapper_board")
	hold_work(board,Menu.rules(10).chop_time*.4)
	await present(board,"长按交互键切配")
	hold_work(board,Menu.rules(10).chop_time)
	await present(board,"切肉")
	use(board)
	await present(form,"切好的肉加入")
	use(form);hold_work(form,Menu.State.BAO_FORM_TIME);use(form)
	use(station("steam"));_steam_ready()
	await _take_plate()
	await _serve(guest,"wrapper_served")
	await _wash()
	check(served_count==1 and pork_bao==1 and washed==1,"actual service and clean plate returned")
	print("BAO WRAPPER TOUCH ",checks," checks ",errors," failures")
	game.queue_free();await process_frame;quit(int(errors>0))
