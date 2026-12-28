extends "res://tests/level_01_flow.gd"
const Duel := preload("res://modes/local_duel/local_duel.gd")
const Match := Duel.Match

func _run() -> void:
	ProjectSettings.set_setting("application/config/save_mode","release")
	game=load("res://game/game.tscn").instantiate()
	game.campaign_path=""
	root.add_child(game)
	await process_frame
	var campaign_stars:=game.campaign.stars.duplicate()
	game._discard_prepared_map()
	game._district=&"arena"
	game._show_map(false)
	await process_frame
	_check(game.page.get_node("Briefing/Practice").visible,"local release entry")
	_check(game.page.get_node("Briefing/CoOp").visible,"online entry retained")
	game.page.get_node("Briefing/Practice").pressed.emit()
	await process_frame
	var duel:=game.local_activity as Duel
	assert(duel!=null)
	var left:=duel.kitchens[0]
	var right:=duel.kitchens[1]
	_check(not game.lan.active and left.get_world_3d()!=right.get_world_3d(),"independent offline worlds")
	_check(left.state!=right.state and left.state.rules.order_schedule==right.state.rules.order_schedule,"independent state identical orders")
	_check(left.state.rules.duration==180 and left.state.rules.order_schedule.size()==22,"original duel rules")
	_check(left.cooks[1].cook_number==1 and right.cooks[1].cook_number==2,"P1 and P2 models")
	duel.countdown_ticks=1
	await _frames(4)
	_check(duel.phase==Duel.Phase.PLAYING,"countdown")
	var a:=left.cooks[1].position
	var b:=right.cooks[1].position
	Input.action_press("move_right_p2")
	await _frames(9)
	Input.action_release("move_right_p2")
	_check((left.cooks[1].position-a).slide(Vector3.UP).length()<.03,"P2 cannot control P1")
	_check((right.cooks[1].position-b).slide(Vector3.UP).length()>.1,"P2 moved")
	await _frames(5)
	a=left.cooks[1].position
	b=right.cooks[1].position
	Input.action_press("move_right")
	await _frames(9)
	Input.action_release("move_right")
	_check((left.cooks[1].position-a).slide(Vector3.UP).length()>.1,"P1 moved")
	_check((right.cooks[1].position-b).slide(Vector3.UP).length()<.15,"P1 cannot control P2")
	# Touch pads use the same original controls with per-seat action targets.
	if duel.mobile:
		_check(duel.pads.size()==2,"two touch pads")
		var tap:=InputEventScreenTouch.new()
		tap.index=8
		tap.position=duel.pads[1].buttons[&"use_station"]
		tap.pressed=true
		duel.pads[1]._input(tap)
		_check(Input.is_action_pressed("use_station_p2") and not Input.is_action_pressed("use_station"),"P2 touch routes only to P2")
		tap.pressed=false
		duel.pads[1]._input(tap)
		_check(not Input.is_action_pressed("use_station_p2"),"P2 touch release")
	duel.toggle_pause()
	var elapsed:=left.state.elapsed
	await _frames(5)
	_check(left.state.elapsed==elapsed and right.state.elapsed==elapsed,"pause both clocks")
	_check(left.follow_actor==0 and right.follow_actor==0,"road full view restored")
	duel.toggle_pause()
	kitchen=left
	await _make_sushi(0)
	_check(left.state.served==1 and left.state.score==100,"actual P1 sashimi service")
	_check(right.state.served==0 and right.state.score==0,"P2 score isolated")
	_check(absf(left.state.elapsed-right.state.elapsed)<.00001,"common clock")
	left.state.score=1000
	var remaining:=180.0-left.state.elapsed
	left.advance_work(remaining,{})
	right.advance_work(remaining,{})
	duel._finish()
	_check(duel.round_data.winner()==1,"P1 winner")
	duel.restart()
	_check(left.state.elapsed==0 and right.state.elapsed==0 and duel.round_data.totals.is_empty(),"restart")
	_check(game.campaign.stars==campaign_stars,"no campaign records")
	var left_ref: WeakRef=weakref(left)
	var right_ref: WeakRef=weakref(right)
	duel.back_requested.emit()
	await _frames(4)
	_check(game.local_activity==null and game.page is Game.MapPage,"return to arena")
	_check(left_ref.get_ref()==null and right_ref.get_ref()==null,"both viewport worlds released")
	print("Local duel flow: %d failures"%failures)
	game.queue_free()
	await _frames(3)
	quit(int(failures!=0))
