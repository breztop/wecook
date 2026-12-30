extends "res://tests/world28_reef_lan.gd"
func run()->void:
	actor=1
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;root.add_child(game);await process_frame
	game._show_map(true);await process_frame;game.page.park(Order.stop_for_id(24));game._select_level(24);game._start_shift(false)
	room=game.kitchen;motion=room.motion;build_safe()
	var points:Dictionary={&"catchlobster":Vector2i(-16,-3),&"catchclam":Vector2i(-12,-3),&"rinse":Vector2i(-10,0),&"shrimp":Vector2i(-15,0),&"squid":Vector2i(-17,0),&"prep":Vector2i(-5,0),&"prep2":Vector2i(-3,0),&"benchc":Vector2i(1,0),&"steam1":Vector2i(-5,4),&"soup1":Vector2i(-1,4),&"grill1":Vector2i(1,4),&"plates":Vector2i(15,-4),&"hatch":Vector2i(17,-4),&"returns":Vector2i(11,4),&"sink":Vector2i(15,4),&"drain":Vector2i(13,4)}
	for id in points:check(await target(id,points[id]),"real walking target "+id);print("PHYSICAL ",id," ",room.cooks[1].position," fall ",room.fallen(1))
	print("REEF physical route ",failures," failures")
	game.queue_free();await process_frame;quit(int(failures>0))
