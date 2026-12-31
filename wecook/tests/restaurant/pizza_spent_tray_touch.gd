extends "res://tests/restaurant/pizza_staged_trays_touch.gd"
## Full real five-day course through touch and canonical rules. On day 3,
## leave the two emptied ovens occupied while accepting another actual order.
## Only the guide changes; the negative replay manually recovers the trays.
var spent_seen:=false
var spent_checks:=0

func _return_tray(side:int,show:=""):
	var oven:=station("oven",side)
	var empty:=Menu.key(Menu.I.TRAY_0)
	var spent_baseline:="--spent-baseline" in OS.get_cmdline_user_args()
	if state.day==3 and state.stations[oven].item==empty and not spent_seen and state.stations[station("oven",1-side)].item==empty:
		var next:=_guest()
		check(not next.is_empty() and next.state=="wait","actual next customer waiting while both ovens blocked")
		check(state.stations[station("tray")].item=="" and state.stations[station("tray",1)].item=="","both real holders empty")
		check(state.hands[0]=="","empty-handed cook can retrieve tray")
		var take:=Rules.Cooking.simulate(state,state.stations[oven],"")
		var put:=Rules.Cooking.simulate(state,state.stations[station("tray",side)],take.get("hand",""))
		check(take.get("hand","")==empty and take.get("item","x")=="" and put.get("hand","x")=="" and put.get("item","")==empty,"canonical recovery legal")
		game.room.draw(state,0);game.ui.update(state,game.contexts())
		print("PIZZA SPENT TOUCH pending=",next.dish," ovens=",station("oven"),"/",station("oven",1)," trays=",station("tray"),"/",station("tray",1)," plan=",Tutorial.service_step(state)," HUD=",game.ui.gameplay.get_node("Layout/LessonCoach/Text").text)
		if spent_baseline:
			check(Tutorial.service_step(state).is_empty(),"old guide lacks real tray recovery")
			check(not is_instance_valid(game.room.opening_service_guide) or not game.room.opening_service_guide.visible,"old HUD has no relevant marker")
			await capture(output_dir,"spent_before")
		else:
			await present(oven,"取出空烤盘","spent_after")
		spent_seen=true
		spent_checks+=1
	elif state.day==3 and spent_seen and spent_checks==1 and state.stations[oven].item==empty:
		if not spent_baseline:await present(oven,"取出空烤盘","second_spent")
		spent_checks+=1
	await super._return_tray(side,show)
	if spent_seen and spent_checks<=2:
		check(state.stations[oven].item=="","actual oven freed")
		if spent_checks==2:
			check(state.stations[station("tray")].item==empty and state.stations[station("tray",1)].item==empty,"both trays returned")

	if state.day==5 and state.spawned==state.total:
		check(spent_seen and spent_checks==2,"day 3 actually verified both spent tray recoveries")
