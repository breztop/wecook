extends Node3D

# Author paths and platforms directly in the level scene. The room clock is
# the only animation source, so a reset or a late packet can seek instantly.
enum Mode { DECK, BELT, RAIL, FIRE, SCENERY }
@export var mode := Mode.DECK
@export var extent := Vector2.ZERO
@export var travel := Vector3.ZERO
@export_range(1.0, 60.0) var period := 10.0
@export var loop_depth := 0.0
@export var delay := 0.0
@export var belt_speed := 0.0
@export var vertical := false
@export var solo_only := false
@export var riders: Array[StringName] = []

var home: Vector3
var fixtures: Dictionary[Node3D, Vector3] = {}
var active_fire := false
var stripes: Array[Node] = []


func bind(stations: Dictionary) -> void:
	home = position
	for id in riders:
		var station: Node3D = stations[id]
		fixtures[station] = station.position
	if mode == Mode.BELT:
		stripes = $Arrows.get_children()


func offset(seconds: float) -> Vector3:
	if travel.is_zero_approx():
		return Vector3.ZERO
	# A dwell at each end leaves enough time for a crossing or a handoff.
	var phase := fposmod((seconds + delay) / period, 1.0)
	if loop_depth:
		var angle := phase * TAU
		return travel * (0.5 - cos(angle)*0.5) + Vector3.BACK * loop_depth * sin(angle)
	return travel * smoothstep(0.13, 0.37, minf(phase, 1.0-phase))


func area() -> Rect2:
	return Rect2(Vector2(position.x,position.z)-extent, extent*2.0)


func seek(seconds: float) -> void:
	var shift := offset(seconds)
	position = home + shift
	for station in fixtures:
		station.position = fixtures[station] + shift
	if mode == Mode.BELT:
		for i in stripes.size():
			stripes[i].position.x = fposmod(seconds*belt_speed + i*1.18, extent.x*2.0)-extent.x
	elif mode == Mode.FIRE:
		var age := fposmod(seconds + delay, period)
		$Warning.visible = age < 1.6
		$Warning.scale = Vector3.ONE * (0.9 + sin(age*14.0)*0.1)
		$Meteor.visible = age < 1.6
		$Meteor.position.y = 0.35 + (1.6-age)*4.0
		active_fire = age >= 1.6 and age < 5.0
		$Blaze.visible = active_fire
		$Blaze.scale.y = 1.0 + 0.16*sin(seconds*22.0)
