extends "res://kitchen/world/kitchen.gd"

func phase_tip()->String:
	if state.phase!=State.Phase.RUNNING:return ""
	var actors := [follow_actor] if networked else actor_ids
	var near := false
	for actor in actors:
		if not cooks.has(actor):continue
		var at:Vector3=cooks[actor].position
		for deck in motion.bridges:
			var side:float=-1.0 if at.x<deck.position.x else 1.0
			var lip:float=deck.position.x+side*deck.extent.x
			near=near or (absf(at.x-lip)<2.3 and absf(at.z)<1.8)
			if deck.visible or absf(at.x-lip)>1.18 or absf(at.z)>.42:continue
			var held:=state.held_item(actor)
			if held not in State.RAW and held not in State.CHOPPED:continue
			# Same canonical throw plan as the real input. Do not recommend
			# a throw unless its target is on the opposite supported bank.
			var aim:=flight.aim_path(actor,Vector2(-side,0))
			var end_lip:float=deck.position.x-side*deck.extent.x
			if aim.valid and (aim.target.x-end_lip)*(-side)>.03 and motion.support(aim.target)!=null:
				return tr("Closed bridge · throw ingredients · %ds to open")%ceili(motion.bridge_remaining(deck,motion.clock))
	if not near and state.elapsed>10.0:return ""
	var labels:=PackedStringArray()
	for i in motion.bridges.size():
		var deck=motion.bridges[i]
		var remain:=ceili(motion.bridge_remaining(deck,motion.clock))
		if deck.visible:
			labels.append(tr("Left %ds to close" if i==0 else "Right %ds to close")%remain)
		else:
			labels.append(tr("Left %ds to open" if i==0 else "Right %ds to open")%remain)
	return " · ".join(labels)
