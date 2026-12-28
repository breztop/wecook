extends "res://modes/room_mode.gd"


func _init() -> void:
	title = "Co-op"
	online_title = "Online co-op"
	lan_title = "LAN co-op"
	help = "Team up to explore the world. The host drives and chooses the kitchen."
	directory = "wecook"
	uses_campaign = true


func host_enter() -> void:
	session.back_to_map()


func can_switch() -> bool:
	return session.on_map or (session.synced and session.world != null and
		session.world.state.phase == Kitchen.State.Phase.FINISHED)


func ready_to_start() -> void:
	if session.world.level_rules.swap_spawns:
		game._choose_sides()
	else:
		session.start_round()
