class_name Sea
extends Node3D
## The open sea round a voyage: a field of long waves that follows the eye,
## a flat sea to the horizon beyond it, and the same waves computed here so
## that ships and thrown rocks meet the water where it is drawn.
##
## [codeblock]
## var sea := Sea.new()
## add_child(sea)
## var y := sea.height(ship.global_position.x, ship.global_position.z)
## [/codeblock]

## Keep in step with W0..W3 in assets/shaders/sea.gdshader: direction x, z,
## wavelength (m), amplitude (m).
const WAVES := [
	[1.0, 0.25, 46.0, 0.34], [0.55, 0.85, 23.0, 0.18], [-0.4, 0.92, 11.0, 0.08], [0.9, -0.45, 6.5, 0.04],
	# Two more, at lengths and headings that share no common period with the
	# rest, so the crests never fall into a regular lattice.
	[-0.83, 0.56, 31.7, 0.12], [0.27, -0.96, 14.3, 0.06],
]
const NEAR := 360.0
const STEP := 3.0
## Most FFT cascades the water's shader reads (fft_scales in sea.gdshader).
const CHOP_CASCADES := 3

## Wave height: 1 a fair day, up to 3 in a storm.
var swell: float = 1.0:
	set(v):
		swell = v
		_mat.set_shader_parameter("swell", v)
## Seconds of sea time; drives every wave.
var time: float = 0.0
## Whirlpool: centre (x, z), funnel radius, depth at the eye. Zero radius for none.
var vortex := Vector4.ZERO:
	set(v):
		vortex = v
		_mat.set_shader_parameter("vortex", v)
## A great wave going over the sea by itself, as Poseidon sends them (Odyssey
## 5.313, 366): see [method raise_surge]. Its height (m); 0 for none.
var surge := 0.0:
	set(v):
		surge = v
		_tell_surge()
## Which way it goes (x, z), how far along that way its crest is (m, from the
## world's middle), how fast it goes (m/s), and where across its way its middle
## is.
var surge_dir := Vector2(0.0, 1.0)
var surge_at := 0.0
var surge_speed := 9.0
var surge_mid := 0.0
## See [method set_inlet].
var _inlet := Vector4.ZERO
var _inlet_half := 0.0
## How far (m) it takes to rise before its crest, to sink behind it, and how
## far out to each side it stands. Keep in step with surge_wave in sea.gdshader.
const SURGE_FRONT := 9.0
const SURGE_BACK := 20.0
const SURGE_WIDE := 120.0
## What one treading water stirs of it, as if he swam so fast (m/s).
const STILL_STIRS := 0.35
## A ship whose hull the water is kept out of (see Ship).
var hull: Node3D
## True while the water makes room for a hull.
var _parted: bool = false
## False for a raft: the water washes in between her timbers.
var hull_dry: bool = true
## The fine chop on the swell: wind waves from GodotOceanWaves, computed by
## FFT on the graphics card (see [method chop_wanted]). Null where it is not
## drawn; the swell alone is the sea there. Drawn only: [method height] is
## the swell, the chop's few tens of centimetres are not in it.
var chop: OceanWaveGenerator
var _cascades: Array[OceanCascade] = []
var _chop_due := 0.0
var _chop_disp := Texture2DArrayRD.new()
var _chop_norm := Texture2DArrayRD.new()
var _mat: ShaderMaterial
var _calm: ShaderMaterial
var _near: MeshInstance3D
var _waves: Array = []


func _init() -> void:
	name = "Sea"
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/sea.gdshader")
	_mat.set_shader_parameter("vortex_spin", 1.0)
	for w: Array in WAVES:
		var d := Vector2(w[0], w[1]).normalized()
		var k := TAU / float(w[2])
		_waves.append([d, k, sqrt(9.8 / k), float(w[3])])
	# A dense grid near the eye, carried along with it.
	var cells := int(NEAR * 2.0 / STEP)
	if Game.lite:
		cells = int(cells * 0.6)
	var plane := PlaneMesh.new()
	plane.size = Vector2(NEAR * 2.0, NEAR * 2.0)
	plane.subdivide_width = cells
	plane.subdivide_depth = cells
	_near = MeshInstance3D.new()
	_near.mesh = plane
	_near.material_override = _mat
	_near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_near.extra_cull_margin = 8.0
	add_child(_near)
	# Beyond it, a ring of flat sea out to the horizon, just under the near grid's edge.
	var far := MeshInstance3D.new()
	var big := PlaneMesh.new()
	big.size = Vector2(16000.0, 16000.0)
	far.mesh = big
	_calm = _mat.duplicate() as ShaderMaterial
	_calm.set_shader_parameter("swell", 0.0)
	far.material_override = _calm
	far.position.y = -0.35
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far)


func _ready() -> void:
	if chop_wanted(RenderingServer.get_rendering_device() != null, Game.lite, int(Game.settings["quality"])):
		_start_chop()


## Whether the FFT chop is drawn: only with a RenderingDevice to compute it
## on (Forward+ or Mobile, not the browser's Compatibility renderer and not
## headless), never on a phone, and not at Low graphics.
static func chop_wanted(has_device: bool, lite: bool, quality: int) -> bool:
	return bool(Data.tune("ocean.enabled", true)) and has_device and not lite and quality >= 1


## The chop's wave fields from [param rows] (the "ocean.cascades" rows of
## tuning.json), each with its own seed drawn from [param seed_base] and its
## own start time, so no two cascades line up.
static func make_cascades(rows: Array, seed_base: int) -> Array[OceanCascade]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_base
	var out: Array[OceanCascade] = []
	for i in mini(rows.size(), CHOP_CASCADES):
		var row: Dictionary = rows[i]
		var c := OceanCascade.new()
		c.tile_length = Vector2.ONE * float(row.get("tile", 50.0))
		c.displacement_scale = float(row.get("displacement", 0.0))
		c.normal_scale = float(row.get("normal", 1.0))
		c.wind_speed = float(row.get("wind", 5.0))
		c.wind_direction = float(row.get("direction", 0.0))
		c.fetch_length = float(row.get("fetch", 150.0))
		c.swell = float(row.get("swell", 0.8))
		c.spread = float(row.get("spread", 0.2))
		c.detail = float(row.get("detail", 1.0))
		c.whitecap = float(row.get("whitecap", 0.5))
		c.foam_amount = float(row.get("foam", 0.0))
		c.spectrum_seed = Vector2i(rng.randi_range(-10000, 10000), rng.randi_range(-10000, 10000))
		c.time = 120.0 + PI * i
		out.append(c)
	return out


## What the water's shader needs of each cascade: 1 / tile length, then the
## displacement and normal scales.
static func chop_scales(cascades: Array[OceanCascade]) -> PackedVector4Array:
	var out := PackedVector4Array()
	out.resize(CHOP_CASCADES)
	for i in cascades.size():
		var c := cascades[i]
		out[i] = Vector4(1.0 / c.tile_length.x, c.displacement_scale, c.normal_scale, 0.0)
	return out


func _start_chop() -> void:
	_cascades = make_cascades(Data.tune("ocean.cascades", []), int(Data.tune("ocean.seed", 1234)))
	if _cascades.is_empty():
		return
	chop = OceanWaveGenerator.new()
	chop.name = "Chop"
	chop.map_size = int(Data.tune("ocean.map_size", 256))
	add_child(chop)
	chop.init_gpu(maxi(2, _cascades.size()))
	_chop_disp.texture_rd_rid = chop.descriptors[&'displacement_map'].rid
	_chop_norm.texture_rd_rid = chop.descriptors[&'normal_map'].rid
	_mat.set_shader_parameter("fft_disp", _chop_disp)
	_mat.set_shader_parameter("fft_norm", _chop_norm)
	_mat.set_shader_parameter("fft_scales", chop_scales(_cascades))
	_mat.set_shader_parameter("fft_fade", Vector4(float(Data.tune("ocean.fade_start", 150.0)), float(Data.tune("ocean.fade_rate", 0.007)),
		float(Data.tune("ocean.normal_fade", 0.0175)), float(Data.tune("ocean.foam_fade", 0.0075))))
	_mat.set_shader_parameter("fft_foam", float(Data.tune("ocean.foam_strength", 0.75)))
	_mat.set_shader_parameter("fft_count", _cascades.size())
	# Every cascade computed once before the first frame draws them.
	chop.update(0.0, _cascades)
	chop.update(0.0, _cascades)


func _notification(what: int) -> void:
	# Let go of the generator's textures before it frees them.
	if what == NOTIFICATION_PREDELETE:
		_chop_disp.texture_rd_rid = RID()
		_chop_norm.texture_rd_rid = RID()


## Sends a great wave [param tall] metres high going the way [param dir], to
## come to [param at] in [param seconds].
func raise_surge(dir: Vector2, at: Vector3, tall: float, seconds: float, speed: float = 9.0) -> void:
	surge_dir = dir.normalized()
	surge_speed = speed
	surge_at = surge_dir.dot(Vector2(at.x, at.z)) - speed * seconds
	surge_mid = surge_dir.orthogonal().dot(Vector2(at.x, at.z))
	surge = tall


## How long (s) until the great wave's crest is at [param at]: less than 0 once
## it has gone by, INF when there is none.
func surge_due(at: Vector3) -> float:
	return (surge_dir.dot(Vector2(at.x, at.z)) - surge_at) / surge_speed if surge > 0.0 else INF


func _tell_surge() -> void:
	_mat.set_shader_parameter("surge", Vector4(surge_dir.x, surge_dir.y, surge_at, surge))
	_mat.set_shader_parameter("surge_mid", surge_mid)


## Somebody swims in it: he breaks the water at [param at], heading [param yaw]
## at [param pace] m/s. Rings go out from him and his wash is white (see
## [Swimmer], who tells it every frame). A pace below 0 is nobody.
func stir(at: Vector3, yaw: float, pace: float) -> void:
	_mat.set_shader_parameter("bather", Vector4(at.x, at.z, maxf(pace, STILL_STIRS), yaw) if pace >= 0.0 else Vector4.ZERO)


func _process(delta: float) -> void:
	time += delta
	if surge > 0.0:
		surge_at += surge_speed * delta
		_tell_surge()
	if chop != null:
		_chop_due += delta
		if _chop_due >= 1.0 / float(Data.tune("ocean.updates_per_second", 30.0)):
			chop.update(_chop_due, _cascades)
			_chop_due = 0.0
	_mat.set_shader_parameter("sea_time", time)
	_mat.set_shader_parameter("detail_scale", Game.detail())
	if hull != null and hull.is_inside_tree():
		var yaw := hull.global_rotation.y
		var xf := Vector4(hull.global_position.x, hull.global_position.z, sin(yaw), cos(yaw))
		# Both the near swell and the flat sea under it, or the one shows where the other is cut away.
		for m: ShaderMaterial in [_mat, _calm]:
			m.set_shader_parameter("hull_xf", xf)
			m.set_shader_parameter("hull_size", hull.get("plan") if hull.get("plan") != null else Vector2(Ship.BEAM * 0.5, Ship.LENGTH * 0.5))
			m.set_shader_parameter("hull_dry", hull_dry)
		_mat.set_shader_parameter("hull_speed", float(hull.get("speed")) if hull.get("speed") != null else 0.0)
		_parted = true
	elif _parted:
		# She is gone (broken up, or left astern): the sea closes over the place.
		for m: ShaderMaterial in [_mat, _calm]:
			m.set_shader_parameter("hull_size", Vector2.ZERO)
		_parted = false
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		# Snapped to whole cells, so the grid does not swim under the waves.
		var c := cam.global_position
		var span := NEAR * 2.0 / float((_near.mesh as PlaneMesh).subdivide_width + 1)
		_near.global_position = Vector3(snappedf(c.x, span), 0.0, snappedf(c.z, span))
		# The flat sea gives way to the swell a few cells inside its edge.
		_calm.set_shader_parameter("near_hole", Vector3(_near.global_position.x, _near.global_position.z, NEAR - span * 3.0))


## Tells the water how deep it is: [param tex] holds the sea floor's height
## over [param rect] (x, z of its corner, then width and depth in metres),
## as (height + 12) / 16, so the shallows show turquoise over the sand and
## the surf breaks at the waterline.
func set_floor(tex: Texture2D, rect: Vector4) -> void:
	_mat.set_shader_parameter("ground_tex", tex)
	_mat.set_shader_parameter("ground_rect", rect)


## A river runs out into it at [param mouth] (x, z), coming from [param up]:
## [param half_width] metres to each side of that line the sea lies down and
## goes in under the river, whose own water is seen there. (Left alone, the
## swell runs on up the river and its crests stand before it.)
func set_inlet(mouth: Vector2, up: Vector2, half_width: float) -> void:
	_inlet = Vector4(mouth.x, mouth.y, up.x, up.y)
	_inlet_half = half_width
	for m: ShaderMaterial in [_mat, _calm]:
		m.set_shader_parameter("inlet", _inlet)
		m.set_shader_parameter("inlet_half", half_width)


## How far it has given way to a river at [param p]: x how much of its waves is
## gone, y how far (m) it lies under its own level (see given_way in
## sea.gdshader).
func _given_way(p: Vector2) -> Vector2:
	if _inlet_half <= 0.0:
		return Vector2.ZERO
	var mouth := Vector2(_inlet.x, _inlet.y)
	var up := (Vector2(_inlet.z, _inlet.w) - mouth).normalized()
	var along := (p - mouth).dot(up)
	var side := 1.0 - smoothstep(_inlet_half, _inlet_half + 7.0, absf((p - mouth).cross(up)))
	var calm := smoothstep(-14.0, 1.0, along) * side
	return Vector2(calm, 0.35 * calm + 2.4 * smoothstep(5.0, 30.0, along) * side)


## Height of the water surface at (x, z) now, metres above sea level.
func height(x: float, z: float) -> float:
	var h := 0.0
	var p := Vector2(x, z)
	for w: Array in _waves:
		h += float(w[3]) * swell * sin(float(w[1]) * ((w[0] as Vector2).dot(p) - float(w[2]) * time))
	var less := _given_way(p)
	h = h * (1.0 - less.x) - less.y
	if surge > 0.0:
		var ahead := surge_dir.dot(p) - surge_at
		var across := (surge_dir.orthogonal().dot(p) - surge_mid) / SURGE_WIDE
		var s := ahead / (SURGE_FRONT if ahead > 0.0 else SURGE_BACK)
		h += surge * exp(-s * s - across * across)
	if vortex.z > 0.0:
		var r := p.distance_to(Vector2(vortex.x, vortex.y)) / vortex.z
		h -= vortex.w / (1.0 + 9.0 * r * r)
	return h
