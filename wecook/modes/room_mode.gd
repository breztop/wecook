extends RefCounted

## One instance per entry into a room activity. Transport and peer identities
## live in PartySession. A mode owns its gameplay and presentation, never NetLink.
const Replica := preload("res://network/kitchen_sync.gd")
const Player := preload("res://network/player_sync.gd")
const Kitchen := preload("res://kitchen/world/kitchen.gd")
var session: Node
var game: Node
var id: StringName
var version := 1
var title: String
var online_title: String
var lan_title: String
var help: String
var directory: String
var hello_suffix := PackedByteArray()
var entry_level := -1 # Set for modes that load a kitchen immediately.
# Optional registry-owned overrides for arenas; never accept a peer path.
var kitchen_scene_path := ""
var kitchen_rules_override: Kitchen.State.Rules
var min_players := 2
var max_players := 2
var team_size := 2
var uses_campaign := false
var room_controls := true
var custom_result := false
## Opt-in only for score races: both peers simulate their own kitchen locally.
var independent_local := false


func bind_ui(owner: Node) -> void:
	game = owner


func exit() -> void:
	session = null
	game = null


func can_switch() -> bool:
	return false


func host_enter() -> void:
	pass


func receive(_sender: int, _data: PackedByteArray) -> void:
	pass


func send(payload: PackedByteArray) -> void:
	if session and session.mode == self:
		session.send_mode(payload)


func actor_for(peer: int) -> int:
	return 1 if peer == 1 else team_size


func guest_replica() -> Replica:
	return session.replica


func attach() -> void:
	for actor in session.world.actor_ids:
		register_player(session.world, actor, 1 if actor == 1 else session.guest)


func register_player(world: Kitchen, actor: int, peer: int, sync_id := 0) -> void:
	var player := Player.new()
	player.name = tr("CookSync%d") % actor
	if sync_id:
		player.set_meta("nl_net_id", sync_id)
	world.add_child(player)
	session.players.append(player)
	var error := player.setup(world, actor, peer, session.hosting)
	if not error.is_empty():
		push_error(error)
		session.fail("Could not synchronize the kitchen.")


func ready_to_start() -> void:
	session.start_round()


func reset_round() -> void:
	session.replica.reset()
	session.world.set_spawn_order(session.swapped)
	session.world.start_shift(team_size == 2)
	for player in session.players:
		player.reset(session.epoch)


func tick(_tick: int) -> void:
	pass


func local_frame() -> void:
	pass


func advance(_axis: Vector2) -> void:
	session.world.advance_work(1.0 / Engine.physics_ticks_per_second, session.replica.holds)
	session.world.refresh_world()


func snapshot(epoch: int, sequence: int) -> PackedByteArray:
	return guest_replica().snapshot(epoch, sequence)


func apply_snapshot(data: PackedByteArray, epoch: int, previous: int) -> int:
	return session.replica.apply(data, epoch, previous)


func disconnect_reason(reason: String) -> String:
	return reason


func rules_for(source: Kitchen.State.Rules) -> Kitchen.State.Rules:
	return source


func setup_hud() -> void:
	pass


func update_hud(_view) -> void:
	pass


func show_result() -> void:
	pass


func configure_menu(_menu: Control) -> void:
	pass


func handles_page(_page: Control) -> bool:
	return false


func back() -> void:
	game._confirm_leave()


func leave_prompt() -> String:
	return "Leave this game?"


func leave() -> void:
	game._show_home()
