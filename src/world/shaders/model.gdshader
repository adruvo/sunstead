shader_type spatial;
// Every building, tree and stone of the island in one material: albedo and roughness come
// per vertex (from the named materials in materials.gd), UV2.x picks the grey detail layer
// (plaster, grain, courses, tiles, leaves, cloth) and UV2.y carries flags (1 window glass,
// 2 foliage, 3 a deciduous crown that follows the season, 4 a crown that follows it in one
// colour and never flowers, the great willow, 5 turf that holds snow on steep sides). One
// draw call per mesh instead
// of one per named material. In winter snow lies on what faces up, except on the bare
// willow (flag 4), which turns into a mass of golden hanging twigs with only a dusting.

uniform sampler2DArray details : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normals : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float detail_scale = 1.5;
uniform float normal_depth = 0.6;
uniform vec3 glow_colour : source_color = vec3(1.0, 0.70, 0.36);
// Lamps behind the windows: 0 by day, 1 at dusk.
uniform float glow = 0.0;
// Season of the deciduous crowns (flag 3): 0 keeps the modelled autumn colours, 1 paints
// each tree in one of three season colours; blossom is the share of trees in flower.
uniform float crown_mix = 0.0;
uniform vec3 crown_a : source_color = vec3(0.8, 0.6, 0.2);
uniform vec3 crown_b : source_color = vec3(0.66, 0.29, 0.16);
uniform vec3 crown_c : source_color = vec3(0.78, 0.45, 0.18);
uniform float blossom = 0.0;
uniform vec3 blossom_colour : source_color = vec3(0.96, 0.86, 0.88);
// Winter: snow on every surface that faces up (roofs, crowns, ledges), broken at the edge
// by the detail map so it lies in clumps; never on window glass.
uniform float snow = 0.0;
uniform vec3 snow_colour : source_color = vec3(0.93, 0.95, 0.98);
// Winter twigs of the bare willow: young weeping willow shoots are gold, the gaps dark.
uniform vec3 twig_colour : source_color = vec3(0.78, 0.6, 0.26);
uniform vec3 twig_shadow : source_color = vec3(0.3, 0.22, 0.14);

varying flat float layer;
varying flat float flags;
varying flat float tree_pick;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float luma_of(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void vertex() {
	layer = UV2.x;
	flags = UV2.y;
	tree_pick = hash2(floor(MODEL_MATRIX[3].xz * 4.0));
}

void fragment() {
	vec3 uvw = vec3(UV * detail_scale, layer);
	vec3 detail = texture(details, uvw).rgb;
	vec3 albedo = COLOR.rgb * detail;
	float plain = 1.0 - step(0.5, abs(flags - 4.0));
	float crown = max(1.0 - step(0.5, abs(flags - 3.0)), plain);
	if (crown > 0.5 && crown_mix > 0.0) {
		vec3 pick = tree_pick < 0.34 ? crown_a : (tree_pick < 0.67 ? crown_b : crown_c);
		pick = mix(pick, crown_a, plain);
		vec3 seasonal = pick * detail;
		float flowering = step(1.0 - blossom, fract(tree_pick * 7.31)) * (1.0 - plain);
		float speck = step(0.62, hash2(floor(UV * 26.0)));
		seasonal = mix(seasonal, blossom_colour * (0.85 + 0.15 * detail), flowering * speck);
		albedo = mix(albedo, seasonal, crown_mix);
	}
	// The bare willow in snow: hanging strands (thin streaks down the crown, broken by a hash
	// per column) instead of a white cap.
	float bare = plain * snow;
	if (bare > 0.0) {
		vec2 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
		float column = floor((UV.x + world.x * 0.7 + world.y * 0.4) * 90.0);
		float strand = step(0.42, hash2(vec2(column, floor(UV.y * 6.0 + hash2(vec2(column, 3.0)) * 6.0))));
		vec3 twigs = mix(twig_shadow, twig_colour * (0.8 + 0.4 * hash2(vec2(column, 7.0))), strand);
		albedo = mix(albedo, twigs * (0.85 + 0.3 * luma_of(detail)), bare);
	}
	ALBEDO = albedo;
	ROUGHNESS = COLOR.a;
	NORMAL_MAP = texture(normals, uvw).rgb;
	NORMAL_MAP_DEPTH = normal_depth;
	float glass = 1.0 - step(0.5, abs(flags - 1.0));
	float foliage = max(1.0 - step(0.5, abs(flags - 2.0)), crown);
	float cover = 0.0;
	if (snow > 0.0) {
		vec3 world_normal = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float clump = luma_of(detail) - 0.5;
		float turf = 1.0 - step(0.5, abs(flags - 5.0));
		float lowest = mix(0.42, -0.05, turf);
		cover = smoothstep(lowest, lowest + 0.3, world_normal.y + clump * 0.45);
		cover *= snow * (1.0 - glass) * (1.0 - 0.8 * plain);
		ALBEDO = mix(albedo, snow_colour * (0.92 + 0.08 * luma_of(detail)), cover);
		ROUGHNESS = mix(COLOR.a, 0.6, cover);
	}
	EMISSION = glow_colour * glow * 2.2 * glass;
	SPECULAR = mix(0.5, 0.8, glass);
	RIM = 0.35 * foliage * (1.0 - cover);
	RIM_TINT = 0.6;
	BACKLIGHT = min(albedo * 1.2, vec3(1.0)) * 0.35 * foliage * (1.0 - cover);
}
