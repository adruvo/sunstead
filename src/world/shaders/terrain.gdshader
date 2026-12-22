shader_type spatial;
// Island ground: sand on the beach, autumn grass inland, rock on steep slopes, wet sand
// under the water. Around the cursor a faint cell grid and the footprint of the building
// in hand are drawn on the ground.

uniform sampler2D grass_colour : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_colour : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_colour : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float texture_scale = 0.22;
uniform float beach_top = 0.3;
uniform vec3 cursor = vec3(0.0, 0.0, -100.0);
uniform float grid_radius = 3.5;
uniform float grid_strength = 0.0;
uniform vec4 footprint = vec4(0.0);
uniform vec4 footprint_colour : source_color = vec4(1.0, 0.85, 0.4, 0.0);
uniform sampler2D fan_texture : filter_linear, repeat_disable;
// x, z of the corner, size, 1 when shown.
uniform vec4 fan_area = vec4(0.0);

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float cell_line(vec2 p) {
	vec2 f = abs(fract(p) - 0.5);
	vec2 w = fwidth(p) * 1.2;
	vec2 lines = smoothstep(vec2(0.5) - w, vec2(0.5), f);
	return max(lines.x, lines.y);
}

void fragment() {
	vec2 uv = world_pos.xz * texture_scale;
	vec2 far_uv = world_pos.xz * 0.031;
	float patch_tone = texture(grass_colour, far_uv).g;
	float slope = 1.0 - clamp(world_normal.y, 0.0, 1.0);
	float wobble = (texture(sand_colour, far_uv * 3.0).r - 0.75) * 0.3;
	float sand_w = 1.0 - smoothstep(beach_top - 0.1, beach_top + 0.05, world_pos.y + wobble);
	float rock_w = smoothstep(0.2, 0.42, slope + wobble * 0.5);
	vec3 grass = texture(grass_colour, uv).rgb * mix(0.85, 1.12, patch_tone);
	vec3 sand = texture(sand_colour, uv * 1.3).rgb;
	vec3 rock = texture(rock_colour, uv * 0.8).rgb;
	vec3 colour = mix(grass, sand, sand_w);
	colour = mix(colour, rock, rock_w * (1.0 - sand_w * 0.7));
	float wet = 1.0 - smoothstep(-0.05, 0.06, world_pos.y);
	colour *= mix(1.0, 0.62, wet);
	vec3 n_grass = texture(grass_normal, uv).rgb;
	vec3 n_sand = texture(sand_normal, uv * 1.3).rgb;
	vec3 n_rock = texture(rock_normal, uv * 0.8).rgb;
	vec3 n = mix(mix(n_grass, n_sand, sand_w), n_rock, rock_w);

	float near = 1.0 - smoothstep(grid_radius * 0.4, grid_radius, distance(world_pos.xz, cursor.xz));
	float grid = cell_line(world_pos.xz) * near * grid_strength * (1.0 - wet);
	colour = mix(colour, vec3(1.0, 0.97, 0.88), grid * 0.35);
	if (fan_area.w > 0.5) {
		vec2 fan_uv = (world_pos.xz - fan_area.xy) / fan_area.z;
		if (all(greaterThanEqual(fan_uv, vec2(0.0))) && all(lessThanEqual(fan_uv, vec2(1.0)))) {
			vec4 fan = texture(fan_texture, fan_uv);
			colour = mix(colour, fan.rgb / max(fan.a, 0.001), clamp(fan.a * 0.9, 0.0, 0.8));
		}
	}
	vec2 inside = step(footprint.xy, world_pos.xz) * step(world_pos.xz, footprint.zw);
	float fill = inside.x * inside.y * footprint_colour.a;
	colour = mix(colour, footprint_colour.rgb, fill * 0.45);

	ALBEDO = colour;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = mix(0.95, 0.55, wet);
	SPECULAR = 0.3;
}
