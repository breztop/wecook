extends Label3D

## Debug-only name tag for a level component.
##
## Every scene in `levels/components/` carries one of these so a level can show
## which component sits where. It stays hidden by default and only appears when
## the component label switch is on, so normal play never sees it.
##
## Turn it on with any of:
##   * the command line argument `--component-labels` (after `--`),
##   * the project setting `wecook/debug/component_labels`,
##   * F3 while the game is running.

const SETTING := "wecook/debug/component_labels"
const ARGUMENT := "--component-labels"
const GROUP := &"component_tag"

## -1 until the first lookup, then 0 for off and 1 for on.
static var _switch := -1


## True when component tags should be visible. Reads the switch once, then
## follows whatever `set_enabled()` last set.
static func enabled() -> bool:
	if _switch < 0:
		_switch = 1 if _requested() else 0
	return _switch == 1


## Flips the switch and updates every tag that is already in the tree.
static func set_enabled(on: bool) -> void:
	_switch = 1 if on else 0
	for tag in Engine.get_main_loop().get_nodes_in_group(GROUP):
		tag.visible = _switch == 1


static func _requested() -> bool:
	if OS.get_cmdline_user_args().has(ARGUMENT) or OS.get_cmdline_args().has(ARGUMENT):
		return true
	return bool(ProjectSettings.get_setting(SETTING, false))


func _ready() -> void:
	add_to_group(GROUP)
	if text.is_empty():
		text = _component_name()
	visible = enabled()


## Uses the component scene's own file name, so a tag keeps working when the
## same component is instanced under different node names.
func _component_name() -> String:
	var root := owner if owner != null else self
	var path := root.scene_file_path
	if path.is_empty():
		return String(root.name)
	return path.get_file().get_basename()
