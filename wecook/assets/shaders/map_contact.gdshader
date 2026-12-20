shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

// Soft contact only, direct shadows are cast by the actual 3D meshes.
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float falloff = 1.0 - smoothstep(0.04, 1.0, dot(p,p));
	ALBEDO = vec3(0.11, 0.055, 0.10);
	ALPHA = falloff * 0.38;
}
