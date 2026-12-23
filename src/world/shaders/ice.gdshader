shader_type spatial;
// Lake ice (IceView). It must read as ice, not as water or a painted blotch: a dark, clear
// sheet over the deep middle that pales towards the bank, long white cracks with a frosted
// halo, snow banked against the shore and blown across the ice in streaks along the wind,
// frozen bubbles near the edge, and the low sun glancing off the polish (a wide sheen when
// the player looks towards the sun, sharp glints everywhere it reaches).

uniform sampler2D cracks : filter_linear_mipmap, repeat_enable;
uniform sampler2D drifts : filter_linear_mipmap, repeat_enable;
uniform vec3 deep_ice : source_color = vec3(0.11, 0.21, 0.27);
uniform vec3 bank_ice : source_color = vec3(0.46, 0.63, 0.7);
uniform vec3 frost_colour : source_color = vec3(0.84, 0.92, 0.97);
uniform vec3 snow_colour : source_color = vec3(0.93, 0.95, 0.98);
// Direction the snow was blown in (world x, z).
uniform vec2 wind = vec2(0.8, 0.6);

// 0 at the bank, 1 three cells out (IceView.BANK_REACH).
varying float bank;
varying vec3 world_pos;
// How polished this point is (no snow, no frost) and a tilted micro facet for the glints.
varying float polish;
varying vec3 facet;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	bank = COLOR.r;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 along = normalize(wind);
	vec2 q = vec2(dot(p, along), dot(p, vec2(-along.y, along.x)));
	float open = smoothstep(0.05, 1.0, bank);
	vec3 ice = mix(bank_ice, deep_ice, open);
	// Slow changes of thickness inside the sheet, never patches of another colour.
	ice *= 0.92 + 0.16 * texture(drifts, p * 0.045).r;
	// Bubbles frozen in near the bank.
	float bubble = step(0.79, texture(drifts, p * 1.9).r) * (1.0 - open) * 0.45;
	// Cracks: long main cracks with a frosted halo, and fine ones between them.
	float main = texture(cracks, p * 0.065).r;
	float fine = texture(cracks, p * 0.17 + 0.37).r;
	float crack = 1.0 - smoothstep(0.0, 0.03, main);
	float hair = (1.0 - smoothstep(0.0, 0.022, fine)) * 0.55;
	float halo = (1.0 - smoothstep(0.0, 0.16, main)) * 0.22;
	float frost = max(max(crack, hair), max(halo, bubble));
	ice = mix(ice, frost_colour, frost);
	// Snow: banked against the shore, ragged where the wind combed it, and long streaks
	// blown out over the ice.
	float comb = texture(drifts, q * vec2(0.03, 0.2)).r;
	float banked = 1.0 - smoothstep(0.1, 0.42, bank + (comb - 0.5) * 0.4);
	float blown = smoothstep(0.64, 0.75, comb) * (1.0 - 0.5 * open);
	float snow = clamp(max(banked, blown * 0.9), 0.0, 1.0);
	ALBEDO = mix(ice, snow_colour * (0.95 + 0.05 * comb), snow);
	ROUGHNESS = mix(0.04, 0.7, max(snow, frost * 0.6));
	SPECULAR = mix(0.62, 0.3, snow);
	polish = (1.0 - snow) * (1.0 - frost * 0.7);
	vec2 cell = floor(p * 9.0);
	vec3 tilt = vec3(hash2(cell) - 0.5, 0.0, hash2(cell + 17.3) - 0.5) * 0.9;
	float sparkle = step(0.9, hash2(cell + 41.7));
	facet = normalize((VIEW_MATRIX * vec4(vec3(0.0, 1.0, 0.0) + tilt, 0.0)).xyz) * sparkle;
}

void light() {
	float facing = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	vec3 lit = ATTENUATION * LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += facing * lit;
	vec3 halfway = normalize(LIGHT + VIEW);
	float glare = pow(clamp(dot(NORMAL, halfway), 0.0, 1.0), 400.0) * 6.0;
	// The low sun seen across the ice: a wide warm sheen on the side facing the sun.
	vec3 mirrored = reflect(-VIEW, NORMAL);
	float sheen = pow(clamp(dot(mirrored, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 5.0) * 0.55;
	float glint = 0.0;
	if (dot(facet, facet) > 0.5) {
		glint = pow(clamp(dot(facet, halfway), 0.0, 1.0), 60.0) * 4.0;
	}
	SPECULAR_LIGHT += (glare + sheen + glint) * polish * lit;
}
