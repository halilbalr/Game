class_name Atmosphere
extends Node3D
## Sky, sun or moon, fog and post-processing for one hour of the siege.
##
## Presets are art direction rather than gameplay tuning, so they live here.
## Quality level (0 low, 1 medium, 2 high) trims the expensive effects.

const PRESETS := {
	# Clear morning over the Troad: used for walking the city.
	"day": {
		"sun_dir": Vector3(-0.45, 0.72, 0.52), "sun_color": Color(1.0, 0.96, 0.88), "sun_energy": 1.9,
		"zenith": Color(0.13, 0.31, 0.62), "horizon": Color(0.66, 0.78, 0.90), "ground": Color(0.36, 0.32, 0.25),
		"ambient": 0.9, "stars": 0.0, "clouds": 0.42, "sun_glow": 0.5, "moon": false,
		"fog_color": Color(0.70, 0.78, 0.88), "fog_density": 0.0006, "vol_density": 0.004,
		"exposure": 1.0, "disk": 14.0, "sky_exposure": 1.0,
		"contrast": 1.1, "saturation": 1.16, "shadows": Color(0.97, 1.0, 1.05), "lights": Color(1.04, 1.0, 0.95),
	},
	# Sunrise over the sea, the light low and rose: the Cicones come at dawn
	# (Odyssey 9.56).
	"dawn": {
		"sun_dir": Vector3(0.25, 0.16, 0.95), "sun_color": Color(1.0, 0.74, 0.56), "sun_energy": 1.6,
		"zenith": Color(0.20, 0.30, 0.52), "horizon": Color(0.96, 0.70, 0.58), "ground": Color(0.28, 0.24, 0.22),
		"ambient": 0.8, "stars": 0.0, "clouds": 0.5, "sun_glow": 1.1, "moon": false,
		"fog_color": Color(0.86, 0.72, 0.68), "fog_density": 0.0012, "vol_density": 0.008,
		"exposure": 1.05, "disk": 18.0, "sky_exposure": 1.0,
		"contrast": 1.1, "saturation": 1.12, "shadows": Color(0.95, 0.99, 1.08), "lights": Color(1.05, 1.0, 0.94),
	},
	# The long gold light of late afternoon: Hector at the Scaean Gate.
	"evening": {
		"sun_dir": Vector3(-0.80, 0.33, 0.30), "sun_color": Color(1.0, 0.82, 0.60), "sun_energy": 2.2,
		"zenith": Color(0.17, 0.30, 0.56), "horizon": Color(0.93, 0.74, 0.52), "ground": Color(0.30, 0.26, 0.21),
		"ambient": 0.85, "stars": 0.0, "clouds": 0.45, "sun_glow": 0.9, "moon": false,
		"fog_color": Color(0.80, 0.72, 0.62), "fog_density": 0.0008, "vol_density": 0.005,
		"exposure": 1.0, "disk": 16.0, "sky_exposure": 1.0,
		"contrast": 1.12, "saturation": 1.12, "shadows": Color(0.94, 1.0, 1.08), "lights": Color(1.05, 1.0, 0.92),
	},
	# Moonlit night of the horse.
	"night": {
		"sun_dir": Vector3(0.42, 0.62, -0.50), "sun_color": Color(0.58, 0.70, 1.0), "sun_energy": 0.62,
		"ambient_color": Color(0.10, 0.135, 0.21),
		"zenith": Color(0.006, 0.010, 0.028), "horizon": Color(0.030, 0.045, 0.085), "ground": Color(0.012, 0.014, 0.02),
		"ambient": 1.0, "stars": 1.4, "clouds": 0.22, "sun_glow": 0.25, "moon": true,
		"fog_color": Color(0.05, 0.07, 0.12), "fog_density": 0.0016, "vol_density": 0.012,
		"exposure": 1.25, "disk": 2.2, "sky_exposure": 1.0,
		"contrast": 1.12, "saturation": 1.0, "shadows": Color(0.95, 1.0, 1.06), "lights": Color(1.04, 1.0, 0.96),
	},
	# A clear night on the open sea, far from any land: the moon half down the
	# sky and every star there is (Odyssey 5.270-277).
	"starlight": {
		"sun_dir": Vector3(0.30, 0.50, 0.62), "sun_color": Color(0.60, 0.72, 1.0), "sun_energy": 0.95,
		"ambient_color": Color(0.17, 0.225, 0.34),
		"zenith": Color(0.010, 0.018, 0.052), "horizon": Color(0.060, 0.092, 0.165), "ground": Color(0.02, 0.024, 0.034),
		"ambient": 1.15, "stars": 2.3, "clouds": 0.05, "sun_glow": 0.3, "moon": true,
		"fog_color": Color(0.07, 0.10, 0.17), "fog_density": 0.0010, "vol_density": 0.006,
		"exposure": 1.4, "disk": 2.2, "sky_exposure": 1.0,
		"contrast": 1.08, "saturation": 1.0, "shadows": Color(0.95, 1.0, 1.06), "lights": Color(1.04, 1.0, 0.96),
	},
	# The sun on the sea's edge, going down red: "all the ways were darkened"
	# (Odyssey 11.12).
	"dusk": {
		"sun_dir": Vector3(-0.90, 0.055, -0.12), "sun_color": Color(1.0, 0.46, 0.22), "sun_energy": 1.35,
		"zenith": Color(0.075, 0.115, 0.24), "horizon": Color(0.62, 0.30, 0.20), "ground": Color(0.12, 0.10, 0.10),
		"ambient": 0.8, "stars": 0.15, "clouds": 0.5, "sun_glow": 1.5, "moon": false,
		"fog_color": Color(0.42, 0.25, 0.22), "fog_density": 0.0022, "vol_density": 0.007,
		"exposure": 1.1, "disk": 16.0, "sky_exposure": 1.0,
		"contrast": 1.12, "saturation": 1.1, "shadows": Color(0.94, 0.99, 1.08), "lights": Color(1.05, 1.0, 0.93),
	},
	# Poseidon's storm: "he hid earth, sea, and sky in cloud, and night sprang
	# forth out of the heavens" (Odyssey 5.293).
	"storm": {
		"sun_dir": Vector3(-0.35, 0.62, -0.45), "sun_color": Color(0.70, 0.80, 0.92), "sun_energy": 0.5,
		"ambient_color": Color(0.20, 0.24, 0.27),
		"zenith": Color(0.030, 0.040, 0.052), "horizon": Color(0.205, 0.235, 0.245), "ground": Color(0.05, 0.06, 0.07),
		"ambient": 1.0, "stars": 0.0, "clouds": 0.95, "sun_glow": 0.0, "moon": false,
		"cloud": Color(0.36, 0.40, 0.44), "cloud_shade": Color(0.055, 0.065, 0.08),
		"fog_color": Color(0.17, 0.20, 0.215), "fog_density": 0.0042, "vol_density": 0.012,
		"exposure": 1.2, "disk": 0.0, "sky_exposure": 1.0,
		"contrast": 1.16, "saturation": 0.92, "shadows": Color(0.94, 1.0, 1.05), "lights": Color(1.02, 1.0, 0.97),
	},
	# The land at the edge of the world that the sun never looks on, shrouded
	# in mist and cloud (Odyssey 11.13-19): a grey light from nowhere, the
	# far trees gone at a stone's throw.
	"erebus": {
		"sun_dir": Vector3(-0.35, 0.80, 0.45), "sun_color": Color(0.66, 0.80, 0.92), "sun_energy": 0.85,
		"ambient_color": Color(0.19, 0.23, 0.255),
		"zenith": Color(0.035, 0.047, 0.056), "horizon": Color(0.17, 0.205, 0.22), "ground": Color(0.05, 0.06, 0.065),
		"ambient": 1.0, "stars": 0.0, "clouds": 0.0, "sun_glow": 0.0, "moon": false,
		"fog_color": Color(0.165, 0.20, 0.215), "fog_density": 0.017, "vol_density": 0.018,
		"exposure": 1.3, "disk": 0.0, "sky_exposure": 1.0,
		"contrast": 1.14, "saturation": 0.92, "shadows": Color(0.94, 1.0, 1.04), "lights": Color(1.02, 1.0, 0.97),
	},
}

## How bright the lamplit windows of the town are at night (see dark.gdshader).
const WINDOW_GLOW := 2.4
## The sky's clouds, by day and by night, in light and in shade; and what a
## burning city throws up on it.
const CLOUD := Color(1.0, 0.97, 0.93)
const CLOUD_SHADE := Color(0.52, 0.57, 0.68)
const CLOUD_NIGHT := Color(0.16, 0.19, 0.27)
const CLOUD_SHADE_NIGHT := Color(0.03, 0.04, 0.07)
const SKY_FIRE := Color(1.0, 0.35, 0.08)
## How far the sun's shadows reach with Full detail in a browser or on a
## phone (m): beyond it a small screen shows nothing of them.
const FULL_COMPAT_SHADOW := 140.0

var sun: DirectionalLight3D
var env: Environment
var sky_material: ShaderMaterial
## Volumetric clouds where they can be drawn (see [method CloudLayer.wanted]);
## null elsewhere, where the sky shader paints its own.
var clouds: CloudLayer
## What drifts in the air round the eye, where [method fill_air] was asked.
var air: Air
var _world_env: WorldEnvironment
var _preset: Dictionary = {}
var _fire: float = 0.0
var _mobile: bool = false
var _sky_frozen: bool = false
var _compat: bool = false
var _tier: Dictionary = {}
## What the browser's shaders were last told; and the sky's light by the way a
## surface faces, with what it was worked out from.
var _told: Dictionary = {}
var _sky_light: Dictionary = {}
var _sky_seen: Dictionary = {}
var _sky_of: Dictionary = {}
## Height of the ground fog's floor: the plain of Troy, or the sea.
var fog_floor: float = TroyLayout.PLAIN_Y


func _init() -> void:
	name = "Atmosphere"
	sky_material = ShaderMaterial.new()
	sky_material.shader = load("res://assets/shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 6.0
	_world_env = WorldEnvironment.new()
	_world_env.environment = env
	add_child(_world_env)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 260.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.6
	# (No angular size: the width of the shadow's edge would be guessed from a
	# few samples a pixel, which in a close-up speckles bronze and skin.)
	sun.light_angular_distance = 0.0
	add_child(sun)


## Applies the named preset and the given quality level. [param mobile]
## selects the phone tier: no screen-space or volumetric effects, a short
## two-split sun shadow and a sky that is drawn once instead of every frame.
## [param tier] refines that tier: "shadow" (metres), "glow" and "contact"
## (whether there are any). See [constant Game.LITE_TIERS].
func apply(preset_name: String, quality: int = 1, mobile: bool = false, tier: Dictionary = {}) -> void:
	show_hour(PRESETS.get(preset_name, PRESETS["day"]), quality, mobile, tier)


## Applies [param hour], a preset or a mix of two (see [method mixed]); the
## rest as [method apply].
func show_hour(hour: Dictionary, quality: int = 1, mobile: bool = false, tier: Dictionary = {}) -> void:
	_mobile = mobile
	_tier = tier
	if mobile and not _sky_frozen:
		_sky_frozen = true
		var frozen := Shader.new()
		frozen.code = sky_material.shader.code.replace("TIME", "frozen_time") \
			.replace("shader_type sky;", "shader_type sky;\nuniform float frozen_time = 0.0;")
		sky_material.shader = frozen
		env.sky.radiance_size = Sky.RADIANCE_SIZE_64
		env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	_preset = hour
	var p := _preset
	var dir: Vector3 = (p["sun_dir"] as Vector3).normalized()
	sun.look_at_from_position(dir * 100.0, Vector3.ZERO, Vector3.UP)
	sun.light_color = p["sun_color"]
	sun.light_energy = p["sun_energy"]
	sky_material.set_shader_parameter("zenith_color", p["zenith"])
	sky_material.set_shader_parameter("horizon_color", p["horizon"])
	sky_material.set_shader_parameter("ground_color", p["ground"])
	sky_material.set_shader_parameter("sun_color", p["sun_color"])
	sky_material.set_shader_parameter("star_intensity", p["stars"])
	sky_material.set_shader_parameter("cloud_cover", p["clouds"])
	sky_material.set_shader_parameter("sun_glow", p["sun_glow"])
	sky_material.set_shader_parameter("moon", p["moon"])
	sky_material.set_shader_parameter("sun_disk_energy", p["disk"])
	sky_material.set_shader_parameter("sun_size", 0.03 if p["moon"] else 0.022)
	sky_material.set_shader_parameter("exposure", p["sky_exposure"])
	var night: bool = p["moon"]
	# Lamps lit in some of the windows of the town at night.
	var dark := Mats.get_mat(&"dark") as ShaderMaterial
	if dark != null:
		dark.set_shader_parameter("window_glow", WINDOW_GLOW if night else 0.0)
	sky_material.set_shader_parameter("cloud_color", _cloud_of(p, false))
	sky_material.set_shader_parameter("cloud_shadow", _cloud_of(p, true))
	if p.has("ambient_color"):
		# Moonless shadow would be black; a flat cool fill keeps the night readable.
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = p["ambient_color"]
	else:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	if p.has("sky_share"):
		# Between an hour lit by its sky and one lit by a flat colour.
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = p["sky_share"]
	env.ambient_light_energy = p["ambient"]
	_compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	env.tonemap_exposure = p["exposure"]
	sky_material.set_shader_parameter("seen_at", p["exposure"] if _compat else 1.0)
	env.fog_enabled = true
	env.fog_light_color = p["fog_color"]
	env.fog_density = p["fog_density"]
	env.fog_sun_scatter = 0.25
	env.fog_aerial_perspective = 0.6
	env.fog_sky_affect = 0.0
	env.fog_height = fog_floor
	env.fog_height_density = 0.02
	_apply_quality(quality)
	set_fire(_fire)


func _process(_delta: float) -> void:
	if _compat:
		_tell_web()


## Tells the browser's shaders what lies under the sun's light (see
## web_light.gdshaderinc), whenever any of it has changed.
func _tell_web() -> void:
	var fog := env.fog_light_color.srgb_to_linear() * env.fog_light_energy
	var up := _ambient(Vector3.UP)
	var side := _ambient(Vector3.RIGHT)
	var down := _ambient(Vector3.DOWN)
	var now := {
		&"web_sky_up": Vector4(up.x, up.y, up.z, 1.0 if sun.shadow_enabled and sun.visible else 0.0),
		&"web_sky_side": Vector4(side.x, side.y, side.z, env.tonemap_exposure),
		&"web_sky_down": Vector4(down.x, down.y, down.z, 0.0),
		&"web_fog": Vector4(fog.r, fog.g, fog.b, env.fog_density if env.fog_enabled else 0.0),
		&"web_fog_low": Vector4(env.fog_height, env.fog_height_density if env.fog_enabled else 0.0, env.fog_sun_scatter, 0.0),
	}
	for key: StringName in now:
		if _told.get(key) != now[key]:
			_told[key] = now[key]
			RenderingServer.global_shader_parameter_set(key, now[key])


## The light the surroundings throw on what faces [param way], as the
## environment is set now (linear).
func _ambient(way: Vector3) -> Vector3:
	var flat := env.ambient_light_color.srgb_to_linear()
	var out := Vector3(flat.r, flat.g, flat.b)
	var share := env.ambient_light_sky_contribution if env.ambient_light_source == Environment.AMBIENT_SOURCE_SKY else 0.0
	if share > 0.0:
		if _sky_of != _preset:
			_sky_of = _preset
			_sky_seen.clear()
		if _sky_seen.get(way) != _fire:
			_sky_seen[way] = _fire
			_sky_light[way] = sky_light(way)
		out = out.lerp(_sky_light[way], share)
	return out * env.ambient_light_energy


## The sky's light on what faces [param way] at this hour (linear): the sky
## of sky.gdshader, its few clouds left out, summed over the half of it that
## surface sees.
func sky_light(way: Vector3) -> Vector3:
	var p := _preset
	var horizon := _light_of(p["horizon"])
	var zenith := _light_of(p["zenith"])
	var ground := _light_of(p["ground"])
	var sun_color := _light_of(p["sun_color"])
	var to_sun := (p["sun_dir"] as Vector3).normalized()
	var sum := Vector3.ZERO
	const N := 256
	for i in N:
		# Directions spread evenly over the sphere.
		var y := 1.0 - (2.0 * i + 1.0) / N
		var r := sqrt(1.0 - y * y)
		var a := i * 2.399963
		var dir := Vector3(cos(a) * r, y, sin(a) * r)
		# (Every side alike, whichever way the sun stands.)
		var weight := maxf(dir.dot(way), 0.0) if absf(way.y) > 0.5 else r / PI
		if weight <= 0.0:
			continue
		var col := horizon.lerp(zenith, pow(y, 0.42)) if y > 0.0 else horizon.lerp(ground, minf(-y * 6.0, 1.0))
		var sd := maxf(dir.dot(to_sun), 0.0)
		col += sun_color * (pow(sd, 6.0) * 0.35 + pow(sd, 48.0) * 0.6) * float(p["sun_glow"]) * (1.0 - maxf(y, 0.0) * 0.5)
		col += _light_of(SKY_FIRE) * exp(-maxf(y, 0.0) * 4.5) * _fire * 1.4 * 0.7
		sum += col * weight
	return sum * 4.0 / N * float(p["sky_exposure"])


static func _light_of(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


## The hour [param k] of the way (0 to 1) from preset [param a] to preset
## [param b]: colours, mist and light cross over together. Where their suns
## stand far apart the one goes out before the other comes up, so no light
## is ever seen to swing across the sky. For [method show_hour].
static func mixed(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	if k <= 0.0:
		return a
	if k >= 1.0:
		return b
	var out := {}
	for key: String in a:
		var from: Variant = a[key]
		var to: Variant = b.get(key, from)
		if from is Color:
			out[key] = (from as Color).lerp(to, k)
		elif from is float:
			out[key] = lerpf(from, to, k)
		else:
			out[key] = from if k < 0.5 else to
	var dir_a := (a["sun_dir"] as Vector3).normalized()
	var dir_b := (b["sun_dir"] as Vector3).normalized()
	if dir_a.angle_to(dir_b) < 0.7:
		out["sun_dir"] = dir_a.slerp(dir_b, k)
	else:
		var up := absf(1.0 - 2.0 * k)
		out["sun_dir"] = dir_a if k < 0.5 else dir_b
		out["sun_color"] = a["sun_color"] if k < 0.5 else b["sun_color"]
		out["sun_energy"] = float((a if k < 0.5 else b)["sun_energy"]) * up
		out["disk"] = float((a if k < 0.5 else b)["disk"]) * up
		out["sun_glow"] = float((a if k < 0.5 else b)["sun_glow"]) * up
	if a.has("cloud") or b.has("cloud"):
		out["cloud"] = _cloud_of(a, false).lerp(_cloud_of(b, false), k)
		out["cloud_shade"] = _cloud_of(a, true).lerp(_cloud_of(b, true), k)
	if a.has("ambient_color") != b.has("ambient_color"):
		out["ambient_color"] = b.get("ambient_color", a.get("ambient_color"))
		out["sky_share"] = 1.0 - k if b.has("ambient_color") else k
	return out


func _apply_quality(quality: int) -> void:
	var p := _preset
	env.ssao_enabled = quality >= 1 and not _mobile
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	# (Not SDFGI: it took the sky's light off whatever moves, and bronze and
	# faces came out darker at the highest quality than at the middle one.)
	env.ssil_enabled = quality >= 2 and not _mobile
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.volumetric_fog_enabled = quality >= 1 and not _mobile
	env.volumetric_fog_density = p.get("vol_density", 0.005)
	env.volumetric_fog_albedo = Color(0.9, 0.88, 0.84)
	env.volumetric_fog_length = 140.0
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_ambient_inject = 0.4
	env.adjustment_enabled = true
	# A clear, sunlit palette: richer colour and a little more snap than life,
	# the shapes still lit as real light would light them.
	env.adjustment_contrast = p["contrast"]
	env.adjustment_saturation = p["saturation"]
	env.adjustment_color_correction = _grade(p["shadows"], p["lights"])
	_apply_clouds(quality)
	sun.directional_shadow_max_distance = [120.0, 220.0, 320.0][clampi(quality, 0, 2)]
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality == 0 \
		else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	if _compat and not _mobile:
		# Full detail in a browser or on a phone: everything a computer
		# draws, but the sun's shadows in two layers and no farther than a
		# small screen shows them, or every shadow-throwing surface is drawn
		# four times over into the shadow map.
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = minf(sun.directional_shadow_max_distance, FULL_COMPAT_SHADOW)
	if _mobile:
		env.ssao_enabled = _compat and not Game.mobile and bool(_tier.get("contact", false))
		env.ssil_enabled = false
		env.volumetric_fog_enabled = false
		# A browser's picture is laid out at its own size and graded on its way
		# to the screen in any case; and its bright parts are cut off at white
		# before the film curve sees them, unless there is a glow.
		env.glow_enabled = _compat or bool(_tier.get("glow", false))
		env.adjustment_enabled = env.glow_enabled
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = float(_tier.get("shadow", 70.0))
		sun.directional_shadow_blend_splits = false


## The hour's grade, as a film's is timed: the shadows toward one colour and
## the lights toward another, the middle left as it is.
static func _grade(shadows: Color, lights: Color) -> GradientTexture1D:
	var g := Gradient.new()
	g.interpolation_color_space = Gradient.GRADIENT_COLOR_SPACE_SRGB
	g.set_color(0, Color.BLACK)
	g.set_color(1, Color.WHITE)
	for at: float in [0.12, 0.3, 0.5, 0.75, 0.9]:
		var toward := shadows.lerp(Color.WHITE, clampf(at / 0.5, 0.0, 1.0)) if at < 0.5 else Color.WHITE.lerp(lights, clampf((at - 0.5) / 0.4, 0.0, 1.0))
		g.add_point(at, Color(minf(at * toward.r, 1.0), minf(at * toward.g, 1.0), minf(at * toward.b, 1.0)))
	var t := GradientTexture1D.new()
	t.gradient = g
	t.width = 256
	t.use_hdr = true
	return t


## Hangs dust in the light and sparks over the fires round the eye (see
## [Air]): for the city and the hall, not at sea. Nothing on a phone.
func fill_air() -> void:
	if _mobile or air != null or not bool(Data.tune("air.enabled", true)):
		return
	air = Air.new()
	add_child(air)
	air.fill(sun.light_color, bool(_preset.get("moon", false)), _fire)


## The painted clouds' colour in the hour [param p], in light or in shade: an
## hour may have its own (the storm's are black).
static func _cloud_of(p: Dictionary, shade: bool) -> Color:
	if shade:
		return p.get("cloud_shade", CLOUD_SHADE_NIGHT if p["moon"] else CLOUD_SHADE)
	return p.get("cloud", CLOUD_NIGHT if p["moon"] else CLOUD)


func _apply_clouds(quality: int) -> void:
	var p := _preset
	var want := CloudLayer.wanted(bool(Data.tune("clouds.enabled", false)), RenderingServer.get_rendering_device() != null, _compat, _mobile, quality)
	if want and clouds == null:
		clouds = CloudLayer.new(sun)
		add_child(clouds)
		clouds.attach(_world_env)
	elif not want and clouds != null:
		clouds.detach()
		clouds.queue_free()
		clouds = null
	if clouds != null:
		clouds.look(p["clouds"], p["moon"], p["horizon"], p["zenith"], quality)
	# One set of clouds: the sky's painted ones give way to the volume.
	sky_material.set_shader_parameter("cloud_cover", 0.0 if clouds != null else p["clouds"])


## How much plain fog stands in for each part of the volumetric (matched on
## the town wall at evening, seen in both).
const HAZE := 0.35


## Under a roof at night the shade is not the sky's blue but what the fire
## throws back off the walls: the flat fill goes over to [param colour] by
## [param amount] (0 out of doors, 1 within). The next hour shown undoes it.
func shelter(colour: Color, amount: float) -> void:
	if _preset.has("ambient_color"):
		env.ambient_light_color = (_preset["ambient_color"] as Color).lerp(colour, clampf(amount, 0.0, 1.0))


## Sets how far the city is alight (0 none, 1 the whole town burning). Tints
## the sky, fog and ambient light.
func set_fire(amount: float) -> void:
	_fire = clampf(amount, 0.0, 1.0)
	if _preset.is_empty():
		return
	sky_material.set_shader_parameter("fire_glow", _fire * 1.4)
	var base_fog: Color = _preset["fog_color"]
	env.fog_light_color = base_fog.lerp(Color(0.55, 0.20, 0.07), _fire * 0.8)
	env.volumetric_fog_density = lerpf(_preset.get("vol_density", 0.005), 0.03, _fire)
	env.fog_density = lerpf(_preset["fog_density"], 0.006, _fire)
	if _compat or _mobile:
		# Neither a phone nor a browser draws the air itself: its haze is laid
		# on with the plain fog instead, and its smoke.
		env.fog_density = lerpf(float(_preset["fog_density"]) + HAZE * float(_preset.get("vol_density", 0.005)), 0.011, _fire)
	env.volumetric_fog_albedo = Color(0.9, 0.88, 0.84).lerp(Color(0.75, 0.55, 0.45), _fire)
	env.ambient_light_energy = lerpf(_preset["ambient"], _preset["ambient"] * 1.8, _fire)
	if air != null:
		air.fill(sun.light_color, bool(_preset.get("moon", false)), _fire)
