shader_type spatial;
// Every building, tree and stone of the island in one material: albedo and roughness come
// per vertex (from the named materials in materials.gd), UV2.x picks the grey detail layer
// (plaster, grain, courses, tiles, leaves, cloth) and UV2.y carries flags (1 window glass,
// 2 foliage, 3 a deciduous crown that follows the season, 4 a crown that follows it in one
// colour and never flowers, the great willow, 5 turf that holds snow on steep sides). One
// draw call per mesh instead of one per named material. In winter snow lies on what faces
// up.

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
// The great willow's crown (flag 4) in every season, autumn included. It reads as leaf
// clumps: cells of world space, each a mix of the willow colour and its accent with its
// own brightness, darker in the creases between them; a share of the clumps keeps the
// summer green (late leaves in autumn).
uniform vec3 willow_colour : source_color = vec3(0.61, 0.69, 0.33);
uniform vec3 willow_accent : source_color = vec3(0.5, 0.6, 0.24);
uniform vec3 willow_green : source_color = vec3(0.49, 0.6, 0.26);
uniform float willow_green_share = 0.0;
uniform float willow_clump_scale = 4.2;
uniform vec3 blossom_colour : source_color = vec3(0.96, 0.86, 0.88);
// Winter: snow on every surface that faces up (roofs, crowns, ledges), broken at the edge
// by the detail map so it lies in clumps; never on window glass.
uniform float snow = 0.0;
uniform vec3 snow_colour : source_color = vec3(0.93, 0.95, 0.98);

varying flat float layer;
varying flat float flags;
varying flat float tree_pick;
varying vec3 world_pos;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float luma_of(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 hash3(vec3 p) {
	p = vec3(
		dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)),
		dot(p, vec3(113.5, 271.9, 124.6))
	);
	return fract(sin(p) * 43758.5453);
}

// Cellular noise: x the distance to the nearest cell point, y to the second nearest, z a
// random value of the nearest cell.
vec3 cells(vec3 p) {
	vec3 base = floor(p);
	float first = 8.0;
	float second = 8.0;
	float pick = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 cell = base + vec3(float(x), float(y), float(z));
				vec3 point = hash3(cell);
				float d = length(cell + point - p);
				if (d < first) {
					second = first;
					first = d;
					pick = fract(point.x * 7.13 + point.z * 3.71);
				} else if (d < second) {
					second = d;
				}
			}
		}
	}
	return vec3(first, second, pick);
}

vec3 willow_clumps(vec3 detail) {
	vec3 c = cells(world_pos * willow_clump_scale);
	vec3 tone = mix(willow_colour, willow_accent, smoothstep(0.25, 0.75, c.z));
	tone = mix(tone, willow_green, step(1.0 - willow_green_share, fract(c.z * 5.17)));
	float crease = smoothstep(0.0, 0.45, c.y - c.x);
	float shade = (0.88 + 0.18 * fract(c.z * 11.3)) * mix(0.8, 1.0, crease);
	return tone * detail * shade;
}

void vertex() {
	layer = UV2.x;
	flags = UV2.y;
	tree_pick = hash2(floor(MODEL_MATRIX[3].xz * 4.0));
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 uvw = vec3(UV * detail_scale, layer);
	vec3 detail = texture(details, uvw).rgb;
	vec3 albedo = COLOR.rgb * detail;
	float plain = 1.0 - step(0.5, abs(flags - 4.0));
	float crown = max(1.0 - step(0.5, abs(flags - 3.0)), plain);
	if (plain > 0.5) {
		albedo = willow_clumps(detail);
	} else if (crown > 0.5 && crown_mix > 0.0) {
		vec3 pick = tree_pick < 0.34 ? crown_a : (tree_pick < 0.67 ? crown_b : crown_c);
		vec3 seasonal = pick * detail;
		float flowering = step(1.0 - blossom, fract(tree_pick * 7.31));
		float speck = step(0.62, hash2(floor(UV * 26.0)));
		seasonal = mix(seasonal, blossom_colour * (0.85 + 0.15 * detail), flowering * speck);
		albedo = mix(albedo, seasonal, crown_mix);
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
		cover *= snow * (1.0 - glass);
		ALBEDO = mix(albedo, snow_colour * (0.92 + 0.08 * luma_of(detail)), cover);
		ROUGHNESS = mix(COLOR.a, 0.6, cover);
	}
	EMISSION = glow_colour * glow * 2.2 * glass;
	SPECULAR = mix(0.5, 0.8, glass);
	RIM = 0.35 * foliage * (1.0 - cover);
	RIM_TINT = 0.6;
	BACKLIGHT = min(albedo * 1.2, vec3(1.0)) * 0.35 * foliage * (1.0 - cover);
}
