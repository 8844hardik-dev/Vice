shader_type sky;

uniform vec3 sky_top : source_color = vec3(0.24, 0.26, 0.48);
uniform vec3 sky_horizon : source_color = vec3(0.98, 0.56, 0.34);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.78, 0.58);
uniform float cloud_speed = 0.008;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x),
	           mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), f.x), f.y);
}

void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 col = mix(sky_horizon, sky_top, pow(h, 0.55));
	if (EYEDIR.y > 0.02) {
		vec2 uv = EYEDIR.xz / (EYEDIR.y + 0.18) * 1.4 + TIME * cloud_speed;
		float c = noise(uv) * 0.6 + noise(uv * 2.3) * 0.4;
		float mask = smoothstep(0.48, 0.78, c) * smoothstep(0.02, 0.25, EYEDIR.y);
		col = mix(col, cloud_lit, mask * 0.75);
	}
	COLOR = col;
}
