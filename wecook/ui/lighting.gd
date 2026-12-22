extends RefCounted

# Keep the scene's exposure and shadow distance tuned to its camera.
static func apply(env: Environment, sun: DirectionalLight3D, fill: DirectionalLight3D, overview: bool, ice: bool) -> void:
	env.ambient_light_color = Color("#c4ddff") if ice else Color("#d9e2ff")
	env.ambient_light_energy *= 0.86
	sun.light_color = Color("#fff5e7") if ice else Color("#ffebcf")
	sun.light_energy *= 1.16
	sun.rotation.x = -0.87 if overview else -0.93
	sun.shadow_opacity = 0.76 if overview else 0.72
	sun.shadow_blur = 1.5
	sun.shadow_normal_bias = 0.55
	sun.shadow_bias = 0.065
	fill.light_color = Color("#a8e6ff") if ice else Color("#c2deff")
	fill.light_energy *= 1.1
