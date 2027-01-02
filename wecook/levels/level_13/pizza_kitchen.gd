extends "res://kitchen/world/kitchen.gd"

func phase_tip()->String:
	if state.phase!=State.Phase.RUNNING:return ""
	var ferry := $World/Motion/Ferry
	var near_gate:=false
	var near_ferry:=false
	var actors:= [follow_actor] if networked else actor_ids
	for id in actors:
		if not cooks.has(id):continue
		var at:Vector3=cooks[id].position
		# The high quay permits real downhill throws independent of the
		# portal direction. Advertise only a legal landing on the middle
		# island for the item currently held, not an arbitrary throw.
		if at.x < -7.7 and (at.distance_to(motion.portals[0]) < 3.0 or at.distance_to(motion.portals[1]) < 3.0):
			var held := state.held_item(id)
			if held in State.RAW or held in State.CHOPPED:
				var aim := flight.aim_path(id,Vector2.RIGHT)
				if aim.target.x>=-5.31 and aim.target.x<=1.77 and motion.support(aim.target):
					return tr("Throw ingredients to kitchen · gate %ds")%ceili(motion.portal_remaining(motion.clock))
		near_gate=near_gate or at.distance_to(motion.portals[0])<2.6 or at.distance_to(motion.portals[1])<2.6
		near_ferry=near_ferry or (at.x>-.1 and at.x<9.7)
	if near_gate or state.elapsed<10.0 and not near_ferry:
		var seconds:=ceili(motion.portal_remaining(motion.clock))
		return tr("Gate: quay to kitchen · %ds")%seconds if motion.portals[0].x<-7 else tr("Gate: kitchen to quay · %ds")%seconds
	if near_ferry or state.elapsed<10.0:
		match ferry.dock_state:
			ferry.Dock.CENTER:return tr("Ferry at kitchen · cross or exchange")
			ferry.Dock.BAKEHOUSE:return tr("Ferry at bakehouse · cross or exchange")
			ferry.Dock.LEAVE_CENTER,ferry.Dock.LEAVE_BAKEHOUSE:return tr("Ferry departing · wait for docking")
			_:return tr("Ferry moving · stay on the deck")
	return ""
