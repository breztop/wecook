extends "res://kitchen/world/kitchen.gd"

func phase_tip() -> String:
	if state.phase != State.Phase.RUNNING:
		return ""
	var wheel := $World/Motion/Turntable
	var nearby := false
	for id in actor_ids:
		if networked and id != follow_actor:continue
		nearby = nearby or cooks[id].position.distance_to(wheel.position)<4.25
	if state.elapsed>28.0 and not nearby:
		return ""
	match wheel.phase_state:
		0:return tr("Turntable divided · exchange supplies")
		1:return tr("Turntable about to rotate · step clear")
		2:return tr("Turntable rotating · stay clear")
		3:return tr("Passage open · cross and exchange")
	return ""
