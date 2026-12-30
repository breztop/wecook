extends Node3D
## Artwork only: the two indicators reflect the actual accepted bit mask.
## A new visual tick never creates a press or changes the food state.
var bits := 0
var motion: Array[Tween] = [null,null]

func present_bits(mask: int) -> void:
	mask &= 3
	if bits == mask:return
	for i in 2:
		var bit := 1 << i
		if (bits & bit) == (mask & bit):continue
		var done := (mask & bit) != 0
		var lever: Node3D = $NorthLever if i == 0 else $SouthLever
		var indicator: Node3D = $NorthDone if i == 0 else $SouthDone
		indicator.visible = done
		if motion[i] and motion[i].is_valid():motion[i].kill()
		var angle := (.42 if i == 0 else -.42) if done else 0.0
		motion[i] = create_tween()
		motion[i].tween_property(lever,"rotation:x",angle,.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bits = mask
