extends SubViewport

const Kitchen := preload("res://kitchen/world/kitchen.gd")
const Replica := preload("res://network/kitchen_sync.gd")
var world: Kitchen
var replica: Replica


# Only the host needs this second physics space. Its lifetime follows the
# visible kitchen, including disconnects while waiting for the other player.
func setup(local: Kitchen) -> void:
	world_3d = World3D.new()
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	gui_disable_input = true
	local.add_child(self)
	world = load(local.scene_file_path).instantiate()
	world.level_rules = local.level_rules
	world.networked = true
	world.simulation_only = true
	add_child(world)
	world.start_shift()
	world.set_shift_paused(true)
	replica = Replica.new(world)
