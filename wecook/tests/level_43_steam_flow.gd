extends "res://tests/seafood_flow_base.gd"

## Current formal steam menu, replacing the old fixture and the reused level 38.
func _cut(stock: StringName, board: StringName, actor: int, item: State.Item) -> void:
	_use(stock,0.0,actor)
	_use(board,kitchen.state.rules.chop_time,actor)
	_use(board,0.0,actor)
	check(kitchen.state.held_item(actor)==item,"cut "+stock)

func _serve_hot(actor: int, steam: StringName, hot: State.Item, dish: State.Item) -> void:
	var s:=kitchen.state
	kitchen.advance_work(s.rules.steam_time+.001,{})
	kitchen.refresh_world()
	check(s.slots[steam].item==hot,"steam complete")
	_use(&"plates" if actor == 1 else &"plates_2",0.0,actor)
	_use(steam,0.0,actor)
	check(s.held_item(actor)==dish,"plate cooked dish")
	_use(&"hatch",0.0,actor)

func _run() -> void:
	var game:=preload("res://game/game.tscn").instantiate() as Game
	game.campaign_path="";game.audio.silent=true
	root.add_child(game)
	await process_frame
	game._select_level(42);game._start_shift(true)
	kitchen=game.kitchen
	kitchen.set_physics_process(false)
	var s:=kitchen.state
	check(kitchen.scene_file_path=="res://levels/level_43/kitchen.tscn" and kitchen.co_op,"actual two-player level 43")
	check(s.rules.validation_error().is_empty(),"valid formal menu")
	_cut(&"fish",&"prep",1,Item.CUT_FISH)
	_use(&"steam",0.0,1)
	_serve_hot(1,&"steam",Item.HOT_STEAMED_FISH,Item.STEAMED_FISH_DISH)
	check(s.served==1,"fish served")
	kitchen.advance_work(maxf(0,69.01-s.elapsed),{})
	_use(&"flour",0.0,2)
	_use(&"mixer",0.0,2)
	_cut(&"shrimp",&"prep_3",2,Item.CUT_SHRIMP)
	_use(&"mixer",0.0,2)
	kitchen.advance_work(s.rules.mix_time+.001,{})
	kitchen.refresh_world()
	_use(&"mixer",0.0,2)
	check(s.held_item(2)==Item.RAW_SHRIMP_DUMPLINGS,"shrimp dough mix")
	_use(&"steam_2",0.0,2)
	_use(&"mixer",0.0,2)
	_serve_hot(2,&"steam_2",Item.HOT_SHRIMP_DUMPLINGS,Item.SHRIMP_DUMPLINGS_DISH)
	check(s.served==2,"shrimp dumplings served")
	print("LEVEL43_STEAM: ",checks," checks, ",failures," failures")
	quit(int(failures>0))
