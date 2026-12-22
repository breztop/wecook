shader_type spatial;
render_mode unshaded;

varying vec2 point;
uniform bool deep_water = false;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = point;
	float t = TIME * 0.85;
	p.y += 0.11 * sin(p.x * 2.4 + t) + 0.05 * cos(p.x * 4.0 - t);
	float swell = sin(p.x * 1.1 + p.y * 2.0 + t) * cos(p.y * 2.6 - t) * 0.5 + 0.5;
	float light = smoothstep(0.15, 0.95, swell);
	vec3 sea = mix(vec3(0.075, 0.64, 0.81), vec3(0.19, 0.82, 0.84), light);
	if (deep_water) {
		sea = mix(vec3(0.12, 0.34, 0.71), vec3(0.17, 0.54, 0.88), light);
	}
	float glint = sin(p.x * 3.7 - t) * sin(p.y * 18.0 + t) + 0.12 * sin(p.y * 8.0 - t);
	sea = mix(sea, vec3(0.84, 1.0, 0.96), smoothstep(0.93, 0.98, glint));
	float ripple = sin(p.x * 5.4 + t) * cos(p.y * 12.0 + 1.4*t);
	sea += vec3(0.13, 0.15, 0.12) * smoothstep(0.65, 1.0, ripple) * light;
	ALBEDO = OUTPUT_IS_SRGB ? sea : pow(sea, vec3(2.2));
}
