shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// One world-space floor shader for all parts of the restaurant diorama.
// The logical 1.2m grid never appears in collision or gameplay data here.
uniform int surface_kind = 0; // 0 porcelain, 1 timber, 2 stone, 3 asphalt
uniform vec4 color_a : source_color = vec4(0.78, 0.76, 0.68, 1.0);
uniform vec4 color_b : source_color = vec4(0.63, 0.69, 0.66, 1.0);
uniform vec4 grout : source_color = vec4(0.36, 0.38, 0.36, 1.0);
varying vec3 world_pos;

float grain_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 tile = (p + vec2(0.6)) / 0.6;
	float blend_ratio = mod(floor(tile.x) + floor(tile.y), 2.0);
	vec3 finish = mix(color_a.rgb, color_b.rgb, blend_ratio);
	float seam = 0.0;
	if (surface_kind == 1) {
		float row = floor(p.y / 0.45);
		tile = vec2((p.x + mod(row, 3.0) * 0.65) / 2.55, p.y / 0.45);
		float tint = grain_hash(floor(tile));
		float grain = sin(p.y * 72.0 + sin(p.x * 2.2) * 0.72) * 0.025;
		finish = mix(color_a.rgb, color_b.rgb, tint) * (1.0 + grain);
	} else if (surface_kind == 2) {
		tile = vec2((p.x + mod(floor(p.y / 0.62), 2.0) * 0.52) / 1.04, p.y / 0.62);
		finish = mix(color_a.rgb, color_b.rgb, grain_hash(floor(tile)));
	} else if (surface_kind == 3) {
		finish = mix(color_a.rgb, color_b.rgb, grain_hash(floor(p * 5.0)) * 0.16);
	}
	if (surface_kind != 3) {
		vec2 f = fract(tile);
		vec2 edge = min(f, 1.0 - f);
		vec2 aa = max(fwidth(tile), vec2(0.0005));
		float width = surface_kind == 1 ? 0.014 : 0.023;
		seam = 1.0 - min(smoothstep(width-aa.x, width+aa.x, edge.x),
			smoothstep(width-aa.y, width+aa.y, edge.y));
		finish = mix(finish, grout.rgb, seam * 0.78);
	}
	ALBEDO = finish;
	ROUGHNESS = 0.89;
	SPECULAR = 0.16;
}
