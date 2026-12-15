shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.04, 0.18, 0.28);
uniform vec3 shallow_color : source_color = vec3(0.10, 0.46, 0.52);
uniform float wave_speed = 0.35;

void fragment() {
	float w = sin(UV.x * 40.0 + TIME * wave_speed) * cos(UV.y * 40.0 - TIME * wave_speed);
	ALBEDO = mix(deep_color, shallow_color, 0.5 + 0.25 * w);
	ROUGHNESS = 0.08;
	METALLIC = 0.15;
	SPECULAR = 0.9;
}
