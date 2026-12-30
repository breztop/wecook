shader_type spatial;
// Local +X follows the authored outgoing conveyor link. The authoritative
// shift clock advances the five repeating ribs one tile per 1.35 seconds.
uniform float belt_clock = 0.0;
void fragment() {
	float stripe = abs(fract(UV.x * 5.0 - belt_clock * (5.0 / 1.35)) - 0.5);
	float aa = max(fwidth(UV.x * 5.0), 0.008);
	float rib = 1.0 - smoothstep(0.045 - aa, 0.045 + aa, stripe);
	ALBEDO = mix(vec3(0.17, 0.23, 0.23), vec3(0.36, 0.43, 0.43), rib);
	ROUGHNESS = 0.76;
}
