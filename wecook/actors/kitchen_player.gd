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


var bubble := Label3D.new()
var expression := Sprite3D.new()
var shadow := preload("res://kitchen/world/contact_shadow.gd").new(1.05, 0.82)
var laughing := 0.0
var down := false


func show_recovery(left: float, duration: float) -> void:
	if left <= 0 and not down:
		return
	down = left > 0
	shadow.visible = not down
	expression.hide()
	laughing = 0
	bubble.visible = down
	bubble.scale = Vector3.ONE
	bubble.modulate.a = 1
	bubble.text = "%ds" % ceili(left)
	avatar.position.y = -minf(3, pow(duration - left, 2) * 14) if down else 0.0
	avatar.visible = not down or duration - left < 0.42
	$Number.visible = not down
	_meter.hide()


@onready var number_height: float = $Number.position.y * 1.1


func set_elevation(height: float) -> void:
	avatar.position.y = height
	shadow.position.y = height + .024
	$Number.position.y = height + number_height
	_meter.position.y = height + 2.19
	expression.position.y = height + 2.62


func _ready() -> void:
	# Preserve tangential movement when walking against a counter.
	wall_min_slide_angle = 0.0
	add_child(shadow)
	var number: Label3D = $Number
	number.font = preload("res://assets/ui/fonts/LilitaOne-Regular.ttf")
	add_child(expression)
	var face := Image.new()
	face.load_svg_from_string("""<svg xmlns="http://www.w3.org/2000/svg" width="160" height="160" viewBox="0 0 100 100">
	<path fill="#ffcf39" stroke="#56203b" stroke-width="4" d="M39 84 A41 41 0 1 1 61 84 L50 96Z"/>
	<path fill="none" stroke="#56203b" stroke-width="6" stroke-linecap="round" stroke-linejoin="round" d="M24 27 L39 35 24 38 M76 27 L61 35 76 38"/>
	<path fill="#582039" d="M20 47 Q50 52 80 47 C76 85 24 85 20 47"/>
	<path fill="#ff7980" d="M33 67 Q50 52 67 67 Q50 80 33 67"/>
	<path fill="white" d="M24 48 Q50 52 76 48 L72 54 Q50 58 28 54Z"/>
	</svg>""")
	expression.texture = ImageTexture.create_from_image(face)
	expression.pixel_size = 0.007
	expression.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	expression.no_depth_test = true
	expression.position.y = 2.62
	expression.hide()
	add_child(bubble)
	bubble.font = number.font
	bubble.font_size = 80
	bubble.outline_size = 18
	bubble.modulate = Color("#ffda55")
	bubble.outline_modulate = Color("#552038")
	bubble.position.y = 2.5
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.no_depth_test = true
	bubble.hide()
	add_child(_meter)
	_meter.position = Vector3(0, 2.19, 0)
	_meter.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_meter.no_depth_test = true
	_meter.font = number.font
	_meter.font_size = 30
	_meter.outline_size = 10
	_meter.pixel_size = 0.005
	_meter.modulate = Color("#ffda65")
	number.text = "P%d" % cook_number
	number.modulate = Color("#8ef1d8") if cook_number == 1 else Color("#a7c4ff")
	model = CHEFS[(cook_number - 1) % CHEFS.size()].instantiate()
	model.scale = Vector3(1, 1.1, 1) * 1.09
	number.position.y = number_height
	avatar.add_child(model)
	if cook_number > 2:
		number.modulate = Color("ff91cb" if cook_number == 3 else "92ffae")
		var band := MeshInstance3D.new()
		band.mesh = CylinderMesh.new()
		band.mesh.top_radius = 0.43
		band.mesh.bottom_radius = 0.43
		band.mesh.height = 0.11
		band.position.y = 1.28
		band.material_override = StandardMaterial3D.new()
		band.material_override.albedo_color = number.modulate
		avatar.add_child(band)
	_arms.assign([model.get_node("ArmL"), model.get_node("ArmR")])
	_feet.assign([model.get_node("BootL"), model.get_node("BootR")])
	_head = model.get_node("Head")
	_tail = model.get_node("Tail")


func gesture(action: StringName) -> void:
	if action == &"laugh" and not down:
		laughing = 1.2
		expression.show()
	_action = action
	_beat = 1.0


func cancel_reach() -> void:
	_reach = 0.0


func reach() -> void:
	laughing = 0
	_reach = 1.0


# Animate the displayed motion once, independent of prediction and replay.
func _process(delta: float) -> void:
	if down:
		return
	if not visible or delta <= 0:
		return
	if work_time >= 0 or dash_left > 0 or hand_view.get_child_count() > 0:
		laughing = 0
	laughing = maxf(0, laughing - delta)
	expression.visible = laughing > 0
	var chuckle := absf(sin(laughing * 14)) if laughing > 0 else 0.0
	if laughing > 0:
		expression.scale = Vector3.ONE * (1 + 0.12 * chuckle) * minf(1, (1.2 - laughing) * 10)
		expression.modulate.a = minf(1, laughing * 5)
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
	if laughing > 0:
		lean = -0.23 - chuckle * 0.19
		bob += chuckle * 0.065
	model.rotation.x = lerpf(model.rotation.x, lean, minf(1, delta * 20))
	model.position.y = bob + 0.21 * absf(model.rotation.x)
	_head.rotation.y = 0.11 * sin(_phase * 0.59) * (1.0 - _stride)
	_meter.visible = cooldown > 0 or aiming
	_meter.text = "AIM" if aiming else "%.1fs" % cooldown
	_head.rotation.z = wave * 0.074
	_head.rotation.x = REST_PITCH + 0.105 * _stride + 0.18 * _carry
	_tail.rotation.y = sin(_phase * 0.55) * 0.28
	hand_view.position.y = 0.93 + 0.06 * sin(_carry * PI) + bob + _carry * 0.06 + 0.056 * _reach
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
		if laughing > 0:
			swing = -1.1 - chuckle * 0.4
			spread = 0.65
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


# Platform translation should not generate walking animation.
func compensate_platform(displacement: Vector3) -> void:
	_last_position += displacement


func drive(world_direction: Vector3, delta: float, supported := false) -> void:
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
	velocity.y = 0.0 if supported or is_on_floor() else velocity.y - GRAVITY * delta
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
	laughing = 0
	bubble.hide()
	expression.hide()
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
