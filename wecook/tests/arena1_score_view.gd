extends "res://tests/world01_pier_flow.gd"
## Deterministic actual engine rendering without relying on GPU-dependent
## frame-rate to drive a keyboard route. The separate local/peer flow tests
## perform the real keyboard movement and score exchange.
const DuelScene := preload("res://modes/local_duel/local_duel.tscn")
const GameScene := preload("res://game/game.tscn")
const ScoreBar := preload("res://modes/versus/versus_hud.gd")
const Presenter := preload("res://ui/kitchen_presenter.gd")

func capture(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(path)==OK,"actual rendered frame")

func actual_fish(room: Kitchen) -> void:
	kitchen=room
	kitchen.set_physics_process(false)
	kitchen.set_shift_paused(false)
	regions[1]=reachable(kitchen,kitchen.spawns[1].position)
	chop(&"fish",&"prep",1)
	use_connected(&"plates",1)
	use_connected(&"hatch",1)
	check(kitchen.state.served==1 and kitchen.state.score==100,"actual sashimi service")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()<1 or DisplayServer.get_name()=="headless":
		quit(1)
		return
	root.size=Vector2i(1200,675)
	TranslationServer.set_locale("zh_CN")
	var duel = DuelScene.instantiate()
	duel.split_screen=true
	duel.duration_seconds=300
	root.add_child(duel)
	duel.set_physics_process(false)
	duel.phase=duel.Phase.PLAYING
	await physics_frame
	duel._set_blocked(false)
	for room in duel.kitchens:
		check(room.scene_file_path.ends_with("/sashimi_arena/kitchen.tscn"),"both seats use independent race scene")
		check(room.stations[&"hatch_2"].position==Vector3(4.72,0,-4.13),"both sides have new north service hatch")
		check(room.stations[&"fish"].position==Vector3(-3.54,0,-.59) and room.stations[&"plates"].position==Vector3(3.54,0,-.59),"same prep and plate layout")
	actual_fish(duel.kitchens[0])
	duel._update_hud()
	check(duel.kitchens[1].state.served==0 and duel.kitchens[0].state.served==1,"independent actual rules")
	check(duel.lead_label.text=="P1  +100","actual visible score lead")
	for i in 2:
		var lower: float = duel.huds[i].orders.get_global_transform_with_canvas().origin.y
		var ratio:float=duel.panes[i].size.y/duel.views[i].get_visible_rect().size.y
		check(lower*ratio>=duel.get_node("MatchHeader").position.y+duel.get_node("MatchHeader").size.y, "order card below actual header")
	await capture(args[0].path_join("local_race.png"))
	var rival_score:int=duel.kitchens[1].state.score
	var rival_served:int=duel.kitchens[1].state.served
	duel.queue_free()
	await process_frame
	# Full-screen single racer uses the production score-only HUD and the
	# same kitchen; the second tally above came from an independent world.
	var game=GameScene.instantiate()
	game.campaign_path=""
	game.audio.silent=true
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game._select_level(0)
	game._local_duel=true
	game._start_shift(false)
	await physics_frame
	check(game.kitchen.scene_file_path.ends_with("/sashimi_arena/kitchen.tscn"),"test solo uses same arena")
	actual_fish(game.kitchen)
	var bar:=ScoreBar.new()
	bar.setup(game.hud,1)
	var view:=Presenter.new().hud_view(game.kitchen.state,game.kitchen.focused,false,false,1)
	game.hud.display(view,0)
	game.hud.bottom.get_node("ScoreBadge").hide()
	game.hud.bottom.get_node("TimeBadge").hide()
	game.hud.bottom.get_node("Feedback").hide()
	bar.display(view,rival_score,300,rival_served)
	check(bar.gap.text==tr("Ahead by %d")%100,"visible lead and actual score")
	check(bar.mine_orders.text==tr("Served %d")%1 and bar.rival_orders.text==tr("Served %d")%0,"both order tallies")
	await capture(args[0].path_join("individual_race.png"))
	# Presentation-specific edges: a genuine rival tally can overtake and
	# create a distinct, visible lead change; no network payload is changed.
	bar.display(view,200,300,2)
	check(bar.gap.text.contains(tr("Lead change!")),"lead change is visible, not tooltip-only")
	bar.reset()
	check(bar.pulses.is_empty(),"reset clears pending score animations")
	print("ARENA1 SCORE VIEW ",checks," checks ",failures," failures")
	game.queue_free()
	await process_frame
	quit(int(failures>0))
