extends RefCounted
## Shared activity transition primitives. The caller owns the real mode
## phase, authority and screen; this does not introduce a second state machine.

static func dispose(node: Node) -> void:
	if not is_instance_valid(node): return
	if node.get_parent(): node.get_parent().remove_child(node)
	node.queue_free()

static func pause_world(world, paused: bool, pads: Array = [], block_controls := true) -> void:
	if not is_instance_valid(world): return
	if block_controls: world.controls.reset_context(paused)
	world.set_shift_paused(paused)
	show_pads(pads,not paused)

static func show_pads(pads: Array, visible: bool) -> void:
	for pad in pads:
		if not is_instance_valid(pad): continue
		if not visible: pad._reset_controls()
		pad.visible = visible
