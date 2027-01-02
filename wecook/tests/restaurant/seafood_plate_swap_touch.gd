extends "res://tests/restaurant/seafood_blocked_rinse_touch.gd"
## Real plated seafood on a handoff table can trade with a held clean plate.
## Exercise both recipes during the existing complete four-day touch course.
var swaps:Dictionary={}

func _blocked_pair(first:Dictionary,second:Dictionary):
	var old:=baseline
	baseline=false
	await super._blocked_pair(first,second)
	baseline=old


func _burn():
	if "--small" in OS.get_cmdline_user_args():
		root.size=Vector2i(844,390)
		await process_frame
	await _prep(true,true)
	var steam:=station("steam")
	var rack:=station("rack")
	use(steam)
	var occupied:Array[int]=[]
	for i in state.stations.size():
		if state.stations[i].kind!="counter":continue
		check(state.stations[i].item=="","actual available pass")
		use(rack);use(i);occupied.append(i)
		check(state.stations[i].item=="plate","actual occupied pass")
	use(rack)
	_tick(Menu.rules(4).steam_time+Menu.rules(4).burn_grace+.1)
	check(state.stations[steam].item==Menu.key(Menu.I.BURNT),"actual burned crab")
	use(steam);check(state.hands[0]=="plate","burnt seafood rejects clean plate")
	var count:int=state.stock
	var legal:=Rules.Cooking.simulate(state,state.stations[rack],"plate")
	check(legal.get("stock",-1)==count+1 and legal.get("hand","?")=="","canonical rack returns clean plate")
	print("SEAFOOD FULL PASS actual guide=",Tutorial.service_step(state)," rack=",rack," stock=",count)
	await present(rack,"净盘放回盘架","full_pass_burnt")
	var coach:Control=game.ui.gameplay.get_node("Layout/LessonCoach")
	var toast:Control=game.ui.toast.get_parent()
	check(toast.visible and coach.visible and not coach.get_global_rect().intersects(toast.get_global_rect()),"actual toast and recovery coach do not overlap")
	if not output_dir.is_empty():
		await create_timer(2.0).timeout
		game.ui.update(state,game.contexts())
		check(not toast.visible and coach.position==Vector2(365,64),"coach restores home after actual toast expires")
		await capture(output_dir,"full_pass_burnt_clear")
	use(rack)
	check(state.hands[0]=="" and state.stock==count+1,"actual plate returned")
	for i in occupied:
		use(i);use(rack)
		check(state.stations[i].item=="" and state.hands[0]=="","actual staged plate returned")
	use(rack)
	check(state.hands[0]=="plate" and state.stock==count+occupied.size(),"same plate available")
	var first:=station("counter")
	await present(first,"手中物品先放空桌","free_pass_burnt")
	use(first)
	await present(steam,"空手取走丢弃")
	use(steam)
	await present(station("trash"),"丢进垃圾桶")
	use(station("trash"))
	check(state.stations[first].item=="plate" and state.stations[steam].item=="" and state.hands[0]=="","burn cleared and plate preserved")
	burned=true

func _serve(g:Dictionary,show:=""):
	if state.day==4 and show in ["crab_target","lobster_target"] and not swaps.has(g.dish):
		var pass_id:=station("counter",1)
		var plate:=Menu.key(Menu.I.PLATE)
		if state.stations[pass_id].item==plate:pass_id=station("counter")
		check(state.stations[pass_id].item=="","actual empty handoff table")
		var dish:String=state.hands[0]
		use(pass_id);use(station("rack"))
		var before:int=state.stock
		check(state.stations[pass_id].item==dish and state.hands[0]==plate,"actual staged cooked seafood and held clean plate")
		var plan:=Rules.Cooking.simulate(state,state.stations[pass_id],plate)
		check(plan.get("hand","")==dish and plan.get("item","")==plate and plan.get("stock",-1)==before,"canonical plate trade retains plate and stock")
		var step:=Tutorial.service_step(state)
		print("SEAFOOD ACTUAL PLATE SWAP dish=",dish," target=",pass_id," plan=",step," legal=",plan)
		if baseline:
			check(step.get("target",-1)!=pass_id,"old guide omits actual legal direct exchange")
			game.room.draw(state,0);game.ui.update(state,game.contexts())
			await capture(output_dir,show+"_swap_before")
		else:
			await present(pass_id,"用净盘交换海鲜",show+"_swap_after")
		use(pass_id)
		check(state.hands[0]==dish and state.stations[pass_id].item==plate and state.stock==before,"actual exchange preserves usable clean plate")
		swaps[dish]=true
	await super._serve(g,show)
	if state.day==4 and served_count==20:
		check(swaps.size()==2,"both actual seafood recipes exchanged")

func capture(path:String,name:String)->void:
	if "_swap_" in name or "_pass_burnt" in name or name=="completed":await super.capture(path,name)
