extends "res://levels/shared/chapter_deck.gd"

const State := preload("res://kitchen/rules/kitchen_state.gd")
const COMMANDS := [&"raft_north",&"raft_east",&"raft_south",&"raft_west"]
const DIRECTIONS := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
const LIMIT := 4.72
const SPEED := 2.8
const HOLD := 0.5
const PAD_CENTERS := [Vector2(0,-2.05),Vector2(2.05,0),Vector2(0,2.05),Vector2(-2.05,0)]
const PAD_HALF := 0.60
@onready var room = get_node("../../..")
var indicator:MeshInstance3D
var lamp_on:StandardMaterial3D
var lamp_off:StandardMaterial3D

# Four reserved platform-station timers contain anchor X/Z and velocity
# X/Z. These are signed millimetre-quantized fields already in KitchenSync.
# Working flags are the four pressure states. No new network packet.
func anchor() -> Vector2:
	if not room.state or not room.state.slots.has(COMMANDS[0]):return Vector2.ZERO
	return Vector2(room.state.slots[COMMANDS[0]].timer,room.state.slots[COMMANDS[1]].timer)

func velocity() -> Vector2:
	if not room.state or not room.state.slots.has(COMMANDS[2]):return Vector2.ZERO
	return Vector2(room.state.slots[COMMANDS[2]].timer,room.state.slots[COMMANDS[3]].timer)

func set_pose(at:Vector2, speed:Vector2) -> void:
	for i in 4:
		room.state.slots[COMMANDS[i]].timer = [at.x,at.y,speed.x,speed.y][i]

func clamped(at:Vector2) -> Vector2:
	return at.clamp(Vector2.ONE*-LIMIT,Vector2.ONE*LIMIT)

func offset(seconds:float) -> Vector3:
	if not room.state:return Vector3.ZERO
	var pos:=clamped(anchor()+velocity()*maxf(0,seconds-room.state.elapsed))
	return Vector3(pos.x,0,pos.y)

func moving(seconds:float) -> bool:
	var p:=offset(seconds)
	var next:=offset(seconds+.1)
	return not p.is_equal_approx(next)

func _ready() -> void:
	super._ready()
	# Central non-interactive indicator, fully flush with the walking floor.
	art.ring(Vector3(0,.052,0),.44,.09,"a86e28")
	var mesh:=CylinderMesh.new()
	mesh.top_radius=.32
	mesh.bottom_radius=.36
	mesh.height=.075
	mesh.radial_segments=24
	indicator=art.shape(mesh,Vector3(0,.047,0),"477963")
	lamp_on=art.paint("7fffd0",true)
	lamp_off=art.paint("477963")
	art.ring(Vector3(0,.104,0),.22,.035,"d6ac62")

func seek(seconds:float) -> void:
	super.seek(seconds)
	if indicator:
		indicator.material_override=lamp_on if moving(seconds) else lamp_off
