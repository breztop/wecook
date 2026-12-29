extends "res://kitchen/world/kitchen.gd"

const Raft:=preload("res://levels/level_20/raft_deck.gd")

func try_interact_result(actor_id:int,station_id:StringName)->UseResult:
	if station_id in Raft.COMMANDS:
		return UseResult.OUT_OF_RANGE
	# Devices are fixed in the water and reachable from the deck only.
	if state and actor_id in actor_ids and motion.support(cooks[actor_id].position)==null:
		return UseResult.OUT_OF_RANGE
	return super.try_interact_result(actor_id,station_id)
