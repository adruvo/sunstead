shader_type spatial;
// Island ground, view only (the rules never read it). Layers, bottom to top:
// - meadow: moss grass with straw-gold dry patches (more on high, steep ground), lush
//   green in hollows, russet autumn patches, fallen leaves under round trees and needles
//   under pines (vertex colour from TerrainMesh);
// - shore: a beach whose width wanders, shingle where it is narrow, a drift line, wet sand,
//   and a sea bed that darkens with depth;
// - slopes: bare earth on the shoulder, layered rock where it is steep;
// - snow (winter): on flat ground, thinner on slopes and under pines, gone at the tide
//   line, dry grass tips poking through in patches, a faint glitter;
// - village (VillageGround texture): footpaths, trodden yards, contact shade at walls;
// - preview: the shadow fan (hours of shade as a cool tint plus hour-coloured outlines),
//   the cell grid near the cursor and the footprint of the building in hand.

uniform sampler2D grass_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sand_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform float texture_scale = 0.22;
uniform float beach_top = 0.3;
uniform vec3 moss : source_color = vec3(0.435, 0.545, 0.278);
uniform vec3 straw : source_color = vec3(0.6, 0.58, 0.3);
uniform vec3 lush : source_color = vec3(0.31, 0.455, 0.212);
uniform vec3 russet : source_color = vec3(0.61, 0.415, 0.227);
uniform vec3 leaf_gold : source_color = vec3(0.784, 0.518, 0.18);
uniform vec3 leaf_red : source_color = vec3(0.663, 0.29, 0.165);
uniform vec3 needles : source_color = vec3(0.36, 0.3, 0.2);
uniform vec3 flower_white : source_color = vec3(0.95, 0.93, 0.86);
uniform vec3 flower_violet : source_color = vec3(0.62, 0.5, 0.78);
uniform vec3 flower_gold : source_color = vec3(0.95, 0.78, 0.3);
uniform vec3 path_colour : source_color = vec3(0.66, 0.58, 0.45);
uniform vec3 deep_bed : source_color = vec3(0.1, 0.22, 0.25);
// Season (src/data/seasons.gd): share of dry straw and russet in the meadow, how many
// wild flowers bloom.
uniform float dry_amount = 1.0;
uniform float russet_amount = 0.45;
uniform float flower_amount = 1.0;
uniform float snow_amount = 0.0;
uniform vec3 snow_colour : source_color = vec3(0.93, 0.95, 0.98);
uniform vec3 cursor = vec3(0.0, 0.0, -100.0);
uniform float grid_radius = 3.5;
uniform float grid_strength = 0.0;
uniform vec4 footprint = vec4(0.0);
uniform vec4 footprint_colour : source_color = vec4(1.0, 0.85, 0.4, 0.0);
uniform sampler2D village : filter_linear, repeat_disable;
uniform float village_size = 0.0;
uniform sampler2D fan_fill : filter_linear, repeat_disable;
uniform sampler2D fan_lines : filter_linear, repeat_disable;
// x, z of the corner, size, 1 when shown.
uniform vec4 fan_area = vec4(0.0);
uniform vec3 fan_shade : source_color = vec3(0.42, 0.5, 0.82);

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 hints;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	hints = COLOR.rgb;
}

float cell_line(vec2 p) {
	vec2 f = abs(fract(p) - 0.5);
	vec2 w = fwidth(p) * 1.2;
	vec2 lines = smoothstep(vec2(0.5) - w, vec2(0.5), f);
	return max(lines.x, lines.y);
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 uv = world_pos.xz * texture_scale;
	vec3 big = texture(macro, world_pos.xz * 0.025).rgb;
	vec3 small = texture(macro, world_pos.xz * 0.21).rgb;
	float slope = 1.0 - clamp(world_normal.y, 0.0, 1.0);
	float height = world_pos.y;

	// Meadow: the texture gives the grain, the palette gives the colour.
	vec3 grass_tex = texture(grass_colour, uv).rgb;
	float grain = luma(grass_tex) / 0.16;
	float dry = smoothstep(0.42, 0.7, big.g + (height - 1.0) * 0.1 + slope * 0.15);
	vec3 meadow = mix(moss, straw, clamp(dry * 0.8 * dry_amount, 0.0, 1.0));
	meadow = mix(meadow, russet, smoothstep(0.6, 0.78, big.b) * russet_amount);
	meadow = mix(meadow, lush, clamp(hints.r * 1.4, 0.0, 0.85));
	meadow *= 0.9 + 0.22 * small.r;
	vec3 grass = meadow * mix(1.0, grain, 0.75);
	float litter = hints.g * smoothstep(0.35, 0.6, small.g + hints.g * 0.3);
	vec3 leaves = mix(leaf_gold, leaf_red, smoothstep(0.4, 0.6, small.b)) * mix(1.0, grain, 0.5);
	grass = mix(grass, leaves, clamp(litter, 0.0, 0.85));
	grass = mix(grass, needles * mix(1.0, grain, 0.6), smoothstep(0.15, 0.7, hints.b) * 0.7);
	// Wild flowers: bright specks in meadow patches, away from the trees.
	vec3 speck = texture(macro, world_pos.xz * 2.7).rgb;
	float meadow_patch = smoothstep(0.5, 0.68, big.r) * (1.0 - dry * 0.6) * (1.0 - hints.g);
	float bloom_edge = 0.8 - 0.06 * flower_amount;
	float bloom = smoothstep(bloom_edge, bloom_edge + 0.06, speck.r) * meadow_patch;
	bloom *= min(flower_amount, 1.0);
	vec3 petals = mix(flower_white, flower_violet, step(0.5, speck.g));
	petals = mix(petals, flower_gold, step(0.62, speck.b));
	grass = mix(grass, petals, bloom * 0.85);

	// Shore.
	vec3 sand = texture(sand_colour, uv * 1.3).rgb;
	float beach_line = beach_top + (big.b - 0.5) * 0.4;
	float wobble = (small.r - 0.5) * 0.12;
	float fringe = (texture(macro, world_pos.xz * 0.9).g - 0.5) * 0.08;
	float sand_w = 1.0 - smoothstep(beach_line - 0.025, beach_line + 0.02, height + wobble + fringe);
	float lip = smoothstep(beach_line - 0.02, beach_line + 0.03, height + wobble + fringe);
	lip *= 1.0 - smoothstep(beach_line + 0.03, beach_line + 0.12, height + wobble + fringe);
	grass *= 1.0 - lip * 0.25;
	float shingle = (1.0 - smoothstep(0.3, 0.48, big.b)) * smoothstep(0.42, 0.62, small.g);
	shingle *= 1.0 - smoothstep(0.08, 0.18, height);
	vec3 rock = texture(rock_colour, uv * 0.8).rgb;
	sand = mix(sand, rock * 1.1, shingle * 0.5);
	float drift = smoothstep(0.03, 0.0, abs(height - 0.11 - wobble * 0.5)) * smoothstep(0.35, 0.65, small.b);
	sand *= 1.0 - drift * 0.35;

	// Slopes: earth on the shoulder, layered rock where steep.
	vec3 soil = texture(soil_colour, uv).rgb;
	float rock_w = smoothstep(0.26, 0.46, slope + wobble);
	float soil_w = smoothstep(0.15, 0.27, slope + wobble) * (1.0 - rock_w);
	float strata = 0.82 + 0.18 * sin(height * 19.0 + small.r * 5.0);
	rock *= strata * vec3(1.05, 1.0, 0.95);

	vec3 colour = mix(grass, soil * 1.2, soil_w * 0.4);
	colour = mix(colour, rock, rock_w);
	colour = mix(colour, sand, sand_w * (1.0 - rock_w * 0.6));
	float wet = 1.0 - smoothstep(-0.04, 0.07, height);
	colour *= mix(1.0, 0.6, wet);
	colour = mix(colour, deep_bed, smoothstep(-0.3, -3.5, height));

	vec3 glow = vec3(0.0);
	float snow_cover = 0.0;
	if (snow_amount > 0.0) {
		float level = smoothstep(0.4, 0.16, slope + wobble * 0.5);
		float above_tide = smoothstep(0.03, 0.2, height + wobble + fringe);
		float drift = smoothstep(0.2, 0.8, big.g * 0.7 + small.b * 0.5 + 0.1);
		float tips = smoothstep(0.62, 0.9, speck.g * 0.7 + small.r * 0.5) * (1.0 - drift) * 0.55;
		snow_cover = level * above_tide * mix(0.8, 1.0, drift) * (1.0 - hints.b * 0.55);
		snow_cover = clamp(snow_cover - tips, 0.0, 1.0) * snow_amount;
		vec3 snow = snow_colour * (0.94 + 0.06 * small.r);
		colour = mix(colour, snow, snow_cover);
		float glint = step(0.93, texture(macro, world_pos.xz * 11.0).r);
		glow += vec3(0.9, 0.95, 1.0) * glint * snow_cover * 0.18;
	}

	vec3 n_grass = texture(grass_normal, uv).rgb;
	vec3 n_sand = texture(sand_normal, uv * 1.3).rgb;
	vec3 n_rock = texture(rock_normal, uv * 0.8).rgb;
	vec3 n_soil = texture(soil_normal, uv).rgb;
	vec3 n = mix(mix(n_grass, n_soil, soil_w), n_rock, rock_w);
	n = mix(n, n_sand, sand_w);
	n = mix(n, vec3(0.5, 0.5, 1.0), snow_cover * 0.75);
	float rough = mix(mix(0.95, 0.55, wet), 0.62, snow_cover);
	float occlusion = 1.0;

	// Village: paths, yards and contact shade.
	if (village_size > 0.0) {
		vec2 village_uv = world_pos.xz / village_size;
		vec3 v = texture(village, village_uv).rgb;
		float edge = v.r + (small.b - 0.5) * 0.4;
		float path = smoothstep(0.3, 0.7, edge) * (1.0 - wet);
		float verge = smoothstep(0.12, 0.3, edge) * (1.0 - path);
		vec3 trodden = path_colour * mix(1.0, luma(sand) / 0.5, 0.6);
		colour *= 1.0 - verge * 0.12;
		float yard = smoothstep(0.25, 0.95, v.g + (small.g - 0.5) * 0.35) * (1.0 - sand_w);
		colour = mix(colour, mix(colour, trodden * 0.85, 0.55), yard);
		colour = mix(colour, trodden, path);
		n = mix(n, n_soil, path);
		float contact = smoothstep(0.0, 1.0, v.b);
		colour *= 1.0 - 0.42 * contact;
		occlusion = 1.0 - 0.5 * contact;
	}

	if (fan_area.w > 0.5) {
		vec2 fan_uv = (world_pos.xz - fan_area.xy) / fan_area.z;
		if (all(greaterThanEqual(fan_uv, vec2(0.0))) && all(lessThanEqual(fan_uv, vec2(1.0)))) {
			float hours = texture(fan_fill, fan_uv).r;
			float shaded = smoothstep(0.01, 0.05, hours);
			colour *= mix(vec3(1.0), fan_shade, shaded * (0.6 + 0.4 * hours));
			// Strokes over a clear viewport come back premultiplied: undo that so the soft
			// edges fade out instead of darkening.
			vec4 line = texture(fan_lines, fan_uv);
			vec3 paint = line.rgb / max(line.a, 0.002);
			colour = mix(colour, paint, line.a);
			glow += paint * line.a * 0.12;
		}
	}

	float near = 1.0 - smoothstep(grid_radius * 0.4, grid_radius, distance(world_pos.xz, cursor.xz));
	float grid = cell_line(world_pos.xz) * near * grid_strength * (1.0 - wet);
	colour = mix(colour, vec3(1.0, 0.97, 0.88), grid * 0.35);
	vec2 inside = step(footprint.xy, world_pos.xz) * step(world_pos.xz, footprint.zw);
	float fill = inside.x * inside.y * footprint_colour.a;
	colour = mix(colour, footprint_colour.rgb, fill * 0.45);

	ALBEDO = colour;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
	AO = occlusion;
	AO_LIGHT_AFFECT = 0.35;
	EMISSION = glow;
}
