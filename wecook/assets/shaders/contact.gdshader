shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float shape = 2.0;

void fragment() {
	vec2 offset = abs(UV * 2.0 - 1.0);
	float d = pow(pow(offset.x, shape) + pow(offset.y, shape), 1.0 / shape);
	ALBEDO = vec3(0.12, 0.045, 0.09);
	ALPHA = 0.44 * (1.0 - smoothstep(0.42, 0.99, d));
}
