shader_type spatial;
// Lake ice (IceView): clear blue-grey ice with white crack lines, wind-blown snow drifts
// lying on it in patches and a polished, sky-reflecting surface between them.

uniform sampler2D cracks : filter_linear_mipmap, repeat_enable;
uniform sampler2D drifts : filter_linear_mipmap, repeat_enable;
uniform vec3 deep_ice : source_color = vec3(0.42, 0.58, 0.68);
uniform vec3 pale_ice : source_color = vec3(0.74, 0.84, 0.9);
uniform vec3 snow_colour : source_color = vec3(0.93, 0.95, 0.98);

void fragment() {
	vec2 p = UV * 0.12;
	float body = texture(drifts, p * 2.3).r;
	vec3 ice = mix(deep_ice, pale_ice, smoothstep(0.3, 0.75, body));
	float crack = 1.0 - smoothstep(0.0, 0.06, texture(cracks, p).r);
	float fine = 1.0 - smoothstep(0.0, 0.04, texture(cracks, p * 3.1 + 0.37).r);
	ice = mix(ice, vec3(0.9, 0.95, 1.0), crack * 0.7 + fine * 0.3);
	float drift = smoothstep(0.52, 0.66, texture(drifts, p).r);
	ALBEDO = mix(ice, snow_colour, drift);
	ROUGHNESS = mix(0.08, 0.6, drift);
	SPECULAR = mix(0.75, 0.4, drift);
	METALLIC = 0.0;
}
