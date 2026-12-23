shader_type spatial;

uniform float clock;
uniform vec2 upper;
uniform vec2 lower;
uniform vec2 half_size;
varying vec2 river_pos;

void vertex() {
	river_pos = VERTEX.xz;
}

float hash(vec2 p) {
	vec3 h = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float noise(vec2 p) {
	vec2 id = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(id), hash(id + vec2(1,0)), f.x),
			   mix(hash(id + vec2(0,1)), hash(id + vec2(1)), f.x), f.y);
}

// The current strikes the left edge and fans out behind each raft.
vec2 wake(vec2 p, float chop) {
	vec2 d = abs(p) - half_size;
	float rim = length(max(d, vec2(0.0)));
	float tail = max(0.0, p.x - half_size.x);
	float spread = d.y - tail * 0.16 + chop * 0.42;
	float wash = smoothstep(0.0, 1.2, tail) * (1.0 - smoothstep(1.0, 9.0, tail));
	float bow = (1.0 - smoothstep(0.0, 0.7, rim + chop * 0.36)) * step(p.x, -half_size.x + 0.2);
	float foam = bow + wash * (1.0 - smoothstep(0.0, 0.46, abs(spread)));
	return vec2(wash * (1.0 - smoothstep(-0.1, 0.9, spread)), foam);
}

void fragment() {
	vec2 p = river_pos;
	vec2 flow = vec2(p.x - clock * 2.4, p.y);
	float swell = noise(flow * vec2(0.31, 0.58));
	float ripple = noise(flow * vec2(1.5, 4.0) + swell * 3.2);
	float chop = noise((flow - vec2(clock, 0.0)) * vec2(5.2, 9.0) + ripple) - 0.5;
	vec2 wave = wake(p - upper, chop) + wake(p - lower, chop);
	float shoal = smoothstep(4.4, 10.0, abs(p.y) + swell * 2.4);
	vec3 color = mix(vec3(0.004, 0.105, 0.19), vec3(0.014, 0.51, 0.47), 0.54 * swell + 0.46 * shoal);
	color += vec3(0.01, 0.09, 0.10) * (ripple + chop * 0.32);
	color = mix(color, vec3(0.18, 0.86, 0.78), wave.x * (0.46 + ripple * 0.35));
	float glint = smoothstep(0.92, 1.12, ripple + 0.55 * chop);
	color = mix(color, vec3(0.72, 1.0, 0.96), clamp(wave.y * (0.6 + chop) + glint * 0.6, 0.0, 1.0));
	ALBEDO = color;
	ROUGHNESS = 0.46;
}
