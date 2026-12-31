extends "res://modes/room_mode.gd"

## Shared-world duel. Both authenticated seats use the same authoritative
## KitchenSync and NLSynchronizers. Unlike score-only mode, movement,
## inventory and placed obstacles really are common state.
const Match := preload("res://modes/versus/versus_match.gd")
const PanelPage := preload("res://modes/versus/versus_panel.gd")
const ScoreBar := preload("res://modes/versus/versus_hud.gd")
const Shared := preload("shared_kitchen.gd")
enum Event { LOAD, ROOM, READY, SEATS, COUNTDOWN, FORFEIT, RESULT, DURATION }
enum Phase { LOADING, ROOM, COUNTDOWN, PLAYING, RESULTS }
signal room_opened
signal seats_changed
signal countdown_changed(seconds: int)
signal duration_changed

var arena_title := "Kitchen Clash"
var arena_help := "Make 30s · Blocks 30s · Hold Use 3s to clear"
var duration_seconds := Match.DURATION
var source_rules: Kitchen.State.Rules
var phase := Phase.LOADING
var seats := 0
var opponent_score := 0
var opponent_served := 0
var round_data := Match.new()
var start_tick := 0
var countdown := 0
var round_id := ""
var quitting := false
var score_bar: ScoreBar


func _init() -> void:
	title = "Shared Market Duel"
	online_title = "Online market duel"
	lan_title = "LAN market duel"
	help = "Two kitchens, one street. Deliver orders or carry crates to block rival aisles."
	directory = "wecook-1v1-shared"
	version = 3
	entry_level = 0
	kitchen_scene_path = "res://modes/versus/levels/shared_arena/kitchen.tscn"
	team_size = 2
	room_controls = false
	custom_result = true


func bind_ui(owner: Node) -> void:
	super.bind_ui(owner)
	room_opened.connect(_panel)
	countdown_changed.connect(_countdown_page)


func can_switch() -> bool:
	return phase in [Phase.ROOM,Phase.RESULTS]


func disconnect_reason(reason: String) -> String:
	return "Connection lost. Match void." if phase in [Phase.PLAYING,Phase.COUNTDOWN] else reason


func rules_for(source: Kitchen.State.Rules) -> Kitchen.State.Rules:
	source_rules = source
	return _configured_rules()


func _configured_rules() -> Kitchen.State.Rules:
	var rules := Match.rules_for(source_rules,duration_seconds)
	# One cook per order ledger; don't apply cooperative two-player
	# score tuning merely because the cooks share a physics world.
	rules.duo = null
	rules.auto_plates = true
	rules.plate_stock = 0
	return rules


func set_duration(seconds: int) -> bool:
	if not Match.valid_duration(seconds):
		return false
	if session == null or phase == Phase.LOADING:
		duration_seconds = seconds
		return true
	if not session.hosting or not can_switch() or seats != 0:
		return false
	_apply_duration(seconds)
	_send(Event.DURATION,PackedInt32Array([seconds]))
	return true


func _apply_duration(seconds: int) -> void:
	duration_seconds = seconds
	if session.world != null and source_rules != null:
		session.world.level_rules = _configured_rules()
	round_data = Match.new(seconds)
	duration_changed.emit()


func _send(event: Event, fields := PackedInt32Array()) -> void:
	var packet := PackedInt32Array([event,session.epoch])
	packet.append_array(fields)
	send(packet.to_byte_array())


func host_enter() -> void:
	_send(Event.LOAD,PackedInt32Array([duration_seconds]))
	session.prepare_kitchen(entry_level)


func attach() -> void:
	super.attach()
	(session.world as Shared).duel_state().select_team(1 if session.hosting else 2)


func ready_to_start() -> void:
	open_room()


func reset_round() -> void:
	# Reset occurs before the synchronized countdown begins.
	pass


func snapshot(epoch: int, sequence: int) -> PackedByteArray:
	var s := (session.world as Shared).duel_state()
	var host := s.team_stats(1)
	var tickets := PackedInt32Array()
	for ticket in s.accounts[0].orders:
		tickets.append_array(PackedInt32Array([s.rules.recipes.find(ticket.recipe),roundi(ticket.expires_at*1000)]))
	while tickets.size() < s.rules.DISPLAY_ORDER_LIMIT*2:tickets.append_array(PackedInt32Array([-1,0]))
	s.select_team(2)
	var data := super.snapshot(epoch,sequence)
	s.select_team(1)
	# The common replica encodes the guest's main order rail plus the host's ticket extension and shared
	# station slots, both hands, cue stream and factory/clear timers.
	data.append_array(PackedInt32Array([host[0],host[1]]).to_byte_array())
	data.append_array(tickets.to_byte_array())
	data.append_array(s.barrier_snapshot().to_byte_array())
	return data


func apply_snapshot(data: PackedByteArray, epoch: int, previous: int) -> int:
	var world := session.world as Shared
	var s := world.duel_state()
	var extra := Shared.DuelState.SNAPSHOT_INTS * 4
	var ticket_bytes := s.rules.DISPLAY_ORDER_LIMIT*8
	var tail := 8+ticket_bytes+extra
	if data.size() < 1 + tail:return previous
	var score := data.decode_s32(data.size()-tail)
	var served := data.decode_s32(data.size()-tail+4)
	if score < 0 or served < 0 or served > Match.ticket_count(duration_seconds):
		return previous
	var orders: Array[Kitchen.State.Ticket] = []
	var tickets := data.slice(-extra-ticket_bytes,-extra).to_int32_array()
	for i in range(0,tickets.size(),2):
		if tickets[i]==-1 and tickets[i+1]==0:continue
		if tickets[i]<0 or tickets[i]>=s.rules.recipes.size() or tickets[i+1]<0:return previous
		orders.append(Kitchen.State.Ticket.new(s.rules.recipes[tickets[i]],tickets[i+1]/1000.0))
	var extension := data.slice(-extra).to_int32_array()
	if not world.duel_state().valid_barrier_snapshot(extension):return previous
	var next := super.apply_snapshot(data.slice(0,-tail),epoch,previous)
	if next != previous:
		s._save_account()
		s.accounts[0].orders = orders
		s.accounts[0].score = score
		s.accounts[0].served = served
		s.apply_barrier_snapshot(extension)
		world.preview_guest_target()
		world.refresh_world()
		opponent_score = score
		opponent_served = served
	return next


func receive(sender: int, data: PackedByteArray) -> void:
	if sender != (session.guest if session.hosting else 1) or data.size()<8 or data.size()%4:
		return
	var values := data.to_int32_array()
	if values[1] != session.epoch:
		return
	if session.hosting:
		if values.size()!=2:
			return
		if values[0] == Event.READY:
			_mark_ready(2)
		elif values[0] == Event.FORFEIT and phase == Phase.PLAYING:
			finish(2)
		return
	match values[0]:
		Event.LOAD:
			if phase == Phase.LOADING and session.world == null and values.size()==3 and Match.valid_duration(values[2]):
				duration_seconds = values[2]
				session.prepare_kitchen(entry_level)
		Event.ROOM:
			if phase == Phase.LOADING and session.synced:
				open_room()
		Event.SEATS:
			if phase in [Phase.ROOM,Phase.RESULTS] and values.size()==3 and values[2] in [1,2]:
				seats = values[2]
				seats_changed.emit()
		Event.DURATION:
			if can_switch() and seats==0 and values.size()==3 and Match.valid_duration(values[2]):
				_apply_duration(values[2])
		Event.COUNTDOWN:
			if phase in [Phase.ROOM,Phase.RESULTS] and values.size()==7:
				_countdown(values[2],data.slice(12).hex_encode())
		Event.RESULT:
			if phase!=Phase.PLAYING or values.size()!=3+2*Match.Stat.COUNT or values[2] not in [0,1,2]:
				return
			round_data.forfeited=values[2]
			round_data.totals=values.slice(3)
			_results()


func open_room() -> void:
	session.wait_for_peer(false)
	phase = Phase.ROOM
	if session.hosting:
		_send(Event.ROOM)
	room_opened.emit()


func ready_up() -> void:
	if session.switch_pending() or not can_switch():
		return
	if session.hosting:
		_mark_ready(1)
	else:
		_send(Event.READY)


func _mark_ready(side: int) -> void:
	if session.switch_pending() or not can_switch() or seats & side:
		return
	seats |= side
	if seats != 3:
		_send(Event.SEATS,PackedInt32Array([seats]))
		seats_changed.emit()
		return
	var frame: int = session.net.tick()+Match.COUNTDOWN*Engine.physics_ticks_per_second
	var match_id := Crypto.new().generate_random_bytes(16)
	var fields := PackedInt32Array([frame])
	fields.append_array(match_id.to_int32_array())
	_send(Event.COUNTDOWN,fields)
	_countdown(frame,match_id.hex_encode())


func _countdown(frame: int, match_id: String) -> void:
	phase=Phase.COUNTDOWN
	session.prepare_round()
	round_data=Match.new(duration_seconds)
	round_id=match_id
	opponent_score=0
	opponent_served=0
	start_tick=frame
	countdown=Match.COUNTDOWN
	session.replica.reset()
	session.world.start_shift(true)
	(session.world as Shared).duel_state().select_team(1 if session.hosting else 2)
	session.world.set_shift_paused(true)
	for player in session.players:
		player.reset(session.epoch)
	if score_bar:
		score_bar.reset()
	countdown_changed.emit(countdown)


func tick(frame: int) -> void:
	if phase != Phase.COUNTDOWN:
		return
	var remaining := ceili(float(start_tick-frame)/Engine.physics_ticks_per_second)
	if remaining <= 0:
		phase=Phase.PLAYING
		session.world.set_shift_paused(false)
		session.begin_round(round_id)
	elif remaining!=countdown:
		countdown=remaining
		countdown_changed.emit(countdown)


func advance(_axis: Vector2) -> void:
	var world := session.world as Shared
	var delta := round_data.next_step(world.state.elapsed)
	world.advance_work(delta,session.replica.holds)
	var rival := world.duel_state().team_stats(2)
	opponent_score=rival[0]
	opponent_served=rival[1]
	world.refresh_world()
	if world.state.phase == Match.State.Phase.FINISHED:
		finish(0)


func forfeit() -> void:
	if phase != Phase.PLAYING or quitting:
		return
	quitting=true
	if session.hosting:
		finish(1)
	else:
		session.wait_for_peer()
		_send(Event.FORFEIT)


func finish(quit_side: int) -> void:
	if not session.hosting or phase!=Phase.PLAYING:
		return
	var world := session.world as Shared
	var s := world.duel_state()
	if quit_side:
		s._finish_shift()
		world._on_shift_finished()
	round_data.forfeited=quit_side
	round_data.totals=s.team_stats(1)
	round_data.totals.append_array(s.team_stats(2))
	_results()


func _results() -> void:
	session.finish_round()
	if session.hosting:
		var fields := PackedInt32Array([round_data.forfeited])
		fields.append_array(round_data.totals)
		_send(Event.RESULT,fields)
	phase=Phase.RESULTS
	quitting=false
	seats=0
	session.finished.emit()


func setup_hud() -> void:
	score_bar=ScoreBar.new()
	score_bar.setup(game.hud,1 if session.hosting else 2)


func update_hud(view) -> void:
	game.hud.bottom.get_node("ScoreBadge").hide()
	var actor:int=session.local_actor()
	var world:=session.world as Shared
	if world.decorate_hud(view,actor):
		var i:=actor-1
		game.hud.players[i].display_status(view.held[i],view.hints[i],view.icons[i],view.preview_icons[i],view.ingredients[i])
	var tactical:Dictionary=world.clash_status(actor)
	view.race_status=tactical.text;view.race_urgent=tactical.urgent;view.race_font_max=28
	game.hud.bottom.get_node("Feedback/Coach").text=view.race_status
	game.hud.players[2-actor].hide()
	game.hud.show_race_status(view,actor)
	score_bar.display(view,opponent_score,duration_seconds,opponent_served)


func _panel(results := false) -> void:
	game.kitchen.show()
	game.kitchen.camera.make_current()
	game.kitchen.set_view(1 if session.hosting else 2)
	game.hud.hide()
	var panel:=PanelPage.new()
	panel.setup(self,results)
	panel.leave.connect(game._show_home)
	panel.back_to_room.connect(_panel)
	game._set_page(panel)


func _countdown_page(seconds: int) -> void:
	if not game.page is PanelPage or not game.page.number:
		var panel:=PanelPage.new()
		panel.show_countdown(seconds)
		game._set_page(panel)
	else:
		game.page.show_countdown(seconds)


func show_result() -> void:
	_panel(true)


func configure_menu(menu: Control) -> void:
	menu.get_node("Dialog/Room").hide()
	menu.get_node("Dialog/Primary").size.x=384
	menu.get_node("Dialog/Leave").text="Forfeit"


func handles_page(page: Control) -> bool:
	return page is PanelPage


func back() -> void:
	if game.page.ready_button:
		game._confirm_leave()


func leave_prompt() -> String:
	return "Forfeit this duel?" if phase == Phase.PLAYING else super.leave_prompt()


func leave() -> void:
	if phase==Phase.PLAYING:
		forfeit()
	else:
		super.leave()
