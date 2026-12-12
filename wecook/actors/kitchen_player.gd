extends CharacterBody3D

const ItemView := preload("res://kitchen/world/kitchen_item_view.gd")
const SPEED := 4.8
const ACCELERATION := 34.0
const GRAVITY := 25.0
const COLORS := [Color("#8ef1d8"), Color("#a7c4ff"), Color("#ffc374"), Color("#efa7e9")]

@export var cook_number := 1

var facing := Vector3.BACK
@onready var avatar: Node3D = $Avatar
@onready var hand_view: ItemView = $Avatar/HandAnchor


func _ready() -> void:
	var number: Label3D = $Number
	number.text = "P%d" % cook_number
	number.modulate = COLORS[cook_number - 1]
	var torso := get_node_or_null("Avatar/Model/Torso") as MeshInstance3D
	if cook_number > 1 and torso != null and torso.material_override is StandardMaterial3D:
		var suit := torso.material_override.duplicate() as StandardMaterial3D
		suit.albedo_color = Color("#417bb0") if cook_number == 2 else COLORS[cook_number - 1].darkened(0.28)
		torso.material_override = suit


func drive(world_direction: Vector3, delta: float) -> void:
	var move := world_direction.limit_length()
	velocity.x = move_toward(velocity.x, move.x * SPEED, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, move.z * SPEED, ACCELERATION * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	if not move.is_zero_approx():
		facing = move.normalized()
		avatar.rotation.y = lerp_angle(avatar.rotation.y, atan2(facing.x, facing.z), minf(1.0, 16.0 * delta))
	move_and_slide()


func reset_to(marker: Marker3D) -> void:
	global_transform = marker.global_transform
	velocity = Vector3.ZERO
	facing = -global_basis.z
	avatar.rotation.y = atan2(facing.x, facing.z)
