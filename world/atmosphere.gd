class_name Atmosphere
extends Node3D
## Light, fog and sky. One light plays both sun and moon. Weather comes from the ecosystem,
## so the mist you walk through is the same mist the plants grow in.

var env := Environment.new()
var sun := DirectionalLight3D.new()
var fog_on := true
var _sky := ShaderMaterial.new()
var _plain := Plain.light()      ## no light shafts here: thicker simple fog and softer sun take their place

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
	env.volumetric_fog_enabled = q > 0 and not _plain
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q == 2 and not _plain else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = ([26.0, 42.0, 70.0] if _plain else [36.0, 55.0, 80.0])[q]
	RenderingServer.directional_shadow_atlas_set_size([2048, 2048 if _plain else 4096, 4096][q], true)

## night_eyes: 0 = human eyes, 1 = a cat's.
func apply(cycle: DayCycle, weather: Dictionary, night_eyes: float, under := false) -> void:
	var up := cycle.sun_elevation()
	var dark := cycle.darkness()
	var day := smoothstep(-0.02, 0.25, up)
	var moon := smoothstep(-0.12, -0.35, up)
	var warm := 1.0 - smoothstep(0.05, 0.55, up)
	var cloud: float = lerpf(0.15, 0.85, weather.rain)
	# mist lies thick at dawn and thins by mid-morning
	var dawn := exp(-pow((cycle.hour - 6.6) / 1.5, 2.0))
	var mist: float = 0.010 + 0.012 * weather.rain + dawn * lerpf(0.02, 0.075, weather.mist) + dark * 0.008
	if not fog_on: mist = 0.002

	var a := (cycle.hour - 6.0) / 12.0 * PI
	var from := Vector3(cos(a), maxf(sin(a), 0.12), 0.42) if up > -0.06 else Vector3(-cos(a) * 0.7, maxf(-sin(a), 0.25), -0.5)
	sun.look_at_from_position(from.normalized() * 10.0, Vector3.ZERO)
	var sunlight := Color(1.0, 0.93, 0.80).lerp(Color(1.0, 0.62, 0.32), warm)
	sun.light_color = sunlight.lerp(Color(0.55, 0.70, 1.0), moon)
	sun.light_energy = day * lerpf(7.5, 2.6, cloud) + moon * 0.55 * (1.0 - 0.5 * cloud)
	sun.light_volumetric_fog_energy = 0.75
	sun.visible = sun.light_energy > 0.01

	var amb := Color(0.60, 0.74, 0.58).lerp(Color(0.22, 0.34, 0.58), dark)
	env.ambient_light_color = amb
	env.ambient_light_energy = lerpf(0.10, 1.5, day) * lerpf(1.0, 1.2, cloud) + 0.42 * dark
	_sky.set_shader_parameter("top", Color(0.36, 0.56, 0.80).lerp(Color(0.010, 0.016, 0.035), 1.0 - day))
	var horizon := Color(0.68, 0.78, 0.64).lerp(Color(0.95, 0.66, 0.42), warm * day * 0.7).lerp(Color(0.022, 0.034, 0.055), 1.0 - day)
	_sky.set_shader_parameter("low", horizon)
	_sky.set_shader_parameter("stars", dark)
	_sky.set_shader_parameter("cloud", cloud)
	env.fog_light_color = horizon.lerp(amb, 0.45)
	env.fog_light_energy = lerpf(0.35, 0.62, day)
	env.fog_density = mist * 0.75
	env.volumetric_fog_density = mist
	env.volumetric_fog_albedo = Color(0.88, 0.95, 0.88)

	if _plain:
		sun.light_energy *= 0.38
		env.ambient_light_energy *= 2.1
		env.fog_density = mist * 1.1

	# under water the river itself is the fog: brown like tea, and dark below
	if under:
		env.fog_light_color = Color(0.35, 0.33, 0.17)
		env.fog_light_energy = lerpf(0.10, 0.80, day)
		env.fog_density = 0.20
		sun.light_energy *= 0.85
		env.ambient_light_energy *= 1.35
		env.volumetric_fog_density = 0.02
		env.ambient_light_color = Color(0.58, 0.66, 0.50)
	env.fog_sky_affect = 1.0 if under else 0.0

	# a cat's eyes: far more light, less colour
	var eyes := night_eyes * dark
	env.tonemap_exposure = 1.25 + eyes * 6.0
	env.adjustment_saturation = lerpf(1.12 if _plain else 1.0, 0.35, eyes)
	env.adjustment_contrast = 1.0 if _plain else 1.10
	RenderingServer.global_shader_parameter_set("wind", Vector4(weather.wind.x, weather.wind.y, clampf(weather.wind.length(), 0.2, 1.5), 0))
	RenderingServer.global_shader_parameter_set("wetness", clampf(weather.rain * 1.2 + dawn * 0.4, 0.0, 1.0))
	RenderingServer.global_shader_parameter_set("canopy_light", horizon * lerpf(0.5, 0.85, day))
