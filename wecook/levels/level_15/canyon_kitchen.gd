extends "res://kitchen/world/kitchen.gd"

# Uses precisely the same synchronized timetable as the floor and lamps.
# Do not add a second timer, countdown labels in the scenery, or new state.
func phase_tip()->String:
	if state.phase!=State.Phase.RUNNING:return ""
	var shuttle=motion.shuttle
	var status:Dictionary=shuttle.timeline(motion.clock)
	var active_dock:int=status.dock
	var next_dock:int=active_dock if status.leg=="arrival" else 1-active_dock
	var near:=false
	var actors:=[follow_actor] if networked else actor_ids
	for actor in actors:
		if not cooks.has(actor) or fallen(actor):continue
		var at:Vector3=cooks[actor].position
		if absf(at.x)>4.15:continue
		var dock:=0 if at.z<0 else 1
		if absf(absf(at.z)-2.95)>1.35:continue
		near=true
		var held:=state.held_item(actor)
		if (not status.stopped or active_dock!=dock) and absf(at.x)>=1.77 and absf(at.x)<=3.0 and (held in State.RAW or held in State.CHOPPED):
			var direction:=Vector2(-signf(at.x),0)
			var aim:=flight.aim_path(actor,direction)
			if aim.valid and aim.target.x*signf(at.x)<-1.77 and motion.support(aim.target)!=null:
				return tr("Cart gap · throw ingredients across")
	if not near and state.elapsed>10.0:return ""
	var seconds:=ceili(status.remaining)
	if status.stopped:
		var dock_name:=tr("North cart") if active_dock==0 else tr("South cart")
		if shuttle.warning_active(status):
			return tr("%s · leave deck in %ds")%[dock_name,seconds]
		return tr("%s · crosses for %ds")%[dock_name,seconds]
	return tr("North dock in %ds" if next_dock==0 else "South dock in %ds")%seconds
