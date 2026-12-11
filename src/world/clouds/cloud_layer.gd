class_name CloudLayer
extends Node
## Volumetric clouds over the world (SunshineClouds2): a [CloudVolume]
## compositor effect on the [WorldEnvironment], fed the sun, the wind and
## noise made in code ([CloudNoise]). Only where it can be drawn (see
## [method wanted]); elsewhere the sky shader's painted clouds stay.
##
## [codeblock]
## var clouds := CloudLayer.new(sun)
## add_child(clouds)
## clouds.attach(world_env)
## clouds.look(0.42, false, Color.WHITE, Color.SKY_BLUE, 1)
## [/codeblock]

var volume: CloudVolume
var sun: DirectionalLight3D
var _env: WorldEnvironment
## Where each scale of noise has drifted to on the wind: extra large,
## large, medium, small (the small also rising, as cloud tops boil).
var _drift: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _light_seen := PackedFloat32Array()


func _init(light: DirectionalLight3D) -> void:
	name = "Clouds"
	sun = light
	volume = CloudVolume.new()
	# Every texture made here, on the main thread, before the effect first
	# runs on the render thread and would otherwise make them there.
	volume.dither_noise = CloudNoise.dither()
	volume.height_gradient = CloudNoise.height_gradient()
	volume.extra_large_noise_patterns = CloudNoise.extra_large()
	volume.large_scale_noise = CloudNoise.large()
	volume.medium_scale_noise = CloudNoise.medium()
	volume.small_scale_noise = CloudNoise.small()
	volume.curl_noise = CloudNoise.curl()
	volume.cloud_floor = float(Data.tune("clouds.floor", 1500.0))
	volume.cloud_ceiling = float(Data.tune("clouds.ceiling", 15000.0))
	volume.clouds_density = float(Data.tune("clouds.density", 0.6))
	volume.fog_effect_ground = float(Data.tune("clouds.ground_fog", 0.0))
	volume.max_step_count = float(Data.tune("clouds.steps", 160.0))
	volume.max_lighting_steps = float(Data.tune("clouds.light_steps", 16.0))


## Whether the clouds are drawn: only when [param enabled] (tuning.json's
## "clouds.enabled", off for now: in the software renderer the effect turns
## the frame black under the game's MSAA, and the ground black without it,
## and that has not been checked on a graphics card), with a RenderingDevice
## (Forward+, not the browser's Compatibility renderer nor headless), never
## on a phone, and from the graphics level "clouds.min_quality".
static func wanted(enabled: bool, has_device: bool, compat: bool, lite: bool, quality: int) -> bool:
	return enabled and has_device and not compat and not lite and quality >= int(Data.tune("clouds.min_quality", 1))


## How much of the sky is cloud, from a preset's painted-cloud amount
## [param cover] (0 to 1): the volume's coverage threshold, between the
## tuned clear and overcast ends.
static func coverage_for(cover: float) -> float:
	return lerpf(float(Data.tune("clouds.coverage_clear", 0.55)), float(Data.tune("clouds.coverage_overcast", 0.95)), clampf(cover, 0.0, 1.0))


## The volume's resolution step at [param quality] (0 native, 1 half,
## 2 quarter, 3 eighth): coarser at lower graphics settings.
static func resolution_for(quality: int) -> int:
	var steps: Array = Data.tune("clouds.resolution", [3, 2, 1])
	return int(steps[clampi(quality, 0, steps.size() - 1)])


## Puts the clouds into [param world_env]'s compositor, beside any effect already there.
func attach(world_env: WorldEnvironment) -> void:
	_env = world_env
	if world_env.compositor == null:
		world_env.compositor = Compositor.new()
	var effects := world_env.compositor.compositor_effects
	if not effects.has(volume):
		effects.append(volume)
	world_env.compositor.compositor_effects = effects


## Takes the clouds out of the compositor again.
func detach() -> void:
	if _env == null or _env.compositor == null:
		return
	var effects := _env.compositor.compositor_effects
	effects.erase(volume)
	_env.compositor.compositor_effects = effects
	_env = null


## Sets the clouds for an hour of the day: [param cover] from the preset,
## lit by moonlight at [param night], their shadowed sides tinted by the
## [param horizon] and [param zenith] of the sky, and drawn at the
## resolution for [param quality].
func look(cover: float, night: bool, horizon: Color, zenith: Color, quality: int) -> void:
	volume.clouds_coverage = coverage_for(cover)
	volume.resolution_scale = resolution_for(quality)
	volume.atmosphere_color = zenith.lerp(horizon, 0.5)
	volume.cloud_ambient_color = horizon.lerp(Color.WHITE, 0.15 if night else 0.55)
	volume.cloud_ambient_tint = zenith * (0.4 if night else 0.8)
	volume.atmospheric_density = float(Data.tune("clouds.haze", 0.35))


func _process(delta: float) -> void:
	var v := volume
	v.current_time = wrapf(v.current_time + delta * v.dither_speed, 0.0, v.dither_speed * 64.0)
	var wind: Vector3 = Vector3(1.0, 0.0, 0.6).normalized() * float(Data.tune("clouds.wind", 1.0))
	var speeds: Array = Data.tune("clouds.wind_speeds", [140.0, 100.0, 40.0, 12.0])
	var scales := [v.extra_large_noise_scale, v.large_noise_scale, v.medium_noise_scale, v.small_noise_scale]
	for i in 4:
		var step := wind * float(speeds[i]) * delta
		if i == 3:
			step += Vector3.UP * absf(float(speeds[i])) * delta
		_drift[i] = wrap_drift(_drift[i] + step, float(scales[i]) * 0.5)
	v.extra_large_scale_clouds_position = _drift[0]
	v.large_scale_clouds_position = _drift[1]
	v.medium_scale_clouds_position = _drift[2]
	v.detail_clouds_position = _drift[3]
	v.wind_direction = wind
	_push_light()


## Keeps a drifted position within +/- [param half] on each axis, where the
## noise repeats, so it never grows past what a float holds well.
static func wrap_drift(p: Vector3, half: float) -> Vector3:
	if half <= 0.0:
		return p
	return Vector3(wrapf(p.x, -half, half), wrapf(p.y, -half, half), wrapf(p.z, -half, half))


## Hands the sun to the volume when it has moved or changed colour. The
## arrays are swapped on the render thread, where the effect reads them, so
## it never sees them half built.
func _push_light() -> void:
	if not is_instance_valid(sun):
		return
	var look_dir := sun.global_transform.basis.z.normalized()
	var power := roundf(sun.light_color.a * sun.light_energy * float(Data.tune("clouds.sun_power", 1.0)) * 10.0) / 10.0
	var key := PackedFloat32Array([look_dir.x, look_dir.y, look_dir.z, sun.light_color.r, sun.light_color.g, sun.light_color.b, power])
	if key == _light_seen:
		return
	_light_seen = key
	var dirs: Array[Vector4] = [Vector4(look_dir.x, look_dir.y, look_dir.z, float(Data.tune("clouds.shadow_steps", 12))),
		Vector4(sun.light_color.r, sun.light_color.g, sun.light_color.b, power)]
	RenderingServer.call_on_render_thread(_set_lights.bind(volume, dirs))


static func _set_lights(target: CloudVolume, dirs: Array[Vector4]) -> void:
	target.directional_lights_data = dirs
	target.point_lights_data = [] as Array[Vector4]
	target.point_effector_data = [] as Array[Vector4]
	target.lights_updated = true
