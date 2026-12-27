class_name Camp
extends RefCounted
## The Achaeans' camp by their ships: huts of logs under reed thatch, "like the
## one the Myrmidons built their king" (Iliad 24.448-451), and the wall about
## it, an earth bank with a palisade and towers of timber (7.436-441), broken
## through where Apollo kicked it down like a child's sand (15.360-366).
##
## [codeblock]
## Props._multimesh(world, Camp.hut(), places, "Huts")
## Camp.rampart(world, 34.0, -120.0, 120.0, Vector2(-9.0, 9.0), ground_y)
## [/codeblock]

const PINE := Color(0.47, 0.35, 0.23, 0.0)
const REEDS := Color(0.60, 0.51, 0.32, 0.0)
const WICKER := Color(0.36, 0.27, 0.17, 0.0)
const EARTH := Color(0.40, 0.37, 0.31)
## The hut: half its width, half its length, its eaves and its ridge (m).
const HALF := Vector2(2.35, 3.3)
const EAVES := 2.05
const RIDGE := 3.95
## The wall: how high the bank is, how wide at its foot and at its top (m),
## and how high the stakes stand on it.
const BANK := 1.7
const FOOT := 7.0
const TOP := 2.2
const STAKE := 2.5
## A tower stands every so many metres along it.
const TOWERS := 34.0

static var _made: Dictionary = {}


## Forgets what was made (tests, and a change of the graphics settings).
static func reset() -> void:
	_made.clear()


## A hut: log walls crossed at the corners, a door toward +Z hung with a hide,
## and a roof of reeds in thick courses down to low eaves.
static func hut() -> ArrayMesh:
	var key := "hut%s" % Game.lite
	if _made.has(key):
		return _made[key]
	var w := Shipwright.new()
	var r := 0.12
	var over := 0.3
	var y := r * 0.7
	var course := 0
	while y < EAVES + 0.1:
		var shade := PINE.darkened(0.2 * fposmod(course * 0.618, 1.0))
		shade.a = 0.0
		var fat := PackedFloat32Array([r * 1.04, r * 0.94]) if course % 2 == 0 else PackedFloat32Array([r * 0.94, r * 1.04])
		for side: float in [-1.0, 1.0]:
			w.rod(PackedVector3Array([Vector3(side * HALF.x, y, -HALF.y - over), Vector3(side * HALF.x, y, HALF.y + over)]), fat, 8, shade)
			if y < 1.85:
				w.rod(PackedVector3Array([Vector3(side * (HALF.x + over), y + r, HALF.y), Vector3(side * 0.62, y + r, HALF.y)]), fat, 8, shade)
		w.rod(PackedVector3Array([Vector3(-HALF.x - over, y + r, -HALF.y), Vector3(HALF.x + over, y + r, -HALF.y)]), fat, 8, shade)
		if y >= 1.85:
			w.rod(PackedVector3Array([Vector3(-HALF.x - over, y + r, HALF.y), Vector3(HALF.x + over, y + r, HALF.y)]), fat, 8, shade)
		y += r * 1.84
		course += 1
	# The gables, of upright boards; posts and lintel of the door.
	for z: float in [-HALF.y, HALF.y]:
		for i in 13:
			var x := lerpf(-HALF.x + 0.18, HALF.x - 0.18, i / 12.0)
			var h := (RIDGE - EAVES - 0.05) * (1.0 - absf(x) / HALF.x)
			if h > 0.12:
				w.board(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, EAVES + 0.12 + h * 0.5, z)), Vector3(0.35, 0.05, h), PINE.darkened(0.15 + 0.12 * (i % 3)))
	for side: float in [-1.0, 1.0]:
		w.rod(PackedVector3Array([Vector3(side * 0.62, 0.0, HALF.y + 0.06), Vector3(side * 0.62, 1.95, HALF.y + 0.06)]), PackedFloat32Array([0.1, 0.09]), 8, PINE.darkened(0.3))
	w.rod(PackedVector3Array([Vector3(-0.85, 1.98, HALF.y + 0.08), Vector3(0.85, 1.98, HALF.y + 0.08)]), PackedFloat32Array([0.1, 0.1]), 8, PINE.darkened(0.3))
	# An ox-hide in the doorway, and the dark behind its edge.
	w.grid(8, 8, func(u: float, v: float) -> Vector3:
			return Vector3(lerpf(-0.6, 0.44, u) + 0.04 * sin(v * 5.0), lerpf(1.94, 0.12 + 0.07 * sin(u * 9.0), v), HALF.y - 0.02 + 0.045 * sin(u * 11.0 + v * 1.5) * v),
		func(u: float, v: float) -> Vector2: return Vector2(v * 2.0, u * 4.0), func(_u: float, _v: float) -> Color: return Color(0.30, 0.18, 0.11, 0.0),
		Shipwright.Stuff.LEATHER, func(_u: float, _v: float) -> float: return 0.3, true)
	w.grid(1, 1, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-0.62, 0.62, u), lerpf(1.98, 0.0, v), HALF.y - 0.1), func(u: float, v: float) -> Vector2: return Vector2(u, v),
		func(_u: float, _v: float) -> Color: return Color(0.10, 0.08, 0.06, 0.0), Shipwright.Stuff.PAINT, func(_u: float, _v: float) -> float: return 1.0, true)
	_thatch(w)
	_made[key] = w.mesh()
	return _made[key]


## The reeds: each course a thick, ragged lap over the one below, a roll of
## them along the ridge, and poles laid over it to hold it down.
static func _thatch(w: Shipwright) -> void:
	var out := HALF.x + 0.62
	var deep := HALF.y + 0.55
	var courses := 6
	for side: float in [-1.0, 1.0]:
		for i in courses:
			var salt := i * 3.7 + side
			var low := float(i) / courses
			var high := minf(low + 1.55 / courses, 1.0)
			var shade := REEDS.darkened(0.16 * fposmod(i * 0.618 + (0.4 if side > 0.0 else 0.0), 1.0))
			shade.a = 0.0
			w.grid(6, 26, func(u: float, v: float) -> Vector3:
					# From up under the course above, over, and round the cut ends.
					var k := lerpf(high, low, minf(u * 1.25, 1.0))
					var ragged := (Island._noise(Vector2(v * 14.0, salt), 3.0) - 0.5) * 0.22 * smoothstep(0.55, 1.0, u)
					var x := lerpf(out, 0.0, k) + ragged
					var ridge := lerpf(EAVES - 0.24, RIDGE, k)
					# (Thin where the next is laid over it, so that they never meet.)
					var thick := 0.23 * smoothstep(0.1, 0.8, u)
					if u > 0.8:
						thick = lerpf(0.23, 0.0, (u - 0.8) / 0.2)
					var sag := 0.05 * sin(v * PI * 3.0 + salt)
					return Vector3(side * (x + thick * 0.62), ridge + thick * 0.8 + sag * 0.5 - ragged * 0.7 + 0.05 * Island._noise(Vector2(v * 9.0, salt + u * 2.0), 5.0), lerpf(-deep, deep, v)),
				func(u: float, v: float) -> Vector2: return Vector2(u * 0.9 + salt, v * deep * 2.0), func(u: float, _v: float) -> Color: return shade.darkened(0.45 * smoothstep(0.8, 1.0, u)),
				Shipwright.Stuff.REED, func(_u: float, _v: float) -> float: return 1.0, side > 0.0)
		# Their underside, and their cut ends at the gables.
		w.grid(1, 6, func(u: float, v: float) -> Vector3: return Vector3(side * lerpf(out, 0.0, u), lerpf(EAVES - 0.24, RIDGE, u), lerpf(-deep, deep, v)),
			func(u: float, v: float) -> Vector2: return Vector2(u * 3.0, v * deep * 2.0), func(_u: float, _v: float) -> Color: return REEDS.darkened(0.55),
			Shipwright.Stuff.REED, func(_u: float, _v: float) -> float: return 1.0, side > 0.0)
		for z: float in [-1.0, 1.0]:
			w.grid(10, 2, func(u: float, v: float) -> Vector3:
					var thick := v * (0.2 + 0.05 * sin(u * 37.0))
					return Vector3(side * (lerpf(out, 0.0, u) + thick * 0.62), lerpf(EAVES - 0.24, RIDGE, u) + thick * 0.8, z * deep),
				func(u: float, v: float) -> Vector2: return Vector2(v * 0.2, u * 2.6), func(_u: float, _v: float) -> Color: return REEDS.darkened(0.35),
				Shipwright.Stuff.REED, func(_u: float, _v: float) -> float: return 1.0, side * z > 0.0)
		for i in 5:
			var z := lerpf(-deep + 0.5, deep - 0.5, i / 4.0)
			w.rod(PackedVector3Array([Vector3(side * out * 0.86, lerpf(EAVES, RIDGE, 0.13) + 0.22, z), Vector3(-side * 0.22, RIDGE + 0.52, z + 0.06)]), PackedFloat32Array([0.045, 0.035]), 6, PINE.darkened(0.25))
	w.grid(10, 24, func(u: float, v: float) -> Vector3:
			var a := lerpf(-0.35, PI + 0.35, u)
			return Vector3(cos(a) * 0.38, RIDGE + 0.05 + sin(a) * 0.24 + 0.03 * sin(v * 17.0), lerpf(-deep - 0.05, deep + 0.05, v)),
		func(u: float, v: float) -> Vector2: return Vector2(u * 1.1, v * deep * 2.0), func(_u: float, _v: float) -> Color: return REEDS.darkened(0.12),
		Shipwright.Stuff.REED, func(_u: float, _v: float) -> float: return 1.0, true)


## One stake of the palisade, a trunk trimmed to a point, its foot at the
## origin (and deeper: it is driven in).
static func stake() -> ArrayMesh:
	var key := "stake%s" % Game.lite
	if not _made.has(key):
		var w := Shipwright.new()
		w.rod(PackedVector3Array([Vector3(0, -0.5, 0), Vector3(0.01, 0.9, 0.0), Vector3(-0.005, STAKE - 0.32, 0.01), Vector3(0, STAKE - 0.02, 0)]),
			PackedFloat32Array([0.135, 0.13, 0.118, 0.012]), 8, PINE)
		_made[key] = w.mesh()
	return _made[key]


## A tower of the wall: four trunks braced crosswise, boarded to the height of
## a man's breast above its floor, open on the camp's side (+Z).
static func tower() -> ArrayMesh:
	var key := "tower%s" % Game.lite
	if _made.has(key):
		return _made[key]
	var w := Shipwright.new()
	var half := 1.9
	var floor_y := 4.3
	var top := 5.5
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			w.rod(PackedVector3Array([Vector3(sx * half * 1.08, -1.6, sz * half * 1.08), Vector3(sx * half, top + 0.35, sz * half)]), PackedFloat32Array([0.19, 0.14]), 9, PINE.darkened(0.12))
	for z: float in [-1.0, 1.0]:
		for side: float in [-1.0, 1.0]:
			w.rod(PackedVector3Array([Vector3(side * half, 0.4, z * (half + 0.12)), Vector3(-side * half, floor_y - 0.3, z * (half + 0.12))]), PackedFloat32Array([0.075, 0.065]), 7, PINE.darkened(0.25))
			w.rod(PackedVector3Array([Vector3(z * (half + 0.12), 0.4, side * half), Vector3(z * (half + 0.12), floor_y - 0.3, -side * half)]), PackedFloat32Array([0.075, 0.065]), 7, PINE.darkened(0.25))
	for i in 15:
		var salt := Sculpt.noise(i * 3.3, 8.0)
		w.board(Transform3D(Basis.IDENTITY, Vector3(lerpf(-half - 0.1, half + 0.1, i / 14.0), floor_y + 0.008 * salt, 0)), Vector3(0.265, 0.06, half * 2.0 + 0.5 + 0.2 * salt), PINE.darkened(0.25 * salt))
	for i in 5:
		var y := floor_y + 0.18 + i * 0.27
		var shade := PINE.darkened(0.1 + 0.2 * Sculpt.noise(i * 2.3, 5.0))
		w.board(Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, PI * 0.5), Vector3(0, y, -half - 0.12)), Vector3(0.25, 0.05, half * 2.0 + 0.45), shade)
		for side: float in [-1.0, 1.0]:
			w.board(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(side * (half + 0.12), y, 0)), Vector3(0.25, 0.05, half * 2.0 + 0.4), shade)
	# The ladder up its open side.
	for side: float in [-1.0, 1.0]:
		w.rod(PackedVector3Array([Vector3(0.6 + side * 0.26, -1.2, half + 1.35), Vector3(0.6 + side * 0.24, floor_y + 0.8, half + 0.1)]), PackedFloat32Array([0.05, 0.045]), 6, PINE.darkened(0.2))
	for i in 15:
		var k := (i + 0.7) / 15.5
		var at := Vector3(0.6, -1.2, half + 1.35).lerp(Vector3(0.6, floor_y + 0.8, half + 0.1), k)
		w.rod(PackedVector3Array([at - Vector3(0.3, 0, 0), at + Vector3(0.3, 0, 0)]), PackedFloat32Array([0.027, 0.027]), 6, PINE.darkened(0.1))
	_made[key] = w.mesh()
	return _made[key]


## The wall about the camp along the line z = [param z] from [param from] to
## [param to] (x), its ditch on the side of -Z, broken down between
## [param gap].x and [param gap].y: the bank fallen in to be walked over, the
## stakes thrown about. [param ground](x, z) is the height of the plain. Solid,
## for a navigation mesh baked afterwards too.
static func rampart(parent: Node3D, z: float, from: float, to: float, gap: Vector2, ground: Callable) -> Node3D:
	var root := Node3D.new()
	root.name = "Rampart"
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7436
	var whole := func(x: float) -> float:
		# 1 where the wall stands, sinking to a hump in the breach.
		var inside := minf(x - gap.x, gap.y - x)
		return lerpf(1.0, 0.16, smoothstep(-2.2, 1.6, inside))
	var bend := func(x: float) -> float: return z + 1.3 * sin(x * 0.045) + 0.5 * sin(x * 0.13)
	var side_of := func(k: float) -> Vector2:
		# Across the bank: from the ditch's far lip to the camp's side.
		const LINE := [Vector2(-7.2, 0.05), Vector2(-5.6, -0.9), Vector2(-4.4, -1.0), Vector2(-3.4, 0.0), Vector2(-1.15, 1.7), Vector2(1.05, 1.72), Vector2(3.6, 0.0), Vector2(4.3, -0.25)]
		var at := k * (LINE.size() - 1)
		var i := mini(int(at), LINE.size() - 2)
		return (LINE[i] as Vector2).lerp(LINE[i + 1], at - i)
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var pieces := int(ceilf((to - from) / 32.0))
	for piece in pieces:
		var a := lerpf(from, to, float(piece) / pieces)
		var b := lerpf(from, to, float(piece + 1) / pieces)
		var bank := func(u: float, v: float) -> Vector3:
			var x := lerpf(a, b, v)
			var k: Vector2 = side_of.call(u)
			var up: float = k.y * float(whole.call(x)) if k.y > 0.0 else k.y * lerpf(0.0, 1.0, float(whole.call(x)) * 1.2 - 0.2)
			var pz: float = float(bend.call(x)) + k.x
			var rough := (Sculpt.noise(x * 0.9, pz * 0.9) - 0.5) * 0.34 * smoothstep(0.0, 0.2, u) * smoothstep(1.0, 0.85, u)
			return Vector3(x, float(ground.call(x, pz)) + up + rough + 0.02, pz)
		Sculpt.grid(gb, &"trodden", 14, int((b - a) / (1.6 if Game.lite else 0.9)), bank, func(u: float, v: float) -> Color:
				return EARTH.lightened(0.10 * Sculpt.noise(v * 31.0, u * 9.0)).darkened(0.25 if u > 0.1 and u < 0.36 else 0.0), false, Vector3((a + b) * 0.5, -500.0, z))
	var mi := MeshInstance3D.new()
	mi.mesh = gb.build_mesh(Mats.all())
	root.add_child(mi)
	# What men walk on in the breach, and what stops them elsewhere.
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	var faces := PackedVector3Array()
	var step := 1.0
	var x0 := gap.x - 3.0
	while x0 < gap.y + 3.0:
		for q in 7:
			var u0 := q / 7.0
			var u1 := (q + 1) / 7.0
			var spot := func(x: float, u: float) -> Vector3:
				var k: Vector2 = side_of.call(u)
				var pz: float = float(bend.call(x)) + k.x
				return Vector3(x, float(ground.call(x, pz)) + maxf(k.y, 0.0) * float(whole.call(x)) + 0.02, pz)
			var c := [spot.call(x0, u0), spot.call(x0 + step, u0), spot.call(x0 + step, u1), spot.call(x0, u1)]
			faces.append_array([c[0], c[1], c[2], c[0], c[2], c[3]])
		x0 += step
	var over := ConcavePolygonShape3D.new()
	over.backface_collision = true
	over.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = over
	body.add_child(cs)
	for part: Vector2 in [Vector2(from, gap.x - 0.8), Vector2(gap.y + 0.8, to)]:
		var n := maxi(int((part.y - part.x) / 9.0), 1)
		for i in n:
			var mid := lerpf(part.x, part.y, (i + 0.5) / n)
			var box := BoxShape3D.new()
			box.size = Vector3((part.y - part.x) / n + 0.2, 6.0, 4.6)
			var wall := CollisionShape3D.new()
			wall.shape = box
			wall.position = Vector3(mid, float(ground.call(mid, z)) + 1.6, float(bend.call(mid)))
			body.add_child(wall)
	_stakes(root, from, to, gap, bend, ground, rng)
	return root


## The palisade on the bank with its towers; and what is left of it in the breach.
static func _stakes(root: Node3D, from: float, to: float, gap: Vector2, bend: Callable, ground: Callable, rng: RandomNumberGenerator) -> void:
	var standing: Array[Transform3D] = []
	var towers: Array[Transform3D] = []
	var on := func(x: float, off: float, up: float) -> Vector3:
		var pz: float = float(bend.call(x)) + off
		return Vector3(x, float(ground.call(x, pz)) + up, pz)
	var x := from
	while x < to:
		var inside := minf(x - gap.x, gap.y - x)
		if inside < 0.3:
			# The nearer the breach, the more they lean and the fewer they are.
			var shaken := smoothstep(-5.0, 0.0, inside)
			if rng.randf() > shaken * 0.55:
				var lean := Basis(Vector3(1, 0, 0), rng.randf_range(-0.05, 0.05) + shaken * rng.randf_range(0.0, 0.7)) * Basis(Vector3(0, 0, 1), rng.randf_range(-0.05, 0.05) * (1.0 + 4.0 * shaken))
				var s := rng.randf_range(0.9, 1.1)
				standing.append(Transform3D(lean * Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, rng.randf_range(0.92, 1.1), s)), on.call(x, -0.5, BANK - 0.15 - 0.5 * shaken)))
		x += 0.245
	# Thrown down: some lie across the breach, some have rolled into the camp.
	for i in 26:
		var fx := rng.randf_range(gap.x - 2.5, gap.y + 2.5)
		var off := rng.randf_range(-4.5, 7.5)
		var hump := 0.35 if absf(off) < 2.4 else 0.12
		var lie := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5 + rng.randf_range(-0.12, 0.12))
		standing.append(Transform3D(lie, on.call(fx, off, hump)))
	var k := gap.x - 6.5
	while k > from:
		towers.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)), on.call(k, 0.3, BANK - 0.1)))
		k -= TOWERS
	k = gap.y + 6.5
	while k < to:
		towers.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)), on.call(k, 0.3, BANK - 0.1)))
		k += TOWERS
	Props._multimesh(root, stake(), standing, "Stakes")
	Props._multimesh(root, tower(), towers, "Towers")


## Troy as it is seen from the ships, a mile off on its hill: the ring of the
## wall with its towers, the houses stepping up behind it, and the great roofs
## at the top. Drawn from afar only; its ground is at the origin.
static func far_city() -> ArrayMesh:
	var key := "city"
	if _made.has(key):
		return _made[key]
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1184
	var ring := 40
	var stone := Color(0.52, 0.46, 0.38)
	for i in ring:
		var a := TAU * i / ring
		var b := TAU * (i + 1) / ring
		var pa := Vector3(cos(a) * 74.0, 0.0, sin(a) * 58.0)
		var pb := Vector3(cos(b) * 74.0, 0.0, sin(b) * 58.0)
		var along := pb - pa
		var face := Basis(Vector3.UP, atan2(-along.z, along.x))
		var shade := stone.darkened(0.08 * rng.randf())
		gb.frustum(&"tint", Transform3D(face, (pa + pb) * 0.5 - Vector3(0, 6.0, 0)), Vector2(along.length() + 0.8, 6.0), Vector2(along.length() + 0.4, 3.4), 15.0, shade)
		if i % 4 == 0:
			gb.frustum(&"tint", Transform3D(face, pa * 1.03 - Vector3(0, 6.0, 0)), Vector2(10.0, 10.0), Vector2(8.6, 8.6), 20.5, shade.lightened(0.05))
	for i in 150:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.86
		var up := (1.0 - r) * 24.0
		var wide := Vector3(rng.randf_range(5.0, 11.0), rng.randf_range(4.0, 7.5), rng.randf_range(5.0, 10.0))
		var wall := Color(0.46, 0.38, 0.29).lerp(Color(0.6, 0.55, 0.47), rng.randf())
		gb.box(&"tint", Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(cos(a) * r * 70.0, up + wide.y * 0.5 - 2.0, sin(a) * r * 54.0)),
			wide + Vector3(0, 6.0, 0), wall, false, 8)
	for i in 3:
		gb.box(&"tint", Transform3D(Basis.IDENTITY, Vector3(-16.0 + i * 16.0, 27.0 + i * 1.5, -4.0 + i * 5.0)), Vector3(15.0, 13.0, 19.0), Color(0.6, 0.54, 0.45), false, 8)
	_made[key] = gb.build_mesh(Mats.all())
	return _made[key]
