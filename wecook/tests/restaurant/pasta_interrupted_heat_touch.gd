extends "res://tests/restaurant/pasta_staged_topping_touch.gd"
var paused_pot:=false

func _normal(guest:Dictionary,reverse:bool=false):
	if paused_pot:
		await super._normal(guest,reverse)
		return
	var stove:=station("stove")
	var pass_id:=station("counter")
	# Day one may leave a spare clean plate after deliberate burn recovery.
	if state.stations[pass_id].item!="":
		use(pass_id);use(station("counter",1))
	_boil()
	_tick(2.0)
	var heat:float=state.stations[stove].time
	use(stove)
	check(state.hands[0]==Menu.key(Menu.I.PASTA_RAW) and state.stations[stove].item=="" and is_equal_approx(state.hand_heat[0],heat),"real partial pot removed with heat")
	await _heat_advice(stove,"放回煮面台","held")
	use(pass_id)
	check(state.hands[0]=="" and state.stations[pass_id].item==Menu.key(Menu.I.PASTA_RAW),"real staged pot")
	_tick(2.0)
	check(is_equal_approx(state.stations[pass_id].time,heat),"counter pauses boiling")
	var take:=Rules.Cooking.simulate(state,state.stations[pass_id],"")
	var put:=Rules.Cooking.simulate(state,state.stations[stove],take.hand,take.heat)
	check(put.get("item","")==Menu.key(Menu.I.PASTA_RAW) and is_equal_approx(put.get("time",-1),heat),"canonical return preserves heat")
	await _heat_advice(pass_id,"取回未熟意面锅","staged")
	use(pass_id)
	await _heat_advice(stove,"放回煮面台","return")
	use(stove)
	check(state.stations[stove].item==Menu.key(Menu.I.PASTA_RAW) and is_equal_approx(state.stations[stove].time,heat),"real pot resumes heat")
	_tick(1.0)
	check(state.stations[stove].time>heat,"actual reheating")
	_fry(_source(guest.dish))
	_ready("stove")
	use(_plate_source());use(stove)
	_ready("grill")
	use(station("grill"))
	check(state.hands[0]==guest.dish,"actual correct meal after recovery")
	paused_pot=true

func _heat_advice(id:int,token:String,name:String):
	game.room.draw(state,0);game.ui.update(state,game.contexts())
	print("PASTA INTERRUPTED ",name," plan=",Tutorial.service_step(state)," expected=",id," HUD=",game.ui.gameplay.get_node("Layout/LessonCoach/Text").text)
	if "--heat-baseline" in OS.get_cmdline_user_args():
		check(Tutorial.service_step(state).get("target",-1)!=id,"old guide missing real heat recovery")
		await capture(output_dir,"heat_"+name+"_before")
	else:
		await present(id,token,"heat_"+name+"_after")
