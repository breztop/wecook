shader_type spatial;

// The GLB stores linear vertex colours. Compatibility lights in sRGB space.
uniform float sway = 0.0;
void vertex() {
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(12.92 * COLOR.rgb,
			1.055 * pow(COLOR.rgb, vec3(1.0 / 2.4)) - 0.055,
			step(vec3(0.0031308), COLOR.rgb));
	}
	if (sway > 0.0) {
		float phase = dot(MODEL_MATRIX[3].xz, vec2(1.1, 0.8));
		float wind = sin(1.6 * TIME + phase) + 0.3 * sin(3.7 * TIME + phase);
		VERTEX.x += sway * wind * smoothstep(0.6, 3.1, VERTEX.y);
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = mix(0.78, 0.56, COLOR.g);
	SPECULAR = 0.32;
}
