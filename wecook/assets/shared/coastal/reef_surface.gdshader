shader_type spatial;
render_mode cull_disabled;

// Preserve the authored irregular stone joint mesh and every vertex tint.
varying vec3 stone_tint;
varying vec2 deck;
void vertex() {
	stone_tint = COLOR.rgb;
	deck = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	float fine = sin(deck.x*15.0 + sin(deck.y*27.0)) * cos(deck.y*18.0);
	float weather = sin(deck.x*1.9 + deck.y*2.8) * sin(deck.y*3.5 - deck.x);
	ALBEDO = stone_tint * (1.0 + 0.035*fine + 0.035*weather);
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}
