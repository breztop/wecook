extends Node3D
## Water effects only; host checks wash progress.
@export var washing := false
@onready var water: Node3D = $Water
@onready var ripple1: MeshInstance3D = $Water/Ripple1
@onready var ripple2: MeshInstance3D = $Water/Ripple2
@onready var splash: CPUParticles3D = $Water/Splash
var elapsed := 0.0
func _ready() -> void:
	set_washing(washing)
func set_washing(active: bool) -> void:
	washing=active
	if is_node_ready():
		water.visible=active
		splash.call("set_active",active)
func _process(delta: float) -> void:
	if washing:
		elapsed+=delta
		ripple1.scale = Vector3.ONE*(.55+.45*fposmod(elapsed*1.6,1.0))
		ripple2.scale = Vector3.ONE*(.55+.45*fposmod(elapsed*1.6+.5,1.0))
