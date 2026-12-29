shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform vec4 shadow_tint : source_color = vec4(0.66, 0.75, 0.86, 1.0);
uniform vec4 highlight_tint : source_color = vec4(0.97, 0.98, 1.0, 1.0);

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float sun = max(dot(n, normalize(vec3(-0.4, 0.9, 0.3))), 0.0);
	float light = smoothstep(-0.45, 0.85, n.y) * 0.68 + sun * 0.32;
	ALBEDO = mix(shadow_tint.rgb, highlight_tint.rgb, light);
}
