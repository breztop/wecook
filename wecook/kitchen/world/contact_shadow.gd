extends MeshInstance3D


func _init(width: float, depth: float, exponent := 2.0) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, depth)
	mesh = plane
	var gradient := ShaderMaterial.new()
	gradient.shader = preload("res://assets/shaders/contact.gdshader")
	gradient.set_shader_parameter("shape", exponent)
	material_override = gradient
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	position.y = 0.015
