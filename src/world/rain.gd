class_name Rain
extends Node3D
## Rain driven on the wind of a storm, and the lightning over it. It falls
## round whatever camera is looking.
##
## [codeblock]
## var rain := Rain.new()
## add_child(rain)
## rain.amount = 1.0      # 0 none, 1 as hard as it comes
## rain.strike()          # a flash, and its thunder after
## [/codeblock]

## How hard it rains, 0 to 1.
var amount: float = 0.0:
	set(v):
		amount = clampf(v, 0.0, 1.0)
		_drops.emitting = amount > 0.02
		_drops.visible = amount > 0.02
		_drops.speed_scale = 0.7 + 0.5 * amount
		_streak.albedo_color.a = 0.34 * amount
## Which way the wind drives it (level, m/s).
var wind := Vector3(7.0, 0.0, 3.0):
	set(v):
		wind = v
		_drops.direction = (v + Vector3(0.0, -FALL, 0.0)).normalized()
		_drops.gravity = Vector3.ZERO
## When true lightning strikes of itself every few seconds.
var stormy: bool = false

const FALL := 15.0
const ROUND := Vector3(11.0, 1.5, 11.0)

var _drops: CPUParticles3D
var _streak: StandardMaterial3D
var _flash: DirectionalLight3D
var _flash_t: float = 9.0
var _next: float = 3.0


func _init() -> void:
	name = "Rain"
	_drops = CPUParticles3D.new()
	_drops.amount = 260 if Game.lite else 900
	_drops.lifetime = 0.62
	_drops.preprocess = 0.6
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drops.emission_box_extents = ROUND
	_drops.spread = 2.5
	_drops.initial_velocity_min = FALL * 1.05
	_drops.initial_velocity_max = FALL * 1.35
	_drops.particle_flag_align_y = true
	_drops.local_coords = false
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_streak = StandardMaterial3D.new()
	_streak.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_streak.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_streak.albedo_color = Color(0.68, 0.75, 0.80, 0.0)
	_streak.cull_mode = BaseMaterial3D.CULL_DISABLED
	# A drop at the very eye would be a white bar across the picture.
	_streak.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_streak.distance_fade_min_distance = 1.2
	_streak.distance_fade_max_distance = 3.6
	var line := QuadMesh.new()
	line.size = Vector2(0.006, 0.42)
	line.material = _streak
	_drops.mesh = line
	_drops.emitting = false
	add_child(_drops)
	wind = wind
	_flash = DirectionalLight3D.new()
	_flash.light_color = Color(0.80, 0.88, 1.0)
	_flash.light_energy = 0.0
	_flash.visible = false
	_flash.shadow_enabled = false
	_flash.rotation = Vector3(-0.9, 0.7, 0.0)
	add_child(_flash)


## Lightning now, and its thunder [param away] seconds after.
func strike(away: float = 0.7) -> void:
	_flash_t = 0.0
	_flash.rotation.y = randf() * TAU
	get_tree().create_timer(maxf(away, 0.05), false).timeout.connect(func() -> void: Sfx.play(&"thunder", -3.0 - away * 3.0))


## How bright a stroke is [param t] seconds after it: two flickers and a glow.
static func glare(t: float) -> float:
	if t < 0.0 or t > 0.7:
		return 0.0
	return maxf(exp(-t * 26.0), 0.8 * exp(-absf(t - 0.16) * 30.0)) + 0.18 * (1.0 - t / 0.7)


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye != null:
		# Upwind and overhead, so that it falls through the picture.
		_drops.global_position = eye.global_position + Vector3(0.0, 5.0, 0.0) - wind * 0.3 - eye.global_basis.z * 4.0
	_flash_t += delta
	var bright := glare(_flash_t)
	_flash.visible = bright > 0.01
	_flash.light_energy = bright * 1.8
	if stormy:
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(3.5, 9.0)
			strike(randf_range(0.3, 1.8))
