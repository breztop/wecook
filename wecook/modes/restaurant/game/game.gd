extends Node
const SaveIO := preload("res://game/save_io.gd")
const Tutorial := preload("res://modes/restaurant/data/tutorial_course.gd")
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Net = preload("res://modes/restaurant/network/network_session.gd")
const PlayerMotion := preload("res://network/player_sync.gd")
const Target := preload("res://kitchen/world/interaction_target.gd")
const Hold := preload("res://game/hold_action.gd")
var flight = preload("res://modes/restaurant/world/food_flight_adapter.gd").new()
var aim_throw := {}
var room = preload("res://modes/restaurant/world/dining_room.gd").new()
var ui = preload("res://modes/restaurant/ui/interface.gd").new()
var link = Net.new()
var rules = Rules.new()
var playing = false
var controls = preload("res://modes/restaurant/game/local_input.gd").new()
var store = preload("res://modes/restaurant/game/store.gd").new()
var slot = 1
var settings = {}
var choice = {}
var resume = {}
var clean_time = {}
var recorded = ""
var ambiance = AudioStreamPlayer.new()
var last_screen = ""
var frame = 0
var goal = []
var motion_players: Dictionary[int, PlayerMotion] = {}
var hold_targets := {}
var guest_use_pending := false
var effects = preload("res://game/sound_stage.gd").new()
var audio
var dirty = false
var view_owner


signal returned
var embedded := false
var session
var party:
	get:
		return session if session and session.active else null
var stop := 0


func _ready():
	ui.embedded = embedded
	ambiance.bus = &"Environment"
	if audio == null: audio = effects
	add_child(room)
	room.work_focus = hold_targets
	flight.room=room
	room.add_child(flight)
	flight.flight.thrown.connect(func(_actor): sound("throw"))
	add_child(link)
	add_child(ui)
	effects.effects_only = true
	add_child(effects)
	room.station_effects.sound.connect(effects.play)
	add_child(ambiance)
	ambiance.stream = preload("res://assets/audio/market.ogg")
	ambiance.volume_db = -26
	ambiance.finished.connect(ambient)
	ambient()
	ui.store = store
	ui.controls = controls
	controls.keys = ui.settings.get_value("controls", "keys", controls.keys)
	ui.command.connect(command)
	link.departed.connect(departed)
	link.loaded.connect(prepare_network)
	link.started.connect(start_network)
	link.failed.connect(disconnected)
	link.requested.connect(remote_action)
	link.state_received.connect(apply_frame)
	link.notice.connect(feedback)
	if not embedded:
		home()
		return
	room.reset(rules.s, true)
	ui.layout_index = 5 if stop == Tutorial.DOWNTOWN else 0
	ui.tutorial_chapter = Tutorial.chapter(stop) if Tutorial.is_lesson(stop) else 1
	if session:
		ui.party_size = session.members.size()
		ui.players = ui.party_size
	if party:
		link.host = party.hosting
		link.online = party.online
		link.active = true
		party.member_left.connect(_peer_left)
		if not party.hosting:
			ui.clear("waiting")
			var waiting = ui.panel(Vector2.ZERO, 430)
			ui.label(waiting, "Waiting for host")
			ui.action(waiting, "退出房间", "leave")
			return
	if Tutorial.is_lesson(stop):
		if party:
			command("quick")
		else:
			ui.quick()
	elif stop == Tutorial.PRACTICE:
		command("practice")
	else:
		ui.headquarters()


func _peer_left(peer):
	if link.playing:
		link.lost(peer)
	elif link.peers.has(peer):
		party.fail("Player left while loading.")
	else:
		ui.party_size = party.members.size()
		ui.headquarters()


func launch(count, options):
	if session and (count != session.members.size() or not session.can_start(&"restaurant")):
		ui.notify("存档人数与房间不符")
		return
	if party:
		choice = options
		link.start_party(party.members)
	else:
		begin(count, options)


func leave_restaurant():
	if playing and owner() and rules.s.mode == "career" and rules.s.phase == "prep":
		if not save_prep():
			var alert := preload("res://ui/game_prompt.gd").new()
			ui.add_child(alert)
			alert.configure(tr("World map"), tr("请先放下家具并检查存储空间，再返回地图。"), tr("Back"))
			alert.confirmed.connect(alert.queue_free)
			alert.canceled.connect(alert.queue_free)
			alert.open()
			return
	if party and not party.hosting:
		party.mode.game._confirm_leave()
		return
	playing = false
	returned.emit()


func ambient():
	ambiance.stop()
	if ui.ambience > 0 and DisplayServer.get_name() != "headless":
		ambiance.volume_db = linear_to_db(.12 * ui.ambience)
		ambiance.play()


func sound(id: String):
	effects.play(StringName(id))


func departed(i):
	var s = rules.s
	if i < 0 or i >= s.players or i in s.offline:
		return
	s.offline.append(i)
	s.moving[i] = -1
	rules.workers[i] = -1
	var held = rules.kitchen.held(i)
	if held in Menu.State.PLATE_MASK or held == Menu.I.DIRTY_PLATES:
		rules.kitchen.add_stock(s,maxi(1,rules.kitchen.held_units(i)) if held == Menu.I.DIRTY_PLATES else 1)
	rules.kitchen.set_hand(s,i,Menu.I.EMPTY)
	hold_targets.erase(i)
	clean_time.erase(i)
	controls.buffer.erase(i)
	dirty = true
	ui.notify("P%d 已离开" % (i + 1))


func save_prep():
	if (
		not owner()
		or rules.s.mode != "career"
		or rules.s.phase != "prep"
		or rules.s.moving.any(func(i): return i >= 0)
	):
		return
	var positions = []
	for i in rules.s.players:
		positions.append(room.chefs[i].position)
	if not store.save(slot, rules.s, positions):
		ui.notify("保存未完成，请检查存储空间")
		return false
	return true


func home():
	if playing:
		save_prep()
	resume = {}
	choice = {}
	playing = false
	link.close()
	rules = Rules.new()
	room.reset(rules.s, true)
	ui.home()


func owner() -> bool:
	return not link.active or link.host


func prepare_network():
	begin(link.capacity, choice if link.host else (Tutorial.options(stop) if embedded else {}))
	playing = false
	if party:
		for peer in party.members:
			var p: int = party.members[peer]-1
			var player := PlayerMotion.new()
			player.name = "CookMotion%d" % p
			player.set_meta("nl_net_id",0x7300+p)
			add_child(player)
			motion_players[p] = player
			var error := player.setup_actor(room.chefs[p],peer,link.host,_local_motion_axis,
				func(axis,dt):move_chef(p,axis,dt),func():return _motion_active(p))
			if not error.is_empty():
				push_error(error)
				link.fail("Could not synchronize the kitchen.")
				return
			player.reset(rules.s.round)


func _motion_active(p: int) -> bool:
	return playing and not rules.s.paused and rules.s.phase in ["open","prep"] and p not in rules.s.offline


func _local_motion_axis() -> Vector2:
	return controls.direction(0) if ui.page == "hud" else Vector2.ZERO


func start_network():
	playing = true
	dirty = true
	screen()


func disconnected(reason):
	if party:
		party.fail(reason)
		return
	if playing and link.host:
		save_prep()
	playing = false
	room.reset(Rules.new().s, true)
	ui.headquarters()


func begin(count: int, options: Dictionary = {}):
	var epoch = rules.s.round + 1
	settings = options.duplicate(true)
	slot = options.get("slot", 1)
	controls.count = 1 if link.active else count
	rules = Rules.new(
		count,
		options.get("mode", "quick"),
		options.get("family", 0),
		options.get("layout", 0),
		options.get("theme", 0),
		options.get("seed", 1),
		options.get("variant", "standard"),
		options.get("days", 12),
		options.get("chapter", 1)
	)
	if (
		not resume.is_empty()
		and owner()
		and options.get("mode") == "career"
		and resume.players == count
	):
		rules.restore_snapshot(resume)
	elif rules.s.mode == "career" and owner() and rules.s.get("variant", "standard") in ["standard", "endless"]:
		# Permanent rewards apply to new branches only, never to reloads.
		if store.profile.best >= 3:
			rules.s.plates += 1
			rules.kitchen.add_stock(rules.s,1)
		if store.profile.best >= 6:
			rules.s.money += 10
		if store.profile.wins > 0:
			rules.s.rep += 1
	recorded = ""
	clean_time.clear()
	rules.s.round = epoch if playing else 0
	room.reset(rules.s, false)
	if rules.s.has("positions"):
		for i in count:
			room.chefs[i].position = rules.s.positions[i]
		rules.s.erase("positions")
	resume = {}
	goal = []
	for player in motion_players.values(): player.reset(rules.s.round)
	hold_targets.clear()
	guest_use_pending = false
	controls.reset_context(false,controls.touch)
	playing = true
	last_screen = ""
	dirty = true
	screen()


func screen():
	var s = rules.s
	var key = str(s.phase, s.paused, s.day, s.round)
	if key == last_screen:
		return
	last_screen = key
	if owner():
		for player in motion_players.values():
			if player.round_id != s.round: player.reset(s.round)
	dirty = true
	hold_targets.clear()
	guest_use_pending = false
	controls.reset_context(s.paused or s.phase not in ["prep","open"],controls.touch)
	aim_throw.clear()
	clean_time.clear()
	rules.workers.fill(-1)
	if not s.paused and s.phase == "prep":
		save_prep()
	if s.phase in ["won", "lost", "summary"] and recorded != key:
		recorded = key
		store.finish(s)
	if s.phase not in ["prep", "open"]:
		ui.overlay(s, owner())
		if s.phase == "won":
			sound("win")
	else:
		var mode = ["单人", "同屏双人", "同屏三人", "同屏四人"][s.players - 1]
		if link.active:
			mode = ("公网" if link.online else "局域网") + (" · P%d" % (link.local_slot + 1))
		_configure_view(s.players)
		if not s.paused or not is_instance_valid(ui.gameplay):
			ui.hud(s, owner(), mode, int(link.local_slot) if link.active else -1)
			_refresh_touch()
		if s.paused: ui.menu(audio, link.active, owner(), false, room.view_camera, _change_view)
		sound("ready")


func _configure_view(count: int) -> void:
	var cfg := ConfigFile.new()
	SaveIO.load_config(cfg, preload("res://ui/preferences.gd").FILE)
	var actor := int(link.local_slot) if link.active else (0 if count == 1 else -1)
	room.view_camera.set_view(actor, float(cfg.get_value("game", "zoom" if link.active else "zoom_local", 1.0 if link.active else 3.0)) if actor >= 0 else 3.0)


func _change_view(value: float) -> void:
	if room.view_camera.actor < 0: return
	room.view_camera.set_view(room.view_camera.actor, value)
	if is_instance_valid(view_owner): view_owner._set_local_zoom(value)
	else:
		var cfg := ConfigFile.new()
		var file := preload("res://ui/preferences.gd").FILE
		SaveIO.load_config(cfg, file)
		cfg.set_value("game", "zoom" if link.active else "zoom_local", value)
		SaveIO.save_config(cfg, file)


func refresh_screen():
	last_screen = ""
	screen()


func command(cmd: String, arg := ""):
	sound("button")
	match cmd:
		"quick":
			launch(ui.players, {"mode":"quick","chapter":ui.tutorial_chapter})
		"touch":
			input_action(0,arg)
		"campaign", "practice":
			resume = {}
			launch(ui.players, ui.options("practice" if cmd == "practice" else "career"))
		"load":
			resume = store.read("slot_" + arg)
			if resume.is_empty():
				ui.notify("存档不可用")
				return
			ui.slot = int(arg)
			ui.players = resume.players
			ui.family = resume.family
			ui.layout_index = resume.layout
			ui.theme_index = resume.theme
			ui.seed_value = resume.seed
			ui.run_variant = 1 if resume.get("variant", "standard") == "timed" and resume.limit == 20 else (0 if resume.get("variant", "standard") == "timed" else (2 if resume.get("variant", "standard") == "endless" else 3))
			var opts: Dictionary = ui.options()
			opts.variant = resume.get("variant", "standard")
			opts.days = resume.limit
			launch(resume.players, opts)
		"endless":
			if owner() and rules.s.phase == "won" and rules.s.mode == "career" and rules.s.get("variant", "standard") == "standard":
				rules.s.endless = true
				rules.s.variant = "endless"
				rules.s.phase = "summary"
				command("advance")
		"choose":
			if owner() and rules.choose(arg, room.occupied_by_chefs(rules.s)):
				command("advance")
			else:
				ui.notify("条件不足，请选择其他项目")
		"guide":
			ui.guide(rules.s)
		"shop":
			ui.market(rules.s)
		"back":
			refresh_screen()
		"sell", "filter", "upgrade", "discount", "copy", "theme", "hold", "refresh":
			local_action(0, cmd, arg)
			if ui.page == "market" and owner():
				ui.market(rules.s)
		"solo":
			begin(1)
		"duo":
			begin(2)
		"leave":
			if embedded:
				leave_restaurant()
			else:
				home()
		"restart":
			if owner():
				begin(rules.s.players, settings)
		"menu":
			if not playing or rules.s.phase not in ["prep", "open"]: return
			if link.active:
				if ui.page == "personal": command("close_menu")
				else:
					controls.reset_context(true, controls.touch)
					aim_throw.clear()
					ui.menu(audio, true, owner(), true, room.view_camera, _change_view)
			else: command("pause")
		"close_menu":
			if rules.s.paused: ui.menu(audio, link.active, owner(), false, room.view_camera, _change_view)
			else:
				ui.close_menu()
				controls.reset_context(false, controls.touch)
		"pause":
			if owner() and rules.s.phase in ["open", "prep"]:
				rules.s.paused = not rules.s.paused
				screen()
		"undo_layout", "redo_layout":
			if owner():
				var msg = rules.restore_edit(cmd=="redo_layout",room.occupied_by_chefs(rules.s))
				if rules.s.revision != room.revision: room.rebuild(rules.s)
				dirty=true
				save_prep()
				ui.notify(msg)
		"advance":
			if owner():
				var msg = rules.advance(room.player_cells(rules.s))
				screen()
				ui.notify(msg)
		"buy":
			local_action(0, cmd, arg)
			if ui.page == "market" and owner():
				ui.market(rules.s)


func _unhandled_key_input(event: InputEvent):
	if event is InputEventKey and not event.echo:
		if not event.pressed:
			var released = controls.action(event)
			if released[1] == "throw_food": input_action(released[0],released[1])
			return
		if ui.page == "bindings":
			ui.rebind(event.keycode)
			return
		handle_input(event)


func _unhandled_input(event):
	if event is InputEventJoypadButton:
		handle_input(event)


func handle_input(event):
	if not playing:
		if embedded and event is InputEventKey and event.keycode == KEY_ESCAPE:
			leave_restaurant()
		return
	var key = event.keycode if event is InputEventKey else 0
	if ui.page in ["market", "guide"]:
		if key in [KEY_ESCAPE, KEY_TAB]:
			refresh_screen()
		return
	if key == KEY_ESCAPE:
		command("menu")
		return
	if ui.page in ["personal", "room_menu"]:return
	if key == KEY_TAB and rules.s.phase in ["open", "prep"] and not rules.s.paused:
		ui.guide(rules.s)
		return
	var input = controls.action(event)
	var p = input[0]
	var action = input[1]
	if (
		(key == KEY_ENTER or action == "advance")
		and owner()
		and rules.s.phase in ["prep", "summary"]
	):
		command("advance")
		return
	if rules.s.paused or rules.s.phase not in ["open", "prep"]:
		return
	input_action(p,action)


# The same press buffer as cooperative and arena modes. Restaurant adapts only
# the target and local player index; transport still carries the existing use.
func input_action(p:int, action:String) -> void:
	if action=="cancel_throw":
		aim_throw.erase(p)
		return
	if not playing or rules.s.paused or rules.s.phase not in ["open","prep"] or ui.page!="hud":
		aim_throw.erase(p)
		return
	if action == "use":
		consume_interaction(p,true,0.0)
	elif action=="aim_throw":
		var seat:int=p if owner() else link.local_slot
		if rules.s.phase=="prep" and rules.s.moving[seat]>=0: local_action(p,"rotate")
		elif flight.can_throw(seat): aim_throw[p]=true
	elif action=="throw_food":
		if aim_throw.has(p):
			aim_throw.erase(p)
			local_action(p,"throw_food")
	elif action in ["dash","rotate"]:
		local_action(p,action)


func consume_interaction(p:int, pressed:bool, delta:float) -> void:
	var actor_id:int= p if owner() else link.local_slot
	var s:Dictionary=rules.s
	if actor_id<0 or actor_id>=s.players or actor_id in s.offline:return
	var target:Dictionary=room.aim(actor_id,s)
	var actor=room.chefs[actor_id]
	var available:bool=flight.nearby(actor_id)>0 or target.id>=0 or (s.phase=="prep" and s.moving[actor_id]>=0) or (s.phase=="open" and Map.grid(actor.position) in s.spills)
	if controls.consume_buffered_use(p,pressed,available,delta,actor.dash_left):
		local_action(p,"use")


func local_action(p: int, cmd: String, arg := ""):
	if owner():
		act(p, cmd, arg)
	else:
		var target = room.aim(link.local_slot, rules.s)
		if cmd == "use":
			guest_use_pending = true
			var seat: int = link.local_slot
			var floor: Variant = floor_target(seat)
			Hold.press(hold_targets,seat,floor if floor != null else target.id,floor != null or station_work(seat,target.id))
			if floor != null:
				arg = "spill:%d,%d" % [floor.x,floor.y]
				target.id = -1
		link.request(cmd, arg, rules.s.round, target.id, rules.s.revision)


func remote_action(cmd, arg, epoch, id, revision):
	if not playing or epoch != rules.s.round:
		return
	if cmd in ["use","release_use"]:
		hold_targets.erase(link.sender_slot)
		clean_time.erase(link.sender_slot)
	if cmd == "release_use" or revision != rules.s.revision:
		return
	# A nearby explicitly selected station remains valid during small
	# prediction differences. Never re-target it to the host's neighbour.
	if cmd == "use" and arg.begins_with("spill:"):
		var cell: Variant = floor_target(link.sender_slot)
		if cell != null and arg == "spill:%d,%d" % [cell.x,cell.y]:
			act(link.sender_slot,cmd,arg)
		else:
			link.reply("请靠近目标后重试")
		return
	if cmd == "use" and rules.s.phase == "open" and flight.nearby(link.sender_slot)>0:
		act(link.sender_slot,cmd,arg)
		return
	if cmd == "use" and rules.s.phase == "open" and id >= 0:
		if room.can_reach(link.sender_slot,id,rules.s):
			act(link.sender_slot,cmd,arg,id)
		else:
			link.reply("请靠近目标后重试")
		return
	if cmd == "use" and rules.s.phase == "open":
		link.reply("请靠近目标后重试")
		return
	if (
		cmd in ["use", "rotate", "upgrade", "sell", "filter", "copy"]
		and room.aim(link.sender_slot, rules.s).id != id
	):
		link.reply("请靠近目标后重试")
		return
	act(link.sender_slot, cmd, arg)


func act(p, cmd, arg, requested_id := -1):
	var s = rules.s
	flight.refresh(s,rules.workers,rules.kitchen)
	if p < 0 or p >= s.players or p in s.offline:
		return
	if s.paused or s.phase not in ["open", "prep"]:
		return
	var actor = room.chefs[p]
	var target = room.aim(p, s)
	if requested_id >= 0:
		target.id = requested_id
		target.cell = s.stations[requested_id].cell
	var msg = ""
	if cmd == "throw_food":
		if s.phase=="open" and flight.launch(p,Vector2.ZERO):
			hold_targets.erase(p)
			dirty=true
		_refresh_touch()
		return
	if cmd == "dash":
		if actor.cooldown <= 0:
			actor.dash(actor.facing)
			hold_targets.erase(p)
			msg = "冲刺"
	elif cmd == "buy":
		msg = rules.buy(arg, room.occupied_by_chefs(s))
	elif cmd not in ["use", "rotate"]:
		msg = Rules.Economy.manage(s, cmd, arg, target.id, room.occupied_by_chefs(s))
	elif s.phase == "prep":
		if cmd == "rotate" and s.moving[p] < 0: return
		var cells = room.occupied_by_chefs(s)
		msg = rules.arrange(p, target.id, target.cell, cmd == "rotate", cells)
		if msg in ["已放置","已旋转"] and not room.service_route_clear(s):
			msg="已旋转 · 通道受阻" if cmd=="rotate" else "已放置 · 通道受阻"
	elif cmd == "use":
		hold_targets.erase(p)
		clean_time.erase(p)
		if actor.dash_left > 0: return
		if flight.pick(p,flight.nearby(p)):
			dirty=true
			_refresh_touch()
			return
		var spill: Variant = floor_target(p) if requested_id < 0 else null
		if spill != null:
			Hold.press(hold_targets,p,spill,true)
			return
		# Hold uses the same canonical action as the cooperative interaction button.
		if not rules.kitchen.live_work(s,target.id,p):
			msg = rules.use(p, target.id)
		Hold.press(hold_targets,p,target.id,station_work(p,target.id))
		actor.reach()
		if msg == "上菜":
			actor.gesture(&"serve")
	if s.revision != room.revision:
		room.rebuild(s)
	dirty = true
	if s.phase == "prep" and msg != "" and cmd != "dash":
		save_prep()
	if link.active and p > 0:
		link.reply(msg)
	else:
		feedback(msg)
	_refresh_touch()


func feedback(msg):
	if msg == "":
		return
	ui.notify(msg)
	sound({"拿取": "pickup", "上菜": "serve", "已点餐": "service_bell", "冲刺": "dash"}.get(msg, "place"))


func floor_target(p: int) -> Variant:
	var cell = Map.grid(room.chefs[p].position)
	return cell if rules.s.phase == "open" and rules.s.hands[p] == "" and cell in rules.s.spills else null


func station_work(p: int, id: int, aimed: bool = true) -> bool:
	var s: Dictionary = rules.s
	if s.phase != "open" or s.hands[p] != "" or id < 0 or id >= s.stations.size(): return false
	var reachable: bool = room.can_reach(p,id,s) if aimed else Target.reachable(room._target_diff(room.chefs[p].position,s.stations[id]),Target.DINING_AUTH_REACH,Vector3.ZERO,-2.0,false)
	return reachable and rules.kitchen.live_work(s,id,p)


func valid_hold(p: int, target: Variant) -> bool:
	if target is Vector2i:
		return floor_target(p) == target
	return station_work(p,target,false)


func move_chef(p: int, dir: Vector2, dt: float):
	var chef = room.chefs[p]
	var floor_dirty = Map.grid(chef.position) in rules.s.spills
	chef.drive(Vector3(dir.x, 0, dir.y) * (.6 if floor_dirty else 1.0), dt, true)


func drive(p: int, dir: Vector2, work: bool, dt: float):
	move_chef(p,dir,dt)
	work_step(p,work,dt)


func work_step(p: int, work: bool, dt: float):
	var chef = room.chefs[p]
	var target: Variant = Hold.retain(hold_targets,p,work and chef.dash_left <= 0,func(id):return valid_hold(p,id))
	rules.workers[p] = -1
	Hold.animate(chef,-1.0)
	if target is Vector2i:
		var progress: float = minf(1.5,clean_time.get(p,{}).get("time",0.0)+dt)
		clean_time[p] = {"cell":target,"time":progress}
		Hold.animate(chef,progress,true)
		if progress >= 1.5 and owner():
			rules.s.spills.erase(target)
			hold_targets.erase(p)
			clean_time.erase(p)
			dirty = true
		return
	clean_time.erase(p)
	if target != null:
		rules.workers[p] = target
		var station = rules.s.stations[target]
		Hold.animate(chef,station.time,station.kind in ["sink","rinse","cleaner"])


# Movement has its own shared PlayerMotion sync. Only mode-specific work
# presentation remains on the business frame.
func motion() -> Array:
	var poses = []
	for actor in room.chefs.slice(0,rules.s.players):
		poses.append([actor.work_time,actor.washing])
	return poses


func apply_frame(packet: Array):
	if not playing: return
	var s = packet[1]
	var reset = s.round != rules.s.round or goal.is_empty()
	var updated = s.money != rules.s.money or s.offers != rules.s.offers or s.hold != rules.s.hold
	rules.restore_network(s)
	s=rules.s
	goal = packet[2]
	if reset:
		# Layout changes do not reset the shared movement history or peer pose.
		var positions := []
		for i in s.players: positions.append(room.chefs[i].position)
		room.reset(s,false)
		for i in s.players: room.chefs[i].position = positions[i]
	flight.refresh(s,rules.workers,rules.kitchen)
	flight.flight.replica=true
	var loose=s.get("flight",PackedInt32Array())
	if loose is PackedInt32Array: flight.apply_packet(loose)
	screen()
	if updated and ui.page == "market": ui.market(s)


func guest_step(dt: float, allow_local_input: bool):
	var work = controls.work(0) if allow_local_input else false
	if guest_use_pending and not work:
		guest_use_pending = false
		link.request("release_use","",rules.s.round,-1,rules.s.revision)
	work_step(link.local_slot,work,dt)
	if goal.size() == rules.s.players:
		for i in rules.s.players:
			if i == link.local_slot or i in rules.s.offline: continue
			Hold.animate(room.chefs[i],goal[i][0],goal[i][1])


func context(p: int) -> Dictionary:
	var s = rules.s
	var id = room.display_aim(p, s).id
	var hand: String = s.hands[p]
	var held := tr("空手") if hand.is_empty() else tr(Menu.ITEMS[hand][0])
	var hint := tr("面向工作台") if id < 0 else ""
	var key := hand
	if id >= 0:
		var station = s.stations[id]
		var name_text := tr("外带窗口" if station.get("pickup", false) else Menu.MACHINES[station.kind][0])
		var current: String = room.stations[id].hint
		hint = name_text
		if not current.is_empty() and current != name_text:
			hint += " · " + current
		if s.phase == "prep":
			hint += " · " + tr("移动家具")
			if s.mode != "quick" and Menu.SHOP.has(station.kind) and station.item == "" and not station.get("pickup",false) and s.stations.any(func(m):return m.kind=="research"):
				hint += " · " + (("Copy $%d" if ui.english() else "复制 $%d") % Rules.Economy.copy_price(s,station))
		elif station.get("fire",false):
			hint = name_text + " · " + tr("长按交互键灭火") + " %d%%" % int(100*clampf(station.time/Rules.Cooking.FIRE_WORK_TIME,0.0,1.0))
		else:
			var instruction: String = rules.kitchen.hint(s,id,p)
			if not instruction.is_empty():
				hint += " · " + tr(instruction)
		if s.phase=="open" and station.kind=="cleaner":
			hint=name_text+" · "+tr(Rules.Cooking.cleaner_status(s,station))
			if station.time>0.0 and not s.spills.is_empty():
				hint+=" %d%%"%int(100*clampf(station.time/Rules.Cooking.CLEAN_TIME,0,1))
		if s.phase=="open" and hand.is_empty() and station.kind=="split" and not station.get("fire",false):
			var split_status:=room.split_feedback(id,s)
			hint=tr({"wait":"等待货物 · 黄口优先","blocked":"出口受阻 · 清空下游","ready":"黄色优先口就绪","fallback":"黄口受阻 · 走蓝口"}[split_status])
		if hand.is_empty() and station.kind in Menu.sources:
			key = station.kind
	if s.phase == "prep" and s.moving[p]>=0:
		var target:Dictionary=room.aim(p,s)
		var status:int=room.placement_state(p,s,target.cell)
		held=tr("移动家具")
		hint=tr(["此处无法摆放","通道受阻 · 营业前调整","可摆放 · 通道畅通"][status])
		key=""
	if s.phase == "open" and hand.is_empty() and Map.grid(room.chefs[p].position) in s.spills:
		hint = tr("地面污渍 · 长按交互键清理")
		var progress: Dictionary = clean_time.get(p,{})
		if progress.get("cell") == Map.grid(room.chefs[p].position):
			hint += " %d%%" % int(100*progress.time/1.5)
	var item: int = Menu.item_id(key)
	var texture: Texture2D = preload("res://ui/ingredient_icons.gd").for_item(item)
	return {"held":held,"hint":hint,"icon":texture,"preview":hand.is_empty(),"player":p+1,"route_blocked":s.phase=="prep" and not room.service_route_clear(s)}


func touch_context(p: int) -> Array:
	var s = rules.s
	var id: int = room.display_aim(p,s).id
	var hand: String = s.hands[p]
	if s.phase == "prep":
		if s.moving[p] >= 0:
			return ["Place",room.placement_state(p,s,room.aim(p,s).cell)>0,true]
		return ["Take",id>=0 and not s.moving.has(id) and not s.stations[id].get("pickup",false) and s.stations[id].kind not in ["wall","window"],false]
	if s.phase != "open" or s.paused: return ["Use",false,false]
	if hand.is_empty() and Map.grid(room.chefs[p].position) in s.spills: return ["清理",true,false]
	if flight.nearby(p)>0: return ["Take",true,false]
	if id < 0: return ["Use",false,false]
	var m:Dictionary=s.stations[id]
	if m.get("fire",false): return ["清理",hand.is_empty(),false]
	if m.kind=="table" or m.get("pickup",false):
		if m.item=="dirty" and hand.is_empty():return ["Take",true,false]
		if m.guest<0:return ["Use",false,false]
		var g:Dictionary=s.guests[m.guest]
		if g.state=="order":
			return ["点餐",not rules.customers.party(s,g).any(func(member):return member.state=="enter"),false]
		return ["Serve",g.state=="wait" and g.dish==hand,false]
	var runtime = rules.kitchen
	if runtime.bind(s,id) == null: return ["Use",false,false]
	var core = runtime.state
	var label = preload("res://ui/touch_pad.gd").station_verb(core,p+1,Rules.Cooking.station_id(id))
	var legal = runtime.live_work(s,id,p) or runtime.live_can_use(s,id,p)
	return [label,legal,false]


func _refresh_touch() -> void:
	flight.refresh(rules.s,rules.workers,rules.kitchen)
	if is_instance_valid(controls.touch):
		var p:int = 0 if owner() else link.local_slot
		var action = touch_context(p)
		controls.touch.update_context(action[0],action[1],action[2],flight.can_throw(p))


func contexts() -> Array:
	var result := []
	var s = rules.s
	if link.active:
		result.append(context(int(link.local_slot)))
	else:
		for p in s.players:
			result.append(context(p))
	return result


func _physics_process(dt):
	if not playing:
		return
	frame += 1
	var s = rules.s
	flight.refresh(s,rules.workers,rules.kitchen)
	if not s.paused and s.phase in ["open", "prep"]:
		# Market/recipe panels are local overlays, not a room pause.
		# Neutralize polled keyboard/gamepad input and stale queued use,
		# while leaving the host clock and other peers running normally.
		var allow_local_input: bool = ui.page == "hud"
		if controls.blocked == allow_local_input: controls.reset_context(not allow_local_input,controls.touch)
		if not allow_local_input:
			aim_throw.clear()
		if owner():
			for i in s.players:
				if i in s.offline:
					continue
				if link.active:
					work_step(i,hold_targets.has(i) if i > 0 else (allow_local_input and controls.work(0)),dt)
				else:
					drive(i, controls.direction(i) if allow_local_input else Vector2.ZERO, controls.work(i) if allow_local_input else false, dt)
		else:
			guest_step(dt, allow_local_input)
		for p in controls.buffer.keys():
			consume_interaction(p,false,dt)
		if owner():
			if s.phase=="open": flight.step(dt)
			rules.tick(dt)
			screen()
	flight.refresh(s,rules.workers,rules.kitchen)
	for i in s.players: flight.aim(i,aim_throw.has(i if owner() else 0) and (owner() or i==link.local_slot),Vector2.ZERO)
	if owner():
		if s.phase=="open": s.flight=flight.encode()
		else: s.erase("flight")
	flight.flight.render()
	if link.playing and link.host and (dirty or frame % 3 == 0):
		link.publish(s, motion(), dirty,rules.kitchen)
		dirty = false
	room.draw(s, dt if not s.paused else 0.0)
	ui.update(s, contexts() if ui.page in ["hud", "personal", "room_menu"] else [])
	if is_instance_valid(controls.touch):
		var local_chef = room.chefs[0 if owner() else link.local_slot]
		controls.touch.set_dash_cooldown(local_chef.cooldown / local_chef.COOLDOWN)
		_refresh_touch()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		aim_throw.clear()


func _exit_tree():
	if embedded and playing:
		save_prep()
