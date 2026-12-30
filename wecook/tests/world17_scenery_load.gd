extends SceneTree
const Game:=preload("res://game/game.gd")
const Order:=preload("res://levels/world_order.gd")
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:run.call_deferred()
func run()->void:
	TranslationServer.set_locale("zh_CN")
	var game:=load("res://game/game.tscn").instantiate() as Game
	game.campaign_path="";game.audio.silent=true;root.add_child(game);await process_frame
	game._show_map(true);await process_frame
	game.page.park(Order.stop_for_id(13));game._select_level(13);game._start_shift(true)
	var kitchen:Game.Kitchen=game.kitchen
	kitchen.set_physics_process(false);await physics_frame;await process_frame
	check(Order.stop_for_id(13)==16 and kitchen.scene_file_path.ends_with("/level_14/kitchen.tscn"),"actual displayed world17 entrance")
	var scenery=kitchen.get_node("World/Motion/Scenery")
	check(scenery.get_script()!=null and scenery.get_script().resource_path.ends_with("/castle_scenery.gd"),"actual castle script loaded")
	var bank:Node=scenery.bank
	var count_city:=0;var count_shore:=0;var count_life:=0
	for child in bank.get_children():
		if child.scene_file_path==scenery.architecture.resource_path:count_city+=1
		if child.scene_file_path==scenery.shore.resource_path:count_shore+=1
		if child.scene_file_path==scenery.life.resource_path:count_life+=1
	check(count_city==1 and count_shore==1 and count_life==1,"actual authored city, shore, animated life once each")
	check(scenery.clock_objects.size()>0,"real animated objects bound")
	scenery.seek(0.0)
	var old:Array[Transform3D]=[]
	for object in scenery.clock_objects:old.append(object.transform)
	scenery.seek(2.17)
	var changed:=0
	for i in old.size():
		if not old[i].is_equal_approx(scenery.clock_objects[i].transform):changed+=1
	check(changed>0,"actual scenery clock changes transforms")
	check(kitchen.motion.decks.size()>0 and kitchen.stations.size()>0 and kitchen.motion.support(kitchen.cooks[1].position)!=null,"original play area remains supported")
	print("WORLD17 SCENERY city=",count_city," shore=",count_shore," life=",count_life," animated=",scenery.clock_objects.size()," moving=",changed," stations=",kitchen.stations.size()," checks=",checks," failures=",failures)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		kitchen.set_view(0);kitchen.set_zoom(3.0);kitchen.camera.position=kitchen._overview;game._refresh_hud()
		await process_frame;await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(args[0]+"/world17_restored.png")==OK,"actual GL screenshot")
	game.queue_free();await process_frame;quit(int(failures>0))
