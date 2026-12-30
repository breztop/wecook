extends Node
const Tutorial := preload("res://modes/restaurant/data/tutorial_course.gd")
const Rules = preload("res://modes/restaurant/rules/restaurant.gd")
const Menu = preload("res://modes/restaurant/data/menu.gd")
const Map = preload("res://modes/restaurant/levels/corner.gd")
const Net = preload("res://modes/restaurant/network/network_session.gd")
var room = preload("res://modes/restaurant/world/dining_room.gd").new()
var ui = preload("res://modes/restaurant/ui/interface.gd").new()
var link = Net.new()
var rules = Rules.new()
var playing = false
var remote = {}
var controls = preload("res://modes/restaurant/game/local_input.gd").new()
var store = preload("res://modes/restaurant/game/store.gd").new()
var slot = 1
var settings = {}
var choice = {}
var resume = {}
var clean_time = {}
var recorded = ""
var ambiance = AudioStreamPlayer.new()
var cooking_sound = AudioStreamPlayer.new()
var last_screen = ""
var frame = 0
var goal = []
var correction = Vector3.ZERO
var history = {}
var guest_idle_since := -1
var wash_lock = [-1, -1]
var work_target := {}
var effects = AudioStreamPlayer.new()
var dirty = false
var pending_use = [0, 0]
var _view_scope := ""
var _view_save := Timer.new()


signal returned
var embedded := false
var session
var party:
	get:
		return session if session and session.active else null
var stop := 0


func _ready():
	ui.embedded = embedded
	if embedded:
		effects.bus = &"Kitchen"
		cooking_sound.bus = &"Kitchen"
		ambiance.bus = &"Environment"
	add_child(room)
	add_child(link)
	add_child(ui)
	add_child(effects)
	add_child(ambiance)
	add_child(cooking_sound)
	ambiance.stream = preload("res://assets/audio/market.ogg")
	ambiance.volume_db = -26
	ambiance.finished.connect(ambient)
	ambient()
	ui.store = store
	ui.controls = controls
	controls.keys = ui.settings.get_value("controls", "keys", controls.keys)
	ui.command.connect(command)
	ui.view_changed.connect(_change_view)
	_view_save.one_shot = true
	_view_save.wait_time = .35
	_view_save.timeout.connect(func(): ui.settings.save("user://restaurant/settings.cfg"))
	add_child(_view_save)
	link.departed.connect(departed)
	link.loaded.connect(prepare_network)
	link.started.connect(start_network)
	link.failed.connect(disconnected)
	link.controls.connect(remote_input)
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


func update_audio(s):
	if DisplayServer.get_name() == "headless" or s.paused or s.phase != "open":
		return
	if not cooking_sound.playing and frame % 30 == 0:
		var cue = "alarm" if s.stations.any(func(m):return m.get("fire",false)) else ""
		for i in s.stations.size():
			if cue == "alarm": break
			var m = s.stations[i]
			if i in rules.workers and m.kind == "board":
				cue = "chop"
				break
			if m.kind in Rules.Cooking.HEAT and m.item != "" and frame % 120 == 0:
				cue = "sizzle"
			elif m.kind in Menu.Book.AUTO and m.item != "" and cue == "" and frame % 90 == 0:
				cue = "conveyor"
		if cue != "":
			cooking_sound.volume_db = -10
			cooking_sound.stream = load("res://assets/audio/" + cue + ".wav")
			cooking_sound.play()


func sound(id: String):
	if DisplayServer.get_name() == "headless":
		return
	effects.stream = load("res://assets/audio/" + id + ".wav")
	effects.play()


func departed(i):
	var s = rules.s
	if i < 0 or i >= s.players or i in s.offline:
		return
	s.offline.append(i)
	s.moving[i] = -1
	rules.workers[i] = -1
	if Menu.item_id(s.hands[i]) in Menu.State.PLATE_MASK or s.hands[i] == "dirty":
		s.stock += maxi(1,s.hand_units[i]) if s.hands[i] == "dirty" else 1
	s.hands[i] = ""
	s.hand_units[i] = 0
	s.hand_heat[i] = 0.0
	remote.erase(i)
	work_target.erase(i)
	clean_time.erase(i)
	wash_lock[i] = -1
	pending_use[i] = 0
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
		rules.s = resume
		rules.resize_slots()
	elif rules.s.mode == "career" and owner() and rules.s.get("variant", "standard") in ["standard", "endless"]:
		# Permanent rewards apply to new branches only, never to reloads.
		if store.profile.best >= 3:
			rules.s.plates += 1
			rules.s.stock += 1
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
	history.clear()
	guest_idle_since = -1
	correction = Vector3.ZERO
	goal = []
	remote.clear()
	wash_lock.resize(count)
	wash_lock.fill(-1)
	work_target.clear()
	pending_use.resize(count)
	pending_use.fill(0)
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
	dirty = true
	wash_lock.fill(-1)
	work_target.clear()
	clean_time.clear()
	rules.workers.fill(-1)
	if not s.paused and s.phase == "prep":
		save_prep()
	if s.phase in ["won", "lost", "summary"] and recorded != key:
		recorded = key
		store.finish(s)
	if s.paused or s.phase not in ["prep", "open"]:
		ui.overlay(s, owner())
		if s.phase == "won":
			sound("win")
	else:
		var mode = ["单人", "同屏双人", "同屏三人", "同屏四人"][s.players - 1]
		if link.active:
			mode = ("公网" if link.online else "局域网") + (" · P%d" % (link.local_slot + 1))
		_configure_view(s.players)
		ui.hud(s, owner(), mode, int(link.local_slot) if link.active else -1)
		sound("ready")


func _configure_view(count: int) -> void:
	var scope := "online" if link.active else ("solo" if count == 1 else "shared")
	if scope != _view_scope:
		_view_scope = scope
		var cfg := ConfigFile.new()
		cfg.load(preload("res://ui/preferences.gd").FILE)
		var fallback := float(cfg.get_value("game", "zoom" if scope == "online" else "zoom_local", 1.0 if scope == "online" else 3.0))
		ui.view_value = clampf(ui.settings.get_value("view", scope, fallback), 0.0, 3.0)
	ui.individual_view = scope != "shared"
	var actor: int = int(link.local_slot) if link.active else (0 if count == 1 else -1)
	room.view_camera.set_view(actor, ui.view_value if ui.individual_view else 3.0)


func _change_view(value: float) -> void:
	if not ui.individual_view:
		return
	room.view_camera.set_view(room.view_camera.actor, value)
	ui.settings.set_value("view", _view_scope, value)
	_view_save.start()


func refresh_screen():
	last_screen = ""
	screen()


func command(cmd: String, arg := ""):
	sound("button")
	match cmd:
		"quick":
			launch(ui.players, {"mode":"quick","chapter":ui.tutorial_chapter})
		"touch":
			local_action(0, arg)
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
		"pause":
			if owner() and rules.s.phase in ["open", "prep"]:
				rules.s.paused = not rules.s.paused
				screen()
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
	if event is InputEventKey and event.pressed and not event.echo:
		if ui.page == "bindings":
			ui.rebind(event.keycode)
			return
		handle_input(event)


func _unhandled_input(event):
	if event is InputEventJoypadButton and event.pressed:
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
		command("pause" if owner() else "leave")
		return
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
	if action in ["dash", "use", "rotate"]:
		if action == "use" and room.chefs[p if owner() else link.local_slot].dash_left > 0:
			pending_use[p] = Time.get_ticks_msec() + 250
		else:
			local_action(p, action)


func local_action(p: int, cmd: String, arg := ""):
	if owner():
		act(p, cmd, arg)
	else:
		var target = room.aim(link.local_slot, rules.s)
		link.request(cmd, arg, rules.s.round, target.id, rules.s.revision)


func remote_input(direction, work):
	remote[link.sender_slot] = [Time.get_ticks_msec(), direction, work]


func remote_action(cmd, arg, epoch, id, revision):
	if not playing or epoch != rules.s.round or revision != rules.s.revision:
		return
	# A nearby explicitly selected station remains valid during small
	# prediction differences. Never re-target it to the host's neighbour.
	if cmd == "use" and rules.s.phase == "open" and id >= 0:
		if room.can_reach(link.sender_slot,id,rules.s):
			act(link.sender_slot,cmd,arg,id)
		else:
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
	if cmd == "dash":
		if actor.cooldown <= 0:
			actor.dash(actor.facing)
			msg = "冲刺"
	elif cmd == "buy":
		msg = rules.buy(arg, room.occupied_by_chefs(s))
	elif cmd not in ["use", "rotate"]:
		msg = Rules.Economy.manage(s, cmd, arg, target.id, room.occupied_by_chefs(s))
	elif s.phase == "prep":
		var cells = room.occupied_by_chefs(s)
		msg = rules.arrange(p, target.id, target.cell, cmd == "rotate", cells)
		if msg in ["已放置","已旋转"] and not room.service_route_clear(s):
			msg="已旋转 · 通道受阻" if cmd=="rotate" else "已放置 · 通道受阻"
	elif cmd == "use":
		msg = rules.use(p, target.id)
		work_target.erase(p)
		if target.id >= 0 and s.hands[p] == "" and Rules.Cooking.work(s,s.stations[target.id]):
			work_target[p] = target.id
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


func feedback(msg):
	if msg == "":
		return
	ui.notify(msg)
	sound({"拿取": "pickup", "上菜": "serve", "已点餐": "service_bell", "冲刺": "dash"}.get(msg, "place"))


func drive(p: int, dir: Vector2, work: bool, dt: float):
	var chef = room.chefs[p]
	var cell = Map.grid(chef.position)
	var floor_dirty = cell in rules.s.spills
	chef.drive(Vector3(dir.x, 0, dir.y) * (.6 if floor_dirty else 1.0), dt, true)
	# A spill is its own work target. Never accumulate progress across
	# different cells, or clean a station at the same time.
	cell = Map.grid(chef.position)
	if work and rules.s.phase == "open" and rules.s.hands[p] == "" and cell in rules.s.spills:
		var previous: Dictionary = clean_time.get(p,{})
		var progress: float = previous.get("time",0.0) if previous.get("cell") == cell else 0.0
		progress = minf(1.5,progress+dt)
		clean_time[p] = {"cell":cell,"time":progress}
		wash_lock[p] = -2
		rules.workers[p] = -1
		chef.washing = true
		chef.work_time = progress
		if progress >= 1.5 and owner():
			rules.s.spills.erase(cell)
			clean_time.erase(p)
			dirty = true
		return
	clean_time.erase(p)
	var id: int = room.aim(p, rules.s).id if work else -1
	var washing := false
	var preferred: int = work_target.get(p,-1)
	if preferred >= 0 and not room.can_reach(p,preferred,rules.s):
		work_target.erase(p)
		preferred = -1
	if not work:
		wash_lock[p] = -1
	elif wash_lock[p] != -2:
		# Once a hold begins, keep its exact target until release or leaving
		# reach. On a remote player, use the last explicitly placed item if
		# it remains a valid work target despite small pose disagreement.
		if wash_lock[p] >= 0:
			id = wash_lock[p]
		elif link.active and link.host and p > 0 and preferred >= 0 and Rules.Cooking.work(rules.s,rules.s.stations[preferred]):
			id = preferred
		if room.can_reach(p,id,rules.s) and rules.s.hands[p] == "" and Rules.Cooking.work(rules.s,rules.s.stations[id]):
			wash_lock[p] = id
			washing = true
		elif wash_lock[p] >= 0:
			wash_lock[p] = -2
	rules.workers[p] = id if washing else -1
	chef.washing = washing
	chef.work_time = rules.s.stations[id].time if washing else -1.0


func motion() -> Array:
	var poses = []
	for actor in room.chefs.slice(0, rules.s.players):
		poses.append(
			[actor.position, actor.facing, actor.cooldown, actor.dash_left, actor.work_time]
		)
	return poses


func apply_frame(packet: Array):
	if not playing:
		return
	var s = packet[1]
	var reset = s.round != rules.s.round or goal.is_empty()
	var updated = s.money != rules.s.money or s.offers != rules.s.offers or s.hold != rules.s.hold
	rules.s = s
	goal = packet[2]
	if reset:
		room.reset(s, false)
		history.clear()
		guest_idle_since = -1
		correction = Vector3.ZERO
		for i in s.players:
			room.chefs[i].position = goal[i][0]
			room.chefs[i].face(goal[i][1])
	var local = room.chefs[link.local_slot]
	var authoritative: Array = goal[link.local_slot]
	# Once the host acknowledges a neutral movement input, reconcile the
	# stopped cook against its present position, not another delayed
	# prediction. Repeated idle snapshots must converge, not oscillate.
	if guest_idle_since >= 0 and packet[3] >= guest_idle_since and local.dash_left <= 0 and authoritative[3] <= 0:
		correction = authoritative[0] - local.position
		local.face(authoritative[1])
	elif history.has(packet[3]):
		correction = authoritative[0] - history[packet[3]]
	for seq in history.keys():
		if seq <= packet[3]:
			history.erase(seq)
	if authoritative[0].distance_to(local.position) > 1.8:
		local.position = authoritative[0]
		correction = Vector3.ZERO
		history.clear()
	screen()
	if updated and ui.page == "market":
		ui.market(s)


func guest_step(dt: float, allow_local_input: bool):
	var dir = controls.direction(0) if allow_local_input else Vector2.ZERO
	var work = controls.work(0) if allow_local_input else false
	if not dir.is_zero_approx():
		guest_idle_since = -1
	if frame % 2 == 0:
		link.send_input(dir, work)
		if dir.is_zero_approx() and guest_idle_since < 0:
			guest_idle_since = link.sequence
		history[link.sequence] = room.chefs[link.local_slot].position
		history.erase(link.sequence - 90)
	var actor = room.chefs[link.local_slot]
	var step = correction * .28
	var before: Vector3 = actor.position
	actor.move_and_collide(step)
	var applied: Vector3 = actor.position - before
	correction -= step
	# Pending predictions are in the corrected coordinate frame as well.
	# Otherwise the next ACK measures a correction we already applied.
	if not applied.is_zero_approx():
		for seq in history:
			history[seq] += applied
	drive(link.local_slot, dir, work, dt)
	if goal.size() == rules.s.players:
		for i in rules.s.players:
			if i == link.local_slot or i in rules.s.offline:
				continue
			var other = room.chefs[i]
			other.position = other.position.lerp(goal[i][0], minf(dt * 22, 1))
			other.face(goal[i][1])
			other.cooldown = goal[i][2]
			other.dash_left = goal[i][3]
			other.work_time = goal[i][4]
			other.washing = other.work_time >= 0
		actor.cooldown = goal[link.local_slot][2]
		if actor.dash_left <= 0 and goal[link.local_slot][3] > 0:
			actor.dash_direction = goal[link.local_slot][1]
			actor.dash_left = goal[link.local_slot][3]


func context(p: int) -> Dictionary:
	var s = rules.s
	var id = room.aim(p, s).id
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
			hint = name_text + " · " + tr("按住工作键灭火") + " %d%%" % int(100*clampf(station.time/Rules.Cooking.FIRE_WORK_TIME,0.0,1.0))
		else:
			var instruction := Rules.Cooking.hint(s,station,hand,s.hand_units[p],s.hand_heat[p])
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
		hint = tr("地面污渍 · 按住工作清理")
		var progress: Dictionary = clean_time.get(p,{})
		if progress.get("cell") == Map.grid(room.chefs[p].position):
			hint += " %d%%" % int(100*progress.time/1.5)
	var item: int = preload("res://modes/restaurant/world/kitchen_item_view.gd").shared_food(key)
	var texture: Texture2D = preload("res://ui/ingredient_icons.gd").for_item(item)
	return {"held":held,"hint":hint,"icon":texture,"preview":hand.is_empty(),"player":p+1,"route_blocked":s.phase=="prep" and not room.service_route_clear(s)}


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
	if not s.paused and s.phase in ["open", "prep"]:
		# Market/recipe panels are local overlays, not a room pause.
		# Neutralize polled keyboard/gamepad input and stale queued use,
		# while leaving the host clock and other peers running normally.
		var allow_local_input: bool = ui.page == "hud"
		if not allow_local_input:
			pending_use.fill(0)
		if owner():
			for i in s.players:
				if i in s.offline:
					continue
				if link.active and i > 0:
					var move = remote.get(i, [0, Vector2.ZERO, false])
					if Time.get_ticks_msec() - move[0] > 300:
						move = [0, Vector2.ZERO, false]
					drive(i, move[1], move[2], dt)
				else:
					drive(i, controls.direction(i) if allow_local_input else Vector2.ZERO, controls.work(i) if allow_local_input else false, dt)
		else:
			guest_step(dt, allow_local_input)
		for p in controls.count:
			if pending_use[p] > 0 and room.chefs[p if owner() else link.local_slot].dash_left <= 0:
				if pending_use[p] >= Time.get_ticks_msec():
					local_action(p, "use")
				pending_use[p] = 0
		if owner():
			rules.tick(dt)
			screen()
	update_audio(s)
	if link.playing and link.host and (dirty or frame % 3 == 0):
		link.publish(s, motion(), dirty)
		dirty = false
	room.draw(s, dt if not s.paused else 0.0)
	ui.update(s, contexts() if ui.page == "hud" else [])
	if is_instance_valid(controls.touch):
		var local_chef = room.chefs[0 if owner() else link.local_slot]
		controls.touch.set_dash_cooldown(local_chef.cooldown / local_chef.COOLDOWN)


func _exit_tree():
	if is_instance_valid(_view_save) and not _view_save.is_stopped():
		ui.settings.save("user://restaurant/settings.cfg")
	if embedded and playing:
		save_prep()
