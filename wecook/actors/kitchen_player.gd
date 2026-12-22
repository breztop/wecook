extends CharacterBody3D

const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
const CHEFS := [
	preload("res://assets/original/WC_CHEF_EMBER.glb"),
	preload("res://assets/original/WC_CHEF_TIDE.glb"),
]
const REST_PITCH := -0.32
const SPEED := 5.2
const ACCELERATION := 85.0
const DASH_TIME := 0.14
const DASH_SPEED := 11.4
const COOLDOWN := 0.65
const GRAVITY := 25.0

@export var cook_number := 1

var facing := Vector3.BACK
var dash_left := 0.0
var cooldown := 0.0
var dash_direction := Vector3.ZERO
var impact := 0
var washing := false
var aiming := false
var celebrating := false
var _action: StringName
var _beat := 0.0
var _meter := Label3D.new()
var work_time := -1.0
var model: Node3D
var _phase := 0.0
var _stride := 0.0
var _last_position: Vector3
var _reach := 0.0
var _carry := 0.0
var _arms: Array[Node3D]
var _feet: Array[Node3D]
var _head: Node3D
var _tail: Node3D
@onready var avatar: Node3D = $Avatar
@onready var hand_view: ItemView = $Avatar/HandAnchor


func _ready() -> void:
	# Preserve tangential movement when walking against a counter.
	wall_min_slide_angle = 0.0
	add_child(preload("res://kitchen/world/contact_shadow.gd").new(1.05, 0.82))
	var number: Label3D = $Number
	number.font = preload("res://assets/ui/fonts/LilitaOne-Regular.ttf")
	add_child(_meter)
	_meter.position = Vector3(0, 1.99, 0)
	_meter.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_meter.no_depth_test = true
	_meter.font = number.font
	_meter.font_size = 30
	_meter.outline_size = 10
	_meter.pixel_size = 0.005
	_meter.modulate = Color("#ffda65")
	number.text = "P%d" % cook_number
	number.modulate = Color("#8ef1d8") if cook_number == 1 else Color("#a7c4ff")
	model = CHEFS[cook_number - 1].instantiate()
	model.scale = Vector3.ONE * 1.09
	avatar.add_child(model)
	_arms.assign([model.get_node("ArmL"), model.get_node("ArmR")])
	_feet.assign([model.get_node("BootL"), model.get_node("BootR")])
	_head = model.get_node("Head")
	_tail = model.get_node("Tail")


func gesture(action: StringName) -> void:
	_action = action
	_beat = 1.0


func cancel_reach() -> void:
	_reach = 0.0


func reach() -> void:
	_reach = 1.0


# Animate the displayed motion once, independent of prediction and replay.
func _process(delta: float) -> void:
	if not visible or delta <= 0:
		return
	var travel := position.slide(Vector3.UP).distance_to(_last_position.slide(Vector3.UP))
	_last_position = position
	_stride = lerpf(_stride, clampf(travel / (delta * SPEED), 0, 1), 1.0 - exp(-14 * delta))
	_phase += delta * (2.6 + 13 * _stride)
	_reach = move_toward(_reach, 0, delta * 4.8)
	_carry = move_toward(_carry, float(hand_view.get_child_count() > 0), delta * 9)
	var wave := sin(_phase) * _stride
	var bob := absf(wave) * 0.046 + sin(_phase) * 0.008
	_beat = move_toward(_beat, 0, delta * 2.65)
	var pulse := sin(_beat * PI)
	var rush := dash_left > 0
	var happy := celebrating or _action == &"serve" and _beat > 0
	if celebrating:
		bob = absf(sin(_phase * 2.6)) * 0.21
	elif happy:
		bob += pulse * 0.19
	var lean := 0.44 if rush else (0.16 if work_time >= 0 else 0.0)
	if _action == &"catch" or _action == &"hit":
		lean -= 0.2 * pulse
	model.rotation.x = lerpf(model.rotation.x, lean, minf(1, delta * 20))
	model.position.y = bob + 0.21 * absf(model.rotation.x)
	_head.rotation.y = 0.11 * sin(_phase * 0.59) * (1.0 - _stride)
	_meter.visible = cooldown > 0 or aiming
	_meter.text = "AIM" if aiming else "%.1fs" % cooldown
	_head.rotation.z = wave * 0.074
	_head.rotation.x = REST_PITCH + 0.105 * _stride + 0.18 * _carry
	_tail.rotation.y = sin(_phase * 0.55) * 0.28
	hand_view.position.y = 0.84 + 0.06 * sin(_carry * PI) + bob + _carry * 0.06 + 0.056 * _reach
	hand_view.position.z = 0.59 + _reach * 0.135
	hand_view.rotation.z = 0.046 * wave
	for side in 2:
		var step := wave if side == 0 else -wave
		_feet[side].rotation.x = -step * 0.72
		_feet[side].position.y = 0.225 + maxf(0, step) * 0.073 - bob
		var swing := step * 0.53
		swing = lerpf(swing, -1.96, maxf(_reach, _carry))
		var spread := 0.0
		if work_time >= 0:
			swing = -1.16 + sin(work_time * (15 if washing else 25) + side * PI) * (0.19 if washing else 0.47)
			if washing:
				spread = 0.32 * sin(work_time * 15)
		elif happy:
			swing = -2.57
			spread = 0.61
		elif aiming:
			swing = -2.4 if side else -0.86
		elif _action == &"throw" and side and _beat > 0:
			swing = -2.6 * _beat
		elif _action == &"catch":
			swing -= pulse * 0.48
			spread = pulse * 0.42
		elif rush:
			swing += 0.57 * (1.0 - _carry)
		_arms[side].rotation.z = spread * (1 if side else -1)
		_arms[side].rotation.x = swing


func dash(direction: Vector3) -> void:
	dash_direction = facing if direction.is_zero_approx() else direction.normalized()
	dash_left = DASH_TIME
	cooldown = COOLDOWN


func face(direction: Vector3) -> void:
	if not direction.is_zero_approx():
		facing = direction.normalized()
		avatar.rotation.y = atan2(facing.x, facing.z)


func drive(world_direction: Vector3, delta: float) -> void:
	var move := world_direction.limit_length()
	cooldown = maxf(0.0, cooldown - delta)
	var rushing := dash_left > 0.0
	if rushing:
		move = dash_direction
		var speed := DASH_SPEED * minf(1.0, dash_left / delta)
		velocity.x = move.x * speed
		velocity.z = move.z * speed
		dash_left = maxf(0.0, dash_left - delta)
	else:
		var rate := 120.0 if move.is_zero_approx() else ACCELERATION
		if velocity.dot(move) < 0:
			rate *= 1.65
		velocity.x = move_toward(velocity.x, move.x * SPEED, rate * delta)
		velocity.z = move_toward(velocity.z, move.z * SPEED, rate * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	if not move.is_zero_approx():
		facing = move.normalized()
		avatar.rotation.y = lerp_angle(avatar.rotation.y, atan2(facing.x, facing.z), minf(1.0, 35.0 * delta))
	if rushing:
		# Stop at contact instead of sliding along the side of the counter.
		var hit := move_and_collide(Vector3(velocity.x, 0, velocity.z) * delta)
		if hit:
			impact += 1
			dash_left = 0.0
		if dash_left <= 0.0:
			velocity = Vector3.ZERO
	else:
		move_and_slide()


func reset_to(marker: Marker3D) -> void:
	global_transform = marker.global_transform
	dash_left = 0
	cooldown = 0
	impact = 0
	_beat = 0
	_action = &""
	celebrating = false
	aiming = false
	model.rotation.x = 0
	_meter.hide()
	_last_position = position
	_carry = 0.0
	_reach = 0.0
	_stride = 0.0
	_phase = 0.0
	_head.rotation.x = REST_PITCH
	work_time = -1.0
	velocity = Vector3.ZERO
	facing = global_basis.z
	avatar.rotation.y = atan2(facing.x, facing.z)
