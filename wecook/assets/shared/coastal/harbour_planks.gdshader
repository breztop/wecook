shader_type spatial;
render_mode cull_disabled;

// Continuous deck-local timber detail without thousands of plank meshes.
uniform float row_depth = 0.295;
uniform float board_length = 1.18;
varying vec2 deck;

float hash21(vec2 uv) {
	return fract(sin(dot(uv, vec2(127.1,311.7))) * 43758.5453);
}
void vertex() {
	deck = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	float row = floor(deck.y / row_depth);
	vec2 cell = vec2((deck.x + mod(row, 2.0) * board_length * 0.5) / board_length, deck.y / row_depth);
	vec2 edge = min(fract(cell), 1.0 - fract(cell));
	vec2 aa = max(fwidth(cell), vec2(0.0005));
	float seams = 1.0 - min(smoothstep(0.008-aa.x, 0.008+aa.x, edge.x), smoothstep(0.018-aa.y, 0.018+aa.y, edge.y));
	float grain = sin(deck.y*65.0 + 3.0*sin(deck.x*2.7))*0.030;
	float fleck = sin(deck.x*3.3 + sin(deck.y*18.0))*0.019;
	vec3 wood = mix(vec3(0.69,0.51,0.34), vec3(0.81,0.65,0.43), hash21(floor(cell)));
	wood = mix(wood*(1.0+grain+fleck), vec3(0.41,0.27,0.18), seams*0.82);
	ALBEDO = OUTPUT_IS_SRGB ? wood : pow(wood, vec3(2.2));
	ROUGHNESS = 0.87;
	SPECULAR = 0.16;
}
