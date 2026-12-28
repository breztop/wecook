extends Node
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
var wash_lock = [-1, -1]
var effects = AudioStreamPlayer.new()
var dirty = false
var pending_use = [0, 0]


signal returned
var embedded := false
var party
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
	ui.layout_index = maxi(0, stop - 3)
	if party:
		ui.party_size = party.members.size()
		ui.players = ui.party_size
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
	if stop == 0:
		if party:
			command("quick")
		else:
			ui.quick()
	elif stop == 2:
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
	if party:
		if count != party.members.size():
			ui.notify("存档人数与房间不符")
			return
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
		var cue = ""
		for i in s.stations.size():
			var m = s.stations[i]
			if m.get("fire", false):
				cue = "alarm"
				break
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
	s.offline.append(i)
	s.moving[i] = -1
	rules.workers[i] = -1
	if s.hands[i] in Menu.PRICES or s.hands[i] in ["plate", "dirty"]:
		s.stock += 1
	s.hands[i] = ""
	remote.erase(i)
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
	begin(link.capacity, choice if link.host else {})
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
		options.get("seed", 1)
	)
	if (
		not resume.is_empty()
		and owner()
		and options.get("mode") == "career"
		and resume.players == count
	):
		rules.s = resume
		rules.resize_slots()
	elif rules.s.mode == "career" and owner():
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
	correction = Vector3.ZERO
	goal = []
	remote.clear()
	wash_lock.resize(count)
	wash_lock.fill(-1)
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
		ui.hud(s, owner(), mode)
		sound("ready")


func refresh_screen():
	last_screen = ""
	screen()


func command(cmd: String, arg := ""):
	sound("button")
	match cmd:
		"quick":
			launch(ui.players, {})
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
			launch(resume.players, ui.options())
		"endless":
			if owner() and rules.s.phase == "won" and rules.s.mode == "career":
				rules.s.endless = true
				rules.s.phase = "summary"
				command("advance")
		"choose":
			if owner() and rules.choose(arg, room.occupied_by_chefs(rules.s)):
				command("advance")
			else:
				ui.notify("无法安放设备，请选择其他项目")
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
	if (
		cmd in ["use", "rotate", "upgrade", "sell", "filter", "copy"]
		and room.aim(link.sender_slot, rules.s).id != id
	):
		link.reply("请靠近目标后重试")
		return
	act(link.sender_slot, cmd, arg)


func act(p, cmd, arg):
	var s = rules.s
	if s.paused or s.phase not in ["open", "prep"]:
		return
	var actor = room.chefs[p]
	var target = room.aim(p, s)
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
	elif cmd == "use":
		msg = rules.use(p, target.id)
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
	if floor_dirty and work:
		clean_time[p] = clean_time.get(p, 0.0) + dt
		if clean_time[p] >= 1.5:
			rules.s.spills.erase(cell)
			clean_time.erase(p)
	else:
		clean_time.erase(p)
	var id = room.aim(p, rules.s).id
	var washing = false
	if not work:
		wash_lock[p] = -1
	elif wash_lock[p] != -2:
		var m = rules.s.stations[id] if id >= 0 else {}
		if id >= 0 and Rules.Cooking.work(m) and wash_lock[p] in [-1, id]:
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
		correction = Vector3.ZERO
		for i in s.players:
			room.chefs[i].position = goal[i][0]
			room.chefs[i].face(goal[i][1])
	if history.has(packet[3]):
		correction = goal[link.local_slot][0] - history[packet[3]]
		for seq in history.keys():
			if seq <= packet[3]:
				history.erase(seq)
	if goal[link.local_slot][0].distance_to(room.chefs[link.local_slot].position) > 1.8:
		room.chefs[link.local_slot].position = goal[link.local_slot][0]
		correction = Vector3.ZERO
	screen()
	if updated and ui.page == "market":
		ui.market(s)


func guest_step(dt: float):
	var dir = controls.direction(0)
	var work = controls.work(0)
	if frame % 2 == 0:
		link.send_input(dir, work)
		history[link.sequence] = room.chefs[link.local_slot].position
		history.erase(link.sequence - 90)
	var actor = room.chefs[link.local_slot]
	var step = correction * .28
	actor.move_and_collide(step)
	correction -= step
	drive(link.local_slot, dir, work, dt)
	if goal.size() == rules.s.players:
		for i in rules.s.players:
			if i == link.local_slot:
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


func context() -> String:
	var s = rules.s
	var p = 0 if owner() else link.local_slot
	var id = room.aim(p, s).id
	var hand = s.hands[p]
	var msg = "空手" if hand == "" else Menu.ITEMS[hand][0]
	if id >= 0:
		msg += "  ›  " + Menu.MACHINES[s.stations[id].kind][0]
	if s.phase == "prep":
		return msg + "    |    E 选取家具 / 放置     Q 旋转     " + ("Enter 开店" if owner() else "等待房主开店")
	if id >= 0:
		var target = s.stations[id]
		if target.kind == "sink":
			return msg + "    |    E 放入脏盘，按住空格清洗，再用 E 取出净盘"
		if target.kind == "table":
			return msg + "    |    E 确认订单、递交成品或收走脏盘"
		if target.kind == "board":
			return msg + "    |    放下原料，按住工作键切配"
		if target.get("fire", false):
			return msg + "    |    按住工作键灭火"
		if target.kind == "grill":
			return msg + "    |    E 放生肉，4 秒煎熟，熟后 6 秒内取出"
	if s.mode != "quick":
		return msg + "    |    Tab 菜谱    ·    备餐台组合后加净盘    ·    踩住污渍按工作键清扫"
	return msg + "    |    生肉上烤架 → 熟肉与面包放备餐台 → 按单加芝士 → 加净盘"


func _physics_process(dt):
	if not playing:
		return
	frame += 1
	var s = rules.s
	if not s.paused and s.phase in ["open", "prep"]:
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
					drive(i, controls.direction(i), controls.work(i), dt)
		else:
			guest_step(dt)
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
	ui.update(s, context())
	if is_instance_valid(controls.touch):
		var local_chef = room.chefs[0 if owner() else link.local_slot]
		controls.touch.set_dash_cooldown(local_chef.cooldown / local_chef.COOLDOWN)


func _exit_tree():
	if embedded and playing:
		save_prep()
