extends "res://tests/world29_shipyard_lan.gd"
func run()->void:
	actor=1
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;root.add_child(game);await process_frame
	game._show_map(true);await process_frame;game.page.park(Order.stop_for_id(25));game._select_level(25);game._start_shift(false)
	room=game.kitchen;motion=room.motion;build_safe()
	var points:Dictionary={&"catchlobster":Vector2i(-11,-5),&"rinse":Vector2i(-8,-4),&"catchshrimp":Vector2i(-11,1),&"prep":Vector2i(-10,0),&"prep2":Vector2i(-10,5),&"bencha":Vector2i(-12,8),&"benchb":Vector2i(-9,8),&"socketa":Vector2i(-3,-4),&"socketb":Vector2i(-1,-4),&"socketc":Vector2i(1,4),&"socketd":Vector2i(3,4),&"steam":Vector2i(7,-4),&"soup":Vector2i(9,-4),&"grill":Vector2i(11,-4),&"plates":Vector2i(13,-4),&"hatch":Vector2i(11,-2),&"hatch2":Vector2i(11,1),&"returns":Vector2i(8,4),&"sink":Vector2i(11,4),&"drain":Vector2i(9,4),&"waste":Vector2i(13,2)}
	for id in points:
		check(await target(id,points[id]),"actual continuous walking to "+id)
		print("SHIPYARD PHYSICAL ",id," ",room.cooks[1].position," fallen ",room.fallen(1))
	print("SHIPYARD WALK targets ",points.size()," failures ",failures)
	game.queue_free();await process_frame;quit(int(failures>0))
