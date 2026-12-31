extends RefCounted
## Action lifecycle shared by local and authoritative network chefs.
## Only an explicit press can acquire a target. Losing reach or releasing
## removes it; subsequent held frames cannot acquire another target.

static func press(targets: Dictionary, actor: int, target: Variant, accepted: bool) -> void:
	targets.erase(actor)
	if accepted:
		targets[actor] = target


static func retain(targets: Dictionary, actor: int, down: bool, valid: Callable) -> Variant:
	if not targets.has(actor):
		return null
	var target: Variant = targets[actor]
	if down and valid.call(target):
		return target
	targets.erase(actor)
	return null


static func animate(chef, progress: float, washing: bool = false) -> void:
	chef.work_time = progress
	chef.washing = progress >= 0.0 and washing
