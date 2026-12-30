extends "res://tests/world20_lan_flow.gd"
const State:=Game.Kitchen.State
const RAW:=[Item.LOBSTER_RAW,Item.CLAM_RAW,Item.CUT_SHRIMP,Item.CUT_SQUID]
const DISH:=[Item.STEAMED_LOBSTER_DISH,Item.CLAM_SOUP_DISH,Item.SHRIMP_PLATE,Item.GRILLED_SQUID_DISH]
const HOT:=[Item.HOT_STEAMED_LOBSTER,Item.HOT_CLAM_SOUP,Item.EMPTY,Item.HOT_GRILLED_SQUID]
const HEAT:=[&"steam1",&"soup1",&"plates",&"grill1"]
const DIRS:=[Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]
var safe:Dictionary={}
func at(cell:Vector2i)->Vector3:return Vector3(cell.x*.59,.025,cell.y*.59)
func build_safe()->void:
	for x in range(-22,23):
		for z in range(-15,16):
			var p:=at(Vector2i(x,z))
			if not room.flight._clear(p):continue
			var ok:=true
			for d in [Vector3.ZERO,Vector3(.29,0,0),Vector3(-.29,0,0),Vector3(0,0,.29),Vector3(0,0,-.29)]:
				if not motion.support(p+d):ok=false
			if ok:safe[Vector2i(x,z)]=true
func cell_near(p:Vector3)->Vector2i:
	var near:=Vector2i.ZERO;var best:=INF
	for c in safe:
		var distance:=at(c).distance_to(p)
		if distance<best:best=distance;near=c
	return near
func go(cell:Vector2i)->bool:
	var start:=cell_near(room.cooks[actor].position)
	if not safe.has(cell):print("REEF unsafe target ",cell);return false
	var q:Array[Vector2i]=[start];var prior:Dictionary={start:start};var k:=0
	while k<q.size() and not prior.has(cell):
		var cur:=q[k];k+=1
		for d in DIRS:
			var next:Vector2i=cur+d
			if not prior.has(next) and safe.has(next):
				prior[next]=cur;q.append(next)
	if not prior.has(cell):return false
	var rev:Array[Vector2i]=[cell]
	while rev[-1]!=start:rev.append(prior[rev[-1]])
	rev.reverse()
	if not await move_rel(motion,at(start),3000):return false
	var previous:=Vector2i.ZERO
	for i in range(1,rev.size()):
		var direction:=rev[i]-rev[i-1]
		if i>1 and direction!=previous:
			if not await move_rel(motion,at(rev[i-1]),5000):return false
		previous=direction
	if not await move_rel(motion,at(cell),8000):return false
	return not room.fallen(actor)
func target(id:StringName,cell:Vector2i)->bool:
	return await go(cell) and await focus(motion,id,at(cell))
func take(id:StringName,cell:Vector2i,item:int)->bool:
	if not await target(id,cell):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==item)
func ingress(recipe:int)->bool:
	if recipe<2:
		var source:=&"catchlobster" if recipe==0 else &"catchclam"
		var spot:=Vector2i(-16,-3) if recipe==0 else Vector2i(-12,-3)
		var dirty:=Item.DIRTY_LOBSTER if recipe==0 else Item.DIRTY_CLAM
		if not await take(source,spot,dirty):return false
		if not await target(&"rinse",Vector2i(-10,0)):return false
		await action()
		if not await until_done(func():return room.state.slots[&"rinse"].item==dirty):return false
		await action(State.RINSE_TIME+.25)
		if not await until_done(func():return room.state.slots[&"rinse"].item==RAW[recipe]):return false
		await action()
		return await until_done(func():return room.state.held_item(actor)==RAW[recipe])
	var stock:=&"shrimp" if recipe==2 else &"squid"
	var c:=Vector2i(-15,0) if recipe==2 else Vector2i(-17,0)
	var raw:=Item.SHRIMP if recipe==2 else Item.SQUID_RAW
	if not await take(stock,c,raw):return false
	var board:=&"prep" if recipe==2 else &"prep2"
	var dest:=Vector2i(-5,0) if recipe==2 else Vector2i(-3,0)
	if not await target(board,dest):return false
	await action(room.state.rules.chop_time+.35)
	if not await until_done(func():return room.state.slots[board].item==RAW[recipe]):return false
	await action()
	return await until_done(func():return room.state.held_item(actor)==RAW[recipe])
func host_flow()->void:
	for r in 4:
		check(await until_done(func():return room.state.served>=r and room.state.slots[&"benchc"].item==Item.EMPTY,60000),"prior meal complete")
		check(await ingress(r),"P1 actual real prep "+str(r))
		check(await target(&"benchc",Vector2i(1,0)),"P1 central handoff")
		await action()
		check(await until_done(func():return room.state.slots[&"benchc"].item==RAW[r]),"actual shared stage")
		check(await go(Vector2i(-13,-1)),"P1 clears left bridge")
		print("REEF LAN stage ",r," at ",room.state.elapsed)
func plate()->bool:
	var drain:=room.state.rack_count(room.state.slots[&"plates"])==0
	var id:=&"drain" if drain else &"plates"
	var c:=Vector2i(13,4) if drain else Vector2i(15,-4)
	return await take(id,c,Item.PLATE)
func wash()->bool:
	if not await target(&"returns",Vector2i(11,4)):return false
	await action()
	if not await until_done(func():return room.state.held_item(actor)==Item.DIRTY_PLATES and room.state.dirty_hands[actor]==2):return false
	if not await target(&"sink",Vector2i(15,4)):return false
	await action()
	if not await until_done(func():return room.state.in_sink==2):return false
	await action(room.state.rules.wash_time*2+.4)
	return await until_done(func():return room.state.clean_plates==4 and room.state.in_sink==0)
func guest_flow()->void:
	for r in 4:
		check(await until_done(func():return room.state.slots[&"benchc"].item==RAW[r] and room.cooks[1].position.x<-4.72,60000),"actual P1 staged")
		check(await take(&"benchc",Vector2i(1,0),RAW[r]),"P2 actual handoff")
		if r==2:
			var drain:=room.state.rack_count(room.state.slots[&"plates"])==0
			check(await take(&"drain" if drain else &"plates",Vector2i(13,4) if drain else Vector2i(15,-4),DISH[r]),"actual shrimp combined with plate")
		else:
			var heat:StringName=HEAT[r]
			var c:=Vector2i(-5,4) if r==0 else Vector2i(-1,4) if r==1 else Vector2i(1,4)
			check(await target(heat,c),"actual original heating station reached")
			await action()
			check(await until_done(func():return room.state.slots[heat].item==RAW[r]),"raw loaded")
			check(await plate(),"real plate pickup across east bridge")
			check(await until_done(func():return room.state.slots[heat].item==HOT[r],15000),"actual cooked")
			check(await take(heat,c,DISH[r]),"real cooked dish plated")
		check(await until_done(func():return room.state.matching_order(DISH[r])>=0,30000),"actual released matching order")
		check(await target(&"hatch",Vector2i(17,-4)),"actual service counter")
		await action()
		check(await until_done(func():return room.state.served==r+1 and room.state.held_item(actor)==Item.EMPTY),"actual delivered")
		print("REEF LAN serve ",r," at ",room.state.elapsed)
		if r%2==1:check(await wash(),"actual dirty pair washed")
func run()->void:
	var args:=OS.get_cmdline_user_args();var host:=args[0]=="host";actor=1 if host else 2
	game=load("res://game/game.tscn").instantiate();game.campaign_path="";game.audio.silent=true;game.lan.match_log.enabled=false;root.add_child(game)
	if not host:await create_timer(.65).timeout
	game._open_lobby("",false,false);game.page.set_online(false);game.page.port.text=args[1]
	if host:game.campaign.all_levels=true;game.campaign.last=24;game.page.host.pressed.emit()
	else:game.page.address.text="127.0.0.1";game.page.join.pressed.emit()
	await game.lan.map_entered;await process_frame
	if host:game.page.park(Order.stop_for_id(24));await create_timer(.4).timeout;game.page.get_node("Briefing/CoOp").pressed.emit()
	var deadline:=Time.get_ticks_msec()+11000
	while not game.lan._round_live and Time.get_ticks_msec()<deadline:
		if host and game.choosing and game.lan.synced:
			for button in game.page.find_children("*","Button",true,false):
				if button.text==tr("Start"):button.pressed.emit();break
		await process_frame
	if not game.lan._round_live:check(false,"actual start");quit(1);return
	room=game.kitchen;motion=room.motion;build_safe()
	check(game._level_index==24 and room.stations.size()==26 and not room.state.rules.auto_plates and room.networked,"actual displayed 28")
	if host:await host_flow()
	else:await guest_flow()
	check(await until_done(func():return room.state.served==4 and room.state.clean_plates==4 and room.state.plates_washed==4,120000),"both actual four meals and washes")
	print("REEF LAN ",args[0]," four=",room.state.served," washed=",room.state.plates_washed," elapsed=",room.state.elapsed)
	if host:await create_timer(1.0).timeout;game._return_to_map()
	else:await game.lan.map_entered
	await process_frame
	check(game.page is Game.MapPage and game.page.selected==Order.stop_for_id(24),"actual return flag28")
	print("REEF LAN ",args[0]," failures ",failures)
	await create_timer(.8).timeout
	if host:game._show_home()
	else:
		while game.lan.active:await process_frame
	game.queue_free();await process_frame;await create_timer(1.).timeout;quit(int(failures>0))
