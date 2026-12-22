shader_type spatial;
// Every building, tree and stone of the island in one material: albedo and roughness come
// per vertex (from the named materials in materials.gd), UV2.x picks the grey detail layer
// (plaster, grain, courses, tiles, leaves, cloth) and UV2.y carries flags (1 window glass,
// 2 foliage). One draw call per mesh instead of one per named material.

uniform sampler2DArray details : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normals : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float detail_scale = 1.5;
uniform float normal_depth = 0.6;
uniform vec3 glow_colour : source_color = vec3(1.0, 0.70, 0.36);
// Lamps behind the windows: 0 by day, 1 at dusk.
uniform float glow = 0.0;

varying flat float layer;
varying flat float flags;

void vertex() {
	layer = UV2.x;
	flags = UV2.y;
}

void fragment() {
	vec3 uvw = vec3(UV * detail_scale, layer);
	vec3 albedo = COLOR.rgb * texture(details, uvw).rgb;
	ALBEDO = albedo;
	ROUGHNESS = COLOR.a;
	NORMAL_MAP = texture(normals, uvw).rgb;
	NORMAL_MAP_DEPTH = normal_depth;
	float glass = 1.0 - step(0.5, abs(flags - 1.0));
	float foliage = 1.0 - step(0.5, abs(flags - 2.0));
	EMISSION = glow_colour * glow * 2.2 * glass;
	SPECULAR = mix(0.5, 0.8, glass);
	RIM = 0.35 * foliage;
	RIM_TINT = 0.6;
	BACKLIGHT = min(albedo * 1.2, vec3(1.0)) * 0.35 * foliage;
}
