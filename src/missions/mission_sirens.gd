extends SeaMission
## The Sirens, and Scylla and Charybdis. Odysseus stops his men's ears with
## wax and is bound to the mast to hear the Sirens' song; then he takes the
## helm through the strait, keeping under Scylla's cliff to escape the
## whirlpool, and loses six men to her.
## Source: Odyssey 12.153-263.

const START := Vector3(0.0, 0.0, 420.0)
const SIRENS := Vector2(-170.0, -140.0)
const SCYLLA := Vector2(230.0, -950.0)
const CHARYBDIS_ROCK := Vector2(-160.0, -950.0)
const WHIRL := Vector2(-50.0, -950.0)
const EXIT := Vector3(10.0, 0.0, -1320.0)
const SUN_ISLE := Vector2(80.0, -2000.0)
## Seconds in each turn of the whirlpool: sucking down, then spewing out.
const SUCK := 13.0
const SPEW := 7.0
## How high the sea heaves over her as she spews it out (m).
const SPEW_RISE := 4.5
## The song's drift on the ship, toward the Sirens' shore: metres a second at
## full longing. Nothing until his longing passes [constant PULL_FROM].
const SONG_PULL := 1.4
const PULL_FROM := 0.4
## How slow the world runs while Scylla's heads strike, so it is seen.
const SCYLLA_SLOW := 0.3
## Seconds the camera rides up the cliff beside a man she has taken.
const RIDE_UP := 2.8
## The view's field (degrees) when the song has drawn his eyes all the way
## in to the Sirens on their meadow, narrow as a glass: so narrow that
## [constant SONG_FRAME] metres of height about them fill it, from wherever
## the ship is; never wider than [constant SONG_FOV], abeam of them, nor
## narrower than [constant SONG_FOV_MIN], far off.
const SONG_FOV := 6.0
const SONG_FOV_MIN := 2.0
const SONG_FRAME := 12.0
## The least his own turning is slowed to through the song's narrowest view,
## so a swipe can still tear his eyes away.
const LOOK_SCALE_MIN := 0.1
## How far apart the Sirens' crags stand on the shore (m), and how high each
## is: room between them for both pairs of wings spread.
const SIREN_APART := 7.0
const CRAGS := [2.0, 2.6]
## How quickly a Siren turns on her crag to face the ship as it goes by (1/s).
const SIREN_TURN := 0.8
## One sheet of Charybdis's spray, wide by tall (m, before each one's own
## scale).
const SPOUT_SHEET := Vector2(0.45, 1.6)

var _whirl_on: bool = false
## The spray Charybdis throws up as she spews (see _charybdis_spout).
var _spout: GPUParticles3D
var _whirl_t: float = 0.0
var _longing: float = 0.0
var _resisting: bool = false
var _struggles: int = 0
## The two Sirens on their meadow (see [Siren]).
var _sirens: Array[Humanoid] = []
## Where the song draws his eyes: between the Sirens, at their faces.
var _song_at := Vector3(SIRENS.x, 4.0, SIRENS.y)
## Their bearing from his eyes on the last physics frame (rad, about UP),
## so the pull on his eyes keeps up with the ship going past them.
var _song_bearing := INF
## The oars at the mast, counted from the bow, and the two who left them to
## bind him.
const BY_MAST := 4
var _binders: Array[Humanoid] = []
## Where the Sirens sit on their shore: x, and the ground's height there.
var _shore := Vector2.ZERO


func _init() -> void:
	super()
	id = "sirens"
	has_double = false
	preset = "day"
	music = [&"sea", &"sirens", &"odyssey", &"lament"]
	ambience = [&"sea", &"strait"]
	outfits = ["odysseus", "achaean", "oarsman"]


## The Sirens' island: a low green meadow.
static func sirens_meadow() -> Island:
	var meadow := Island.new(SIRENS, Vector2(95.0, 70.0), 14.0, 21)
	meadow.meadow = 1.0
	meadow.coves = 1.0
	return meadow


## Where the Sirens' crags stand on [param meadow]: on the shore toward the
## ship's course, in from the sea, level with the meadow's middle, to dry
## ground. Returns x and the ground's height there.
static func sirens_shore(meadow: Island) -> Vector2:
	var x := SIRENS.x + 130.0
	while meadow.height(x, SIRENS.y) < 1.6 and x > SIRENS.x:
		x -= 1.0
	x -= 3.0
	return Vector2(x, meadow.height(x, SIRENS.y))


var _meadow: Island


func build_islands() -> void:
	var meadow := sirens_meadow()
	_meadow = meadow
	# The Sirens' shore, kept clear of trees and scrub about their crags.
	_shore = sirens_shore(meadow)
	meadow.flats.append([Vector2(_shore.x - 3.0, SIRENS.y), 10.0, _shore.y])
	# Black rocks off the far side of the meadow, where ships broke.
	meadow.stacks.append([SIRENS + Vector2(-120.0, -20.0), 6.0, 11.0])
	meadow.stacks.append([SIRENS + Vector2(-112.0, 14.0), 4.0, 6.0])
	meadow.stacks.append([SIRENS + Vector2(-90.0, -70.0), 5.0, 8.0])
	sea_world.add_island(meadow)
	meadow.turf(sea_world, 2.4, 3.0)
	# Scylla's rock: a sheer cliff whose peak is lost in cloud.
	var cliff := Island.new(SCYLLA, Vector2(160.0, 300.0), 160.0, 33)
	cliff.cliffs = 1.0
	cliff.ridges = 1.0
	# Her foot is ragged, but the strait side is kept clear for the ship.
	cliff.coves = 0.45
	cliff.stacks.append([SCYLLA + Vector2(175.0, 120.0), 10.0, 40.0])
	cliff.stacks.append([SCYLLA + Vector2(160.0, 160.0), 6.0, 22.0])
	sea_world.add_island(cliff)
	# Charybdis's rock: low, with a great fig tree on it.
	var low := Island.new(CHARYBDIS_ROCK, Vector2(60.0, 45.0), 9.0, 41)
	low.ridges = 0.5
	sea_world.add_island(low)
	var fig := MeshInstance3D.new()
	fig.mesh = Props.tree_mesh("fig", 5)
	fig.scale = Vector3.ONE * 2.6
	sea_world.add_child(fig)
	fig.position = Vector3(CHARYBDIS_ROCK.x + 10.0, low.height(CHARYBDIS_ROCK.x + 10.0, CHARYBDIS_ROCK.y) - 0.3, CHARYBDIS_ROCK.y)
	# The island of the Sun, far ahead.
	var sun := Island.new(SUN_ISLE, Vector2(260.0, 160.0), 70.0, 5)
	sun.ridges = 0.7
	sun.coves = 0.9
	sea_world.add_island(sun)


var _mouth := Vector3.INF


## The mouth of Scylla's cave, halfway up her cliff, facing the strait:
## found by walking in from the sea until the cliff stands that high.
func _cave_mouth() -> Vector3:
	if _mouth == Vector3.INF:
		var x := SCYLLA.x - 260.0
		while sea_world.ground_height(x, SCYLLA.y) < 62.0 and x < SCYLLA.x:
			x += 1.0
		_mouth = Vector3(x - 1.5, 62.0, SCYLLA.y)
	return _mouth


func prepare() -> void:
	ship.place(START, 0.0)
	# If the song drags her onto the shore, she breaks there.
	ship.struck_rock.connect(_on_struck_rock)
	board(ship.helm, true)
	_place_sirens()
	var mouth := MeshInstance3D.new()
	var dark := SphereMesh.new()
	dark.radius = 9.0
	dark.height = 12.0
	# Her cave: a dark that no daylight reaches, sunk in the cliff so only
	# its mouth shows, ragged where the rock stands proud of it.
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.012, 0.012, 0.016)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.material = m
	mouth.mesh = dark
	mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mouth)
	mouth.global_position = _cave_mouth() + Vector3(2.5, 0.0, 0.0)
	mouth.scale = Vector3(0.6, 1.0, 1.0)


## The drift the song puts on the ship: sideways toward the Sirens' shore, and
## stronger the longer he listens. Nothing until [constant PULL_FROM].
static func song_pull(longing: float, ship_x: float) -> Vector3:
	var toward := signf(SIRENS.x - ship_x)
	return Vector3(toward * SONG_PULL * smoothstep(PULL_FROM, 1.0, longing), 0.0, 0.0)


## The narrowest the song draws his view (degrees) with the Sirens
## [param away] metres off (see [constant SONG_FRAME]).
static func song_glass(away: float) -> float:
	return clampf(rad_to_deg(2.0 * atan(SONG_FRAME * 0.5 / maxf(away, 1.0))), SONG_FOV_MIN, SONG_FOV)


## The field of view (degrees) the song draws his eyes to from [param fov],
## the one he sees through now: from [param base] toward [method song_glass]
## as [param longing] grows, the further the nearer the middle of that view
## the Sirens, [param away] metres off, are ([param aim_error]: yaw and pitch
## off them, radians), so that they stay in it. Looking aside, it narrows
## only a third of the way.
static func song_fov(base: float, fov: float, longing: float, aim_error: Vector2, away: float) -> float:
	var off := aim_error.length() / deg_to_rad(fov * 0.5)
	var straight := 1.0 - smoothstep(0.25, 0.9, off)
	return lerpf(base, song_glass(away), smoothstep(0.05, 0.85, longing) * lerpf(0.35, 1.0, straight))


func _physics_process(delta: float) -> void:
	if ended or ship == null:
		return
	# The song pulls the eyes toward the island; looking at it feeds the longing.
	if _resisting:
		var err := player._aim_error(_song_at)
		# As the ship goes by, his eyes are carried round with them.
		var to := _song_at - player.camera.global_position
		var bearing := Vector3.FORWARD.signed_angle_to(Vector3(to.x, 0.0, to.z), Vector3.UP)
		var carried := 0.0 if _song_bearing == INF else wrapf(bearing - _song_bearing, -PI, PI)
		_song_bearing = bearing
		player.add_look(clampf(err.x, -1.0, 1.0) * 0.5 * delta + carried, clampf(err.y, -0.5, 0.5) * 0.3 * delta)
		var looking := absf(err.x) < 0.45
		_longing = clampf(_longing + (0.22 if looking else -0.12) * delta, 0.0, 1.0)
		# The song bends the ship toward the meadow, and the rocks wait there.
		ship.current = song_pull(_longing, ship.global_position.x)
		if _longing >= PULL_FROM:
			feat_fail("unswayed")
		hud.set_meter("THE SONG", _longing)
		# The song draws the eye in: looking at them, the view narrows on
		# the meadow until the Sirens fill it, and through so narrow a view
		# his own turning slows with it.
		var cam := view_camera()
		var base := float(Game.settings.get("fov", 75.0))
		var away := Vector2(to.x, to.z).length()
		cam.fov = lerpf(cam.fov, song_fov(base, cam.fov, _longing, err, away), 1.0 - exp(-1.5 * delta))
		player.look_scale = maxf(cam.fov / base, LOOK_SCALE_MIN)
		# Seen over his shoulder they are in the middle of that view too.
		if helm_view != null:
			helm_view.focus = to.length()
		_turn_sirens(delta)
		# The longer he listens, the harder he strains at the ropes.
		player.action_drive = maxf(player.action_drive - delta * 0.8, smoothstep(0.35, 1.0, _longing))
	# Charybdis: sucking down, then spewing out, and drawing the ship in.
	if _whirl_on:
		_whirl_t += delta
		var cycle := fposmod(_whirl_t, SUCK + SPEW)
		var sucking := cycle < SUCK
		# Sucking, the water draws down into a funnel; spewing, it heaves up
		# in a seething mound and spray is flung high over it.
		var spew := clampf((cycle - SUCK) / SPEW, 0.0, 1.0)
		var depth := 8.0 * sin(PI * minf(cycle / SUCK, 1.0)) if sucking else -SPEW_RISE * sin(PI * spew)
		sea_world.sea.vortex = Vector4(WHIRL.x, WHIRL.y, 42.0, depth)
		if _spout != null:
			_spout.emitting = not sucking and spew > 0.08 and spew < 0.75
		var to := Vector3(WHIRL.x, 0.0, WHIRL.y) - ship.global_position
		to.y = 0.0
		var d := to.length()
		# The flow she makes: in toward her eye and round it, strongest close.
		ship.current = Vector3.ZERO
		if sucking and d < 160.0:
			var pull := depth / 8.0 * 4.2 * clampf(1.0 - d / 160.0, 0.0, 1.0) ** 1.5
			var swirl := Vector3(-to.z, 0.0, to.x).normalized()
			ship.current = to.normalized() * pull + swirl * pull * 0.6
			# Close to her, the churning water flies over the side.
			if d < 80.0 and randf() < delta * 1.2 * (1.0 - d / 80.0):
				lens.splash(0.2 + 0.4 * (1.0 - d / 80.0))
			if d < 20.0 and depth > 4.0 and not autoplay and not Game.args.has("god"):
				fail(text("charybdis_title"), text("charybdis_text"), "text_charybdis_text")
		elif not sucking and d < 90.0:
			ship.current = -to.normalized() * 1.2


func run() -> void:
	hud.set_fade(1.0)
	Sfx.music(&"sea")
	Sfx.ambience(&"sea")
	scene_begin()
	await wait(0.5)
	hud.fade(0.0, 2.0 if not autoplay else 0.1)
	await card(9.0, true)
	scene_end()
	objective("sirens", Vector3(0.0, 0.0, 160.0))
	mark("sailing")
	await sail_to(Vector3(0.0, 0.0, 160.0), 40.0)

	# Wax, and the mast.
	ship.speed = 0.0
	ship.controlled = false
	scene_begin()
	await speak("warn")
	scene_end()
	var wax := add_interactable(Vector3.ZERO, "Knead the wax", 2.0, 3.0, 0.0)
	wax.reparent(ship.helm, false)
	wax.position = Vector3(0.6, 0.6, -1.0)
	wax.action = &"wax"
	objective("wax", wax)
	await used(wax)
	wax.queue_free()
	hud.set_objective("")
	await hud.fade(1.0, 0.8 if not autoplay else 0.05)
	scene_begin()
	mark("wax")
	var told := {"done": false}
	await _stops_their_ears(told)
	# To the mast: two of the crew bind him to it, turn on turn.
	board(ship.mast_spot, false)
	player.rotation.y = 0.0
	ship.set_sail(false)
	ship.max_speed = 3.2
	ship.autopilot_to = Vector3(0.0, 0.0, -420.0)
	# His head up, his eyes ahead of her.
	player.look_toward(player.eye_position() - ship.global_basis.z * 20.0)
	_up_to_bind()
	player.set_action(&"bound")
	hud.fade(0.0, 0.5 if not autoplay else 0.05)
	mark("tying")
	# From before him, a little from each side: the turns of rope go on while
	# the story is told.
	film([_at_the_mast(Vector3(0.5, 2.0, -2.75), 1.12, Vector3(0.32, 1.9, -2.4), 1.15, 4.2, 44.0),
		_at_the_mast(Vector3(-0.42, 1.62, -1.55), 1.42, Vector3(-0.3, 1.66, -1.3), 1.5, 3.4, 38.0)])
	for i in 5:
		await wait(0.9)
		ship.show_bonds(i + 1)
		Sfx.play(&"rope", -6.0)
	if autoplay:
		await speak("wax")
	else:
		await until(func() -> bool: return told["done"], 0.05)
	_filmed = false
	await wait(0.8)
	# Their work done, they sit down to their oars again.
	await hud.fade(1.0, 0.4 if not autoplay else 0.05)
	_back_to_their_oars()
	cut()
	hud.fade(0.0, 0.5 if not autoplay else 0.05)
	# Far out on the still water: the ship crawling past, and the Sirens'
	# meadow green in the sun, the heaps of bones unseen on it.
	var at := ship.global_position
	var isle := Vector3(SIRENS.x, 6.0, SIRENS.y)
	roll(at + Vector3(90.0, 14.0, 40.0), (at + isle) * 0.5, at + Vector3(70.0, 8.0, -10.0), isle, 11.0, 34.0)
	await speak("calm")
	cut()
	scene_end()

	# The song. First the Sirens themselves, among the bones, as it begins.
	Sfx.music(&"sirens")
	_sing(true)
	mark("song")
	if not autoplay:
		scene_begin()
		await _sirens_seen()
		scene_end()
	objective("resist")
	hud.toast(text("hint_resist"), 8.0)
	_resisting = true
	var lines := ["siren_1", "siren_2", "siren_3"]
	var i := 0
	while ship.global_position.z > -330.0 and not autoplay:
		if i < lines.size():
			await speak(lines[i])
			# The one whose lips followed the line sings on with her sister.
			_sing(true)
			i += 1
		else:
			await wait(0.5)
		if _longing >= 1.0:
			_struggles += 1
			player._shake = 0.6
			player.action_drive = 1.0
			# (The first time it is seen; after that he knows how it goes.)
			var seen := _struggles == 1
			if seen:
				_resisting = false
				ship.current = Vector3.ZERO
				scene_begin()
				film([_at_the_mast(Vector3(0.3, 1.66, -1.5), 1.48, Vector3(0.2, 1.62, -1.25), 1.5, 3.6, 40.0),
					_at_the_mast(Vector3(-0.5, 2.0, -2.7), 1.12, Vector3(-0.35, 1.9, -2.3), 1.15, 6.0, 44.0)])
				_filmed = true
			await speak("struggle")
			# "Perimedes and Eurylochus rose" (12.195).
			_up_to_bind()
			var tighter := {"done": false}
			_speak_flag("tighter", tighter)
			for turn in 3:
				Sfx.play(&"rope", -6.0)
				ship.show_bonds(3 + turn)
				await wait(1.1)
			await until(func() -> bool: return tighter["done"], 0.05)
			_filmed = false
			_back_to_their_oars()
			player.action_drive = 0.0
			_longing = 0.3
			if seen:
				cut()
				scene_end()
				_song_bearing = INF
				_resisting = true
	_resisting = false
	_sing(false)
	ship.current = Vector3.ZERO
	# The eyes his own again.
	var fov := float(Game.settings.get("fov", 75.0))
	player.camera.fov = fov
	player.look_scale = 1.0
	if helm_view != null:
		helm_view.camera.fov = fov
		helm_view.focus = HelmView.FOCUS
	hud.set_meter("", -1.0)
	hud.set_objective("")
	Sfx.music(&"sea")
	scene_begin()
	await speak("passed")
	scene_end()

	# The strait. Set free, he goes back to the steering oar.
	await hud.fade(1.0, 0.6 if not autoplay else 0.05)
	ship.show_bonds(0)
	ship.autopilot_to = null
	ship.max_speed = 5.0
	board(ship.helm, true)
	hud.fade(0.0, 0.6 if not autoplay else 0.05)
	Sfx.music(&"odyssey")
	Sfx.ambience(&"strait")
	scene_begin()
	# The strait from high above: the cliff on the right, Charybdis on the
	# left, the narrow way between that the ship must take.
	mark("strait_view")
	var ahead := ship.global_position
	roll(ahead + Vector3(-40.0, 140.0, 60.0), Vector3(WHIRL.x + 120.0, 0.0, WHIRL.y), ahead + Vector3(10.0, 90.0, -120.0),
		Vector3(WHIRL.x + 140.0, 0.0, WHIRL.y), 10.0, 42.0)
	await speak("strait_warn")
	cut()
	scene_end()
	objective("strait", Vector3(20.0, 0.0, -760.0))
	hud.toast(text("hint_strait"), 9.0)
	_spout = _charybdis_spout()
	_whirl_on = true
	await sail_to(Vector3(20.0, 0.0, -760.0), 50.0)
	objective("scylla", Vector3(SCYLLA.x - 190.0, 0.0, SCYLLA.y + 40.0))
	mark("strait")
	await speak("charybdis")
	if autoplay:
		# Self-playing: abreast of her cave, where the player steers to.
		await sail_to(Vector3(SCYLLA.x - 190.0, 0.0, SCYLLA.y + 25.0), 5.0)
	await until(func() -> bool: return ship.global_position.z < SCYLLA.y + 30.0 or autoplay)
	await _scylla()
	await speak("scylla")
	await speak("pitiful")
	objective("through", EXIT)
	await sail_to(EXIT, 60.0)
	_whirl_on = false
	_spout.emitting = false
	ship.current = Vector3.ZERO
	sea_world.sea.vortex = Vector4.ZERO
	hud.set_objective("")
	Sfx.music(&"lament")
	scene_begin()
	await speak("through")
	scene_end()
	await hud.fade(1.0, 2.5)
	complete(text("end_title"), text("end_text"))


## The sea Charybdis throws up as she spews it out: spray in a seething
## ring and a column over her, falling back (Odyssey 12.237-239).
func _charybdis_spout() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Spout"
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = 16.0
	pm.emission_ring_inner_radius = 2.0
	pm.emission_ring_height = 1.0
	pm.direction = Vector3.UP
	pm.spread = 14.0
	pm.initial_velocity_min = 12.0
	pm.initial_velocity_max = 26.0
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	pm.damping_min = 0.4
	pm.damping_max = 1.0
	pm.scale_min = 3.0
	pm.scale_max = 7.0
	var grow := CurveTexture.new()
	var gc := Curve.new()
	gc.add_point(Vector2(0.0, 0.4))
	gc.add_point(Vector2(1.0, 1.0))
	grow.curve = gc
	pm.scale_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.95, 0.97, 0.98, 0.0))
	fade.set_color(1, Color(0.9, 0.93, 0.95, 0.0))
	fade.add_point(0.08, Color(0.96, 0.98, 1.0, 0.6))
	fade.add_point(0.6, Color(0.92, 0.95, 0.97, 0.3))
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	pm.color_ramp = ramp
	p.process_material = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Each a sheet of water flung up, upright and taller than it is wide as
	# it rises and falls back: from afar the spray reads as jets of water
	# and their mist, not as puffs.
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Impact.soft_texture()
	m.disable_receive_shadows = true
	var quad := QuadMesh.new()
	quad.size = SPOUT_SHEET
	quad.material = m
	p.draw_pass_1 = quad
	# Fewer, on a phone: each is a big see-through sheet to fill.
	p.amount = 70 if Game.lite else 180
	p.lifetime = 3.5
	p.local_coords = false
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-45.0, -5.0, -45.0), Vector3(90.0, 75.0, 90.0))
	sea_world.add_child(p)
	p.global_position = Vector3(WHIRL.x, 0.5, WHIRL.y)
	return p


## The two Sirens on their meadow, at its shore toward the ship's course:
## each crouched on a crag, winged, with the bones of men heaped about them.
func _place_sirens() -> void:
	var outfit: Dictionary = Data.characters.get("outfits", {}).get("sirens", {})
	var x := _shore.x
	var faces := Vector3.ZERO
	for k in 2:
		var z := SIRENS.y + (float(k) - 0.5) * SIREN_APART
		var g := sea_world.ground_height(x, z)
		var height: float = CRAGS[k]
		var crag := MeshInstance3D.new()
		crag.name = "Crag%d" % k
		crag.mesh = Siren.crag_mesh(height, 31 + k)
		crag.material_override = _meadow.material
		sea_world.add_child(crag)
		crag.global_position = Vector3(x, g, z)
		var her := Humanoid.new()
		her.name = "Siren%d" % k
		sea_world.add_child(her)
		her.setup("sirens", outfit, k, "")
		her.scale = Vector3.ONE * Siren.SIZE
		her.global_position = Vector3(x, g + Siren.perch_at(height), z)
		# Facing the sea and the ship's course.
		her.rotation.y = -PI * 0.5
		her.stance = &"perch"
		Siren.dress(her)
		_sirens.append(her)
		faces += her.global_position + Vector3.UP * 1.3 * Siren.SIZE
	_song_at = faces * 0.5
	var centre := Vector3(x - 1.5, sea_world.ground_height(x - 1.5, SIRENS.y), SIRENS.y)
	var bones := MeshInstance3D.new()
	bones.name = "Bones"
	bones.mesh = Siren.bones_mesh(centre, 6.5, sea_world.ground_height, 12)
	sea_world.add_child(bones)
	bones.global_position = centre


## The Sirens sing ([param on]), wings lifted, or fall silent.
func _sing(on: bool) -> void:
	for her in _sirens:
		if not is_instance_valid(her):
			continue
		her.give_voice(600.0 if on else 0.0, &"warm" if on else &"neutral")
		var wings := Siren.of(her)
		if wings != null:
			wings.singing = on
		if not on:
			her.look_point = null


## While they sing to him the Sirens turn on their crags to face the ship as
## it goes by, slowly, as a bird turns on its perch, their eyes on him: so
## their spread wings are seen whole from the ship, not edge on.
func _turn_sirens(delta: float) -> void:
	var eyes := player.camera.global_position
	for her in _sirens:
		if not is_instance_valid(her):
			continue
		var to := eyes - her.global_position
		her.rotation.y = lerp_angle(her.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-SIREN_TURN * delta))
		her.look_point = eyes


## The Sirens close as their song begins: low under the nearer one as her
## wings lift, drawing back to both on their crags over the bones; then from
## behind them, between their wings, the black ship out on the still water.
func _sirens_seen() -> void:
	if _sirens.size() < 2:
		return
	var her := _sirens[0].head_position()
	var mid := (her + _sirens[1].head_position()) * 0.5
	var to_sea := Vector3.RIGHT
	var along := Vector3.BACK
	await shot(her + to_sea * 3.0 + along * 0.9 + Vector3.DOWN * 1.4, her + Vector3.DOWN * 0.45,
		mid + to_sea * 10.0 + Vector3.DOWN * 2.2, mid + Vector3.UP * 0.6, 6.5, 40.0)
	# Behind them: down on the bones of the men who listened, then up over
	# their spread wings and out to the sea they sing to.
	var ground := Vector3(mid.x, sea_world.ground_height(mid.x - 5.0, mid.z), mid.z)
	await shot(ground - to_sea * 5.0 + Vector3.UP * 1.1, ground - to_sea * 1.5,
		ground - to_sea * 8.5 + Vector3.UP * 2.6, mid + to_sea * 8.0 + Vector3.UP * 0.3, 5.5, 44.0)


## The song has the ship: she struck the Sirens' shore while he listened, and
## breaks on the rocks there.
func _on_struck_rock(_strength: float) -> void:
	if _resisting and not ended and not autoplay and not Game.args.has("god"):
		fail(text("rocks_title"), text("rocks_text"))


## Six necks pour out of her cave and hang over the deck, then dart down one
## after another; each takes a man from his bench and lifts him, crying out
## to his shipmates, up to her door. Filmed: wide from the water as she
## comes, from the deck up at the heads as they rear, the strike slowed and
## seen from off the ship's side, and the men carried up from the deck.
func _scylla() -> void:
	var mouth := _cave_mouth()
	var scylla := Scylla.new()
	add_child(scylla)
	scylla.setup(mouth, Vector3.LEFT)
	var men := ship.rowers.slice(maxi(ship.rowers.size() - Scylla.NECKS, 0))
	mark("scylla")
	Sfx.play_at(&"roar", mouth, 8.0)
	scylla.attack(ship, men, 10.0 if autoplay else 1.0)
	var reared := Scylla.EMERGE + Scylla.REAR
	var bitten := reared + Scylla.STAGGER * (Scylla.NECKS - 1) + Scylla.STRIKE + Scylla.HOLD
	var filmed := not autoplay and not _skipping and not ended
	var could := player.control_enabled
	var taken: Array[Humanoid] = []
	scylla.seized.connect(func(man: Humanoid) -> void: taken.append(man))
	# Where the heads hang over the ship before they strike, in her frame
	# (every shot is: she sails on through it).
	var poised := Vector3(Scylla.POISE_OUT, Scylla.POISE_UP, -5.0)
	if filmed:
		scene_begin()
		cinematic = true
		player.control_enabled = false
		# Nothing written over her: no line left over from the strait.
		hud.hush()
		# Low on the water off her other side: the ship small under the
		# cliff, the necks pouring out of the dark above and coming down to
		# hang over her.
		cinema.shot(Vector3(-18.0, 4.0, 14.0), poised + Vector3(0.0, -5.0, 0.0), Vector3(-15.0, 4.0, 9.0), poised,
			Scylla.EMERGE + 0.3, 52.0, ship, 44.0)
	await _scylla_until(scylla, Scylla.EMERGE)
	if filmed and not _skipping and not ended:
		Sfx.play_at(&"roar", ship.global_position + Vector3.UP * 20.0, 6.0)
		# Slowed, so it is seen: from the deck, up at the six heads rearing
		# back over it, the jaws opening wide.
		Engine.time_scale = SCYLLA_SLOW
		cinema.shot(Vector3(1.2, 1.7, 4.5), poised + Vector3(0.0, 3.0, 0.0), Vector3(1.1, 1.6, 3.8),
			poised + Vector3(-1.0, 2.0, 1.0), Scylla.REAR + 0.1, 50.0, ship, 46.0)
	await _scylla_until(scylla, reared)
	if filmed and not _skipping and not ended:
		# The strike, from off her side at the height of the benches: the
		# heads darting down out of the sky onto the men.
		cinema.shot(Vector3(-7.5, 3.6, 6.5), Vector3(1.0, 3.2, 0.0), Vector3(-6.5, 3.2, 4.8), Vector3(1.0, 2.8, 0.0),
			bitten - reared + 0.5, 64.0, ship, 58.0)
	await _scylla_until(scylla, bitten)
	Engine.time_scale = 1.0
	player._shake = 0.8
	if filmed and not _skipping and not ended and not taken.is_empty():
		# Up with one of them, alongside him as she lifts him kicking and
		# crying out his captain's name, the cliff going by behind him.
		var man: Humanoid = taken[0]
		var eye := Node3D.new()
		add_child(eye)
		eye.global_position = man.global_position
		var side := ship.global_basis
		cinema.shot(side * Vector3(-10.0, -0.5, 8.0), Vector3(0.0, 2.2, 0.0), side * Vector3(-8.5, 0.5, 6.5),
			Vector3(0.0, 2.6, 0.0), RIDE_UP + 0.4, 42.0, eye, 36.0)
		while scylla.is_running() and scylla.t < bitten + RIDE_UP and not _skipping and not ended:
			if is_instance_valid(man):
				eye.global_position = eye.global_position.lerp(man.global_position, 1.0 - exp(-6.0 * get_process_delta_time()))
			await get_tree().process_frame
		eye.queue_free()
	if filmed and not _skipping and not ended:
		# From the deck, the rest of the crew under her door as the heads
		# draw them in.
		var door := ship.to_local(mouth)
		cinema.shot(Vector3(-1.5, 1.8, 6.5), door + Vector3(0.0, -14.0, 0.0), Vector3(-1.2, 1.6, 5.0), door,
			Scylla.LIFT + Scylla.WITHDRAW - RIDE_UP + 0.5, 50.0, ship, 42.0)
	await _scylla_until(scylla, INF)
	if filmed:
		cinema.cut()
		cinematic = false
		player.control_enabled = could
		scene_end()
	scylla.queue_free()


## Waits until Scylla's strike is [param at] seconds in, or over. Skipped
## (or the mission over), the rest of it plays out at once.
func _scylla_until(scylla: Scylla, at: float) -> void:
	while scylla.is_running() and scylla.t < at:
		if _skipping or ended:
			Engine.time_scale = 1.0
			scylla.speed = 12.0
		await get_tree().process_frame


## A picture of him at the mast, by the lens's place from it (x, height, z)
## and the height on him it looks at, from the first to the last.
func _at_the_mast(from: Vector3, from_height: float, to: Vector3, to_height: float, seconds: float, fov: float) -> Dictionary:
	var mast := (ship.helm.get_parent() as Node3D).global_transform * Transform3D(Basis.IDENTITY, ship.mast_spot.position)
	return pic(mast * from, mast * Vector3(0.0, from_height, 0.0), mast * to, mast * Vector3(0.0, to_height, 0.0), seconds, fov,
		{"aboard": ship.helm, "lit": hero_figure()})


## The two who sit on either side of the mast rise from their oars and bind him
## to it: Perimedes and Eurylochus (12.195).
func _up_to_bind() -> void:
	for side: float in [-1.0, 1.0]:
		var h := _man_at(side, Ship.station_z(BY_MAST) - 0.55)
		ship.release_rower(h)
		h.stance = &"tie"
		h.position = Vector3(side * 0.75, 0.14, -1.7)
		h.rotation = Vector3(0.0, atan2(h.position.x, h.position.z + 1.2), 0.0)
		_binders.append(h)


func _back_to_their_oars() -> void:
	for h in _binders:
		ship.man_station(h, BY_MAST + (0 if h.position.x < 0.0 else Ship.OARS_A_SIDE))
	_binders.clear()


## He goes down the benches and presses wax into their ears, one after another
## (12.177), while the story tells it ([param told] is "done" when it has).
func _stops_their_ears(told: Dictionary) -> void:
	if autoplay or _skipping:
		told["done"] = true
		return
	var deck := ship.helm.get_parent() as Node3D
	# Himself, away from the tiller (his own view of the helm is put by).
	player.set_action(&"")
	var him := Humanoid.new()
	deck.add_child(him)
	him.setup("odysseus", Data.characters["outfits"]["odysseus"], 0, "")
	him.watching = false
	him.mood = &"grim"
	_filmed = true
	_speak_flag("wax", told)
	for side: float in [1.0, -1.0]:
		var man := _man_at(side, 1.15 if side > 0.0 else 2.6)
		var ear := man.handhold(&"ear_r" if side > 0.0 else &"ear_l")
		var at := deck.to_local(ear.global_position)
		# Before him, on the side of the gangway, clear of his oar.
		var out := Vector3(-side * 0.66, 0.0, 0.75).normalized() * Handwork.number(&"stop_ear", "near")
		him.position = Vector3(at.x + out.x, 0.14, at.z + out.z)
		him.rotation.y = atan2(out.x, out.z)
		him.settle()
		man.mood = &"grim"
		var pellet := MeshInstance3D.new()
		pellet.mesh = Tools.mesh(&"pellet")
		deck.add_child(pellet)
		# The first over his shoulder, the second to his face.
		var off := Vector3(-side * 1.0, 0.42, -1.0) if side > 0.0 else Vector3(side * 0.5, 0.26, 1.15)
		var from := deck.global_transform * (at + off)
		var close := deck.global_transform * (at + off * 0.74)
		film([pic(from, ear.global_position + Vector3(0.0, 0.05, 0.0), close, ear.global_position + Vector3(0.0, 0.02, 0.0), Handwork.seconds(&"stop_ear") + 0.4, 40.0, {"aboard": man, "lit": man})])
		hud.fade(0.0, 0.3)
		await act_out(him, &"stop_ear", ear, pellet)
		him.end_deed()
		# (It stays where he pressed it.)
		pellet.reparent(ear)
	him.queue_free()


## The oarsman on [param side] who sits nearest [param z] along the ship.
func _man_at(side: float, z: float) -> Humanoid:
	var best: Humanoid = ship.rowers[0]
	for h: Humanoid in ship.rowers:
		if h.position.x * side > 0.0 and (best.position.x * side < 0.0 or absf(h.position.z - z) < absf(best.position.z - z)):
			best = h
	return best
