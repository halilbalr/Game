extends SeaMission
## The raft. Calypso lets Odysseus go: he fells the trees, pegs his raft and
## sails her seventeen days with the Bear on his left hand. Poseidon sees him,
## and breaks her under him; he swims for two days with Ino's veil about his
## chest, finds the one place where the cliffs of Scheria open, and sleeps in
## the leaves, until a girl's ball falls in the river.
## Source: Odyssey 5.148-493 and 6.85-210.

const OGYGIA := Vector2(0.0, 0.0)
const BEACH := Vector2(6.0, 127.0)
## The upper ground where the tall trees stand, "at the island's end".
const WOOD := Vector2(-14.0, 101.0)
const CAVE := Vector2(-34.0, 50.0)
const CAVE_FLOOR := 9.6
## Where he sits and looks out over the sea.
const SEAT := Vector2(21.0, 131.0)
## Where the raft is built, her bow to the water.
const STOCKS := Vector2(3.0, 125.5)
## How high (m) up a tree the axe goes in.
const CUT_AT := 1.12
## The marked trees: where, what kind, how large.
const MARKED := [[Vector2(-13.5, 107.0), "poplar", 1.15], [Vector2(-21.0, 100.5), "pine", 1.0], [Vector2(-5.5, 99.0), "poplar", 1.3]]

## Open sea, and the course over it: east, toward the land of the Phaeacians.
const OPEN := Vector3(900.0, 0.0, -900.0)
const EASTWARD := -PI * 0.5
const LANDFALL := Vector3(1340.0, 0.0, -900.0)
const SCHERIA := Vector2(2200.0, -900.0)
## The river's mouth in Scheria's western cliffs, and the bank beside it.
const MOUTH := Vector2(2046.0, -872.0)
const BANK := Vector2(2064.0, -858.0)
## Off the shoulder of rock between the cliff he is thrown on and the mouth.
const ROUND := Vector3(2012.0, 0.0, -935.0)
## Where he comes to the cliffs, a hundred metres short of it.
const OFF_CLIFFS := Vector3(1962.0, 0.0, -985.0)
const ROCK_Z := -962.0
const OLIVES := Vector2(2094.0, -846.0)
const PLAY := Vector2(2081.0, -856.0)

## The Bear, as she stands over the northern sea: the seven stars of the
## Wagon, right and up from its middle (degrees).
const STARS: Array[Vector2] = [Vector2(-13.0, 5.5), Vector2(-7.5, 3.6), Vector2(-3.2, 1.6), Vector2(1.4, 0.0), Vector2(2.4, -5.0), Vector2(9.0, -5.6), Vector2(10.4, 1.2)]
const BEAR_HIGH := 24.0
## How far east of north she is hung (degrees): on the left hand of one who
## sails east, and yet before him, where he sees her as he steers.
const BEAR_ROUND := 48.0

var calypso: Humanoid
var ino: Humanoid
var nausicaa: Humanoid
var maids: Array[Humanoid] = []
var swimmer: Swimmer
var rain: Rain
var river: River
## Odysseus as he is seen on the raft when he is not at her helm.
var rider: Humanoid
var _trees: Array[Node3D] = []
var _axe: Node3D
var _veil: MeshInstance3D
var _bear: Node3D
var _bear_mark: Node3D
var _hull: Node3D
var _made: MeshInstance3D
var _heap: MeshInstance3D
var _ball: MeshInstance3D
var _bough_at: Node3D
## What goes on every step: &"bear", &"waves", &"swept", &"cliffs", or nothing.
var _state: StringName = &""
var _kept: float = 0.0
var _lost_for: float = 0.0
var _told_lost: bool = false
var _wave_from := Vector3.ZERO
var _wave_mark: Node3D
var _surf_hurt: float = 0.0
var _girded: bool = false


func _init() -> void:
	super()
	id = "raft"
	hero = "odysseus_raft"
	preset = "day"
	music = [&"sea", &"odyssey", &"lament", &"lyre"]
	ambience = [&"sea", &"day", &"night", &"storm"]
	outfits = ["odysseus_raft", "odysseus_spent", "calypso", "ino", "nausicaa", "nausicaa_maid"]


func _num(key: String, otherwise: float = 1.0) -> float:
	return float((data.get("tuning", {}) as Dictionary).get(key, otherwise))


func build_ship() -> Ship:
	return Raft.new()


func raft() -> Raft:
	return ship as Raft


# --- the two islands ----------------------------------------------------------------

## Calypso's island: a wooded hill with her cave in the side of it, and a
## strand below.
static func ogygia() -> Island:
	var isle := Island.new(OGYGIA, Vector2(165.0, 136.0), 34.0, 23)
	isle.ridges = 0.45
	isle.coves = 0.55
	isle.walked = true
	isle.hills.append([Vector2(-52.0, -8.0), 104.0, 52.0])
	isle.flats.append([BEACH, 22.0, 0.95])
	isle.flats.append([Vector2(-6.0, 112.0), 10.0, 2.4])
	isle.flats.append([WOOD, 14.0, 3.9])
	isle.flats.append([Vector2(-27.0, 86.0), 10.0, 6.8])
	isle.flats.append([CAVE + Vector2(0.0, Cave.FACE_Z - 0.9), 16.0, CAVE_FLOOR, Vector2(0.0, 1.0)])
	isle.stacks.append([Vector2(62.0, 142.0), 4.0, 6.5])
	isle.stacks.append([Vector2(70.0, 134.0), 6.0, 11.0])
	isle.stacks.append([Vector2(-70.0, 138.0), 6.0, 9.0])
	isle.track.assign([Vector2(8.0, 124.0), Vector2(0.0, 116.0), Vector2(-9.0, 108.0), Vector2(-17.0, 97.0), Vector2(-25.0, 88.0), Vector2(-31.0, 78.0), Vector2(-34.0, 68.0)])
	isle.bare.append([CAVE, Cave.R + 1.4])
	isle.bare.append([STOCKS, 7.0])
	isle.tint = {"grass": Color(0.16, 0.22, 0.075)}
	return isle


## The Phaeacians' land: a wall of cliff to the sea, and one river through it.
static func scheria() -> Island:
	var isle := Island.new(SCHERIA, Vector2(172.0, 250.0), 50.0, 37)
	isle.cliffs = 0.95
	isle.ridges = 0.6
	isle.coves = 0.35
	isle.walked = true
	isle.hills.append([SCHERIA + Vector2(30.0, -40.0), 160.0, 44.0])
	# The river's own valley, rising inland from the sea.
	isle.flats.append([Vector2(2172.0, -846.0), 72.0, 13.0])
	isle.flats.append([Vector2(2146.0, -850.0), 50.0, 7.0])
	isle.flats.append([Vector2(2116.0, -854.0), 38.0, 3.9])
	isle.flats.append([Vector2(2086.0, -855.0), 26.0, 2.75])
	# (A shoulder under the cliff on the far side, where a fin of rock would stand.)
	isle.flats.append([Vector2(2050.0, -897.0), 12.0, 8.0])
	isle.flats.append([BANK + Vector2(-3.0, 0.0), 14.0, 1.35])
	isle.flats.append([MOUTH + Vector2(-26.0, -4.0), 17.0, -4.0])
	for p in course():
		isle.flats.append([Vector2(p.x, p.z), 5.4, p.y - 1.25])
	isle.stacks.append([Vector2(1990.0, -934.0), 6.0, 9.0])
	isle.stacks.append([Vector2(1994.0, -1010.0), 7.0, 14.0])
	isle.stacks.append([Vector2(2006.0, -786.0), 6.5, 12.0])
	isle.track.assign([Vector2(2062.0, -855.0), Vector2(2074.0, -853.0), Vector2(2086.0, -850.0), Vector2(2100.0, -846.0), Vector2(2118.0, -838.0)])
	isle.bare.append([OLIVES, 2.6])
	isle.fine.append(Rect2(2030.0, -892.0, 82.0, 46.0))
	isle.tint = {"grass": Color(0.17, 0.235, 0.075)}
	return isle


## The river's course down to the sea: the level of its water at each point.
static func course() -> PackedVector3Array:
	return PackedVector3Array([Vector3(2150.0, 1.1, -866.0), Vector3(2138.0, 0.96, -872.0), Vector3(2125.0, 0.82, -876.0), Vector3(2112.0, 0.7, -875.0),
		Vector3(2100.0, 0.58, -872.0), Vector3(2089.0, 0.47, -870.5), Vector3(2078.0, 0.36, -871.5), Vector3(2067.0, 0.26, -873.5), Vector3(2056.0, 0.16, -873.0),
		Vector3(2046.0, 0.04, -872.0), Vector3(2036.0, -0.6, -872.0)])


func build_islands() -> void:
	var home := ogygia()
	sea_world.add_island(home)
	home.turf(sea_world, 2.0)
	Cave.face(sea_world, home, CAVE, CAVE_FLOOR)
	_her_cave(home)
	_her_grove(home)
	var far := scheria()
	sea_world.add_island(far)
	far.turf(sea_world, 1.5, 2.6, 30.0)
	var line := PackedVector3Array()
	var wide := PackedFloat32Array()
	var given := course()
	for i in given.size() - 1:
		for k in 4:
			var t := k / 4.0
			line.append(given[i].cubic_interpolate(given[i + 1], given[maxi(i - 1, 0)], given[mini(i + 2, given.size() - 1)], t))
			wide.append(lerpf(6.8, 8.6, float(i) / given.size()))
	line.append(given[-1])
	wide.append(8.6)
	river = River.new()
	river.build(line, wide)
	river.still(_num("river_foam", 0.5), Vector2(-0.02, 0.2))
	sea_world.add_child(river)
	sea_world.sea.set_inlet(MOUTH, Vector2(line[0].x, line[0].z), 11.0)
	_river_bank(far)


## What is seen of her cave from outside: the dark of it, and the great fire
## on the hearth that burned there (5.59).
func _her_cave(isle: Island) -> void:
	var at := Vector3(CAVE.x, CAVE_FLOOR, CAVE.y)
	var dark := MeshInstance3D.new()
	var hollow := SphereMesh.new()
	hollow.radius = 11.0
	hollow.height = 17.0
	hollow.flip_faces = true
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.17, 0.145, 0.12)
	m.roughness = 1.0
	hollow.material = m
	dark.mesh = hollow
	dark.position = at + Vector3(0.0, 1.5, 2.2)
	sea_world.add_child(dark)
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = 11.0
	floor_mesh.bottom_radius = 11.0
	floor_mesh.height = 0.2
	floor_mesh.material = m
	var ground := MeshInstance3D.new()
	ground.mesh = floor_mesh
	ground.position = at + Vector3(0.0, -0.12, 2.4)
	sea_world.add_child(ground)
	var hearth := Hearth.new(0.9, 7, true, 5.0)
	sea_world.add_child(hearth)
	hearth.position = at + Vector3(1.6, 0.0, 4.0)
	hearth.burn(1.1)
	# Nobody goes in: it is hers.
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10.0, 8.0, 0.6)
	cs.shape = box
	body.add_child(cs)
	sea_world.add_child(body)
	body.position = at + Vector3(0.0, 4.0, Cave.FACE_Z - 0.8)
	# "Round about the hollow cave trailed a garden vine, in the pride of its
	# prime, thick with clusters" (5.68-69).
	var vines: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 568
	for i in 44:
		var s := (i + 0.5) / 44.0
		var a := lerpf(-0.15, PI + 0.15, s)
		var p := Vector3(-cos(a) * (Cave.MOUTH_HALF + 0.7), Cave.MOUTH_SIDE * 0.62 + sin(a) * (Cave.MOUTH_RISE + 2.0), Cave.FACE_Z + 0.35 - 0.2 * sin(a))
		if s < 0.16 or s > 0.84:
			p.y = lerpf(0.0, Cave.MOUTH_SIDE * 0.62, (s if s < 0.5 else 1.0 - s) / 0.16)
		vines.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(1.0, 0.7, 0.8) * rng.randf_range(0.9, 1.7)),
			at + p + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.6, 0.3), rng.randf_range(-0.1, 0.3))))
	Arbor.plant(sea_world, vines, "Vine", 260.0, not Game.lite, 0.0)
	Boulder.pile(sea_world, [Transform3D(Basis.from_scale(Vector3(2.6, 1.9, 2.0)), at + Vector3(-7.2, 0.5, Cave.FACE_Z + 1.2)),
		Transform3D(Basis(Vector3.UP, 1.1) * Basis.from_scale(Vector3(2.0, 1.4, 1.8)), at + Vector3(7.6, 0.4, Cave.FACE_Z + 1.0)),
		Transform3D(Basis(Vector3.UP, 2.0) * Basis.from_scale(Vector3(1.0, 0.8, 0.9)), at + Vector3(9.1, 0.25, Cave.FACE_Z + 2.1))] as Array[Transform3D],
		"CaveStones", isle.material, 400.0, not Game.lite)


## "Round the cave a wood was growing, alder and poplar and sweet-smelling
## cypress" (5.63-64): and the three he will fell, and the rock he sits on.
func _her_grove(isle: Island) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 563
	var sorts := {"poplar": [] as Array[Transform3D], "cypress": [] as Array[Transform3D], "pine": [] as Array[Transform3D], "oak": [] as Array[Transform3D]}
	var kept: Array[Vector2] = []
	for one: Array in MARKED:
		kept.append(one[0])
	for i in 400:
		if kept.size() > 48:
			break
		var near_cave := i % 2 == 0
		var middle := CAVE + Vector2(0.0, 26.0) if near_cave else WOOD + Vector2(-8.0, -4.0)
		var p := middle + Vector2(rng.randf_range(-34.0, 34.0), rng.randf_range(-26.0, 20.0))
		var h := isle.height(p.x, p.y)
		if h < 2.6 or p.distance_to(CAVE + Vector2(0.0, 22.0)) < 12.0 or p.distance_to(CAVE) < Cave.R + 4.0 or p.y > 112.0:
			continue
		if absf(isle.height(p.x + 1.5, p.y) - h) > 0.9 or absf(isle.height(p.x, p.y + 1.5) - h) > 0.9 or _on_the_way(isle, p) < 2.4:
			continue
		if kept.any(func(q: Vector2) -> bool: return q.distance_to(p) < 5.2):
			continue
		if MARKED.any(func(q: Array) -> bool: return (q[0] as Vector2).distance_to(p) < 8.5):
			continue
		kept.append(p)
		var kind: String = ["cypress", "poplar", "cypress", "oak", "pine"][kept.size() % 5] if near_cave else ["poplar", "pine", "pine", "oak"][kept.size() % 4]
		(sorts[kind] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.95, 1.35)),
			Vector3(p.x, isle.drawn_height(p.x, p.y) - 0.2, p.y)))
	# And woods over the whole back of the island.
	var woods := 0
	for i in 900:
		if woods >= (46 if Game.lite else 96):
			break
		var a := rng.randf() * TAU
		var out := sqrt(rng.randf_range(0.02, 0.72))
		var p := OGYGIA + Vector2(cos(a) * isle.radii.x, sin(a) * isle.radii.y) * out
		var h := isle.height(p.x, p.y)
		# (They stand in clumps.)
		if h < 3.0 or Island._fbm(p * 0.03, 77.0) < 0.5 or p.distance_to(BEACH) < 34.0 or p.distance_to(CAVE) < 34.0 or _on_the_way(isle, p) < 5.0:
			continue
		if Vector2(isle.height(p.x + 1.5, p.y) - h, isle.height(p.x, p.y + 1.5) - h).length() > 1.0 or kept.any(func(q: Vector2) -> bool: return q.distance_to(p) < 6.0):
			continue
		kept.append(p)
		woods += 1
		var kind: String = ["pine", "cypress", "poplar", "pine", "oak"][int(Island._fbm(p * 0.05, 5.0) * 7.0) % 5]
		(sorts[kind] as Array[Transform3D]).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.0, 1.7)),
			Vector3(p.x, isle.drawn_height(p.x, p.y) - 0.2, p.y)))
	for kind: String in sorts:
		Clutter._scatter(sea_world, Arbor.tree(kind, 60 + kind.length()), sorts[kind], "Grove_" + kind, 900.0, not Game.lite, 0.0)
	for one: Array in MARKED:
		var at: Vector2 = one[0]
		var tree := Node3D.new()
		tree.name = "Marked%d" % _trees.size()
		sea_world.add_child(tree)
		tree.position = Vector3(at.x, isle.drawn_height(at.x, at.y), at.y)
		var mesh := MeshInstance3D.new()
		mesh.mesh = Arbor.tree(one[1], 80 + _trees.size())
		mesh.scale = Vector3.ONE * float(one[2])
		mesh.position.y = -0.2
		mesh.name = "Tree"
		tree.add_child(mesh)
		var body := StaticBody3D.new()
		body.name = "Trunk"
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var round := CylinderShape3D.new()
		round.radius = 0.28 * float(one[2])
		round.height = 3.0
		cs.shape = round
		cs.position.y = 1.5
		body.add_child(cs)
		tree.add_child(body)
		_trees.append(tree)
	var rocks: Array[Transform3D] = [Transform3D(Basis(Vector3.UP, 0.4) * Basis.from_scale(Vector3(1.7, 0.95, 1.3)), _g(SEAT.x, SEAT.y, 0.05))]
	for i in 9:
		var p := SEAT + Vector2(rng.randf_range(1.5, 14.0), rng.randf_range(-4.0, 6.0))
		var s := rng.randf_range(0.6, 2.3)
		rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s * 1.2, s * 0.8, s)), Vector3(p.x, isle.height(p.x, p.y) + s * 0.1, p.y)))
	Boulder.pile(sea_world, rocks, "Weeping", isle.material, 500.0, not Game.lite)


func _on_the_way(isle: Island, p: Vector2) -> float:
	var best := INF
	for i in isle.track.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, isle.track[i], isle.track[i + 1]).distance_to(p))
	return best


## The river's banks: olives, poplars along the water, and the two
## bushes "grown from one place, a wild olive and a tame" (5.477).
func _river_bank(isle: Island) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5477
	var olives: Array[Transform3D] = []
	var poplars: Array[Transform3D] = []
	var bushes: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	var set_down := func(p: Vector2, lo: float, hi: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(lo, hi)), Vector3(p.x, isle.drawn_height(p.x, p.y) - 0.15, p.y))
	for p: Vector2 in [Vector2(2106.0, -835.0), Vector2(2114.0, -846.0), Vector2(2100.0, -828.0), Vector2(2122.0, -834.0), Vector2(2110.0, -822.0), Vector2(2130.0, -846.0),
			Vector2(2088.0, -834.0), Vector2(2120.0, -858.0)]:
		olives.append(set_down.call(p, 0.95, 1.4))
	for p: Vector2 in [Vector2(2098.0, -861.5), Vector2(2110.0, -864.5), Vector2(2097.0, -882.0), Vector2(2080.0, -883.0), Vector2(2122.0, -865.5), Vector2(2112.0, -886.0), Vector2(2136.0, -862.0)]:
		poplars.append(set_down.call(p, 0.9, 1.4))
	for i in 30:
		var p := BANK + Vector2(rng.randf_range(-4.0, 60.0), rng.randf_range(-6.0, 34.0))
		if p.distance_to(OLIVES) > 4.0 and p.distance_to(PLAY) > 8.0 and _on_the_way(isle, p) > 2.2 and isle.height(p.x, p.y) > 1.2:
			bushes.append(set_down.call(p, 0.7, 1.7))
	# The two that grow together, old and wide: a man can stand under them,
	# and no rain comes through.
	for one: Array in [[Vector2(-0.5, -1.7), 1.55], [Vector2(1.5, 1.0), 1.7]]:
		var p: Vector2 = OLIVES + one[0]
		olives.append(Transform3D(Basis(Vector3.UP, one[1] * 5.0).scaled(Vector3.ONE * float(one[1])), Vector3(p.x, isle.drawn_height(p.x, p.y) - 0.2, p.y)))
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		# (Open on the side the river lies, where he goes in.)
		if absf(wrapf(a - PI * 1.0, -PI, PI)) < 0.6:
			continue
		var p := OLIVES + Vector2(cos(a), sin(a)) * 3.4
		bushes.append(set_down.call(p, 1.4, 1.9))
	for i in 46:
		var on := course()[rng.randi_range(2, 9)]
		var p := Vector2(on.x + rng.randf_range(-6.0, 6.0), on.z + (6.6 + rng.randf_range(0.0, 2.6)) * (1.0 if rng.randf() < 0.5 else -1.0))
		var s := rng.randf_range(0.2, 0.75)
		stones.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s * 1.3, s * 0.7, s)), Vector3(p.x, isle.height(p.x, p.y) + s * 0.08, p.y)))
	Clutter._scatter(sea_world, Arbor.tree("olive", 71), olives, "Olives", 700.0, not Game.lite, 0.0)
	Clutter._scatter(sea_world, Arbor.tree("poplar", 33), poplars, "Poplars", 700.0, not Game.lite, 0.0)
	Arbor.plant(sea_world, bushes, "BankBushes", 400.0, not Game.lite, 0.0)
	Boulder.pile(sea_world, stones, "RiverStones", isle.material, 260.0, not Game.lite)
	# Great blocks fallen from the cliff, awash at the foot of it.
	var fallen: Array[Transform3D] = []
	for i in 16:
		var z := lerpf(-1024.0, -912.0, (i + rng.randf_range(0.1, 0.9)) / 16.0)
		if absf(z - ROCK_Z) < 7.0:
			continue
		var at := _face_of(isle, z, 0.4) + Vector3(-rng.randf_range(0.5, 7.0), 0.0, 0.0)
		var s := rng.randf_range(1.6, 4.2)
		fallen.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4)) * Basis.from_scale(Vector3(s * 1.2, s, s)), at + Vector3(0.0, -0.4 * s, 0.0)))
	Boulder.pile(sea_world, fallen, "Fallen", isle.material, 900.0, not Game.lite)


## Where the rock of [param isle] stands [param high] over the sea along
## [param z], coming from the west.
static func _face_of(isle: Island, z: float, high: float) -> Vector3:
	var x := SCHERIA.x - 230.0
	while isle.height(x, z) < high and x < SCHERIA.x:
		x += 0.25
	return Vector3(x, 0.0, z)


func _g(x: float, z: float, lift: float = 0.05) -> Vector3:
	return Vector3(x, sea_world.ground_height(x, z) + lift, z)


# --- those who are in it -------------------------------------------------------------

func _figure(outfit: String, at: Vector3, yaw: float, under: Node3D = null, variant: int = 0) -> Humanoid:
	var h := Humanoid.new()
	(under if under != null else self as Node3D).add_child(h)
	h.setup(outfit, Data.characters["outfits"][outfit], variant, "")
	h.position = at
	h.rotation.y = yaw
	return h


func prepare() -> void:
	player.combat_enabled = false
	place_player(_seat(), PI)
	ship.place(Vector3(STOCKS.x, 0.0, STOCKS.y + 42.0), PI)
	ship.visible = false
	ship.moored = true
	sea_world.sea.hull = null
	calypso = _figure("calypso", _g(12.0, 122.0), yaw_to(_g(12.0, 122.0), _seat()))
	swimmer = Swimmer.new()
	swimmer.sea = sea_world.sea
	swimmer.ground = sea_world.ground_height
	add_child(swimmer)
	swimmer.easy = _num("swim_speed", 2.3)
	swimmer.hard = _num("swim_sprint", 3.9)
	swimmer.turn = _num("swim_turn", 2.4)
	swimmer.dashed.connect(_on_the_rocks)
	swimmer.stroke_made.connect(func(hard: float) -> void: Sfx.play(&"wade", -16.0 + 7.0 * hard))
	rain = Rain.new()
	add_child(rain)
	rider = _figure("odysseus_raft", Vector3(0.35, Raft.DECK_Y, Raft.MAST_Z + 1.0), PI * 0.12, raft()._hull)
	rider.watching = false
	rider.visible = false
	_hang_stars()


## The rock he sits on.
func _seat() -> Vector3:
	return _g(SEAT.x, SEAT.y, 0.0)


func hero_figure() -> Humanoid:
	if swimmer != null and swimmer.swimming():
		return swimmer.figure
	if rider != null and rider.is_visible_in_tree():
		return rider
	return super()


func view_camera() -> Camera3D:
	return swimmer.camera if swimmer != null and swimmer.swimming() else super()


## Where the bot steers for: the great wave, or the open sea with the Bear on
## the left; INF for the objective's own marker.
func bot_helm() -> Vector3:
	return ship.global_position + Vector3(200.0, 0.0, 0.0) if _state == &"bear" else Vector3.INF


func run() -> void:
	hud.set_fade(1.0)
	Sfx.music(&"lament")
	Sfx.ambience(&"sea")
	scene_begin()
	double.stance = &"grieve"
	double.figure.seat_top = 0.5
	double.stand()
	await wait(0.5)
	var at := _seat()
	var up := Vector3.UP
	await card(9.0, false, [
		[Vector3(-20.0, 34.0, 240.0), Vector3(-14.0, 16.0, 60.0), Vector3(-4.0, 24.0, 205.0), Vector3(-14.0, 15.0, 70.0), 7.0, 40.0],
		[at + Vector3(-9.0, 2.0, -7.0), at + Vector3(2.0, 1.2, 5.0), at + Vector3(-6.0, 1.7, -4.4), at + Vector3(1.0, 1.0, 3.0), 7.0, 38.0]])
	hud.fade(0.0, 1.2 if not autoplay else 0.05)
	await speak_over("weeps", [
		pic(at + Vector3(1.9, 1.1, 2.5), at + up * 1.0, at + Vector3(1.4, 1.05, 1.9), at + up * 1.05, 5.0, 34.0),
		pic(at + Vector3(-1.6, 1.7, -2.0), at + Vector3(1.0, 1.0, 9.0), at + Vector3(-1.1, 1.6, -1.6), at + Vector3(1.0, 1.0, 9.0), 5.0, 42.0)])
	mark("shore")
	await _on_the_shore()
	mark("fell")
	await _fell_the_trees()
	mark("build")
	await _build_her()
	mark("launch")
	await _launch()
	mark("voyage")
	await _seventeen_days()
	mark("storm")
	await _storm()
	mark("ino")
	await _the_veil()
	mark("swim")
	await _swim_ashore()
	mark("ashore")
	await _ashore()
	mark("nausicaa")
	await _the_girl()
	complete(text("end_title"), text("end_text"))


# --- Ogygia --------------------------------------------------------------------------

func _on_the_shore() -> void:
	var by := _g(SEAT.x - 2.2, SEAT.y - 1.5)
	place_player(_seat(), yaw_to(_seat(), by))
	calypso.position = by
	calypso.rotation.y = yaw_to(by, _seat())
	await speak("go")
	# He gets up off the rock to answer her.
	double.stance = &"idle"
	var stand := _g(SEAT.x - 0.75, SEAT.y - 0.2)
	place_player(stand, yaw_to(stand, by))
	await speak("doubt")
	await speak("oath")
	_axe = Node3D.new()
	add_child(_axe)
	var made := MeshInstance3D.new()
	made.mesh = Tools.mesh(&"axe")
	_axe.add_child(made)
	calypso.perform(&"hold_axe", null, _axe)
	calypso.deed_t = Handwork.contact(&"hold_axe") - (0.6 if not autoplay else 0.0)
	await speak("axe")
	place_player(stand, yaw_to(stand, by))
	scene_end()
	Sfx.music(&"odyssey")
	var take := add_interactable(by + Vector3(0.0, 1.1, 0.0), text("take_axe"), 0.0, 3.0, 0.0, &"take_axe", _axe)
	objective("axe", take)
	await used(take)
	take.queue_free()
	_axe.queue_free()
	calypso.end_deed()
	player.set_action(&"carry_axe")


## Three trees, a few strokes each. He works at the pace he swings.
func _fell_the_trees() -> void:
	Sfx.ambience(&"day")
	if is_instance_valid(calypso):
		calypso.at_ease = true
	hud.toast(text("hint_chop"), 7.0)
	for i in _trees.size():
		await _fell(i)
	hud.set_objective("")
	await wait(1.4)
	await hud.fade(1.0, 0.9 if not autoplay else 0.05)


func _fell(i: int) -> void:
	var tree := _trees[i]
	var chop := add_interactable(tree.global_position + Vector3(0.0, 1.15, 0.0), text("chop"), 0.0, 2.6, 0.0, &"fell")
	chop.aim_cone = 0.6
	hud.set_objective(str((data["objectives"] as Dictionary)["fell"]), chop, "%d of %d" % [i, _trees.size()])
	var stands := (tree.get_node("Tree") as MeshInstance3D)
	var cut := Felling.new(stands, (CUT_AT - stands.position.y) / stands.scale.y)
	var from := Vector3.BACK
	var strokes := int(_num("chops", 4))
	for n in strokes:
		await used(chop)
		var off := player.global_position - tree.global_position
		off.y = 0.0
		from = off.normalized() if off.length() > 0.1 else Vector3.BACK
		# Pale wood laid bare, deeper at every stroke.
		cut.bite(from, float(n + 1) / strokes)
		_chips(tree.global_position + Vector3(0.0, 1.15, 0.0) + from * 0.3, from)
		var shake := create_tween()
		var axis := from.cross(Vector3.UP)
		for k in 4:
			shake.tween_property(tree, "quaternion", Quaternion(axis, 0.012 * pow(-0.6, k)), 0.07)
		shake.tween_property(tree, "quaternion", Quaternion.IDENTITY, 0.08)
	chop.queue_free()
	# The stump stays where it stood, and is walked round.
	var stump := cut.part()
	sea_world.add_child(stump)
	stump.global_transform = stands.global_transform
	var trunk := tree.get_node("Trunk") as Node3D
	trunk.reparent(stump)
	var round := trunk.get_child(0) as CollisionShape3D
	(round.shape as CylinderShape3D).height = CUT_AT
	round.position.y = CUT_AT * 0.5
	Sfx.play_at(&"timber", tree.global_position + Vector3(0, 3, 0), 3.0)
	# Away from him over the last of the wood, slow and then all at once, and a
	# bounce on its boughs.
	var over := -from
	var axis := Vector3.UP.cross(over).normalized()
	var hinge := cut.hinge()
	var stood := tree.global_transform
	var lean := func(a: float) -> void:
		var turn := Basis(axis, a)
		tree.global_transform = Transform3D(turn * stood.basis, hinge + turn * (stood.origin - hinge))
	var fall := create_tween()
	fall.tween_method(lean, 0.0, 1.5, 2.5 if not autoplay else 0.05) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	fall.tween_callback(func() -> void:
		Sfx.play_at(&"fall", tree.global_position + over * 5.0, 5.0)
		_dust(tree.global_position + over * 4.0))
	fall.tween_method(lean, 1.5, 1.42, 0.22).set_ease(Tween.EASE_OUT)
	fall.tween_method(lean, 1.42, 1.53, 0.3).set_ease(Tween.EASE_IN)
	await wait(1.1)


func _burst(at: Vector3, n: int, life: float, mesh: Mesh, way: Vector3, spread: float, speed: float, fall: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n if not Game.lite else maxi(n / 2, 4)
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.95
	p.mesh = mesh
	p.direction = way
	p.spread = spread
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -fall, 0)
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.particle_flag_rotate_y = false
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(life + 0.6, false).timeout.connect(p.queue_free)
	return p


func _chips(at: Vector3, out: Vector3) -> void:
	var chip := BoxMesh.new()
	chip.size = Vector3(0.05, 0.012, 0.028)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.80, 0.63, 0.40)
	m.roughness = 0.9
	chip.material = m
	_burst(at, 14, 0.8, chip, out + Vector3.UP * 0.8, 42.0, 3.2, 9.8)


func _dust(at: Vector3) -> void:
	var puff := QuadMesh.new()
	puff.size = Vector2(1.6, 1.6)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Fire.puff_texture()
	m.albedo_color = Color(0.62, 0.55, 0.42, 0.35)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = m
	var p := _burst(at, 22, 1.8, puff, Vector3.UP, 85.0, 1.8, 0.2)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(2.4, 0.2, 2.4)
	p.damping_min = 1.0
	p.damping_max = 2.0


## The trunks laid side by side, pegged, decked, and the mast stepped.
func _build_her() -> void:
	scene_begin()
	var at := _g(STOCKS.x, STOCKS.y, 0.0)
	_hull = Node3D.new()
	_hull.name = "Stocks"
	sea_world.add_child(_hull)
	_hull.global_transform = Transform3D(Basis(Vector3.UP, PI), at + Vector3(0.0, 0.42, 0.0))
	_made = MeshInstance3D.new()
	_made.mesh = Raft.part("trunks")
	_hull.add_child(_made)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(Raft.WIDE, 0.7, Raft.LONG)
	cs.shape = box
	cs.position.y = -0.1
	body.add_child(cs)
	_hull.add_child(body)
	# The rollers she lies on.
	var w := Shipwright.new()
	for z: float in [-3.1, 0.0, 3.1]:
		w.rod(PackedVector3Array([Vector3(-2.6, -0.29, z), Vector3(2.6, -0.29, z)]), PackedFloat32Array([0.13, 0.12]), 10, Color(0.36, 0.27, 0.18, 0.0))
	var rollers := MeshInstance3D.new()
	rollers.mesh = w.mesh()
	sea_world.add_child(rollers)
	rollers.global_transform = _hull.global_transform
	calypso.position = _g(STOCKS.x - 7.5, STOCKS.y - 4.0)
	calypso.rotation.y = yaw_to(calypso.position, at)
	calypso.visible = false
	player.set_action(&"")
	place_player(_g(STOCKS.x - 3.2, STOCKS.y - 1.5), yaw_to(_g(STOCKS.x - 3.2, STOCKS.y - 1.5), at))
	hud.fade(0.0, 1.0 if not autoplay else 0.05)
	# The trees where they fell, and then the trunks, trimmed and laid side by
	# side, and he beside them.
	var butt := _trees[-1].global_position + Vector3.UP * CUT_AT
	var along := (_trees[-1].global_basis.y * Vector3(1, 0, 1)).normalized()
	var beside := along.cross(Vector3.UP)
	await speak_over("fell_1", [
		pic(butt - along * 3.4 + beside * 2.6 + Vector3.UP * 1.3, butt + along * 3.0, butt - along * 2.2 + beside * 2.9 + Vector3.UP * 1.1, butt + along * 4.0, 5.0, 44.0),
		pic(at + Vector3(-7.2, 1.9, 5.6), at + Vector3.UP * 0.7, at + Vector3(-6.0, 1.6, 4.8), at + Vector3.UP * 0.75, 5.0, 40.0)])
	for tree in _trees:
		tree.visible = false
	scene_end()
	var pegs := int(_num("pegs", 5))
	player.set_action(&"carry_mallet")
	for i in pegs:
		var side := 1.0 if i < (pegs + 1) / 2 else -1.0
		var z := [-1.85, 0.0, 1.85, 1.85, -1.85, 0.0][i % 6] as float
		var hole := Node3D.new()
		_hull.add_child(hole)
		hole.position = Vector3(side * 1.62, 0.37, z)
		var peg := MeshInstance3D.new()
		peg.mesh = Tools.mesh(&"peg")
		hole.add_child(peg)
		var drive := add_interactable(hole.global_position, text("peg"), 0.0, 2.8, 0.0, &"peg")
		drive.aim_cone = 0.6
		hud.set_objective(str((data["objectives"] as Dictionary)["peg"]), drive, "%d of %d" % [i, pegs])
		await used(drive)
		peg.position.y = -0.072
		drive.queue_free()
		await wait(0.35)
	hud.set_objective("")
	await wait(0.4)
	await hud.fade(1.0, 0.7 if not autoplay else 0.05)
	player.set_action(&"")
	_made.mesh = Raft.part("decked")
	# The mast lies along her with its foot in the step, and its head on a trestle.
	var pole := Node3D.new()
	_hull.add_child(pole)
	pole.position = Vector3(0.0, Raft.DECK_Y, Raft.MAST_Z)
	var spar := Shipwright.new()
	spar.rod(PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0, 2.4, 0), Vector3(0, Raft.MAST_TALL - 0.3, 0)]), PackedFloat32Array([0.095, 0.09, 0.062]), 14,
		Color(Shipwright.PALE.r, Shipwright.PALE.g, Shipwright.PALE.b, 0.0))
	spar.rod(PackedVector3Array([Vector3(-1.9, Raft.MAST_TALL - 0.75, 0.1), Vector3(1.9, Raft.MAST_TALL - 0.75, 0.1)]), PackedFloat32Array([0.05, 0.05]), 10,
		Color(Shipwright.OAK.r, Shipwright.OAK.g, Shipwright.OAK.b, 0.0))
	var stick := MeshInstance3D.new()
	stick.mesh = spar.mesh()
	pole.add_child(stick)
	pole.rotation.x = 1.3
	var stern := _hull.global_transform * Vector3(0.0, 0.0, Raft.LONG * 0.5)
	place_player(_g(stern.x + 0.2, stern.z - 1.7), yaw_to(stern + Vector3(0.0, 0.0, -1.7), stern))
	hud.fade(0.0, 0.7 if not autoplay else 0.05)
	var held := Node3D.new()
	pole.add_child(held)
	held.position = Vector3(0.0, Raft.MAST_TALL - 0.9, 0.0)
	held.global_basis = Basis.IDENTITY
	var step := add_interactable(held.global_position, text("mast"), 0.0, 3.4, 0.0, &"bar", held)
	step.aim_cone = 0.7
	objective("mast", step)
	await used(step)
	step.queue_free()
	hud.set_objective("")
	Sfx.play(&"effort")
	Sfx.play_at(&"rope", _hull.global_position, 0.0)
	var up := create_tween()
	up.tween_property(pole, "rotation:x", 0.0, 2.6 if not autoplay else 0.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	up.tween_callback(func() -> void: Sfx.play_at(&"wood", _hull.global_position, 2.0))
	await wait(2.9 if not autoplay else 0.1)
	await hud.fade(1.0, 0.7 if not autoplay else 0.05)
	pole.queue_free()
	_made.mesh = Raft.part("base")
	var rig := MeshInstance3D.new()
	rig.mesh = Raft.part("rig")
	_hull.add_child(rig)
	var sail := MeshInstance3D.new()
	sail.mesh = Raft.part("sail")
	sail.position = Vector3(0.0, 0.0, Raft.MAST_Z)
	_hull.add_child(sail)
	var food := MeshInstance3D.new()
	food.mesh = Raft.part("stores")
	_hull.add_child(food)


## Bread and wine aboard, the leave taken, and down over the rollers.
func _launch() -> void:
	var at := _hull.global_position
	var stern := _hull.global_transform * Vector3(0.0, 0.0, Raft.LONG * 0.5)
	var here := _g(stern.x - 2.6, stern.z - 1.6)
	var hers := _g(stern.x - 4.1, stern.z - 2.6)
	calypso.visible = true
	calypso.position = hers
	calypso.rotation.y = yaw_to(hers, here)
	place_player(here, yaw_to(here, hers))
	scene_begin()
	hud.fade(0.0, 1.0 if not autoplay else 0.05)
	var up := Vector3.UP
	await speak_over("build", [
		pic(at + Vector3(9.5, 1.5, 7.5), at + up * 2.0, at + Vector3(7.5, 1.8, 9.0), at + up * 2.4, 6.0, 44.0),
		pic(at + Vector3(-3.2, 1.7, 5.8), at + Vector3(0.0, 0.7, 0.0), at + Vector3(-4.2, 1.5, 3.6), at + Vector3(0.0, 0.8, -1.0), 5.0, 36.0),
		pic(at + Vector3(-10.0, 2.6, -8.0), at + Vector3(0.0, 2.2, 1.0), at + Vector3(-8.0, 2.2, -9.0), at + Vector3(0.0, 2.6, 1.0), 5.0, 46.0)])
	Sfx.music(&"lyre")
	await speak("parting")
	await speak("wise")
	scene_end()
	Sfx.music(&"odyssey")
	var push := Node3D.new()
	_hull.add_child(push)
	push.position = Vector3(0.0, 0.62, Raft.LONG * 0.5 - 0.42)
	var shove := add_interactable(push.global_position, text("launch"), 0.0, 3.0, 0.0, &"shove", push)
	shove.reparent(push)
	shove.aim_cone = 0.7
	objective("launch", shove)
	for i in 3:
		await used(shove)
		Sfx.play_at(&"wood", _hull.global_position, 3.0)
		var down := create_tween()
		var to := _hull.global_position + Vector3(0.0, 0.0, 3.4)
		to.y = maxf(_ground_under(to) + 0.42, -0.1)
		down.tween_property(_hull, "global_position", to, 1.3 if not autoplay else 0.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await wait(1.5 if not autoplay else 0.1)
	Sfx.play_at(&"splash", _hull.global_position, 4.0)
	hud.set_objective("")
	await hud.fade(1.0, 1.0 if not autoplay else 0.05)
	_hull.queue_free()


func _ground_under(p: Vector3) -> float:
	return maxf(sea_world.ground_height(p.x, p.z - 3.0), sea_world.ground_height(p.x, p.z))


# --- the voyage ----------------------------------------------------------------------

## The seven stars of the Bear, and faint lines between them.
func _hang_stars() -> void:
	_bear = Node3D.new()
	_bear.name = "Bear"
	add_child(_bear)
	const FAR := 2600.0
	var at := func(p: Vector2) -> Vector3:
		var way := Vector3(0, 0, -1).rotated(Vector3.RIGHT, deg_to_rad(BEAR_HIGH + p.y)).rotated(Vector3.UP, -deg_to_rad(BEAR_ROUND + p.x))
		return way * FAR
	var glow := GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 64
	glow.height = 64
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.10, 0.24, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(0.9, 0.95, 1.0, 0.9), Color(0.55, 0.68, 1.0, 0.16), Color(0.4, 0.55, 1.0, 0.0)])
	glow.gradient = fade
	for i in STARS.size():
		var star := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * (100.0 if i != 3 else 74.0)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = glow
		m.albedo_color = Color(1.0, 1.0, 1.0)
		m.disable_fog = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		quad.material = m
		star.mesh = quad
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bear.add_child(star)
		star.position = at.call(STARS[i])
	var thread := StandardMaterial3D.new()
	thread.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	thread.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	thread.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	thread.disable_fog = true
	thread.cull_mode = BaseMaterial3D.CULL_DISABLED
	thread.albedo_color = Color(0.5, 0.64, 1.0, 0.12)
	for pair: Vector2i in [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 5), Vector2i(5, 6), Vector2i(6, 3)]:
		var a: Vector3 = at.call(STARS[pair.x])
		var b: Vector3 = at.call(STARS[pair.y])
		var line := MeshInstance3D.new()
		var strip := QuadMesh.new()
		strip.size = Vector2(3.0, a.distance_to(b) * 0.8)
		strip.material = thread
		line.mesh = strip
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bear.add_child(line)
		var mid := (a + b) * 0.5
		var y := (b - a).normalized()
		var z := -mid.normalized()
		var x := y.cross(z).normalized()
		line.transform = Transform3D(Basis(x, y, x.cross(y)), mid)
	_bear_mark = Node3D.new()
	_bear.add_child(_bear_mark)
	_bear_mark.position = at.call(Vector2(0.0, 0.0))
	_bear.visible = false


## How far her course is from having the Bear on the left hand (radians, 0
## due east).
static func off_course(forward: Vector3) -> float:
	return absf(Vector2(forward.x, forward.z).angle_to(Vector2(1.0, 0.0)))


func _seventeen_days() -> void:
	calypso.queue_free()
	Sfx.music(&"sea")
	Sfx.ambience(&"sea")
	raft().visible = true
	sea_world.sea.hull = raft()
	sea_world.sea.swell = 0.8
	# First the island going down astern, in the evening.
	ship.place(Vector3(30.0, 0.0, 240.0), PI * 0.82)
	board(ship.helm, false)
	player.rotation.y = 0.0
	ship.way = 0.55
	ship.autopilot_to = Vector3(260.0, 0.0, 700.0)
	set_hour("evening")
	scene_begin()
	var at := ship.global_position
	hud.fade(0.0, 1.5 if not autoplay else 0.05)
	await speak_over("wind", [
		pic(at + Vector3(8.5, 2.4, 13.0), at + Vector3(0.0, 2.2, 0.0), at + Vector3(11.0, 3.4, 17.0), at + Vector3(3.0, 2.6, 5.0), 6.0, 46.0, {"follow": ship, "carry": ship}),
		portrait(&"medium", helm_view.figure, 5.0)])
	await hud.fade(1.0, 1.2 if not autoplay else 0.05)
	scene_end()
	# Then night, and the open sea.
	ship.autopilot_to = null
	ship.place(OPEN, EASTWARD + 0.85)
	ship.speed = 1.5
	player.rotation.y = 0.0
	set_hour("starlight")
	Sfx.ambience(&"night")
	_bear.visible = true
	scene_begin()
	at = ship.global_position
	hud.fade(0.0, 1.5 if not autoplay else 0.05)
	await speak_over("bear", [
		pic(at + Vector3(-9.5, 1.5, 7.0), at + Vector3(1.6, 4.6, -2.0), at + Vector3(-7.6, 1.8, 5.4), at + Vector3(1.6, 4.4, -2.0), 7.0, 58.0, {"follow": ship, "carry": ship}),
		portrait(&"close", helm_view.figure, 6.0, -1.0)])
	scene_end()
	ship.controlled = true
	hud.toast(text("hint_bear"), 8.0)
	objective("bear", _bear_mark)
	_kept = 0.0
	_state = &"bear"
	var goal := _num("bear_seconds", 26.0)
	await until(func() -> bool:
		if autoplay:
			_kept = goal
		return _kept >= goal)
	_state = &""
	ship.veer = 0.0
	hud.set_meter("", -1.0)
	hud.set_objective("")
	ship.controlled = false
	await hud.fade(1.0, 1.0 if not autoplay else 0.05)
	# The eighteenth morning.
	_bear.visible = false
	ship.place(LANDFALL, EASTWARD + 0.1)
	ship.speed = 1.8
	set_hour("dawn")
	Sfx.ambience(&"sea")
	scene_begin()
	at = ship.global_position
	hud.fade(0.0, 1.6 if not autoplay else 0.05)
	await speak_over("seventeen", [
		pic(at + Vector3(-13.0, 3.2, 4.5), at + Vector3(20.0, 4.5, 0.0), at + Vector3(-10.5, 2.8, 3.4), at + Vector3(20.0, 4.8, 0.0), 7.0, 38.0, {"follow": ship, "carry": ship}),
		portrait(&"medium", helm_view.figure, 5.0, 1.0)])
	scene_end()
	ship.controlled = true
	objective("land", Vector3(SCHERIA.x, 30.0, SCHERIA.y))
	var from := ship.global_position
	if autoplay:
		return
	var t := {"s": 0.0}
	await until(func() -> bool:
		t["s"] = float(t["s"]) + 0.15
		return ship.global_position.distance_to(from) > 34.0 or float(t["s"]) > 30.0)


# --- Poseidon ------------------------------------------------------------------------

func _set_storm() -> void:
	set_hour("storm")
	sea_world.sea.swell = _num("storm_swell", 2.3)
	Sfx.ambience(&"storm")
	Sfx.music(&"")
	rain.amount = 1.0
	rain.stormy = true


func _storm() -> void:
	ship.controlled = false
	ship.way = 0.3
	hud.set_objective("")
	scene_begin()
	var at := ship.global_position
	var sky := sea_world
	# (All of it hangs on the one tween, so that whoever skips the scene is not
	# followed by its rain into the sunlight.)
	var gather := create_tween().set_parallel()
	gather.tween_method(func(k: float) -> void:
		sky.cross("dawn", "storm", k)
		sky.sea.swell = lerpf(0.8, _num("storm_swell", 2.3), k), 0.0, 1.0, 10.0 if not autoplay else 0.05)
	gather.tween_callback(rain.strike.bind(1.2)).set_delay(3.0)
	gather.tween_callback(func() -> void:
		rain.amount = 0.6
		rain.strike(0.5)).set_delay(6.0)
	Sfx.music(&"")
	# His face goes up to the sky as it blackens.
	helm_view.calls_to = at + ship.forward() * 60.0 + Vector3.UP * 26.0
	helm_view.figure.mood = &"afraid"
	await speak_over("poseidon", [
		pic(at + Vector3(-34.0, 26.0, 22.0), at + Vector3(12.0, 0.0, -2.0), at + Vector3(-26.0, 21.0, 18.0), at + Vector3(10.0, 0.0, -2.0), 7.0, 40.0, {"follow": ship, "carry": ship}),
		pic(at + Vector3(5.6, 1.5, 9.5), at + Vector3(-2.0, 5.4, -10.0), at + Vector3(4.8, 1.6, 8.0), at + Vector3(-2.0, 6.2, -10.0), 5.0, 60.0, {"follow": ship, "carry": ship}),
		portrait(&"close", helm_view.figure, 5.0, 1.0)])
	if gather.is_running():
		gather.kill()
	_set_storm()
	await speak("lament")
	helm_view.calls_to = null
	helm_view.figure.mood = &"neutral"
	scene_end()
	hud.toast(text("hint_wave"), 8.0)
	ship.controlled = true
	var waves: Array = (data["tuning"] as Dictionary)["waves"]
	for i in waves.size() - 1:
		await _great_wave(i, float((waves[i] as Array)[0]), float((waves[i] as Array)[1]))
	await _swept_away(float((waves[-1] as Array)[0]))


## One great wave from off her bow: he has until it comes to turn her to it.
func _great_wave(i: int, tall: float, seconds: float) -> void:
	if autoplay:
		return
	var side := 1.0 if i % 2 == 0 else -1.0
	_wave_from = ship.forward().rotated(Vector3.UP, side * 1.35)
	sea_world.sea.raise_surge(Vector2(-_wave_from.x, -_wave_from.z), ship.global_position, tall, seconds)
	if _wave_mark == null:
		_wave_mark = Node3D.new()
		add_child(_wave_mark)
	_state = &"waves"
	rain.strike(0.4)
	objective("storm", _wave_mark)
	speak("wave_%d" % (i + 1))
	var sea := sea_world.sea
	await until(func() -> bool: return sea.surge_due(ship.global_position) < 1.0, 0.05)
	Sfx.play(&"great_wave", 2.0)
	await until(func() -> bool: return sea.surge_due(ship.global_position) < 0.15, 0.05)
	var met := ship.forward().dot(_wave_from)
	lens.splash(1.0 if met < _num("wave_bow", 0.62) else 0.6)
	if met < _num("wave_bow", 0.62):
		# On her side: it goes clean over him.
		feat_fail("bow_on")
		ship.drift += -_wave_from * 4.0
		ship.veer = -side * 0.5
		_hurt(_num("wave_hurt", 26.0))
	else:
		ship.drift += -_wave_from * 1.6
	ship.speed *= 0.3
	_state = &""
	hud.set_objective("")
	await until(func() -> bool: return sea.surge_due(ship.global_position) < -4.0)
	ship.veer = 0.0
	await until(func() -> bool: return sea.surge_due(ship.global_position) < -9.0)
	sea.surge = 0.0


func _hurt(amount: float) -> void:
	if autoplay or ended or player.invulnerable or not player.is_alive() or Game.args.has("god"):
		return
	player._apply_damage(amount, false)


## "A great wave came down on him from its height" (5.313): the oar out of his
## hands, the mast broken, and he in the sea a long way off.
func _swept_away(tall: float) -> void:
	ship.controlled = false
	scene_begin()
	var at := ship.global_position
	var from := Vector3(-0.35, 0.0, -1.0).normalized()
	var sea := sea_world.sea
	if not autoplay:
		sea.raise_surge(Vector2(-from.x, -from.z), at, tall, 6.2)
	speak_over("great", [
		pic(at + Vector3(7.5, 1.9, 9.5), at + Vector3(-1.0, 3.6, -6.0), at + Vector3(6.6, 1.7, 8.6), at + Vector3(-1.0, 3.8, -6.0), 6.4, 58.0, {"follow": ship, "carry": ship}),
		pic(at + Vector3(12.0, 3.4, 9.0), at + Vector3(0.0, 1.2, 0.0), at + Vector3(10.0, 2.8, 8.0), at + Vector3(0.0, 1.2, 0.0), 6.0, 48.0, {"follow": ship, "carry": ship})])
	if not autoplay:
		await until(func() -> bool: return sea.surge_due(ship.global_position) < 1.4 or _skipping, 0.04)
		Sfx.play(&"great_wave", 4.0)
		rain.strike(0.15)
		await until(func() -> bool: return sea.surge_due(ship.global_position) < 0.1 or _skipping, 0.04)
	Sfx.play(&"crack", 4.0)
	raft().lose_mast(1.0)
	ship.veer = 0.75
	ship.way = 0.0
	hud.set_fade(1.0)
	lens.splash(1.0)
	# Into the water, well to leeward of her.
	var out := Vector3(0.0, 0.0, 1.0)
	helm_view.figure.visible = false
	ship.controlled = false
	player.set_action(&"")
	swimmer.enter(player, hero, at + out * 17.0 + Vector3(3.0, 0.0, 0.0), 0.0)
	swimmer.figure.drive = 0.0
	await wait(0.7)
	hud.fade(0.0, 0.8 if not autoplay else 0.05)
	await wait(4.5)
	if not autoplay:
		await until(func() -> bool: return Sfx.voice_left() <= 0.0 or _skipping)
	scene_end()
	sea.surge = 0.0
	ship.veer = 0.12
	mark("water")
	_in_the_water_again()
	swimmer.controlled = true
	speak("under")
	hud.toast(text("hint_swim"), 7.0)
	var rim := Node3D.new()
	raft()._hull.add_child(rim)
	rim.position = Vector3(Raft.WIDE * 0.5 + 0.1, 0.5, 1.6)
	objective("swim_raft", rim)
	await _swim_to(rim, 3.4)
	var up := add_interactable(rim.global_position, text("aboard"), 0.0, 5.0, 0.0)
	up.reparent(rim)
	up.position = Vector3.ZERO
	up.aim_cone = 1.4
	objective("swim_raft", up)
	await used(up)
	up.queue_free()
	hud.set_objective("")
	await _haul_aboard(rim)


## A checkpoint may begin here: he is in the water, and she is dismasted.
func _in_the_water_again() -> void:
	if swimmer.swimming():
		return
	_set_storm()
	raft().lose_mast(1.0)
	swimmer.enter(player, hero, ship.global_position + Vector3(3.0, 0.0, 17.0), 0.0)


## He heaves himself out of the sea by his arms: from [param from] on what he
## holds to [param to], up first and then over, the water running off him.
func _heave(from: Vector3, to: Vector3, seconds: float) -> void:
	if autoplay:
		swimmer.held_at = to
		return
	var man := swimmer.figure
	var lift := create_tween()
	lift.tween_method(func(k: float) -> void:
		var over := smoothstep(0.35, 1.0, k)
		swimmer.held_at = Vector3(lerpf(from.x, to.x, over), lerpf(from.y, to.y, smoothstep(0.0, 0.8, k)), lerpf(from.z, to.z, over))
		man.drive = 1.0 - k, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)
	Sfx.play(&"splash", -4.0)
	await wait(seconds)


## Hand over hand up the side of her, and he falls down in the middle and lies
## there, "escaping the end of death" (5.326).
func _haul_aboard(rim: Node3D) -> void:
	swimmer.controlled = false
	ship.veer = 0.0
	scene_begin()
	var man := swimmer.figure
	var hold: Array[Node3D] = []
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new()
		rim.add_child(n)
		n.position = Vector3(-0.14, 0.02, s * 0.24)
		hold.append(n)
	swimmer.hold_to(rim, Vector3(0.42, -0.95, 0.0), PI * 0.5, &"hang")
	man.reach_l = hold[1]
	man.reach_r = hold[0]
	var at := rim.global_position
	film([pic(at + rim.global_basis * Vector3(3.2, 1.0, 2.4), at, at + rim.global_basis * Vector3(2.6, 0.9, 1.9), at + Vector3(0, 0.2, 0), 4.0, 44.0, {"follow": rim, "carry": rim})])
	Sfx.play(&"effort")
	await wait(0.9)
	await _heave(Vector3(0.42, -0.95, 0.0), Vector3(-0.3, 0.15, 0.0), 1.5)
	man.reach_l = null
	man.reach_r = null
	for n in hold:
		n.queue_free()
	swimmer.leave()
	board(ship.mast_spot, false)
	rider.visible = true
	rider.stance = &"kneel"
	at = ship.global_position
	await speak_over("tossed", [
		pic(at + Vector3(2.8, 1.8, 3.4), at + Vector3(0.0, 1.0, 0.0), at + Vector3(2.4, 1.7, 2.8), at + Vector3(0.0, 1.0, 0.0), 4.0, 40.0, {"follow": ship, "carry": ship}),
		pic(at + Vector3(-28.0, 12.0, 26.0), at, at + Vector3(-20.0, 9.0, 30.0), at, 7.0, 36.0, {"follow": ship, "carry": ship})])
	scene_end()


# --- Ino -----------------------------------------------------------------------------

func _the_veil() -> void:
	_set_storm()
	raft().lose_mast(1.0)
	if swimmer.swimming():
		swimmer.leave()
	if not player.riding or player.get_parent() != ship.mast_spot:
		board(ship.mast_spot, false)
	rider.stance = &"kneel"
	rider.visible = true
	# Up out of the water like a gull, and she sits down on the raft (5.337).
	var deck := Vector3(-0.1, Raft.DECK_Y, Raft.MAST_Z - 1.05)
	ino = _figure("ino", deck + Vector3(-3.0, -1.7, 0.2), 0.0, raft()._hull)
	ino.rotation.y = PI
	ino.stance = &"kneel"
	player.rotation.y = 0.0
	rider.position = Vector3(0.05, Raft.DECK_Y, Raft.MAST_Z + 0.75)
	rider.rotation.y = 0.0
	rain.amount = 0.45
	scene_begin()
	Sfx.music(&"lyre")
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.72, 0.92, 1.0)
	glow.light_energy = 0.45
	glow.omni_range = 4.5
	glow.shadow_enabled = false
	ino.add_child(glow)
	glow.position = Vector3(0.0, 1.5, -0.6)
	var at := ship.global_position
	film([pic(at + Vector3(-0.6, 2.3, 4.6), at + Vector3(-0.8, 0.9, -1.4), at + Vector3(-0.4, 2.1, 3.8), at + Vector3(-0.3, 1.0, -1.4), 3.0, 46.0, {"follow": ship, "carry": ship})])
	Sfx.play_at(&"splash", ino.global_position, 2.0)
	var rise := create_tween()
	rise.tween_method(func(k: float) -> void:
		ino.position = Vector3(lerpf(deck.x - 3.0, deck.x, k), lerpf(deck.y - 1.7, deck.y, smoothstep(0.0, 0.6, k)) + 0.5 * sin(PI * k), deck.z), 0.0, 1.0, 2.2 if not autoplay else 0.05) \
		.set_trans(Tween.TRANS_SINE)
	await wait(2.6 if not autoplay else 0.1)
	ino.position = deck
	await speak("ino_1")
	_veil = MeshInstance3D.new()
	_veil.mesh = Tools.mesh(&"veil")
	add_child(_veil)
	ino.perform(&"hold_veil", null, _veil)
	ino.deed_t = Handwork.contact(&"hold_veil") - (0.6 if not autoplay else 0.0)
	await speak("ino_2")
	rider.visible = false
	scene_end()
	var take := add_interactable(ino.global_position + Vector3(0.0, 0.7, 0.0), text("veil"), 0.0, 3.2, 0.0, &"take_veil", _veil)
	take.reparent(ino)
	take.aim_cone = 0.9
	objective("ino", take)
	player.look_toward(ino.global_position + Vector3(0.0, 0.8, 0.0))
	await used(take)
	take.queue_free()
	_veil.visible = false
	ino.end_deed()
	hud.set_objective("")
	await until(func() -> bool: return player.deed == &"" or autoplay)
	# And she went back into the sea, like a gull, and the dark wave hid her.
	scene_begin()
	rider.visible = true
	at = ship.global_position
	film([pic(at + Vector3(-0.4, 2.1, 3.8), at + Vector3(-0.3, 1.0, -1.4), at + Vector3(-0.4, 2.2, 4.2), at + Vector3(-1.4, 0.6, -1.4), 2.4, 46.0, {"follow": ship, "carry": ship})])
	var gone := create_tween()
	gone.tween_method(func(k: float) -> void:
		ino.position = Vector3(lerpf(deck.x, deck.x - 3.4, k), deck.y + 0.6 * sin(PI * minf(k * 1.4, 1.0)) - 2.2 * smoothstep(0.45, 1.0, k), deck.z), 0.0, 1.0, 1.7 if not autoplay else 0.05)
	await wait(1.4 if not autoplay else 0.1)
	Sfx.play(&"splash", 0.0)
	await wait(0.5)
	ino.queue_free()
	rider.stance = &"sit"
	Sfx.music(&"")
	await speak("mistrust")
	await _shattered()


## Poseidon's last wave: "he scattered the long timbers" (5.370).
func _shattered() -> void:
	var at := ship.global_position
	var from := Vector3(0.6, 0.0, -1.0).normalized()
	var sea := sea_world.sea
	rain.amount = 1.0
	if not autoplay:
		sea.raise_surge(Vector2(-from.x, -from.z), at, _num("last_wave", 7.0), 8.0)
	speak_over("shatter", [
		pic(at + Vector3(-4.6, 1.5, 6.4), at + Vector3(2.0, 3.8, -6.0), at + Vector3(-4.0, 1.4, 5.6), at + Vector3(2.0, 4.4, -6.0), 8.2, 56.0, {"follow": ship, "carry": ship}),
		pic(at + Vector3(-9.0, 5.0, 10.0), at, at + Vector3(-8.0, 6.0, 9.0), at, 6.0, 50.0)])
	if not autoplay:
		await until(func() -> bool: return sea.surge_due(ship.global_position) < 1.4 or _skipping, 0.04)
		Sfx.play(&"great_wave", 5.0)
		rain.strike(0.1)
		await until(func() -> bool: return sea.surge_due(ship.global_position) < 0.1 or _skipping, 0.04)
	Sfx.play(&"timber", 5.0)
	hud.set_fade(1.0)
	rider.visible = false
	raft().break_up()
	at = ship.global_position
	swimmer.enter(player, "odysseus_spent", at + Vector3(1.5, 0.0, 8.0), 0.0)
	await wait(0.5)
	hud.fade(0.0, 0.7 if not autoplay else 0.05)
	if not autoplay:
		await wait(3.0)
		await until(func() -> bool: return Sfx.voice_left() <= 0.0 or _skipping)
	scene_end()
	sea.surge = 0.0
	mark("timber")
	if not swimmer.swimming():
		_set_storm()
		raft().break_up()
		swimmer.enter(player, "odysseus_spent", ship.global_position + Vector3(1.5, 0.0, 8.0), 0.0)
	swimmer.controlled = true
	# The nearest of the trunks.
	var log := raft().wreck[0]
	for one in raft().wreck.slice(0, Raft.TRUNKS):
		if one.global_position.distance_to(swimmer.global_position) < log.global_position.distance_to(swimmer.global_position):
			log = one
	objective("timber", log)
	await _swim_to(log, 3.0)
	var on := add_interactable(log.global_position, text("straddle"), 0.0, 5.0, 0.0)
	on.reparent(log)
	on.position = Vector3.ZERO
	on.aim_cone = 1.5
	objective("timber", on)
	await used(on)
	on.queue_free()
	# Astride of it, "as one rides a horse".
	swimmer.controlled = false
	hud.set_objective("")
	var side := 1.0 if log.to_local(swimmer.global_position).x > 0.0 else -1.0
	swimmer.hold_to(log, Vector3(0.5 * side, -0.62, 0.75), 0.0, &"straddle")
	Sfx.play(&"effort")
	await _heave(swimmer.held_at, Vector3(0.0, 0.19, 0.6), 1.1)
	var man := swimmer.figure
	var tie := add_interactable(swimmer.global_position, text("gird"), 0.0, 5.0, 0.0)
	tie.reparent(swimmer.seat)
	tie.position = Vector3(0.0, 1.2, -1.2)
	tie.aim_cone = 3.0
	objective("ino")
	hud.set_objective(text("gird"), null)
	await used(tie)
	tie.queue_free()
	hud.set_objective("")
	scene_begin()
	_veil.visible = true
	film([portrait(&"medium", man, Handwork.seconds(&"gird"), 1.0)])
	await act_out(man, &"gird", null, _veil)
	_veil.queue_free()
	_wear_veil(man)
	at = swimmer.global_position
	await speak_over("mocks", [
		pic(at + Vector3(-7.0, 4.5, 8.0), at + Vector3(0.0, 0.4, 0.0), at + Vector3(-14.0, 11.0, 14.0), at + Vector3(0.0, 0.0, 0.0), 8.0, 44.0, {"follow": swimmer, "carry": swimmer})])
	await hud.fade(1.0, 1.6 if not autoplay else 0.05)
	scene_end()


## The veil bound under his arms, with its knot and two ends on his breast.
func _wear_veil(man: Humanoid) -> void:
	if _girded:
		return
	_girded = true
	man.bind_veil(true)


# --- Scheria -------------------------------------------------------------------------

func _swim_ashore() -> void:
	raft().visible = false
	raft().moored = true
	for one in raft().wreck:
		if is_instance_valid(one):
			one.visible = false
	sea_world.sea.hull = null
	sea_world.sea.surge = 0.0
	# "And there was a windless calm": he can be heard over it.
	sea_world.sea.swell = _num("calm_swell", 0.35)
	rain.stormy = false
	rain.amount = 0.0
	set_hour("dawn")
	Sfx.ambience(&"sea")
	Sfx.music(&"sea")
	swimmer.release()
	var there := OFF_CLIFFS + Vector3(-46.0, 0.0, 0.0)
	if swimmer.swimming():
		swimmer.place(there, yaw_to(there, Vector3(SCHERIA.x, 0.0, ROCK_Z)))
	else:
		swimmer.enter(player, "odysseus_spent", there, yaw_to(there, Vector3(SCHERIA.x, 0.0, ROCK_Z)))
	_wear_veil(swimmer.figure)
	player.rotation.y = 0.0
	player.look_toward(Vector3(SCHERIA.x, 14.0, ROCK_Z))
	player.heal(100.0)
	var face := _face_of(sea_world.islands[-1], ROCK_Z, 1.0)
	scene_begin()
	var at := swimmer.global_position
	hud.fade(0.0, 1.8 if not autoplay else 0.05)
	# He swims for it all the while he is told of, small under the cliffs.
	var ahead := swimmer.forward()
	swimmer.autopilot_to = at + ahead * 40.0
	var beside := ahead.cross(Vector3.UP)
	await speak_over("athena", [
		pic(at - ahead * 9.0 + beside * 2.6 + Vector3.UP * 2.0, at + ahead * 14.0 + Vector3.UP * 0.6, at - ahead * 6.5 + beside * 1.8 + Vector3.UP * 1.5, at + ahead * 14.0 + Vector3.UP * 0.9, 8.0, 46.0, {"follow": swimmer, "carry": swimmer}),
		pic(at + ahead * 3.4 + beside * 1.5 + Vector3.UP * 0.95, at + Vector3.UP * 0.3, at + ahead * 2.6 + beside * 1.1 + Vector3.UP * 0.8, at + Vector3.UP * 0.32, 6.0, 40.0, {"follow": swimmer, "carry": swimmer, "lit": swimmer.figure})])
	swimmer.autopilot_to = null
	# (Going up and down on the swell with him, or it lifts him out of the picture.)
	at = swimmer.global_position
	ahead = swimmer.forward()
	beside = ahead.cross(Vector3.UP)
	await speak_over("land", [
		pic(at + ahead * 2.3 + beside * 0.8 + Vector3.UP * 0.75, at + Vector3.UP * 0.3, at + ahead * 1.75 + beside * 0.6 + Vector3.UP * 0.62, at + Vector3.UP * 0.32, 5.0, 36.0, {"follow": swimmer, "carry": swimmer, "tight": true, "lit": swimmer.figure})])
	scene_end()
	set_hour("day")
	sea_world.sea.swell = 0.9
	swimmer.controlled = true
	_state = &"cliffs"
	objective("shore", face + Vector3(-9.0, 1.0, 0.0))
	await _swim_to(_mark_at(face + Vector3(-9.0, 0.0, 0.0)), 26.0)
	speak("cliffs")
	hud.toast(text("hint_cliff"), 7.0)
	await _swim_to(_mark_at(face + Vector3(-9.0, 0.0, 0.0)), 9.0)
	await _cling(face)
	# Out again, and along the shore, looking for a place where it slopes.
	# First round the shoulder of rock that hides it.
	objective("along", ROUND + Vector3(0.0, 1.5, 0.0))
	await _swim_to(_mark_at(ROUND), 9.0)
	var gap := Vector3(MOUTH.x - 17.0, 0.0, MOUTH.y)
	objective("along", gap + Vector3(0.0, 1.5, 0.0))
	await _swim_to(_mark_at(gap), 13.0)
	await _the_river()
	_state = &""


func _mark_at(p: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.global_position = p
	return n


## Waits until he has swum within [param radius] metres of [param to];
## self-playing, he is put there.
func _swim_to(to: Node3D, radius: float) -> void:
	_trace("swim to %s within %.0f m" % [str(to.global_position.round()), radius])
	if autoplay:
		await wait(0.1)
		swimmer.place(to.global_position + Vector3(0.0, 0.0, 1.5), 0.0)
		await wait(0.1)
		return
	await until(func() -> bool:
		var d := swimmer.global_position - to.global_position
		return Vector2(d.x, d.z).length() <= radius)


## The surf has thrown him on rock.
func _on_the_rocks(strength: float) -> void:
	if ended or autoplay or _state != &"cliffs":
		return
	feat_fail("rocks")
	Sfx.play(&"great_wave", -6.0)
	Sfx.play(&"grunt", 0.0)
	lens.splash(0.8)
	var hurt := _num("surf_hurt", 14.0) * strength
	if player.health - hurt <= 0.0 and not Game.args.has("god") and not player.invulnerable:
		fail(text("cliff_title"), text("cliff_text"), "text_cliff_text")
		return
	_hurt(hurt)


## A great wave takes him in on the rock, and he holds on while it goes back
## (5.424-435): Use on each breath of it.
func _cling(face: Vector3) -> void:
	swimmer.controlled = false
	hud.set_objective("")
	var crag := Node3D.new()
	add_child(crag)
	crag.global_position = Vector3(face.x - 0.55, 0.0, face.z)
	var man := swimmer.figure
	if not autoplay:
		scene_begin()
		var at := swimmer.global_position
		film([pic(crag.global_position + Vector3(-7.0, 2.4, 7.0), at + Vector3(0, 0.5, 0), crag.global_position + Vector3(-5.6, 2.0, 5.4), crag.global_position + Vector3(0, 0.9, 0), 3.2, 50.0)])
		sea_world.sea.raise_surge(Vector2(1.0, 0.0), crag.global_position, 2.6, 2.4)
		Sfx.play(&"great_wave", 0.0)
		var fling := create_tween()
		fling.tween_method(func(k: float) -> void: swimmer.current = Vector3(7.0 * k, 0.0, (face.z - swimmer.global_position.z) * 0.8), 0.0, 1.0, 2.0)
		await until(func() -> bool: return swimmer.global_position.x > crag.global_position.x - 1.2 or sea_world.sea.surge_due(crag.global_position) < 0.0, 0.03)
		fling.kill()
		swimmer.current = Vector3.ZERO
		Sfx.play(&"grunt", 2.0)
		scene_end()
	var rock_y := maxf(sea_world.ground_height(face.x + 0.3, face.z), 0.9)
	swimmer.hold_to(crag, Vector3(0.0, 0.28, 0.0), -PI * 0.5, &"hang")
	var hold: Array[Node3D] = []
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new()
		crag.add_child(n)
		n.position = Vector3(0.62 + 0.1 * s, clampf(rock_y + 0.55, 1.2, 1.75) + 0.12 * s, s * 0.26)
		hold.append(n)
	man.reach_l = hold[0]
	man.reach_r = hold[1]
	man.mood = &"pain"
	player.look_toward(face + Vector3(4.0, 1.0, 0.0))
	var beats := int(_num("cling_beats", 4))
	var pull := func(_n: int) -> void:
		Sfx.play(&"splash", -2.0)
		lens.splash(0.35)
		var drag := create_tween()
		drag.tween_property(man, "drive", 1.0, 0.35)
		drag.tween_property(man, "drive", 0.25, 0.9)
	await rhythm(str((data["objectives"] as Dictionary)["rock"]), beats, null, 1.0, 0.85, pull)
	scene_begin()
	man.drive = 1.0
	var hang := crag.global_position
	await speak_over("octopus", [
		pic(hang + Vector3(-2.6, 1.2, 2.3), hang + Vector3(0.1, 1.0, 0.0), hang + Vector3(-2.1, 1.2, 1.8), hang + Vector3(0.1, 1.1, 0.0), 6.0, 40.0),
		pic(hang + Vector3(-0.9, 1.9, -1.0), hang + Vector3(0.5, 1.45, 0.1), hang + Vector3(-0.8, 1.85, -0.9), hang + Vector3(0.5, 1.45, 0.1), 5.0, 32.0)])
	man.reach_l = null
	man.reach_r = null
	man.mood = &"neutral"
	Sfx.play(&"splash", 2.0)
	swimmer.release()
	swimmer.place(hang + Vector3(-13.0, 0.0, 3.0), yaw_to(hang, Vector3(MOUTH.x - 17.0, 0.0, MOUTH.y)))
	player.look_toward(Vector3(MOUTH.x - 17.0, 1.5, MOUTH.y))
	crag.queue_free()
	scene_end()
	swimmer.controlled = true


## He knows the river by its water, and prays to it in his heart (5.444).
func _the_river() -> void:
	var stand := Vector3(MOUTH.x - 5.0, 0.0, MOUTH.y + 0.4)
	swimmer.current = Vector3(-0.5, 0.0, 0.0)
	var pray := add_interactable(stand + Vector3(0.0, 0.4, 0.0), text("pray"), 0.0, 16.0, 0.0)
	pray.aim_cone = 1.2
	objective("river", pray)
	await used(pray)
	pray.queue_free()
	hud.set_objective("")
	swimmer.controlled = false
	swimmer.current = Vector3.ZERO
	scene_begin()
	var post := Node3D.new()
	add_child(post)
	# He has found the bottom with his feet, and stands to his ribs in it.
	post.global_position = stand
	swimmer.hold_to(post, Vector3(0.0, -1.12, 0.0), -PI * 0.5, &"pray")
	await speak("river")
	var man := swimmer.figure
	Sfx.play(&"wade", -4.0)
	await speak_over("stilled", [
		pic(stand + Vector3(-5.0, 1.8, 5.0), stand + Vector3(10.0, 1.0, 0.0), stand + Vector3(-3.5, 1.7, 4.0), stand + Vector3(12.0, 1.2, 0.0), 5.0, 46.0),
		portrait(&"medium", man, 3.0, 1.0)])
	await hud.fade(1.0, 0.9 if not autoplay else 0.05)
	swimmer.leave()
	post.queue_free()
	player.reparent(self, false)
	player.riding = false
	player.move_enabled = true
	scene_end()


## His lips to the earth, the veil back to the sea, and a bed of leaves.
func _ashore() -> void:
	if player.riding:
		swimmer.leave()
		player.reparent(self, false)
		player.riding = false
		player.move_enabled = true
	raft().visible = false
	raft().moored = true
	sea_world.sea.hull = null
	sea_world.sea.swell = 0.8
	set_hour("evening")
	rain.amount = 0.0
	rain.stormy = false
	Sfx.ambience(&"day")
	Sfx.music(&"odyssey")
	double.dress("odysseus_spent")
	double.figure.bind_veil(true)
	double.stance = &"idle"
	var land := _g(BANK.x - 2.0, BANK.y - 5.0)
	place_player(land, yaw_to(land, _g(OLIVES.x, OLIVES.y)))
	hud.fade(0.0, 1.4 if not autoplay else 0.05)
	speak("earth")
	var ahead := land + Vector3(1.4, 0.0, 0.5)
	var kiss := add_interactable(_g(ahead.x, ahead.z, 0.1), text("kiss"), 0.0, 3.0, 0.0, &"kiss_earth")
	kiss.aim_cone = 1.3
	objective("up", kiss)
	await used(kiss)
	kiss.queue_free()
	hud.set_objective("")
	await until(func() -> bool: return player.deed == &"" or autoplay)
	# With his back to the water: "and do you turn your eyes away" (5.350).
	var bank := _g(BANK.x + 6.0, BANK.y - 6.6)
	var cast := add_interactable(bank + Vector3(0.0, 1.1, 0.0), text("return_veil"), 0.0, 3.0, 0.0, &"cast_back")
	cast.aim_cone = 3.2
	cast.begun.connect(func(_p: Node3D) -> void: player.eyes_go(_g(OLIVES.x, OLIVES.y, 1.5)))
	objective("veil", cast)
	await used(cast)
	cast.queue_free()
	hud.set_objective("")
	double.figure.bind_veil(false)
	_veil_flies(player.global_position + Vector3(0.0, 1.5, 0.0) + player.global_basis.z * 0.5)
	await wait(1.2)
	scene_begin()
	var eddy := Vector3(BANK.x + 2.0, 0.9, MOUTH.y - 1.0)
	await speak_over("veil_back", [
		pic(eddy + Vector3(5.0, 3.2, 8.0), eddy + Vector3(-3.0, -0.4, 0.0), eddy + Vector3(1.0, 3.0, 8.0), eddy + Vector3(-13.0, -0.6, 0.0), 8.0, 42.0)])
	scene_end()
	# Under the olives.
	mark("bed")
	var bed := _g(OLIVES.x, OLIVES.y, 0.02)
	_lay_leaves(bed, 0.35)
	objective("olives", bed + Vector3(0.0, 0.6, 0.0))
	await reach(bed, 3.4)
	for i in 3:
		var sweep := add_interactable(bed + Vector3(0.0, 0.1, 0.0), text("leaves"), 0.0, 3.6, 0.0, &"gather")
		sweep.aim_cone = 0.9
		hud.set_objective(text("leaves"), sweep, "%d of 3" % i)
		await used(sweep)
		sweep.queue_free()
		_lay_leaves(bed, 0.55 + 0.25 * i)
		await until(func() -> bool: return player.deed == &"" or autoplay)
	hud.set_objective("")
	await hud.fade(1.0, 1.0 if not autoplay else 0.05)
	set_hour("starlight")
	scene_begin()
	_abed(bed)
	double.stand()
	hud.fade(0.0, 1.4 if not autoplay else 0.05)
	Sfx.music(&"lyre")
	await speak_over("leaves", [
		pic(bed + Vector3(-3.4, 1.5, -1.6), bed + Vector3(0.0, 0.3, 0.0), bed + Vector3(-2.5, 1.2, -1.2), bed + Vector3(0.0, 0.25, 0.0), 8.0, 36.0),
		pic(bed + Vector3(-2.2, 1.6, -0.8), bed + Vector3(0.0, 0.3, 0.0), bed + Vector3(-7.0, 4.0, -4.0), bed + Vector3(0.0, 1.2, 0.0), 8.0, 42.0)])
	await hud.fade(1.0, 1.8 if not autoplay else 0.05)
	scene_end()


## Asleep in the middle of the leaves at [param bed], on his side, heaped over
## up to the shoulders.
func _abed(bed: Vector3) -> void:
	double.stance = &"curled"
	place_player(bed + Vector3(-0.06, 0.02, 0.16), -0.46)
	_lay_leaves(bed + Vector3(0.13, 0.04, -0.16), 1.02)
	_heap.scale.y = 1.35


func _lay_leaves(at: Vector3, size: float) -> void:
	if _heap == null:
		_heap = MeshInstance3D.new()
		_heap.mesh = Tools.mesh(&"heap")
		add_child(_heap)
	_heap.global_position = at
	_heap.scale = Vector3(1.0, 0.8, 1.0) * size


## It falls in the stream, and the stream takes it down to the sea.
func _veil_flies(from: Vector3) -> void:
	var cloth := MeshInstance3D.new()
	cloth.mesh = Tools.mesh(&"veil_flying")
	add_child(cloth)
	cloth.global_position = from
	var on := Vector3(from.x + 0.5, 0.0, MOUTH.y - 0.6)
	on.y = _river_level(on.x) + 0.03
	var fly := create_tween()
	fly.tween_method(func(k: float) -> void:
		cloth.global_position = from.lerp(on, k) + Vector3.UP * 1.3 * sin(PI * k)
		cloth.rotation = Vector3(0.5 * sin(k * 5.0), k * 1.7, 0.4 * sin(k * 7.0) * (1.0 - k)), 0.0, 1.0, 1.5)
	fly.tween_callback(func() -> void: Sfx.play_at(&"wade", on, -10.0))
	fly.tween_method(func(k: float) -> void:
		var x := lerpf(on.x, MOUTH.x - 26.0, k)
		var y := maxf(_river_level(x), sea_world.sea.height(x, on.z)) + 0.04
		cloth.global_position = Vector3(x, y, on.z + sin(k * 9.0) * 0.8)
		cloth.rotation = Vector3(0.05 * sin(k * 30.0), 1.7 + k * 2.4, 0.05 * cos(k * 26.0)), 0.0, 1.0, 17.0)
	fly.tween_callback(cloth.queue_free)


func _river_level(x: float) -> float:
	var line := course()
	for i in line.size() - 1:
		if x <= line[i].x and x >= line[i + 1].x:
			return lerpf(line[i].y, line[i + 1].y, (line[i].x - x) / (line[i].x - line[i + 1].x))
	return line[0].y if x > line[0].x else 0.0


# --- Nausicaa ------------------------------------------------------------------------

## The king's daughter and her maids, the washing spread on the stones to dry,
## and the ball.
func _people_of_the_shore() -> void:
	var ring := [Vector2(-3.2, 0.4), Vector2(-0.6, 3.0), Vector2(2.9, 1.6), Vector2(2.2, -2.1)]
	for i in ring.size():
		var p: Vector2 = PLAY + ring[i]
		var at := _g(p.x, p.y)
		maids.append(_figure("nausicaa_maid", at, yaw_to(at, _g(PLAY.x, PLAY.y)), null, i))
	var hers := _g(PLAY.x - 1.6, PLAY.y - 2.4)
	nausicaa = _figure("nausicaa", hers, yaw_to(hers, _g(PLAY.x, PLAY.y)))
	var cloths := MeshInstance3D.new()
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var dyes := [Color(0.86, 0.82, 0.72), Color(0.52, 0.16, 0.13), Color(0.84, 0.70, 0.36), Color(0.26, 0.34, 0.50), Color(0.88, 0.86, 0.80)]
	for i in 7:
		var p := Vector2(PLAY.x - 9.0 + i * 1.75, PLAY.y - 3.7 + 0.35 * sin(i * 2.3))
		var at := _g(p.x, p.y, 0.05)
		var tilt := atan2(sea_world.ground_height(p.x, p.y + 0.6) - sea_world.ground_height(p.x, p.y - 0.6), 1.2)
		Draped.table_cloth(gb, &"wool_2s", Transform3D(Basis(Vector3.UP, 0.2 * sin(i * 3.1)) * Basis(Vector3.RIGHT, -tilt), at), Vector2(1.25, 1.7), 0.05, dyes[i % dyes.size()], i * 1.7)
	cloths.mesh = gb.build_mesh(Mats.all())
	add_child(cloths)
	_ball = MeshInstance3D.new()
	var globe := SphereMesh.new()
	globe.radius = 0.11
	globe.height = 0.22
	var hide := StandardMaterial3D.new()
	hide.albedo_color = Color(0.46, 0.09, 0.14)
	hide.roughness = 0.7
	globe.material = hide
	_ball.mesh = globe
	add_child(_ball)
	_ball.global_position = hers + Vector3(0.0, 1.2, 0.0)


## One throw of the ball: the one who throws lets her arm go after it, and the
## one it is thrown to holds out her hands.
func _throw_ball(from: Humanoid, to: Vector3, high: float, seconds: float, catcher: Humanoid = null) -> void:
	from.perform(&"offer")
	from.deed_t = Handwork.contact(&"offer") * 0.55
	if catcher != null:
		catcher.perform(&"take")
	var start := from.global_position + Vector3(0.0, 1.35, 0.0)
	var fly := create_tween()
	fly.tween_method(func(k: float) -> void:
		_ball.global_position = start.lerp(to, k) + Vector3.UP * high * 4.0 * k * (1.0 - k)
		_ball.rotation.x = k * 9.0, 0.0, 1.0, seconds)


func _the_girl() -> void:
	double.dress("odysseus_spent")
	var bed := _g(OLIVES.x, OLIVES.y, 0.02)
	_abed(bed)
	set_hour("day")
	Sfx.ambience(&"day")
	Sfx.music(&"lyre")
	_people_of_the_shore()
	scene_begin()
	var mid := _g(PLAY.x, PLAY.y)
	hud.fade(0.0, 1.6 if not autoplay else 0.05)
	if not autoplay:
		film([pic(mid + Vector3(9.5, 2.2, 7.5), mid + Vector3(0.0, 1.0, 0.0), mid + Vector3(8.0, 2.0, 6.0), mid + Vector3(0.0, 1.1, 0.0), 5.0, 40.0)])
		for pass_on: Array in [[nausicaa, maids[1]], [maids[1], maids[3]], [maids[3], maids[0]], [maids[0], nausicaa]]:
			_throw_ball(pass_on[0], (pass_on[1] as Humanoid).global_position + Vector3(0.0, 1.2, 0.0), 0.8, 0.95, pass_on[1])
			await wait(1.25)
	var pool := Vector3(PLAY.x + 0.5, _river_level(PLAY.x) + 0.05, -871.0)
	speak_over("ball", [
		pic(mid + Vector3(5.5, 1.7, 3.0), mid + Vector3(-1.4, 1.1, -2.0), mid + Vector3(5.0, 1.7, 2.6), mid + Vector3(-0.5, 0.8, -5.0), 4.0, 40.0),
		pic(pool + Vector3(3.6, 1.1, 1.6), pool, pool + Vector3(3.2, 1.0, 1.4), pool, 3.0, 38.0),
		pic(bed + Vector3(-2.4, 0.9, -1.2), bed + Vector3(0.2, 0.3, 0.2), bed + Vector3(-1.9, 0.8, -0.9), bed + Vector3(0.2, 0.4, 0.2), 5.0, 34.0)])
	await wait(1.0)
	_throw_ball(nausicaa, pool, 1.6, 1.5)
	await wait(1.5)
	Sfx.play_at(&"splash", pool, -4.0)
	_burst(pool, 26, 0.8, _drop(), Vector3.UP, 40.0, 3.4, 9.8)
	for m in maids:
		m.mood = &"surprised"
		m.look_point = pool
	await wait(0.6)
	Sfx.play_at(&"shade_cry", mid, -12.0)
	if not autoplay:
		await until(func() -> bool: return Sfx.voice_left() <= 0.0 or _skipping)
	# He sits up out of them, and turns to where the voices are.
	double.stance = &"sit"
	place_player(bed + Vector3(-0.06, 0.02, 0.06), 1.35)
	await speak("wakes")
	double.stance = &"idle"
	var up := _g(OLIVES.x - 2.4, OLIVES.y - 1.0)
	place_player(up, yaw_to(up, bed))
	scene_end()
	# A bough "to hide a man's nakedness", and out among them like a lion.
	_bough_at = Node3D.new()
	add_child(_bough_at)
	_bough_at.global_position = bed + Vector3(-0.85, 1.75, -0.55)
	var off := add_interactable(_bough_at.global_position, text("bough"), 0.0, 3.2, 0.0, &"break_bough", _bough_at)
	off.aim_cone = 0.7
	objective("voices", off)
	hud.set_objective(text("bough"), off)
	await used(off)
	off.queue_free()
	await until(func() -> bool: return player.deed == &"" or autoplay)
	objective("voices", mid + Vector3(0.0, 1.0, 0.0))
	await reach(mid, 8.0)
	await _face_to_face(mid)


static func _drop() -> Mesh:
	var d := SphereMesh.new()
	d.radius = 0.02
	d.height = 0.04
	d.radial_segments = 5
	d.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.93, 0.95)
	m.roughness = 0.2
	d.material = m
	return d


## They run this way and that along the spits of the shore; only the daughter
## of Alcinous stands (6.138-141).
func _face_to_face(mid: Vector3) -> void:
	scene_begin()
	var hers := _g(PLAY.x - 0.6, PLAY.y - 1.0)
	var here := _g(PLAY.x + 4.6, PLAY.y + 3.2)
	nausicaa.position = hers
	nausicaa.rotation.y = yaw_to(hers, here)
	place_player(here, yaw_to(here, hers))
	double.stance = &"idle"
	double.stand()
	var bough := MeshInstance3D.new()
	bough.mesh = Tools.mesh(&"bough")
	add_child(bough)
	var him := double.figure
	him.perform(&"break_bough", null, bough)
	him.deed_t = Handwork.seconds(&"break_bough") - 0.04
	him.deed_waits = true
	film([pic(here + Vector3(1.8, 1.9, 2.0), mid + Vector3(-1.0, 1.1, -1.0), here + Vector3(1.5, 1.8, 1.7), mid + Vector3(-1.4, 1.1, -1.4), 3.4, 46.0)])
	var ways := [Vector2(-22.0, 9.0), Vector2(-14.0, 20.0), Vector2(20.0, 21.0), Vector2(-26.0, 2.0)]
	for i in maids.size():
		_run_off(maids[i], _g(maids[i].position.x + (ways[i] as Vector2).x, maids[i].position.z + (ways[i] as Vector2).y), 0.12 * i)
	Sfx.play_at(&"shade_cry", mid, -10.0)
	await wait(3.0)
	await speak("stay")
	him.mood = &"pleading"
	await speak("plea")
	await speak("strangers")
	await wait(0.8)
	scene_end()


## She runs from where she stands to [param to], and stops there and looks back.
func _run_off(who: Humanoid, to: Vector3, after: float) -> void:
	who.end_deed()
	who.mood = &"afraid"
	if autoplay:
		who.position = to
		return
	await wait(after)
	var from := who.position
	var far := from.distance_to(to)
	who.rotation.y = yaw_to(from, to)
	who.speed = 3.6
	var run := create_tween()
	run.tween_method(func(k: float) -> void:
		var p := from.lerp(to, k)
		who.position = Vector3(p.x, sea_world.ground_height(p.x, p.z) + 0.03, p.z), 0.0, 1.0, far / 3.6)
	run.tween_callback(func() -> void:
		who.speed = 0.0
		who.rotation.y = yaw_to(to, _g(PLAY.x, PLAY.y)))


# --- every step ----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if ended or ship == null:
		return
	if _bear != null and _bear.visible:
		var eye := get_viewport().get_camera_3d()
		if eye != null:
			_bear.global_position = eye.global_position
	if _state == &"bear":
		_keep_the_bear(delta)
	elif _state == &"waves" and _wave_mark != null:
		_wave_mark.global_position = ship.global_position + _wave_from * 60.0 + Vector3(0.0, 4.0, 0.0)


## The wind works at her head, now to one side and now to the other, and he
## has to hold her against it.
func _keep_the_bear(delta: float) -> void:
	var t := sea_world.sea.time
	ship.veer = _num("bear_wind", 0.085) * (sin(t * 0.31) + 0.6 * sin(t * 0.83 + 1.0))
	var off := off_course(ship.forward())
	var right := off < _num("bear_off", 0.42)
	if right:
		_kept += delta
		_lost_for = 0.0
	else:
		_lost_for += delta
		if _kept > 4.0 and _lost_for > 1.5:
			feat_fail("bear")
			if not _told_lost:
				_told_lost = true
				speak("bear_lost")
	hud.set_meter("THE BEAR ON THE LEFT" if right else "FIND THE BEAR", clampf(_kept / _num("bear_seconds", 26.0), 0.0, 1.0), Ui.GOLD, false)
