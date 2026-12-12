extends RefCounted

var direction: Vector2
var use_pressed: bool
var use_held: bool


func _init(movement := Vector2.ZERO, pressed := false, held := false) -> void:
	direction = movement
	use_pressed = pressed
	use_held = held
