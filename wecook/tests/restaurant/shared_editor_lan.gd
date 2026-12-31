extends SceneTree
const MapPage = preload("res://ui/level_select.gd")
const Course = preload("res://modes/restaurant/data/tutorial_course.gd")


func _initialize():
	run.call_deferred()


func run():
	var args = OS.get_cmdline_user_args()
	var host = args[0] == "0"
	var count = int(args[1])
	var chapter := int(args[6]) if args.size() > 6 else 1
	var stop := Course.stop_for_chapter(chapter)
	var game = load("res://game/game.tscn").instantiate()
	root.add_child(game)
	create_timer(120).timeout.connect(func(): quit(1))
	var online = args[3] != "lan"
	game._open_lobby("", false, online)
	if not host:
		await create_timer(2.5 if online else .8).timeout
	var lan = game.lan
	lan.disconnected.connect(func(reason): print("Disconnected ", reason))
	var lobby = game.page
	lan.relay_test = args[3] == "relay"
	lobby.set_online(online)
	lobby.address.text = args[4] if online else "127.0.0.1"
	lobby.port.text = args[5] if online else args[2]
	if host:
		lobby.mode.select(count - 2)
		lobby.mode.item_selected.emit(count - 2)
		lobby.host.pressed.emit()
	else:
		lobby.join.pressed.emit()
	await lan.map_entered
	assert(lan.members.size() == count)
	if count == 2:
		if host:
			while not game.page is MapPage or game._flying:
				await process_frame
			game._travel(&"restaurant")
		# A slow guest can already have received the next activity by the
		# time the map flight completes. Accept that real destination too.
		while not (game.page is MapPage and game.page.district == &"restaurant" and not game._flying) and not game.page.has_meta("restaurant"):
			await process_frame
	else:
		assert(not lan.switch_mode(&"versus"))
		assert(not lan.switch_mode(&"adventure"))
	assert(game.page.has_meta("restaurant") or (game.page is MapPage and game.page.district == &"restaurant"))
	await create_timer(.45).timeout
	if host:
		game.page.park(stop)
		game._visit(stop)
	while not game.page.has_meta("restaurant"):
		await process_frame
	var restaurant = game.page.get_child(0)
	while not restaurant.link.playing:
		await process_frame
	var ok=await edit_prep(restaurant,host)
	if not ok:
		quit(1)
		return
	if count > 2:
		if args[0] == "1":
			game._show_home()
			print("PARTY OK left ",count)
			quit()
			return
		var slot = restaurant.link.local_slot
		await create_timer(.8).timeout
		assert(lan.members.size() == count-1 and restaurant.link.local_slot == slot)
		assert(restaurant.rules.s.offline.size() == 1)
	if host:
		await create_timer(.5).timeout
		restaurant.command("leave")
	while not game.page is MapPage or game.page.district != &"restaurant" or game._flying:
		await process_frame
	assert(lan.active and game.page.district == &"restaurant")
	if host:assert(game.page.selected == stop)
	if count == 2:
		if host:
			game._travel(&"arena")
		while not game.page is MapPage or game.page.district != &"arena" or game._flying:
			await process_frame
		assert(game.page.district == &"arena")
	await create_timer(.25 if host else .65).timeout
	game._show_home()
	print("PARTY OK ",count)
	quit()

const Driver=preload("res://tests/restaurant/party_meal.gd")
const Map=preload("res://modes/restaurant/levels/corner.gd")

func walk_grid(d, dest:Vector2i, avoid:Vector2i) -> bool:
	var start:=Map.grid(d.actor().position)
	var occupied:=Map.occupied(d.state().stations)
	var queue:Array[Vector2i]=[start]
	var parent={start:start}
	var at=0
	while at<queue.size():
		var c=queue[at];at+=1
		if c==dest: break
		for direction in Map.DIRECTIONS:
			var n:Vector2i=c+direction
			if Map.BOUNDS.has_point(n) and not parent.has(n) and not occupied.has(n) and n!=avoid:
				parent[n]=c;queue.append(n)
	if not parent.has(dest):return false
	var path:Array=[dest]
	while path[0]!=start:path.push_front(parent[path[0]])
	for cell in path:
		if not await d.walk_to(cell):return false
	return true

func face(d, dest:Vector2i):
	d.input.axis=(Vector2(dest)*Map.PITCH-d.pose()).normalized()*.18
	await create_timer(.18).timeout
	d.input.axis=Vector2.ZERO
	await create_timer(.3).timeout

func edit_prep(r,host:bool) -> bool:
	var d=Driver.new(self,r)
	var id:int=d.station("decor")
	if id<0:return false
	var initial:Vector2i=d.state().stations[id].cell
	var old_rot:int=d.state().stations[id].rot
	var other:int=1-d.p
	if not host:
		if not await d.approach(id): return false
		r.local_action(0,"use")
		if not await d.wait_for(func():return d.state().moving[d.p]==id,"guest actual pickup"):return false
		print("EDITOR LAN guest pickup ",id," at ",initial," pos=",d.pose())
		# Host must approach a different side and attempt same held fixture.
		if not await d.wait_for(func():return r.room.aim(other,d.state()).id==id,"host physically reaches held fixture",25):return false
		await create_timer(1.6).timeout
		if d.state().moving[other]>=0:return false
		r.local_action(0,"rotate")
		if not await d.wait_for(func():return d.state().stations[id].rot==(old_rot+1)%4 and d.state().moving[d.p]==id,"guest actual rotation"):return false
		print("EDITOR LAN guest rotated ",d.state().stations[id].rot)
		# Keep full route legality and avoid other chef's standing cell.
		var avoided:=Map.grid(r.room.chefs[other].position)
		var dest:=Vector2i(999,999)
		var foot:=Vector2i(999,999)
		var cells:Array[Vector2i]=[]
		for y in range(1,5):
			for x in range(-6,7):cells.append(Vector2i(x,y))
		cells.sort_custom(func(a,b):return a.distance_squared_to(initial)<b.distance_squared_to(initial))
		var occupied:=Map.occupied(d.state().stations)
		for c in cells:
			if c==initial or c==avoided or occupied.has(c) or c==Map.DOOR:continue
			var next:=Map.proposal(d.state().stations[id],c,false)
			if not Map.fits(d.state().stations,next,id):continue
			var records:Array=d.state().stations.duplicate()
			records[id]=next
			if not Map.accessible(records,[avoided]):continue
			for delta in Map.DIRECTIONS:
				var stand:Vector2i=c+delta
				if stand==avoided or stand==Map.DOOR or occupied.has(stand) or not Map.BOUNDS.has_point(stand):continue
				if not await walk_grid(d,stand,avoided):continue
				await face(d,c)
				if r.room.aim(d.p,d.state()).cell!=c:continue
				if r.room.placement_state(d.p,d.state(),c)!=r.room.Placement.READY:continue
				dest=c;foot=stand;break
			if dest.x!=999:break
		if dest.x==999:return false
		print("EDITOR LAN guest target ",dest," from ",foot)
		r.local_action(0,"use")
		if not await d.wait_for(func():return d.state().moving[d.p]==-1 and d.state().stations[id].cell==dest,"guest actual place"):return false
		print("EDITOR LAN GUEST PASS ",d.state().stations[id].cell," rot=",d.state().stations[id].rot," lock=",d.state().moving)
		if not await d.wait_for(func():return d.state().phase=="open","host opens after synchronized edit",15):return false
	else:
		if not await d.wait_for(func():return d.state().moving[other]==id,"receive guest pickup",30):return false
		var avoided:=Map.grid(r.room.chefs[other].position)
		var taken:=Map.occupied(d.state().stations)
		var ready:=false
		for delta in Map.DIRECTIONS:
			var stand:Vector2i=initial+delta
			if stand==avoided or taken.has(stand) or not Map.BOUNDS.has_point(stand):continue
			if not await walk_grid(d,stand,avoided):continue
			await face(d,initial)
			if r.room.aim(d.p,d.state()).id==id:ready=true;break
		if not ready:return false
		r.local_action(0,"use")
		if d.state().moving[d.p]>=0 or d.state().moving[other]!=id:return false
		print("EDITOR LAN HOST multiplayer lock rejected duplicate pickup actual feedback ",r.ui.toast.text)
		if not await d.wait_for(func():return d.state().stations[id].rot==(old_rot+1)%4,"authority receives rotate",15):return false
		if not await d.wait_for(func():return d.state().moving[other]==-1 and d.state().stations[id].cell!=initial,"authority receives distinct placement",35):return false
		print("EDITOR LAN HOST PASS ",d.state().stations[id].cell," rot=",d.state().stations[id].rot," lock=",d.state().moving)
		await create_timer(.8).timeout
		r.command("advance")
		if d.state().phase!="open":return false
	await create_timer(.8).timeout
	return true
