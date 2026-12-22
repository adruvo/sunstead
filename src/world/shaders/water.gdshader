shader_type spatial;
render_mode cull_disabled;
// Sea around the island. The colour follows the real depth of the water over the sea bed
// (TerrainMesh lets it fall away from the coast): clear and pale over the sand, teal over
// the shelf, deep blue further out. Caustic light plays in the shallows. Shore foam is a
// ragged band whose width wanders along the coast, plus wave lines that run in and fade,
// broken up by noise so no stretch of shore looks like the next.

uniform sampler2D depth_texture : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D wave_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D wave_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_noise : filter_linear_mipmap, repeat_enable;
uniform vec4 clear_shallow : source_color = vec4(0.42, 0.78, 0.72, 1.0);
uniform vec4 shallow : source_color = vec4(0.243, 0.612, 0.596, 1.0);
uniform vec4 deep : source_color = vec4(0.09, 0.282, 0.353, 1.0);
uniform vec4 abyss : source_color = vec4(0.06, 0.2, 0.28, 1.0);
uniform vec4 foam_colour : source_color = vec4(0.97, 0.96, 0.92, 1.0);
uniform float foam_width = 0.2;
uniform float wave_speed = 0.02;
uniform float motion = 1.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float noise(vec2 p) {
	return texture(foam_noise, p).r;
}

void fragment() {
	float t = TIME * motion;
	float drift = t * wave_speed;
	vec2 uv = world_pos.xz * 0.09;
	vec3 n = mix(texture(wave_a, uv + vec2(drift, drift * 0.6)).rgb,
		texture(wave_b, uv * 1.7 - vec2(drift * 0.8, -drift * 0.4)).rgb, 0.5);

	float raw = texture(depth_texture, SCREEN_UV).r;
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	vec4 view = INV_PROJECTION_MATRIX * ndc;
	view.xyz /= view.w;
	vec3 floor_world = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xyz;
	float depth = max(world_pos.y - floor_world.y, 0.0);

	// Body colour by depth, and the bed seen through the shallows.
	vec3 body = mix(clear_shallow.rgb, shallow.rgb, smoothstep(0.0, 0.7, depth));
	body = mix(body, deep.rgb, smoothstep(0.6, 2.6, depth));
	body = mix(body, abyss.rgb, smoothstep(2.6, 6.5, depth));
	float clarity = 1.0 - smoothstep(0.0, 1.1, depth);
	vec2 bend = (n.xy - 0.5) * 0.02 * clarity;
	vec3 behind = texture(screen_texture, SCREEN_UV + bend).rgb;
	vec3 colour = mix(body, behind * clear_shallow.rgb * 1.5, clarity * 0.75);

	// Caustics: two drifting noise fields, bright where they cross.
	vec2 cp = world_pos.xz * 0.55;
	float c1 = noise(cp + vec2(t * 0.012, t * 0.008));
	float c2 = noise(cp * 1.3 - vec2(t * 0.01, -t * 0.014) + 0.37);
	float caustic = pow(1.0 - abs(c1 - c2), 14.0);
	colour += vec3(0.9, 1.0, 0.95) * caustic * 0.22 * (1.0 - smoothstep(0.05, 1.2, depth));

	// Foam: ragged shore band of wandering width, and wave lines that run in and fade.
	float along = noise(world_pos.xz * 0.045 + vec2(t * 0.004, 0.0));
	float width = foam_width * (0.45 + 1.3 * along);
	float band = 1.0 - smoothstep(0.0, width, depth);
	float phase = depth * 9.0 / max(width * 4.0, 0.05) - t * 0.9 + along * 9.0;
	float lines = smoothstep(0.72, 0.98, sin(phase)) * (1.0 - smoothstep(width, width * 4.0, depth));
	float breakup = noise(world_pos.xz * 0.7 + vec2(t * 0.03, -t * 0.02));
	float speckle = noise(world_pos.xz * 2.3 - vec2(t * 0.05, t * 0.03));
	float foam = band * (0.55 + 0.6 * breakup) + lines * smoothstep(0.35, 0.65, breakup) * 0.85;
	foam = smoothstep(0.38, 0.62, foam - speckle * 0.3);
	colour = mix(colour, foam_colour.rgb, foam * 0.92);

	ALBEDO = colour;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = mix(0.6, 0.25, clarity);
	ROUGHNESS = mix(0.05, 0.6, foam);
	SPECULAR = 0.55;
}
