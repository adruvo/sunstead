shader_type spatial;
// Clear glass of the models (Materials.CLEAR): glasshouse panes and lighthouse lanterns.
// See-through face on, more reflective at grazing angles (Schlick fresnel), with a glossy
// highlight of the sun. Vertex colour carries the tint like the model shader; at dusk the
// lit lamps behind the glass warm it (glow).

render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec3 glow_colour : source_color = vec3(1.0, 0.70, 0.36);
uniform float glow = 0.0;
uniform float face_alpha = 0.18;
uniform float edge_alpha = 0.78;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = 0.04 + 0.96 * pow(1.0 - facing, 5.0);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.06;
	METALLIC = 0.0;
	SPECULAR = 0.9;
	ALPHA = mix(face_alpha, edge_alpha, fresnel);
	EMISSION = glow_colour * glow * 0.9 * (0.4 + 0.6 * fresnel);
}
