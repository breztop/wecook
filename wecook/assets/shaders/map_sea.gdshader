shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D coast : filter_linear_mipmap, repeat_disable;
uniform sampler2D waves : filter_linear_mipmap, repeat_enable;
uniform vec2 coast_origin;
uniform vec2 coast_size;
uniform float coast_range;
uniform bool sunset = false;
// Dynamic sandy shore reuses the same wave, reflection and foam shading.
uniform bool tidal_beach = false;
uniform float tide : hint_range(0.0,1.0) = 0.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float t = TIME;
	vec2 drift = vec2(0.016, -0.011) * t;
	float swell = texture(waves, world * 0.038 + drift).r;
	vec2 uv = world * vec2(0.094, 0.18) + swell * 0.14;
	float chop = texture(waves, uv + drift.yx).r;
	float cross_wave = texture(waves, vec2(uv.x + uv.y, uv.y - uv.x) * 1.35 - drift * 1.9).r;
	float height = 0.15 * swell + 0.054 * chop + 0.027 * cross_wave;

	// Recover a wave normal from screen derivatives in the fixed map view.
	vec2 slope = vec2(dFdx(height), dFdy(height)) /
		max(vec2(length(dFdx(world)), length(dFdy(world))), vec2(0.001));
	vec3 normal = normalize(vec3(-slope.x, 1.0, slope.y));
	vec3 eye = normalize(INV_VIEW_MATRIX[2].xyz);
	vec3 reflection = reflect(-eye, normal);
	float fresnel = pow(1.0 - clamp(dot(eye, normal), 0.0, 1.0), 4.0);

	float depth;
	if (tidal_beach) {
		float shore = mix(9.3,4.2,tide)+0.52*sin(world.y*0.78)+0.2*cos(world.y*1.8);
		float zbank = 6.6+0.47*cos(world.x*0.44)+0.37*sin(world.x*1.15)+max(0.0,-world.x-8.8)*1.62;
		float wet = max(world.x-shore,abs(world.y)-zbank);
		float crest = 0.12*sin(world.y*2.1+t*1.1)+0.06*sin(world.y*4.6-t);
		if (wet < crest) { discard; }
		depth = max(0.0,wet-crest);
	} else {
		float shore = texture(coast, (world - coast_origin) / coast_size).r;
		depth = max(0.0, (1.0 - shore) * coast_range - 0.98);
	}
	float shallows = 1.0 - smoothstep(0.0, 4.8, depth + (swell - 0.5) * 0.65);
	vec3 water = mix(vec3(0.035, 0.25, 0.49), vec3(0.045, 0.48, 0.68), swell);
	water = mix(water, vec3(0.13, 0.76, 0.75), shallows);
	water *= 0.82 + 0.18 * smoothstep(0.0, 0.85, depth);
	vec3 sky = mix(vec3(0.87, 0.96, 1.0), vec3(0.29, 0.59, 0.89), clamp(reflection.y, 0.0, 1.0));
	water = mix(water, sky, 0.09 + 0.65 * fresnel);

	// Broad sky glow and small, broken highlights on the moving crests.
	float sun = max(dot(reflection, normalize(vec3(-0.32, 0.68, -0.73))), 0.0);
	water += vec3(1.0, 0.96, 0.84) * (0.095 * pow(sun, 14.0) + 0.58 * pow(sun, 155.0));
	if (sunset) {
		water *= vec3(0.71, 0.83, 0.94);
		float band = exp(-0.24 * pow(abs(world.x + 4.0 + 1.5 * chop), 2.0));
		water += vec3(1.0, 0.49, 0.21) * (0.12 + band * smoothstep(0.38, 0.72, cross_wave) * 0.65);
	}
	float wave_phase = 0.5 + 0.5 * sin(t * 1.65 + swell * 6.0 + world.x * 0.46);
	float front = 0.08 + 0.34 * wave_phase + (chop - 0.5) * 0.43;
	float foam = 1.0 - smoothstep(front, front + 0.18, depth);
	foam *= 0.32 + 0.62 * smoothstep(0.25, 0.71, cross_wave);
	water = mix(water, vec3(0.88, 1.0, 0.98), foam);
	ALBEDO = OUTPUT_IS_SRGB ? water : pow(water, vec3(2.2));
}
