extends "res://tests/restaurant/seafood_blocked_rinse_touch.gd"
## Real plated seafood on a handoff table can trade with a held clean plate.
## Exercise both recipes during the existing complete four-day touch course.
var swaps:Dictionary={}

func _blocked_pair(first:Dictionary,second:Dictionary):
	var old:=baseline
	baseline=false
	await super._blocked_pair(first,second)
	baseline=old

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
	if "_swap_" in name or name=="completed":await super.capture(path,name)
