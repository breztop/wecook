extends "res://levels/shared/chapter_deck.gd"
## Deterministic crossing pace: keep the original 16-second cycle, slow
## relative motion around the centre alignment, without any network field.
## Occupied corner props use the same physical fixture transforms.
@export var decor_riders: Array[NodePath] = []

func bind(stations: Dictionary) -> void:
	super.bind(stations)
	for path in decor_riders:
		var prop := get_node_or_null(path) as Node3D
		if prop:
			fixtures[prop] = prop.position

func offset(seconds: float) -> Vector3:
	var phase := fposmod((seconds+delay)/period,1.0)
	var t := clampf((minf(phase,1.0-phase)-.10)/.30,0,1)
	# At the midpoint derivative is .35 of the unmapped curve. A wider
	# travel window retains dock dwell yet avoids any speed spike at edges.
	var slow := t+.65*sin(TAU*t)/TAU
	return travel*smoothstep(0.0,1.0,slow)
