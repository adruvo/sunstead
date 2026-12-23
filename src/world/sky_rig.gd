class_name SkyRig
extends Node3D
## Sun, sky, fog and post effects. The sun follows a SunPath and an hour; colours come
## from the lighting table in docs/art-bible.md. Graphics settings change only this node.

## elevation (degrees): [sun colour, sky top, horizon, ambient energy]
const MORNING: Array[Array] = [
	[-4.0, Color("3a3f66"), Color("1d2442"), Color("5a4775"), 0.18],
	[3.0, Color("ffb36b"), Color("6f87b8"), Color("f4b27c"), 0.35],
	[20.0, Color("ffe1b0"), Color("7ca6d8"), Color("e9d6bc"), 0.45],
	[44.0, Color("fff3de"), Color("6ea2da"), Color("d8e3ea"), 0.55],
]
const EVENING: Array[Array] = [
	[-4.0, Color("3a3f66"), Color("1d2442"), Color("5a4775"), 0.18],
	[3.0, Color("ff7b45"), Color("4a5888"), Color("e77b55"), 0.3],
	[10.0, Color("ff9f5a"), Color("5d74a8"), Color("f29b66"), 0.4],
	[33.0, Color("ffd99a"), Color("6e9bd0"), Color("f0d2a6"), 0.5],
	[44.0, Color("fff3de"), Color("6ea2da"), Color("d8e3ea"), 0.55],
]
const SHADOW_SIZES: Array[int] = [2048, 4096, 8192]
## Share of the day's noon elevation from which a low winter sun counts as full daylight.
const FULL_DAY_SHARE: float = 0.6

var light: DirectionalLight3D
var environment: Environment
var _sky: ProceduralSkyMaterial
var _glow_wanted: bool = true
## Season tints (src/data/seasons.gd look): the sun and the sky lean toward them.
var _sun_tint: Color = Color.WHITE
var _sun_share: float = 0.0
var _sky_tint: Color = Color.WHITE
var _sky_share: float = 0.0


func _ready() -> void:
	_sky = ProceduralSkyMaterial.new()
	_sky.sun_angle_max = 6.0
	_sky.sun_curve = 0.08
	_sky.ground_bottom_color = Color("17485a")
	_sky.ground_horizon_color = Color("3e9c98")
	var sky: Sky = Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.05
	environment.ssao_radius = 1.4
	environment.ssao_intensity = 1.6
	environment.ssao_power = 1.4
	environment.ssao_light_affect = 0.15
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.04
	environment.glow_hdr_threshold = 1.1
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_depth_begin = 62.0
	environment.fog_depth_end = 190.0
	environment.fog_sun_scatter = 0.25
	environment.fog_aerial_perspective = 0.35
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.08
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	light = DirectionalLight3D.new()
	light.name = "Sun"
	light.shadow_enabled = true
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	light.directional_shadow_max_distance = 80.0
	light.directional_shadow_blend_splits = true
	light.shadow_bias = 0.03
	light.shadow_normal_bias = 1.2
	light.light_angular_distance = 0.8
	add_child(light)
	apply_settings(Settings.data)


## Points the sun along the path at a solar hour and colours the sky for it.
func set_sun(path: SunPath, hour: float) -> void:
	var toward_sun: Vector3 = path.direction_at_hour(hour)
	var elevation: float = rad_to_deg(asin(clampf(toward_sun.y, -1.0, 1.0)))
	var stops: Array[Array] = MORNING if hour < 12.0 else EVENING
	var row: Array = _blend(stops, elevation)
	# Full daylight is reached at 20 degrees, or on a winter day whose sun never climbs that
	# high at FULL_DAY_SHARE of its noon height: a December afternoon is daylight, not dusk.
	var full: float = clampf(noon_elevation(path) * FULL_DAY_SHARE, 6.0, 20.0)
	var day: float = clampf(remap(elevation, 2.0, full, 0.0, 1.0), 0.0, 1.0)
	light.light_color = _colour(row, 0).lerp(_sun_tint, _sun_share * day)
	light.light_energy = clampf(remap(elevation, -1.0, minf(full, 12.0), 0.0, 1.15), 0.0, 1.15)
	var lit_direction: Vector3 = toward_sun
	lit_direction.y = maxf(lit_direction.y, 0.02)
	light.look_at_from_position(Vector3.ZERO, -lit_direction.normalized(), Vector3.UP)
	light.visible = elevation > -2.0
	var top: Color = _colour(row, 1).lerp(_sky_tint, _sky_share * day)
	var horizon: Color = _colour(row, 2).lerp(_sky_tint.lightened(0.45), _sky_share * 0.6 * day)
	_sky.sky_top_color = top
	_sky.sky_horizon_color = horizon
	_sky.ground_horizon_color = horizon.lerp(Color("3e9c98"), 0.6)
	environment.ambient_light_energy = _number(row, 3)
	environment.fog_light_color = horizon.lerp(top, 0.4)
	environment.fog_sun_scatter = 0.25 if elevation < 15.0 else 0.1
	var dusk: float = clampf(remap(elevation, 8.0, -2.0, 0.0, 1.0), 0.0, 1.0)
	environment.glow_enabled = _glow_wanted
	environment.glow_intensity = 0.55 + 0.4 * dusk


## Highest elevation of the sun on the path's day, degrees.
static func noon_elevation(path: SunPath) -> float:
	return rad_to_deg(asin(clampf(path.direction_at_hour(12.0).y, -1.0, 1.0)))


func set_season(look: Dictionary) -> void:
	_sun_tint = look["sun_tint"]
	_sun_share = look["sun_share"]
	_sky_tint = look["sky_tint"]
	_sky_share = look["sky_share"]
	# Shade lit by a cool colour instead of only the sky: the long blue shadows of winter.
	var shade: Color = look["shade_tint"]
	var shade_share: float = look["shade_share"]
	environment.ambient_light_color = shade
	environment.ambient_light_sky_contribution = 1.0 - 0.6 * shade_share


func apply_settings(data: SettingsData) -> void:
	environment.ssao_enabled = data.ssao
	environment.ssil_enabled = data.quality == SettingsData.Quality.ULTRA
	_glow_wanted = data.glow
	environment.glow_enabled = data.glow
	var quality: int = clampi(data.shadow_quality, 0, SHADOW_SIZES.size() - 1)
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_SIZES[quality], true)
	light.directional_shadow_mode = (
		DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		if quality == 0
		else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		(
			RenderingServer.SHADOW_QUALITY_SOFT_LOW
			if quality < 2
			else RenderingServer.SHADOW_QUALITY_SOFT_HIGH
		)
	)
	get_viewport().scaling_3d_scale = data.render_scale
	get_viewport().scaling_3d_mode = (
		Viewport.SCALING_3D_MODE_FSR2
		if data.render_scale < 0.99
		else Viewport.SCALING_3D_MODE_BILINEAR
	)


static func _blend(stops: Array[Array], elevation: float) -> Array:
	var first: Array = stops[0]
	if elevation <= _number(first, 0):
		return first.slice(1)
	for index: int in range(1, stops.size()):
		var high: Array = stops[index]
		if elevation <= _number(high, 0):
			var low: Array = stops[index - 1]
			var t: float = inverse_lerp(_number(low, 0), _number(high, 0), elevation)
			return [
				_colour(low, 1).lerp(_colour(high, 1), t),
				_colour(low, 2).lerp(_colour(high, 2), t),
				_colour(low, 3).lerp(_colour(high, 3), t),
				lerpf(_number(low, 4), _number(high, 4), t),
			]
	var last: Array = stops[stops.size() - 1]
	return last.slice(1)


static func _colour(row: Array, index: int) -> Color:
	var colour: Color = row[index]
	return colour


static func _number(row: Array, index: int) -> float:
	var number: float = row[index]
	return number
