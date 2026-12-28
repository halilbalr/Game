class_name Ship
extends Node3D
## Odysseus's black ship: a long open hull with a high curved stern, a red
## painted bow, a mast with a square sail, oars and the men at them. It
## rides the swell of the [Sea] it is given and is steered from the stern,
## by the player (see [member controlled]) or by its own helmsman toward
## [member autopilot_to]. Front is -Z.
##
## [codeblock]
## var ship := Ship.new()
## ship.sea = sea_world.sea
## ship.ground = sea_world.ground_height
## add_child(ship)
## ship.controlled = true
## [/codeblock]

signal struck_rock(strength: float)
## The bow has driven into a wave and thrown spray back over the ship (0..1).
signal sprayed(strength: float)

const LENGTH := 22.0
const BEAM := 3.6
const OARS_A_SIDE := 10
## Between a rower's two hands on the loom (m).
const HANDS_APART := 0.27
## The middle of an oar's blade from the oarlock (m).
const BLADE_AT := 3.6
## The tiller's set at rest, its end where the helmsman holds it.
const TILLER_YAW := -0.1

## Half the beam and half the length the water sees (see [member Sea.hull]).
var plan := Vector2(BEAM * 0.5, LENGTH * 0.5)
## How far fore and aft, and to the sides, she feels the swell (m), and how
## deep she lies in it.
var ride := Vector2(8.0, 1.6)
var draught := 0.1
## How she answers the steering oar (rad/s at full way), and how quickly she
## gives to the swell.
var answers := 0.32
var limber := 3.0
## How quickly she is lifted (1/s).
var heave := 4.0
## The water it floats on.
var sea: Sea
## Callable(x, z) -> float: the height of the ground (islands, rocks) there.
var ground: Callable
## When true the movement controls steer and row.
var controlled: bool = false
## When set (and not controlled) the ship makes for this point by itself.
var autopilot_to: Variant = null
var max_speed: float = 5.0
## What the wind in her sail gives her while nobody rows (a share of
## [member max_speed]), and what wind and sea turn her by (rad/s).
var way: float = 0.0
var veer: float = 0.0
## The helm's own camera keeps forward of this (m from amidships): aft of it
## the stern climbs over a man's head and would stand before the lens (see
## [HelmView]).
var stern_clear: float = 9.3
## Metres a second, forward.
var speed: float = 0.0
## Pushed by currents, waves and the whirlpool: metres a second.
var drift := Vector3.ZERO
## The water's own flow here (a whirlpool's draw): the drift settles toward it.
var current := Vector3.ZERO
## Drawn up on a beach: it rides the swell but goes nowhere.
var moored: bool = false
## Seconds it has been pinned against rock (the script decides what that costs).
var damage: float = 0.0
## Where the player stands to steer, and the mast he can be bound to.
var helm: Node3D
var mast_spot: Node3D
## The tiller of the steering oar, with "GripL" and "GripR" where the
## helmsman's hands go. It swings with the steering.
var tiller: Node3D
var _bonds: Array[MeshInstance3D] = []
var rowers: Array[Humanoid] = []
## Oar station (0..OARS_A_SIDE * 2 - 1, port first) -> the man at it. A
## station not in it has no man: its oar is not rigged, or (taken by
## Scylla) trails alongside.
var _manned: Dictionary = {}
var _lost: Dictionary = {}
var _yaw: float = 0.0
var _hull: Node3D
var _oars: MultiMesh
var _sail: MeshInstance3D
var _stroke: float = 0.0
var _throttle: float = 0.0
var _steer: float = 0.0
var _bump_cool: float = 0.0
var _spray: CPUParticles3D
var _churn: CPUParticles3D
var _oar_xf: Array[Transform3D] = []
var _spray_cool: float = 0.0
var _wind_t: float = 0.0


func _init() -> void:
	name = "Ship"
	# After the man at its helm, so his eye is drawn smoothly between steps
	# (see Player._process).
	process_physics_priority = 10
	# And after the rowers have moved, so the oars are laid through their hands.
	process_priority = 10


func _ready() -> void:
	_yaw = rotation.y
	if sea != null:
		sea.hull = self
	_hull = Node3D.new()
	_hull.add_to_group(&"deck")
	add_child(_hull)
	var mi := MeshInstance3D.new()
	mi.mesh = hull_mesh()
	_hull.add_child(mi)
	_sail = MeshInstance3D.new()
	_sail.mesh = sail_mesh()
	_sail.position = Vector3(0, 0, -1.0)
	_hull.add_child(_sail)
	_oars = MultiMesh.new()
	_oars.transform_format = MultiMesh.TRANSFORM_3D
	_oars.mesh = Shipwright.oar()
	_oars.instance_count = OARS_A_SIDE * 2
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = _oars
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hull.add_child(mm)
	helm = Node3D.new()
	helm.name = "Helm"
	helm.position = Vector3(0.0, 0.3, LENGTH * 0.5 - 3.4)
	_hull.add_child(helm)
	# Bound "upright against the mast-step", his back to the mast, facing the bow.
	mast_spot = Node3D.new()
	mast_spot.name = "Mast"
	mast_spot.position = Vector3(0.0, 0.14, -1.36)
	_hull.add_child(mast_spot)
	tiller = Node3D.new()
	tiller.name = "Tiller"
	tiller.position = Vector3(BEAM * 0.5 + 0.12, 1.55, LENGTH * 0.5 - 4.39)
	# Swung aft, its end within the helmsman's reach.
	tiller.rotation.y = TILLER_YAW
	_hull.add_child(tiller)
	var bar := MeshInstance3D.new()
	bar.mesh = Shipwright.tiller()
	tiller.add_child(bar)
	for g: Array in [["GripL", Vector3(-1.42, -0.09, 0.06)], ["GripR", Vector3(-1.12, -0.08, 0.06)]]:
		var grip := Node3D.new()
		grip.name = g[0]
		grip.position = g[1]
		tiller.add_child(grip)
	var outfits: Dictionary = Data.characters.get("outfits", {})
	# The middle benches are manned; fewer on phones.
	var benches: Array = [3, 4, 5, 6] if Game.lite else [2, 3, 4, 5, 6, 7]
	var n := 0
	for k: int in benches:
		for side_i in 2:
			var side := -1.0 if side_i == 0 else 1.0
			var h := Humanoid.new()
			_hull.add_child(h)
			h.setup("oarsman", outfits.get("oarsman", {}), n * 5 + 1, "")
			n += 1
			h.stance = &"row"
			# Facing the stern, as rowers do, on the bench just forward of his oar.
			h.rotation.y = PI
			h.position = Vector3(side * 0.8, 0.42, station_z(k) - 0.55)
			rowers.append(h)
			_manned[side_i * OARS_A_SIDE + k] = h
	_spray = _bow_spray()
	_hull.add_child(_spray)
	_spray.position = Vector3(0.0, 0.7, -LENGTH * 0.5 + 0.8)
	_churn = _blade_churn()
	_hull.add_child(_churn)
	_place_oars()


## Fore-and-aft position of oar station [param k] (0 at the bow end).
static func station_z(k: int) -> float:
	return -7.0 + k * 1.45


## Takes [param n] men from the benches (Scylla). Returns their positions.
func lose_rowers(n: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in mini(n, rowers.size()):
		var h: Humanoid = rowers.back()
		out.append(h.global_position)
		release_rower(h)
		h.queue_free()
	return out


## Takes [param h] off his bench, still in the scene, for whatever carries
## him off (Scylla): his station is left unmanned and its oar trails
## alongside; his hands let go of it.
func release_rower(h: Humanoid) -> void:
	rowers.erase(h)
	for st: int in _manned.keys():
		if _manned[st] == h:
			_manned.erase(st)
			_lost[st] = true
	h.reach_l = null
	h.reach_r = null
	h.reach_weight = 0.0


## Shows the first [param n] turns of rope binding a man to the mast (0 for none).
func show_bonds(n: int) -> void:
	if _bonds.is_empty():
		for i in 5:
			var mi := MeshInstance3D.new()
			mi.mesh = bond_mesh(i)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_hull.add_child(mi)
			_bonds.append(mi)
	for i in _bonds.size():
		_bonds[i].visible = i < n


## A deckhand standing on the ship at [param pos] (hull space), facing [param yaw].
func add_hand(pos: Vector3, yaw: float, variant: int) -> Humanoid:
	var h := Humanoid.new()
	_hull.add_child(h)
	h.setup("oarsman", Data.characters.get("outfits", {}).get("oarsman", {}), variant, "")
	h.position = pos
	h.rotation.y = yaw
	return h


## Seats [param h] at oar station [param station] (port 0..9, starboard 10..19) and sets him rowing.
func man_station(h: Humanoid, station: int) -> void:
	var side := -1.0 if station < OARS_A_SIDE else 1.0
	h.stance = &"row"
	h.rotation = Vector3(0.0, PI, 0.0)
	h.position = Vector3(side * 0.8, 0.42, station_z(station % OARS_A_SIDE) - 0.55)
	rowers.append(h)
	_manned[station] = h
	_lost.erase(station)


## Shows or hides the sail (it is furled when rowing hard or in the strait).
func set_sail(up: bool) -> void:
	_sail.visible = up


## World point ahead of the bow, [param ahead] metres.
func bow(ahead: float = 0.0) -> Vector3:
	return global_position + global_transform.basis * Vector3(0, 0, -LENGTH * 0.5 - ahead)


## The ship's heading as a flat unit vector.
func forward() -> Vector3:
	return Vector3(-sin(_yaw), 0.0, -cos(_yaw))


## Puts the ship at [param pos] facing [param yaw] at once.
func place(pos: Vector3, yaw: float) -> void:
	_yaw = yaw
	speed = 0.0
	drift = Vector3.ZERO
	global_position = Vector3(pos.x, 0.0, pos.z)
	rotation = Vector3(0.0, yaw, 0.0)


func _physics_process(delta: float) -> void:
	var throttle := 0.0
	var steer := 0.0
	if moored:
		speed = 0.0
		drift = Vector3.ZERO
	elif controlled:
		var v := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		throttle = clampf(-v.y, -0.4, 1.0)
		steer = -v.x
		if Input.is_action_pressed(&"sprint"):
			throttle = minf(throttle * 1.25, 1.25)
		throttle = maxf(throttle, way)
	elif autopilot_to is Vector3:
		var to: Vector3 = (autopilot_to as Vector3) - global_position
		to.y = 0.0
		if to.length() > 6.0:
			throttle = 0.8
			steer = clampf(forward().signed_angle_to(to, Vector3.UP) * 2.0, -1.0, 1.0)
	_throttle = move_toward(_throttle, throttle, delta * 0.6)
	_steer = move_toward(_steer, steer, delta * 2.0)
	speed = move_toward(speed, _throttle * max_speed, delta * (0.9 if absf(_throttle * max_speed) > absf(speed) else 0.6))
	# The steering oar bites harder the faster she goes.
	_yaw += _steer * answers * clampf(absf(speed) / 2.5, 0.25, 1.0) * delta * signf(speed + 0.01)
	if not moored:
		_yaw += veer * delta
	var move := forward() * speed + drift
	var next := global_position + move * delta
	# Rock and shore: look ahead of the bow (or the stern going astern).
	_bump_cool -= delta
	if ground.is_valid() and not moored:
		var probe := next + forward() * (plan.y * 0.9 if speed >= 0.0 else -plan.y * 0.9)
		if float(ground.call(probe.x, probe.z)) > -0.8:
			var hit := absf(speed) + drift.length()
			speed = -speed * 0.25
			drift = -drift * 0.3
			# The crew fend her off with their oars: a push away from the rock,
			# down its slope, so she is never left pinned against a cliff.
			var gx := float(ground.call(probe.x + 2.0, probe.z)) - float(ground.call(probe.x - 2.0, probe.z))
			var gz := float(ground.call(probe.x, probe.z + 2.0)) - float(ground.call(probe.x, probe.z - 2.0))
			var away := Vector3(-gx, 0.0, -gz)
			if away.length() < 0.001:
				away = -forward() if speed >= 0.0 else forward()
			drift += away.normalized() * 2.2
			next = global_position
			damage += delta
			if _bump_cool <= 0.0:
				_bump_cool = 1.2
				struck_rock.emit(hit)
	global_position = next
	drift = drift.move_toward(current, delta * 1.5)
	# Ride the swell: height from the middle, pitch and roll from the ends and sides.
	if sea != null:
		var f := forward()
		var side := Vector3(-f.z, 0.0, f.x)
		var p := global_position
		var hb := sea.height(p.x + f.x * ride.x, p.z + f.z * ride.x)
		var hs := sea.height(p.x - f.x * ride.x, p.z - f.z * ride.x)
		var hl := sea.height(p.x - side.x * ride.y, p.z - side.z * ride.y)
		var hr := sea.height(p.x + side.x * ride.y, p.z + side.z * ride.y)
		global_position.y = lerpf(global_position.y, (hb + hs + hl + hr) * 0.25 - draught, minf(1.0, delta * heave))
		var pitch := atan2(hb - hs, ride.x * 2.0)
		var roll := atan2(hl - hr, ride.y * 2.0) * 0.8 - _steer * speed * 0.012
		rotation = Vector3(lerp_angle(rotation.x, pitch, minf(1.0, delta * limber)), _yaw, lerp_angle(rotation.z, roll, minf(1.0, delta * limber)))
		# The bow driving into the face of a wave throws up spray: more the
		# faster she goes and the higher the water stands at the stem.
		_spray_cool -= delta
		var dig := hb - global_position.y
		_spray.emitting = speed > 2.0
		if _spray_cool <= 0.0 and speed > 2.2 and dig > 0.12:
			_spray_cool = 2.0
			var strength := clampf(dig * speed / 3.0, 0.15, 1.0)
			_spray.restart()
			sprayed.emit(strength)
	else:
		rotation.y = _yaw
	# The oars keep stroke with the speed asked of them.
	_stroke += delta * (1.2 + 2.6 * clampf(absf(_throttle), 0.0, 1.25))
	if absf(_throttle) < 0.05 and absf(speed) < 0.3:
		_stroke = lerpf(_stroke, snappedf(_stroke, TAU), delta)
	for r in rowers:
		r.row_phase = _stroke


func _process(delta: float) -> void:
	_place_oars()
	# The sail breathes: the wind fills it and eases off, never quite steady.
	_wind_t += delta
	if _sail.visible:
		var gust := 0.5 + 0.5 * sin(_wind_t * 0.7) * sin(_wind_t * 0.23 + 1.3)
		_sail.scale = Vector3(1.0, 1.0, 0.85 + 0.3 * gust + 0.04 * sin(_wind_t * 3.1))
	# The tiller swings opposite to the turn it makes.
	tiller.rotation.y = TILLER_YAW - _steer * 0.32


## Lays each manned oar from its oarlock to where the stroke has its handle,
## and the rower's two hands on the loom.
func _place_oars() -> void:
	if _oars == null:
		return
	var blades := PackedVector3Array()
	for i in OARS_A_SIDE * 2:
		var side := -1.0 if i < OARS_A_SIDE else 1.0
		var lock := Vector3(side * (BEAM * 0.5 - 0.1), 0.85, station_z(i % OARS_A_SIDE))
		var out := Vector3(side, 0.0, 0.0)
		if _manned.has(i) and is_instance_valid(_manned[i]):
			var man := _manned[i] as Humanoid
			# (He moves after she has laid his oar.)
			man.process_priority = process_priority + 1
			var grip := man.transform * Humanoid.handle_at(man.row_phase)
			out = lock - grip
			var apart := out.normalized() * HANDS_APART * 0.5
			if apart.dot(man.basis.x) > 0.0:
				apart = -apart
			man.reach_l = _hull.to_global(grip + apart)
			man.reach_r = _hull.to_global(grip - apart)
			if cos(man.row_phase) > 0.2:
				var blade := lock + out.normalized() * BLADE_AT
				blades.append(Vector3(blade.x, draught + 0.03, blade.z))
		elif _lost.has(i):
			# Let go: the oar swings back along the hull and trails in the water.
			out = Vector3(side * 0.35, -0.22, 1.0)
		else:
			# No man at it: the oar is not shipped. Drawn at no size.
			_set_oar(i, Transform3D(Basis().scaled(Vector3.ZERO), lock))
			continue
		var x := out.normalized()
		var z := x.cross(Vector3.UP).normalized()
		var y := z.cross(x)
		_set_oar(i, Transform3D(Basis(x, y, z), lock))
	# "The water went white under the blades" (Odyssey 12.172).
	_churn.emitting = not blades.is_empty() and (absf(speed) > 0.4 or absf(_throttle) > 0.05)
	if _churn.emitting:
		_churn.emission_points = blades


func _set_oar(i: int, xf: Transform3D) -> void:
	if _oar_xf.size() < OARS_A_SIDE * 2:
		_oar_xf.resize(OARS_A_SIDE * 2)
	_oar_xf[i] = xf
	_oars.set_instance_transform(i, xf)


## Oar [param station]'s transform in the hull's space: the oarlock, and +X
## out along the loom to the blade.
func oar_transform(station: int) -> Transform3D:
	return _oar_xf[station] if station < _oar_xf.size() else Transform3D()


# --- shapes -------------------------------------------------------------------------

## Half the beam at [param v] (0 the stem, 1 the stern). The sea keeps out of
## this plan: keep sea.gdshader's hull mask in step.
static func _half_beam(v: float) -> float:
	return BEAM * 0.5 * pow(sin(PI * clampf(v, 0.0, 1.0)), 0.55)


static func _sheer(v: float) -> float:
	# The gunwale rises to the bow and climbs high at the stern.
	return 1.05 + 0.9 * pow(smoothstep(0.18, 0.0, v), 2.0) + 2.4 * pow(smoothstep(0.78, 1.0, v), 2.0)


static func _hull_point(u: float, v: float, inset: float) -> Vector3:
	var th := (u - 0.5) * PI
	var b := maxf(_half_beam(v) - inset, 0.02)
	var g := _sheer(v)
	# The keel's line rises toward stem and stern, but never out of the water.
	var d := 1.0 - inset - 0.62 * pow(smoothstep(0.17, 0.0, v), 1.5) - 0.66 * pow(smoothstep(0.82, 1.0, v), 1.5)
	return Vector3(b * sin(th), g - (g + d) * pow(cos(th), 1.4), lerpf(-LENGTH * 0.5, LENGTH * 0.5, v))


## The hull, deck, benches, mast, stern post, steering oar and rigging.
static func hull_mesh() -> ArrayMesh:
	return Shipwright.hull(true, true)


static var _thrown: ImageTexture


## A handful of thrown water: drops of all sizes with a breath of mist among
## them, thinning out from the middle.
static func thrown_water() -> ImageTexture:
	if _thrown != null:
		return _thrown
	const SIDE := 96
	var a := PackedFloat32Array()
	a.resize(SIDE * SIDE)
	for y in SIDE:
		for x in SIDE:
			var off := Vector2(x + 0.5, y + 0.5) / SIDE * 2.0 - Vector2.ONE
			a[y * SIDE + x] = 0.13 * pow(maxf(1.0 - off.length(), 0.0), 1.6) * (0.5 + Sculpt.noise(x * 0.09, y * 0.09))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 46:
		var from := Vector2.from_angle(rng.randf() * TAU) * SIDE * 0.44 * pow(rng.randf(), 0.7)
		var at := Vector2(SIDE, SIDE) * 0.5 + from
		var r := lerpf(1.1, 4.4, pow(rng.randf(), 3.0))
		for y in range(maxi(int(at.y - r) - 1, 0), mini(int(at.y + r) + 2, SIDE)):
			for x in range(maxi(int(at.x - r) - 1, 0), mini(int(at.x + r) + 2, SIDE)):
				var d := Vector2(x + 0.5, y + 0.5).distance_to(at)
				a[y * SIDE + x] = maxf(a[y * SIDE + x], clampf(r - d + 0.5, 0.0, 1.0) * lerpf(0.9, 0.55, r / 4.4))
	var img := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y in SIDE:
		for x in SIDE:
			img.set_pixel(x, y, Color(1, 1, 1, a[y * SIDE + x]))
	img.generate_mipmaps()
	_thrown = ImageTexture.create_from_image(img)
	return _thrown


## White water where the blades are drawn through it.
static func _blade_churn() -> CPUParticles3D:
	var p := _bow_spray()
	p.amount = 60 if Game.lite else 160
	p.lifetime = 0.9
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.5
	p.gravity = Vector3(0.0, -3.4, 0.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	p.scale_amount_min = 0.35
	p.scale_amount_max = 0.95
	return p


## Spray thrown off the stem: fine drops flung up and aft that spread as
## they fall back, in whatever light there is.
static func _bow_spray() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 150
	p.lifetime = 1.3
	p.local_coords = false
	p.emitting = false
	p.direction = Vector3(0.0, 1.0, 0.5)
	p.spread = 55.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 7.5
	p.gravity = Vector3(0, -9.8, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.9, 0.2, 0.4)
	p.scale_amount_min = 0.1
	p.scale_amount_max = 0.5
	var spread := Curve.new()
	spread.max_value = 2.0
	spread.add_point(Vector2(0.0, 0.45))
	spread.add_point(Vector2(1.0, 1.7))
	p.scale_amount_curve = spread
	p.angle_min = -180.0
	p.angle_max = 180.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.6))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(0.6, 0.6)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Lit, so that it is no brighter than the evening it is thrown up in.
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	m.disable_receive_shadows = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.92, 0.96, 0.97)
	m.albedo_texture = thrown_water()
	quad.material = m
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## How a bound man is girt from chest to shins: the height of each bond above
## his feet, half his width there with his arms at his sides, and how far his
## front stands before his middle (m).
const GIRTH := [[1.24, 0.262, 0.18], [1.05, 0.272, 0.185], [0.84, 0.285, 0.17], [0.6, 0.255, 0.14], [0.33, 0.2, 0.1]]
## The mast's middle and its thickness where he stands against it (m).
const MAST_AT := -1.0
const MAST_THICK := 0.135


## Bond [param i] of the rope that binds a man to the mast: two turns drawn
## tight about the mast and his body, from the chest down to the shins.
static func bond_mesh(i: int) -> ArrayMesh:
	var by: Array = GIRTH[i]
	var thick := 0.015
	var about := PackedVector2Array()
	for k in 40:
		var a := TAU * k / 40.0
		# (A body is squarer than an oval.)
		about.append(Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.75) * (float(by[1]) + thick),
			-1.36 + signf(sin(a)) * pow(absf(sin(a)), 0.75) * (float(by[2]) + thick)))
		about.append(Vector2(cos(a), sin(a)) * (MAST_THICK + thick) + Vector2(0.0, MAST_AT))
	# A rope drawn tight lies along the hull of all it goes round.
	var hull := Geometry2D.convex_hull(about)
	var from := 0
	for k in hull.size():
		if hull[k].y > hull[from].y:
			from = k
	var round_him := PackedVector3Array()
	var turns := 2
	for k in turns * (hull.size() - 1) + 1:
		var p := hull[(from + k) % (hull.size() - 1)]
		var on := float(k) / (hull.size() - 1)
		round_him.append(Vector3(p.x, 0.14 + float(by[0]) + thick * 2.1 * (on - 1.0) + 0.012 * sin(on * TAU + i * 2.1), p.y))
	var w := Shipwright.new()
	w.rod(round_him, PackedFloat32Array([thick, thick]), 7, Color(Shipwright.HEMP.r, Shipwright.HEMP.g, Shipwright.HEMP.b, 0.0), 1.0, Shipwright.Stuff.ROPE)
	return w.mesh()


## Where the sail lies at [param u] across and [param v] down it: bellied by
## the wind, drawn into folds from its corners and between the brails.
static func _sail_point(u: float, v: float) -> Vector3:
	var x := lerpf(-3.6, 3.6, u)
	var belly := sin(PI * u) * sin(PI * clampf(v * 0.9 + 0.1, 0.0, 1.0))
	var gores := absf(sin(PI * u * 8.0)) * (0.05 + 0.07 * v)
	var pull := 0.05 * sin((x * x * 0.7 + v * 9.0) * 1.7) * smoothstep(0.0, 0.3, v) * (1.0 - 0.5 * v)
	# (The foot, cut to a shallow arc, lifts between its two sheets.)
	return Vector3(x * (1.0 - 0.035 * sin(PI * v)), lerpf(8.3, 2.6 + 0.45 * sin(PI * u), v), -0.95 * belly - gores - pull * belly)


## The square sail of linen on its yard, bellied by the wind, with its ropes.
static func sail_mesh() -> ArrayMesh:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var weave := func(u: float, v: float) -> Color:
		var seam := absf(fposmod(u * 8.0, 1.0) - 0.5) > 0.47 or absf(fposmod(v * 6.0, 1.0) - 0.5) > 0.48
		# White linen, as Homer's sails are, a little weathered toward the foot.
		return Color(0.9, 0.86, 0.76).darkened((0.2 if seam else 0.0) + 0.08 * v + 0.05 * Sculpt.noise(u * 9.0, v * 7.0))
	var fine := 2 if not Game.lite else 1
	Sculpt.grid(gb, &"wool_2s", 40 * fine, 14 * fine, _sail_point, weave, false, Vector3(0, 5, 3))
	var whole := gb.build_mesh(Mats.all_local())
	var ropes := Shipwright.sail_ropes(_sail_point)
	for i in ropes.get_surface_count():
		whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ropes.surface_get_arrays(i))
		whole.surface_set_material(whole.get_surface_count() - 1, Shipwright.material())
	return whole
