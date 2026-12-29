class_name Atmosphere
extends Node3D
## Light, fog and sky. One light plays both sun and moon. Weather comes from the ecosystem,
## so the mist you walk through is the same mist the plants grow in.

var env := Environment.new()
var sun := DirectionalLight3D.new()
var fog_on := true                ## only the tools that take pictures turn it off
var _sky := ShaderMaterial.new()
var _far := 40.0                  ## how far shadows reach for a large animal
var _eye := 1.0
var _plain := Plain.light()      ## no light shafts here: thicker simple fog and softer sun take their place

var _shafts := not _plain and _can_draw_shafts()

## Light shafts need a graphics chip that can count inside a picture. Older ones cannot, and the game would close.
## The browser version does not even know the words RenderingDevice and get_rendering_device: written plainly here,
## they stop this whole script there, and the forest goes dark. So they are only asked for by name.
static func _can_draw_shafts() -> bool:
	var server := Engine.get_singleton("RenderingServer")
	if not server.has_method("get_rendering_device") or not ClassDB.class_exists("RenderingDevice"): return false
	var d: Object = server.call("get_rendering_device")
	var word := func(n: String) -> int: return ClassDB.class_get_integer_constant("RenderingDevice", n)
	return d != null and d.call("texture_is_format_supported_for_usage", word.call("DATA_FORMAT_R32_UINT"), word.call("TEXTURE_USAGE_STORAGE_BIT") | word.call("TEXTURE_USAGE_STORAGE_ATOMIC_BIT"))

func setup(quality: int) -> void:
	_sky.shader = preload("res://world/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.03
	env.adjustment_enabled = true
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_sky_affect = 0.0
	env.volumetric_fog_anisotropy = 0.5
	env.volumetric_fog_length = 56.0
	env.volumetric_fog_ambient_inject = 0.5
	env.ssao_radius = 0.7
	env.ssao_intensity = 2.2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.shadow_normal_bias = 1.2
	if _plain: sun.shadow_normal_bias = 2.5; sun.shadow_bias = 0.15
	add_child(sun)
	set_quality(quality)

func set_quality(q: int) -> void:
	env.glow_enabled = q > 0 or not _plain
	env.ssao_enabled = q > 0 and not _plain
	env.volumetric_fog_enabled = q > 0 and _shafts
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q == 2 and not _plain else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_far = ([26.0, 42.0, 58.0] if _plain else [36.0, 55.0, 80.0])[q]
	see_from(_eye)
	RenderingServer.directional_shadow_atlas_set_size([2048, 2048 if _plain else 4096, 4096][q], true)

## Shadows are drawn from small squares. For eyes a finger high these squares must be small as well,
## or the edge of a shadow jumps over a whole leaf with every step. tall: height of the eyes in metres.
func see_from(tall: float) -> void:
	_eye = tall
	sun.directional_shadow_max_distance = _far * lerpf(0.30, 1.0, smoothstep(0.02, 0.35, tall))
	sun.directional_shadow_blend_splits = true

## The colours of a whole day: hour, high sky, low sky, light from all sides and its strength.
const DAY := [
	[0.0, Color(0.010, 0.016, 0.035), Color(0.022, 0.034, 0.055), Color(0.22, 0.34, 0.58), 0.52],
	[4.3, Color(0.010, 0.017, 0.038), Color(0.026, 0.038, 0.062), Color(0.22, 0.34, 0.58), 0.52],
	[5.3, Color(0.045, 0.075, 0.150), Color(0.170, 0.200, 0.270), Color(0.32, 0.42, 0.58), 0.46],
	[6.0, Color(0.16, 0.24, 0.40), Color(0.66, 0.46, 0.36), Color(0.50, 0.50, 0.52), 0.90],
	[7.0, Color(0.30, 0.46, 0.70), Color(1.00, 0.72, 0.42), Color(0.68, 0.66, 0.50), 1.34],
	[8.8, Color(0.36, 0.56, 0.80), Color(0.78, 0.81, 0.63), Color(0.60, 0.74, 0.56), 1.46],
	[12.0, Color(0.28, 0.53, 0.88), Color(0.68, 0.80, 0.74), Color(0.58, 0.73, 0.60), 1.60],
	[14.8, Color(0.34, 0.55, 0.80), Color(0.76, 0.78, 0.60), Color(0.64, 0.73, 0.54), 1.50],
	[16.8, Color(0.34, 0.46, 0.67), Color(0.98, 0.72, 0.42), Color(0.70, 0.65, 0.47), 1.38],
	[18.0, Color(0.22, 0.26, 0.46), Color(1.00, 0.50, 0.25), Color(0.58, 0.49, 0.45), 1.02],
	[18.9, Color(0.085, 0.10, 0.25), Color(0.38, 0.26, 0.38), Color(0.33, 0.36, 0.56), 0.50],
	[20.2, Color(0.015, 0.022, 0.05), Color(0.035, 0.045, 0.085), Color(0.23, 0.33, 0.58), 0.50],
	[24.0, Color(0.010, 0.016, 0.035), Color(0.022, 0.034, 0.055), Color(0.22, 0.34, 0.58), 0.52],
]
static func look(hour: float) -> Dictionary:
	var h := fposmod(hour, 24.0)
	for i in range(1, DAY.size()):
		if h > DAY[i][0]: continue
		var a: Array = DAY[i - 1]
		var b: Array = DAY[i]
		var x: float = (h - a[0]) / (b[0] - a[0])
		x = lerpf(x, x * x * (3.0 - 2.0 * x), 0.5)
		return {"top": a[1].lerp(b[1], x), "low": a[2].lerp(b[2], x), "amb": a[3].lerp(b[3], x), "fill": lerpf(a[4], b[4], x)}
	return {"top": DAY[0][1], "low": DAY[0][2], "amb": DAY[0][3], "fill": DAY[0][4]}

var flash := 0.0                 ## lightning, 1 at its brightest

## night_eyes: 0 = human eyes, 1 = a cat's.
func apply(cycle: DayCycle, weather: Dictionary, night_eyes: float, under := false, colour := 1.0) -> void:
	var up := cycle.sun_elevation()
	var dark := cycle.darkness()
	var day := smoothstep(-0.02, 0.25, up)
	var moon := smoothstep(-0.12, -0.35, up)
	var warm := 1.0 - smoothstep(0.05, 0.55, up)
	var rain: float = weather.rain
	var cloud: float = weather.get("cloud", lerpf(0.15, 0.85, rain))
	var wet: float = weather.get("wet", rain)
	var c := look(cycle.hour)
	# mist comes from the weather alone: rain hangs a curtain, and steam rises after it. It is thickest at sunrise
	var dawn := exp(-pow((cycle.hour - 6.3) / (1.1 if cycle.hour < 6.3 else 1.7), 2.0))
	var mist: float = 0.006 + 0.026 * rain + weather.mist * (0.034 + 0.030 * dawn)
	if not fog_on: mist = 0.002 + 0.010 * rain

	var to := cycle.to_sun()
	var from := Vector3(to.x, maxf(to.y, 0.11), to.z) if up > -0.06 else Vector3(-to.x * 0.7, maxf(-to.y, 0.25), -0.5)
	sun.look_at_from_position(from.normalized() * 10.0, Vector3.ZERO)
	var sunlight := Color(1.0, 0.95, 0.85).lerp(Color(1.0, 0.66, 0.38), warm)
	sun.light_color = sunlight.lerp(Color(0.55, 0.70, 1.0), moon).lerp(Color(0.80, 0.86, 0.92), cloud * 0.6 * day)
	sun.light_energy = day * lerpf(8.0, 1.1, pow(cloud, 1.4)) + moon * 0.62 * (1.0 - 0.75 * cloud)
	sun.light_volumetric_fog_energy = 0.75
	# light that comes in flat has passed a hundred metres of leaves: its shadows are soft and never black
	var flat := (1.0 - smoothstep(0.06, 0.34, up)) * day
	sun.shadow_opacity = (1.0 - 0.55 * smoothstep(0.4, 1.0, cloud)) * (1.0 - 0.45 * smoothstep(0.0, 0.4, flat))
	sun.shadow_blur = lerpf(1.0, 3.2, maxf(cloud, maxf(0.45 * warm, smoothstep(0.0, 0.4, flat))))      # soft under cloud and when the sun is low
	sun.visible = sun.light_energy > 0.01

	var gray := Color.from_hsv(0.52, 0.10, c.low.get_luminance() * lerpf(1.0, 0.72, rain))
	var horizon: Color = c.low.lerp(gray, cloud * 0.75)
	var amb: Color = c.amb.lerp(Color(0.60, 0.68, 0.70) * (c.amb.get_luminance() * 1.45), cloud * 0.45 * day)
	env.ambient_light_color = amb
	env.ambient_light_energy = c.fill * lerpf(1.0, 0.74, cloud * cloud) * lerpf(1.0, 0.70, rain * day) + flash * 1.6
	_sky.set_shader_parameter("top", c.top.lerp(gray * 0.8, cloud * 0.8).lerp(Color(0.75, 0.82, 1.0), flash * 0.7))
	_sky.set_shader_parameter("low", horizon.lerp(Color(0.8, 0.86, 1.0), flash * 0.6))
	_sky.set_shader_parameter("stars", dark)
	_sky.set_shader_parameter("cloud", cloud)
	_sky.set_shader_parameter("glow", (1.0 - day) * (1.0 - dark))
	_sky.set_shader_parameter("drift", Vector2(weather.wind.x, weather.wind.y))
	env.fog_light_color = horizon.lerp(amb, 0.45)
	env.fog_light_energy = lerpf(0.35, 0.62, day) * lerpf(1.0, 0.78, cloud * day) * lerpf(1.0, 0.75, rain * day) + flash * 0.4
	env.fog_density = mist * 0.75
	env.volumetric_fog_density = mist
	env.volumetric_fog_albedo = Color(0.88, 0.95, 0.88).lerp(Color(0.90, 0.93, 0.96), rain)

	if _plain:
		sun.light_energy *= 0.38
		env.ambient_light_energy *= 2.1
		env.fog_density = mist * 1.1

	# under water the river itself is the fog: brown like tea, and dark below
	if under:
		var stain := Color(0.385, 0.38, 0.215)
		env.fog_light_color = stain
		env.fog_light_energy = lerpf(0.10, 0.80, day) * lerpf(1.0, 0.72, cloud)
		env.fog_density = 0.15
		sun.light_energy *= 0.85
		env.ambient_light_energy *= 1.35
		env.volumetric_fog_density = 0.02
		env.ambient_light_color = Color(0.58, 0.66, 0.50)
	env.fog_sky_affect = 0.0
	# far trees fade into the mist, so the low sky behind them must be of the same mist
	var haze := (env.fog_light_color.srgb_to_linear() * env.fog_light_energy).linear_to_srgb()
	haze.a = smoothstep(0.0, 0.02, env.fog_density) * lerpf(0.95, 0.45, day * (1.0 - 0.6 * rain)) if fog_on else 0.0
	_sky.set_shader_parameter("haze", haze)
	_sky.set_shader_parameter("thickness", smoothstep(0.012, 0.04, env.fog_density) if fog_on else 0.0)
	_sky.set_shader_parameter("under", 1.0 if under else 0.0)
	if under: _sky.set_shader_parameter("river", Color(env.fog_light_color * env.fog_light_energy, 1.0))

	# a cat's eyes: far more light, less colour
	var eyes := night_eyes * dark
	env.tonemap_exposure = 1.25 + eyes * 6.0
	env.adjustment_saturation = lerpf((1.12 if _plain else 1.0) * colour, 0.35, eyes)      # hunters of the dark see fewer colours
	env.adjustment_contrast = (1.0 if _plain else 1.10) * lerpf(1.0, 0.95, rain)
	RenderingServer.global_shader_parameter_set("wind", Vector4(weather.wind.x, weather.wind.y, clampf(weather.wind.length(), 0.2, 1.5), 0))
	RenderingServer.global_shader_parameter_set("wetness", clampf(wet + dawn * 0.15, 0.0, 1.0))
	RenderingServer.global_shader_parameter_set("rainfall", Rainfall.falling(weather))
	var sky_light := horizon * lerpf(0.5, 0.85, day) * lerpf(1.0, 0.8, cloud)
	sky_light.a = 1.0 - smoothstep(0.08, 0.55, absf(up))          # how flat the light comes in
	RenderingServer.global_shader_parameter_set("canopy_light", sky_light)
