extends "res://kitchen/world/kitchen.gd"
func phase_tip()->String:
	if state.phase==State.Phase.FINISHED or state.orders.size()>2:return ""
	var moving:=false
	var warning:=false
	for cart in motion.carts:
		moving=moving or cart.signal_state==2
		warning=warning or cart.signal_state==1
	var near_rail:=false
	for id in actor_ids:
		if absf(cooks[id].position.z-.59)<1.7:near_rail=true
	if state.elapsed>12.0 and not near_rail:return ""
	if moving:return tr("Mine carts moving · keep clear")
	if warning:return tr("Mine cart departing · keep clear")
	return tr("Mine carts stopped · collect supplies")
