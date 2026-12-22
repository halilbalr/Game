class_name Air
extends GPUParticles3D
## What hangs in the air round the eye: dust and down turning in the sun over
## the plain, or, where the city burns, sparks and ash going up. It drifts with
## the wind and follows the camera. Not drawn on phones and in browsers
## ([member Game.lite]). Settings: "air" in tuning.json.

## The box round the eye it fills: half its size (m).
const ROOM := Vector3(9.0, 3.5, 9.0)

var _stuff: ParticleProcessMaterial
var _look: StandardMaterial3D


func _init() -> void:
	name = "Air"
	amount = maxi(int(Data.tune("air.motes", 110)), 1)
	lifetime = 8.0
	preprocess = 8.0
	randomness = 1.0
	local_coords = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(-ROOM * 1.6, ROOM * 3.2)
	_stuff = ParticleProcessMaterial.new()
	_stuff.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_stuff.emission_box_extents = ROOM
	_stuff.spread = 40.0
	_stuff.gravity = Vector3.ZERO
	_stuff.turbulence_enabled = true
	_stuff.turbulence_noise_strength = 0.6
	_stuff.turbulence_noise_scale = 3.0
	_stuff.turbulence_influence_min = 0.03
	_stuff.turbulence_influence_max = 0.09
	# In and out of sight, never popping.
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.25, Color.WHITE)
	fade.add_point(0.7, Color.WHITE)
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	_stuff.color_ramp = ramp
	process_material = _stuff
	_look = StandardMaterial3D.new()
	_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_look.billboard_keep_scale = true
	_look.vertex_color_use_as_albedo = true
	_look.albedo_texture = Impact.soft_texture()
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE
	speck.material = _look
	draw_pass_1 = speck


## Sets what is in the air: motes the colour of [param light] by day, none by
## night, and sparks as far as [param fire] (0 to 1) says the city burns.
func fill(light: Color, night: bool, fire: float) -> void:
	var wind: Array = Data.tune("wind.over_ground", [1.9, 0.8])
	var along := Vector3(float(wind[0]), 0.0, float(wind[1]))
	var sparks := fire > 0.25
	emitting = sparks or not night
	visible = emitting
	if sparks:
		_look.albedo_color = Color(1.0, 0.42, 0.1) * (1.5 + 2.5 * fire)
		_look.albedo_color.a = 0.95
		_stuff.direction = along.normalized() * 0.5 + Vector3.UP
		_stuff.initial_velocity_min = 0.4
		_stuff.initial_velocity_max = 1.5
		_stuff.scale_min = 0.008
		_stuff.scale_max = 0.026
	else:
		_look.albedo_color = Color(light.r, light.g, light.b, float(Data.tune("air.strength", 0.5)))
		_stuff.direction = along.normalized() + Vector3(0.0, 0.1, 0.0)
		_stuff.initial_velocity_min = 0.1
		_stuff.initial_velocity_max = along.length() * 0.35
		_stuff.scale_min = 0.006
		_stuff.scale_max = 0.018


func _process(_delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye != null:
		global_position = eye.global_position - eye.global_basis.z * ROOM.z * 0.6
