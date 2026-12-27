class_name Raft
extends Ship
## The raft Odysseus built on Ogygia (Odyssey 5.243-261): squared trunks laid
## side by side and pegged, a deck of long planks on cross timbers, posts
## with hurdles of wicker woven between them against the waves, a mast with
## its yard and sail, and an oar to steer by. She rides the [Sea] and answers
## her helm as [Ship] does; Poseidon takes her to pieces: first the mast (see
## [method lose_mast]), then all of her (see [method break_up]).
##
## [codeblock]
## var raft := Raft.new()
## raft.sea = sea_world.sea
## raft.ground = sea_world.ground_height
## add_child(raft)
## [/codeblock]

const LONG := 8.4
const WIDE := 3.7
## How high her deck lies over the water at rest (m), in her own space.
const DECK_Y := 0.44
const TRUNKS := 9
## Where the mast stands along her, and how tall it is.
const MAST_Z := -0.9
const MAST_TALL := 6.4
## How high up the mast snaps.
const SNAP := 1.25

static var _parts: Dictionary = {}

## The trunks and planks she has come apart into, adrift: each a Node3D on
## the swell (see [method break_up]). Empty while she holds.
var wreck: Array[Node3D] = []
## True once the mast has gone.
var dismasted: bool = false
## What sails with her: skins of wine and water and a sack of food.
var stores: Node3D
var _base: MeshInstance3D
var _mast: Node3D
var _fallen: Node3D
var _fall_v := Vector3.ZERO
var _fall_w := Vector3.ZERO
var _drifts: Array[Vector4] = []


func _init() -> void:
	super()
	name = "Raft"
	plan = Vector2(WIDE * 0.5, LONG * 0.5)
	ride = Vector2(3.4, 1.5)
	draught = 0.13
	answers = 0.55
	limber = 6.0
	heave = 14.0
	max_speed = 3.4
	# (No stern to stand before the lens: her deck is open aft.)
	stern_clear = INF


func _ready() -> void:
	_yaw = rotation.y
	if sea != null:
		sea.hull = self
		sea.hull_dry = false
	_hull = Node3D.new()
	_hull.add_to_group(&"deck")
	add_child(_hull)
	_base = _piece(_hull, part("base"))
	_mast = Node3D.new()
	_hull.add_child(_mast)
	_piece(_mast, part("rig"))
	_sail = MeshInstance3D.new()
	_sail.mesh = part("sail")
	_sail.position = Vector3(0, 0, MAST_Z)
	_mast.add_child(_sail)
	stores = Node3D.new()
	_hull.add_child(stores)
	_piece(stores, part("stores"))
	helm = Node3D.new()
	helm.name = "Helm"
	helm.position = Vector3(0.0, DECK_Y, LONG * 0.5 - 1.35)
	_hull.add_child(helm)
	mast_spot = Node3D.new()
	mast_spot.name = "Mast"
	mast_spot.position = Vector3(0.0, DECK_Y, MAST_Z + 0.5)
	_hull.add_child(mast_spot)
	tiller = Node3D.new()
	tiller.name = "Tiller"
	tiller.position = Vector3(WIDE * 0.5 + 0.1, DECK_Y + 1.25, helm.position.z - 0.99)
	tiller.rotation.y = TILLER_YAW
	_hull.add_child(tiller)
	_piece(tiller, Shipwright.tiller())
	for g: Array in [["GripL", Vector3(-1.42, -0.09, 0.06)], ["GripR", Vector3(-1.12, -0.08, 0.06)]]:
		var grip := Node3D.new()
		grip.name = g[0]
		grip.position = g[1]
		tiller.add_child(grip)
	_spray = _bow_spray()
	_hull.add_child(_spray)
	_spray.position = Vector3(0.0, 0.5, -LONG * 0.5 + 0.2)


func _piece(under: Node3D, made: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = made
	under.add_child(mi)
	return mi


## The mast snaps in the middle: it goes over the side to [param side] (1 or
## -1) with its yard and sail, and what is left of it stands in splinters.
func lose_mast(side: float) -> void:
	if dismasted:
		return
	dismasted = true
	_piece(_hull, part("stump"))
	_fallen = Node3D.new()
	_fallen.name = "Fallen"
	# (It turns about where it broke.)
	var at := _hull.global_transform * Vector3(0.0, SNAP, MAST_Z)
	get_parent().add_child(_fallen)
	_fallen.global_transform = Transform3D(_hull.global_basis, at)
	for piece in _mast.get_children():
		piece.queue_free()
	_piece(_fallen, part("broken")).position = Vector3(0.0, -SNAP, -MAST_Z)
	_sail = MeshInstance3D.new()
	_sail.mesh = part("sail")
	_sail.position = Vector3(0.0, -SNAP, 0.0)
	_fallen.add_child(_sail)
	var over := _hull.global_basis.x * side
	_fall_v = over * 2.2 + Vector3.UP * 0.6
	_fall_w = _hull.global_basis.z * -side * 1.1


## She comes apart: every trunk goes its own way on the water.
func break_up() -> void:
	if not wreck.is_empty():
		return
	_base.visible = false
	for piece in _hull.get_children():
		if piece is MeshInstance3D and piece != _base:
			(piece as MeshInstance3D).visible = false
	tiller.visible = false
	stores.visible = false
	_mast.visible = false
	_spray.emitting = false
	if sea != null:
		sea.hull = null
	moored = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 5291
	for i in TRUNKS + 8:
		var trunk := i < TRUNKS
		var log := Node3D.new()
		log.name = "Log%d" % i
		get_parent().add_child(log)
		var x := (i - (TRUNKS - 1) * 0.5) * 0.41 if trunk else rng.randf_range(-1.6, 1.6)
		log.global_transform = _hull.global_transform * Transform3D(Basis(Vector3.UP, 0.0 if trunk else rng.randf_range(-1.2, 1.2)),
			Vector3(x, 0.05 if trunk else DECK_Y, 0.0 if trunk else rng.randf_range(-3.5, 3.5)))
		_piece(log, part("trunk") if trunk else part("plank"))
		wreck.append(log)
		var out := (_hull.global_basis * Vector3(x + rng.randf_range(-0.3, 0.3), 0.0, rng.randf_range(-1.2, 1.2))).normalized()
		_drifts.append(Vector4(out.x, out.z, rng.randf_range(0.4, 1.5), rng.randf_range(-0.35, 0.35)))


func _process(delta: float) -> void:
	_wind_t += delta
	if is_instance_valid(_sail) and _sail.visible:
		var gust := 0.5 + 0.5 * sin(_wind_t * 0.7) * sin(_wind_t * 0.23 + 1.3)
		_sail.scale = Vector3(1.0, 1.0, 0.85 + 0.3 * gust + 0.04 * sin(_wind_t * 3.1))
	tiller.rotation.y = TILLER_YAW - _steer * 0.32
	if is_instance_valid(_fallen):
		_fall(delta)
	for i in wreck.size():
		if is_instance_valid(wreck[i]):
			_drift(wreck[i], _drifts[i], delta)
			_drifts[i].z = lerpf(_drifts[i].z, 0.12, delta * 0.5)
			_drifts[i].w = lerpf(_drifts[i].w, 0.03 * signf(_drifts[i].w), delta * 0.4)


## The mast on its way over the side, and then in the water beside her.
func _fall(delta: float) -> void:
	var floats := sea.height(_fallen.global_position.x, _fallen.global_position.z) if sea != null else 0.0
	var head := _fallen.global_basis.y
	if _fallen.global_position.y > floats + 0.1 or head.y > 0.12:
		_fall_v += Vector3.DOWN * 5.0 * delta
		_fallen.global_position += _fall_v * delta
		if _fallen.global_position.y < floats:
			_fallen.global_position.y = floats
			_fall_v *= Vector3(0.96, 0.0, 0.96)
		if head.y > 0.02:
			_fall_w = _fall_w.normalized() * minf(_fall_w.length() + 1.6 * delta, 2.6)
			_fallen.global_basis = Basis(_fall_w.normalized(), _fall_w.length() * delta) * _fallen.global_basis
	else:
		# Afloat, and left behind.
		_fallen.global_position = Vector3(_fallen.global_position.x, floats, _fallen.global_position.z) + Vector3(_fall_v.x, 0, _fall_v.z) * 0.1 * delta


## A timber on the swell, turning slowly and going [param way] (x, z, m/s,
## rad/s).
func _drift(log: Node3D, way: Vector4, delta: float) -> void:
	var at := log.global_position + Vector3(way.x, 0.0, way.y) * way.z * delta
	var yaw := log.global_rotation.y + way.w * delta
	var f := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var a := sea.height(at.x + f.x * 3.0, at.z + f.z * 3.0)
	var b := sea.height(at.x - f.x * 3.0, at.z - f.z * 3.0)
	at.y = lerpf(at.y, (a + b) * 0.5 - 0.02, minf(1.0, delta * 5.0))
	var pitch := lerp_angle(log.global_rotation.x, atan2(a - b, 6.0), minf(1.0, delta * 4.0))
	log.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0.03 * sin(_wind_t * 1.3 + way.x * 9.0))), at)


# --- her carpentry ------------------------------------------------------------------

## Forgets what was made (tests, and a change of the graphics settings).
static func reset_parts() -> void:
	_parts.clear()


## One of her parts: "base" (trunks, deck and hurdles), "rig" (mast, yard and
## ropes), "stump" and "broken" (the mast in two), "sail", "stores", "trunk",
## "plank"; or, on the stocks, "trunks" (them alone, laid side by side) and
## "decked" (with her deck on, and no more).
static func part(what: String) -> ArrayMesh:
	var key := "%s%s" % [what, Game.lite]
	if _parts.has(key):
		return _parts[key]
	var w := Shipwright.new()
	match what:
		"base":
			_trunks(w)
			_deck(w)
			_hurdles(w)
			_oar(w)
		"trunks":
			_trunks(w)
		"decked":
			_trunks(w)
			_deck(w)
		"trunk":
			w.board(Transform3D.IDENTITY, Vector3(0.39, 0.37, LONG - 0.2), Shipwright.PALE)
		"plank":
			w.board(Transform3D.IDENTITY, Vector3(0.24, 0.04, 2.6), Shipwright.PALE.lerp(Shipwright.OAK, 0.4))
		"rig":
			_rigging(w, 0.0)
		"broken":
			_rigging(w, SNAP)
		"stump":
			_stump(w)
		"stores":
			_stores(w)
		"sail":
			_parts[key] = _sailcloth()
			return _parts[key]
	_parts[key] = w.mesh()
	return _parts[key]


## Nine trunks, squared with the bronze axe and laid side by side, their ends
## not quite even, with three timbers across them, pegged down (5.244-248).
static func _trunks(w: Shipwright) -> void:
	for i in TRUNKS:
		var salt := Sculpt.noise(i * 5.1, 2.7)
		var more := Sculpt.noise(i * 3.3, 8.2)
		var x := (i - (TRUNKS - 1) * 0.5) * 0.41
		w.board(Transform3D(Basis(Vector3.UP, (salt - 0.5) * 0.012), Vector3(x, 0.03 + (more - 0.5) * 0.03, (salt - 0.5) * 0.4)),
			Vector3(0.385, 0.36, LONG - 0.35 + more * 0.45), Shipwright.PALE.lerp(Shipwright.OAK, 0.15 + salt * 0.4))
	for k in 5:
		var z := lerpf(-LONG * 0.5 + 0.55, LONG * 0.5 - 0.55, k / 4.0)
		w.board(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, 0.28, z)), Vector3(0.2, 0.15, WIDE + 0.12), Shipwright.OAK)
		for i in TRUNKS:
			var x := (i - (TRUNKS - 1) * 0.5) * 0.41
			w.rod(PackedVector3Array([Vector3(x, 0.3, z), Vector3(x, 0.372, z)]), PackedFloat32Array([0.026, 0.022]), 7, Color(Shipwright.DARK.r, Shipwright.DARK.g, Shipwright.DARK.b, 0.0))


## The deck: long planks over the timbers, a finger's breadth between them.
static func _deck(w: Shipwright) -> void:
	var rows := 14
	for i in rows:
		var x := (i - (rows - 1) * 0.5) * 0.258
		var z := -LONG * 0.5 + 0.35 + Sculpt.noise(i * 2.3, 4.4) * 0.25
		var end := LONG * 0.5 - 0.4 + Sculpt.noise(i * 1.7, 9.1) * 0.2
		var at := z
		var n := 0
		while at < end - 0.5:
			var salt := Sculpt.noise(i * 7.7 + n * 3.1, 1.9)
			var long := minf(2.4 + salt * 1.6, end - at)
			w.board(Transform3D(Basis(Vector3.UP, (salt - 0.5) * 0.01), Vector3(x, DECK_Y - 0.022 + (salt - 0.5) * 0.008, at + long * 0.5)),
				Vector3(0.235, 0.044, long - 0.012), Shipwright.PALE.lerp(Shipwright.OAK, 0.2 + salt * 0.55))
			at += long
			n += 1


## Posts round her edge, and withies woven between them, breast high to a man
## kneeling (5.256), open at the quarter where the oar goes.
static func _hurdles(w: Shipwright) -> void:
	var x := WIDE * 0.5 - 0.06
	var z := LONG * 0.5 - 0.42
	# Round from the starboard quarter to the port quarter, and across aft.
	var round := PackedVector3Array([Vector3(x, 0, 1.15), Vector3(x, 0, -z), Vector3(-x, 0, -z), Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(x, 0, 3.0)])
	var gap := 0.62 if Game.lite else 0.46
	var stakes := PackedVector3Array()
	for s in round.size() - 1:
		var a := round[s]
		var b := round[s + 1]
		var n := maxi(int(ceilf(a.distance_to(b) / gap)), 1)
		for i in n:
			stakes.append(a.lerp(b, float(i) / n))
	stakes.append(round[-1])
	for i in stakes.size():
		var salt := Sculpt.noise(i * 3.7, 6.1)
		var top := 1.08 + 0.1 * salt
		var foot := stakes[i] + Vector3(0, DECK_Y - 0.12, 0)
		w.rod(PackedVector3Array([foot, stakes[i] + Vector3((salt - 0.5) * 0.05, top, (salt - 0.5) * 0.04)]), PackedFloat32Array([0.026, 0.019]), 7,
			Color(Shipwright.OAK.r, Shipwright.OAK.g, Shipwright.OAK.b, 0.0))
	var courses := 6 if Game.lite else 10
	for c in courses:
		var path := PackedVector3Array()
		var y := DECK_Y + 0.07 + 0.055 * c * (10.0 / courses)
		for i in stakes.size():
			var way := (stakes[mini(i + 1, stakes.size() - 1)] - stakes[maxi(i - 1, 0)]).normalized()
			var out := way.cross(Vector3.UP)
			var weave := 0.034 if (i + c) % 2 == 0 else -0.034
			path.append(stakes[i] + out * weave + Vector3(0, y + 0.012 * sin(i * 1.7 + c * 2.1), 0))
		var bark := Shipwright.HEMP.lerp(Shipwright.DARK, 0.25 + 0.5 * Sculpt.noise(c * 4.3, 0.7))
		w.rod(Shipwright.smooth(path, 2), PackedFloat32Array([0.021, 0.026, 0.02]), 6, Color(bark.r, bark.g, bark.b, 0.0))
	# A rail bound along their heads.
	var rail := PackedVector3Array()
	for p in stakes:
		rail.append(p + Vector3(0, 1.06, 0))
	w.rod(rail, PackedFloat32Array([0.034, 0.034]), 8, Color(Shipwright.PALE.r, Shipwright.PALE.g, Shipwright.PALE.b, 0.0))
	for i in stakes.size():
		if i % 2 == 0:
			var way := (stakes[mini(i + 1, stakes.size() - 1)] - stakes[maxi(i - 1, 0)]).normalized()
			w.lashing(stakes[i] + Vector3(0, 1.06, 0), way, 0.036, 3)


## The steering oar on the starboard quarter, in a crutch bound to a post.
static func _oar(w: Shipwright) -> void:
	var x := WIDE * 0.5 + 0.1
	w._steering_oar(Vector3(x, 0.48, LONG * 0.5 - 0.55), Basis(Vector3.RIGHT, 0.6))
	w.rod(PackedVector3Array([Vector3(x - 0.16, 0.2, LONG * 0.5 - 1.2), Vector3(x - 0.1, 1.12, LONG * 0.5 - 1.2)]), PackedFloat32Array([0.06, 0.05]), 9,
		Color(Shipwright.OAK.r, Shipwright.OAK.g, Shipwright.OAK.b, 0.0))
	w.lashing(Vector3(x - 0.06, 0.86, LONG * 0.5 - 1.13), Vector3.BACK, 0.09, 4)


## The mast from [param from] m up, its yard, stays and sheets. The whole of
## it, it stands in a step on the deck.
static func _rigging(w: Shipwright, from: float) -> void:
	var z := MAST_Z
	var pale := Color(Shipwright.PALE.r, Shipwright.PALE.g, Shipwright.PALE.b, 0.0)
	w.rod(PackedVector3Array([Vector3(0, maxf(from, 0.3), z), Vector3(0, lerpf(from, MAST_TALL, 0.4), z), Vector3(0, MAST_TALL, z), Vector3(0, MAST_TALL + 0.15, z)]),
		PackedFloat32Array([0.095, 0.085, 0.058, 0.035]), 12, pale)
	if from <= 0.0:
		for side: float in [-1.0, 1.0]:
			w.board(Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(side * 0.17, DECK_Y + 0.13, z)), Vector3(0.12, 0.26, 0.62), Shipwright.OAK)
		w.lashing(Vector3(0, DECK_Y + 0.34, z), Vector3.UP, 0.098, 5)
	else:
		_splinters(w, Vector3(0, from, z), -1.0)
	var yard := MAST_TALL - 0.55
	w.rod(PackedVector3Array([Vector3(-2.35, yard + 0.03, z - 0.1), Vector3(0, yard, z - 0.1), Vector3(2.35, yard + 0.03, z - 0.1)]), PackedFloat32Array([0.03, 0.055, 0.03]), 10,
		Color(Shipwright.OAK.r, Shipwright.OAK.g, Shipwright.OAK.b, 0.0))
	w.lashing(Vector3(0, yard + 0.01, z - 0.05), Vector3.RIGHT, 0.08, 6)
	var head := Vector3(0, MAST_TALL - 0.06, z)
	for side: float in [-1.0, 1.0]:
		w.line(head, Vector3(side * 2.25, yard + 0.04, z - 0.1), 0.008, 0.06)
		if from <= 0.0:
			w.line(head, Vector3(side * (WIDE * 0.5 - 0.06), 1.08, 1.1), 0.011, 0.1)
			w.line(head, Vector3(side * (WIDE * 0.5 - 0.06), 1.08, -2.6), 0.011, 0.08)
			# Braces and sheets, brought aft.
			w.line(Vector3(side * 2.3, yard, z - 0.08), Vector3(side * (WIDE * 0.5 - 0.08), 1.08, 2.7), 0.008, 0.3)
			w.line(_cloth(0.5 + side * 0.5, 1.0) + Vector3(0, 0, z), Vector3(side * (WIDE * 0.5 - 0.08), 0.95, 0.6), 0.009, 0.1)
	if from <= 0.0:
		w.line(head, Vector3(0, 1.08, -LONG * 0.5 + 0.42), 0.012, 0.08)
		w.coil(Vector3(0.42, DECK_Y + 0.02, z + 0.35), 0.17, 4)


## What is left standing.
static func _stump(w: Shipwright) -> void:
	w.rod(PackedVector3Array([Vector3(0, 0.3, MAST_Z), Vector3(0, SNAP - 0.12, MAST_Z)]), PackedFloat32Array([0.095, 0.09]), 12,
		Color(Shipwright.PALE.r, Shipwright.PALE.g, Shipwright.PALE.b, 0.0))
	for side: float in [-1.0, 1.0]:
		w.board(Transform3D(Basis.IDENTITY, Vector3(side * 0.17, DECK_Y + 0.13, MAST_Z)), Vector3(0.12, 0.26, 0.62), Shipwright.OAK)
	w.lashing(Vector3(0, DECK_Y + 0.34, MAST_Z), Vector3.UP, 0.098, 5)
	_splinters(w, Vector3(0, SNAP - 0.12, MAST_Z), 1.0)


## Long splinters where the wood tore, standing out along the mast ([param way]
## 1 up, -1 down).
static func _splinters(w: Shipwright, at: Vector3, way: float) -> void:
	for i in 11:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a)) * (0.02 + 0.055 * Sculpt.noise(i * 3.1, 5.5))
		var long := 0.12 + 0.34 * Sculpt.noise(i * 5.9, 1.3)
		w.rod(PackedVector3Array([at + out - Vector3(0, 0.05 * way, 0), at + out * 1.1 + Vector3(0, long * way, 0)]), PackedFloat32Array([0.026, 0.003]), 5,
			Color(0.72, 0.58, 0.38, 0.0))


## A skin of dark wine, a larger one of water, and a leather sack of food
## (5.265-267), made fast by the mast.
static func _stores(w: Shipwright) -> void:
	for s: Array in [[Vector3(-1.05, DECK_Y, 0.35), 0.17, 0.52, Color(0.24, 0.13, 0.08)], [Vector3(-1.25, DECK_Y, 0.95), 0.24, 0.72, Color(0.30, 0.18, 0.11)]]:
		var at: Vector3 = s[0]
		var r: float = s[1]
		var long: float = s[2]
		var path := PackedVector3Array()
		var fat := PackedFloat32Array()
		for i in 9:
			var t := i / 8.0
			path.append(at + Vector3(long * (t - 0.5), r * 0.78 + 0.05 * smoothstep(0.7, 1.0, t), 0.05 * sin(t * 3.0)))
			fat.append(r * [0.12, 0.72, 0.98, 1.0, 0.96, 0.8, 0.42, 0.2, 0.17][i])
		w.rod(path, fat, 14, Color((s[3] as Color).r, (s[3] as Color).g, (s[3] as Color).b, 0.0), 0.82, Shipwright.Stuff.LEATHER)
		w.lashing(path[7], (path[8] - path[7]).normalized(), r * 0.2, 4)
	var sack := PackedVector3Array()
	var round := PackedFloat32Array([0.16, 0.24, 0.25, 0.21, 0.09, 0.05, 0.11])
	for i in 7:
		sack.append(Vector3(0.95 + 0.01 * i, DECK_Y + [0.0, 0.08, 0.2, 0.32, 0.43, 0.47, 0.55][i], 0.7))
	w.rod(sack, round, 14, Color(0.36, 0.24, 0.14, 0.0), 1.0, Shipwright.Stuff.LEATHER)
	w.lashing(Vector3(1.0, DECK_Y + 0.46, 0.7), Vector3.UP, 0.055, 4)


## Where the sail lies at [param u] across and [param v] down it.
static func _cloth(u: float, v: float) -> Vector3:
	var x := lerpf(-2.1, 2.1, u)
	var belly := sin(PI * u) * sin(PI * clampf(v * 0.9 + 0.1, 0.0, 1.0))
	var gores := absf(sin(PI * u * 6.0)) * (0.03 + 0.05 * v)
	return Vector3(x * (1.0 - 0.04 * sin(PI * v)), lerpf(MAST_TALL - 0.62, 1.75 + 0.3 * sin(PI * u), v), -0.18 - 0.7 * belly - gores)


## The square sail of Calypso's linen (5.258), sewn of narrow cloths.
static func _sailcloth() -> ArrayMesh:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var weave := func(u: float, v: float) -> Color:
		var seam := absf(fposmod(u * 6.0, 1.0) - 0.5) > 0.47 or absf(fposmod(v * 5.0, 1.0) - 0.5) > 0.485
		return Color(0.92, 0.89, 0.81).darkened((0.18 if seam else 0.0) + 0.05 * v + 0.04 * Sculpt.noise(u * 9.0, v * 7.0))
	var fine := 2 if not Game.lite else 1
	Sculpt.grid(gb, &"wool_2s", 30 * fine, 12 * fine, _cloth, weave, false, Vector3(0, 4, 3))
	var whole := gb.build_mesh(Mats.all_local())
	var w := Shipwright.new()
	for side: float in [0.0, 1.0]:
		var edge := PackedVector3Array()
		for i in 13:
			edge.append(_cloth(side, i / 12.0))
		w.stay(edge, 0.012)
	var hem := PackedVector3Array()
	for i in 17:
		hem.append(_cloth(i / 16.0, 1.0))
	w.stay(hem, 0.012)
	for k in range(1, 6):
		w.lashing(_cloth(k / 6.0, 0.0) + Vector3(0, 0.07, 0.06), Vector3.RIGHT, 0.055, 2)
	var ropes := w.mesh()
	for i in ropes.get_surface_count():
		whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ropes.surface_get_arrays(i))
		whole.surface_set_material(whole.get_surface_count() - 1, Shipwright.material())
	return whole
