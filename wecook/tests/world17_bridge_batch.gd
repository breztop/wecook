extends "res://tests/late_scenery_batch.gd"
func _run():
	var a:=_room(14,false)
	await process_frame
	var trim_a=a.motion.trim
	var before:=_inventory(trim_a)
	var lights_a:=_inventory(a.motion.signal_art)
	var collisions:=_collisions(a)
	a.free();face_cache.clear()
	var b:=_room(14,true)
	await process_frame
	var after:=_inventory(b.motion.trim)
	var lights_b:=_inventory(b.motion.signal_art)
	_check(before.geometry==after.geometry and before.meshes==after.meshes and before.primitives==after.primitives,"same fixed scaffold material shadow primitives")
	_check(collisions==_collisions(b),"same complete collision inventory")
	_check(after.draws<before.draws,"fewer static scaffold submissions")
	_check(lights_a.geometry==lights_b.geometry and lights_a.draws==lights_b.draws and lights_b.meshes==4,"four independently animated lamps excluded")
	b.motion.seek(0)
	var initial:Color=b.motion.bridge_signals[0].lamp.material_override.albedo_color
	b.motion.seek(7.4)
	_check(b.motion.bridge_signals[0].lamp.material_override.albedo_color!=initial,"real signal still changes")
	_check(not b.motion.bridges[0].visible and b.motion.bridges[1].visible,"independent retract animation untouched")
	print("BRIDGE BATCH ",before.draws," -> ",after.draws," triangles ",before.primitives,"/",after.primitives," failures ",failures)
	b.free();quit(int(failures>0))
