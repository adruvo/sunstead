shader_type spatial;
render_mode cull_disabled;
// Sea around the island: teal over the shelf, deep blue further out, foam where the water
// meets the shore, two scrolling normal maps for small waves.

uniform sampler2D depth_texture : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D wave_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_noise : filter_linear_mipmap, repeat_enable;
uniform vec4 shallow : source_color = vec4(0.243, 0.612, 0.596, 1.0);
uniform vec4 deep : source_color = vec4(0.09, 0.282, 0.353, 1.0);
uniform vec4 foam_colour : source_color = vec4(0.97, 0.95, 0.9, 1.0);
uniform float depth_range = 1.4;
uniform float foam_width = 0.22;
uniform float wave_speed = 0.02;
uniform float motion = 1.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * wave_speed * motion;
	vec2 uv = world_pos.xz * 0.09;
	vec3 n = mix(texture(wave_a, uv + vec2(t, t * 0.6)).rgb,
		texture(wave_b, uv * 1.7 - vec2(t * 0.8, -t * 0.4)).rgb, 0.5);

	float raw = texture(depth_texture, SCREEN_UV).r;
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	vec4 view = INV_PROJECTION_MATRIX * ndc;
	view.xyz /= view.w;
	vec3 floor_world = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xyz;
	float depth = max(world_pos.y - floor_world.y, 0.0);
	float shade = clamp(depth / depth_range, 0.0, 1.0);

	vec3 behind = texture(screen_texture, SCREEN_UV + (n.xy - 0.5) * 0.015 * (1.0 - shade)).rgb;
	vec3 body = mix(shallow.rgb, deep.rgb, smoothstep(0.0, 1.0, shade));
	vec3 colour = mix(behind * shallow.rgb * 1.4, body, smoothstep(0.0, 0.55, shade));

	float edge = 1.0 - smoothstep(0.0, foam_width, depth);
	float ripple = texture(foam_noise, world_pos.xz * 0.35 + vec2(t * 3.0, 0.0)).r;
	float band = sin(depth * 22.0 - TIME * 1.6 * motion) * 0.5 + 0.5;
	float foam = clamp(edge * (0.55 + 0.45 * band) - ripple * 0.35, 0.0, 1.0);
	colour = mix(colour, foam_colour.rgb, smoothstep(0.15, 0.5, foam));

	ALBEDO = colour;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 0.6;
	ROUGHNESS = mix(0.06, 0.6, foam);
	SPECULAR = 0.55;
}
