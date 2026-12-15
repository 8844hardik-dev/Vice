shader_type spatial;

uniform sampler2D albedo_tex;
uniform sampler2D roughness_tex;
uniform vec3 neon_tint : source_color = vec3(0.95, 0.42, 0.78);

void fragment() {
	vec3 alb = texture(albedo_tex, UV * 8.0).rgb;
	float r = texture(roughness_tex, UV * 8.0).r;
	ALBEDO = alb;
	ROUGHNESS = clamp(r, 0.04, 0.75);
	SPECULAR = 0.85;
	EMISSION = neon_tint * (1.0 - r) * 0.08;
}
