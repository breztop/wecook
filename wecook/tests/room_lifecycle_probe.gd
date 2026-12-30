extends SceneTree
const Game:=preload("res://game/game.gd")
const Order:=preload("res://levels/world_order.gd")
var game:Game
var maps:=0
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:failures+=1;push_error(label)
func wait_for(done:Callable,limit:=10000)->bool:
	var deadline:=Time.get_ticks_msec()+limit
	while not done.call() and Time.get_ticks_msec()<deadline:await process_frame
	return done.call()
func snapshot_refs()->Dictionary:
	# Synchronous helper avoids a coroutine loop retaining the last
	# schema.fields iterable across await; it is probe state, not room state.
	var refs:Dictionary={"room":weakref(game.kitchen),"state":weakref(game.kitchen.state),"replica":weakref(game.lan.replica),"p1":weakref(game.lan.players[0]),"p2":weakref(game.lan.players[1]),"schema1":weakref(game.lan.players[0].sync.schema),"schema2":weakref(game.lan.players[1].sync.schema)}
	for i in 2:
		for field in game.lan.players[i].sync.schema.fields:
			refs["field%d-%s"%[i,field.name]]=weakref(field)
	return refs
func _initialize()->void:run.call_deferred()
func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";var level:=int(args[2]) if args.size()>2 else 29
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false
	root.add_child(game);game.lan.map_entered.connect(func(_d):maps+=1)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=level;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	check(await wait_for(func():return maps>=1),"initial real map")
	for visit in 2:
		if host:game.page.park(Order.stop_for_id(level));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
		var deadline:=Time.get_ticks_msec()+12000
		while not game.lan._round_live and Time.get_ticks_msec()<deadline:
			if host and game.choosing and game.lan.synced:
				for b in game.page.find_children("*","Button",true,false):
					if b.text==tr("Start"):b.pressed.emit();break
			await process_frame
		check(game.lan._round_live and game.lan.players.size()==2,"actual kitchen starts")
		if not game.lan._round_live:quit(1);return
		var refs:Dictionary=snapshot_refs()
		var before:=Performance.get_monitor(Performance.OBJECT_COUNT)
		await create_timer(.5).timeout
		var expected:=maps+1
		if host:game._return_to_map()
		else:expected=visit+2
		check(await wait_for(func():return maps>=expected),"actual map event")
		for i in 3:await process_frame
		var held:Array[String]=[]
		for k in refs.keys():
			if refs[k].get_ref()!=null:held.append(k)
		print("LIFETIME ",args[0]," level=",level," visit=",visit," surviving=",held," before=",before," after=",Performance.get_monitor(Performance.OBJECT_COUNT))
		check(held.is_empty(),"all old room/replica/state/sync/field refs are released")
		refs.clear()
		check(game.lan.world==null and game.lan.replica==null and game.lan.players.is_empty(),"session old kitchen references cleared")
		await create_timer(.6).timeout
	if host:game._show_home()
	else:check(await wait_for(func():return not game.lan.active),"guest actual disconnect")
	game.queue_free();await process_frame;await process_frame
	print("LIFETIME END ",args[0]," failures=",failures)
	quit(int(failures>0))
