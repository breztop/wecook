extends "res://kitchen/world/stage_device.gd"

var wheels: Array[Node3D] = []


func _ready() -> void:
	super._ready()
	var half := length * 0.59
	for side in [-1, 1]:
		art.box(Vector3(0, 0.42, side * 0.63), Vector3(half * 2, 0.11, 0.1), "483336")
		for end in [-1, 1]:
			var corner := Vector3(end * (half - 0.09), 0.53, side * 0.63)
			art.box(corner, Vector3(0.16, 0.47, 0.11), "56474d")
			art.orb(corner + Vector3.BACK * side * 0.06, Vector3.ONE * 0.095, "e2b376")
		for i in length:
			var at := Vector3((i - (length - 1) * 0.5) * 1.18, 0.25, side * 0.69)
			var wheel := Art.new()
			art.add_child(wheel)
			wheel.position = at
			wheel.ring(Vector3.ZERO, 0.203, 0.046, "34242b").rotation.x = PI / 2
			wheel.orb(Vector3.ZERO, Vector3.ONE * 0.136, "d09350")
			for spoke in 3:
				wheel.box(Vector3.ZERO, Vector3(0.38, 0.037, 0.038), "a66c46").rotation.z = spoke * PI / 3
			wheels.append(wheel)


# Both carts use the same rail. The second car departs half a cycle later,
# once the first is home. The flat part of the curve is the delivery stop.
func offset(seconds: float) -> Vector3:
	var phase := fposmod(seconds + delay, period) / period
	return travel * smoothstep(0.0, 0.17, minf(phase, 0.5 - phase))


func seek(seconds: float) -> void:
	super.seek(seconds)
	for wheel in wheels:
		wheel.rotation.z = (home.x - position.x) / 0.203
