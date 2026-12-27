class_name Arbor
extends RefCounted
## Trees and bushes, grown rather than put together: branches reach from the
## trunk to points scattered through the crown, each by the shortest way that
## is not too long from the root, and are as thick as what they carry; sprigs
## of drawn leaves (assets/foliage/leaves.png) stand on the outer wood. Drawn
## with leaves.gdshader and bark.gdshader (photographed bark, Poly Haven).
##
## A mesh carries its own coarser drawings (levels of detail): the farther off
## or the smaller the screen, the fewer and larger the sprigs and the fewer
## the boughs, chosen by the renderer.

const LEAVES := "res://assets/foliage/leaves.png"

## Per kind: "tile" (its sprig in the picture), "trunk" (height to the crown's
## first bough, m), "radius" (of the trunk, m), "crown" (half its width, half
## its height, m), "lift" (the crown's middle over the trunk's top, m),
## "points" (ends of boughs), "sprigs" (how many) of "size" (m), "leaf" and
## "bark" (colours, in light). "gnarl" twists the trunk, "hang" bends the
## sprigs down (1 straight down), "spread" turns them from their bough,
## "flame" makes the crown a narrow flame, "weep" hangs switches (m) from it,
## "stems" is how many trunks stand on one root.
const KINDS := {
	"olive": {"tile": 0, "trunk": 1.5, "radius": 0.27, "crown": Vector2(2.35, 1.55), "lift": 1.25, "points": 80, "sprigs": 1300, "size": 0.38,
		"leaf": Color(0.105, 0.13, 0.075), "bark": Color(0.17, 0.145, 0.115), "gnarl": 1.0, "hang": 0.25, "spread": 1.0},
	"oak": {"tile": 1, "trunk": 2.9, "radius": 0.46, "crown": Vector2(4.7, 3.3), "lift": 2.5, "points": 120, "sprigs": 2600, "size": 0.56,
		"leaf": Color(0.075, 0.125, 0.034), "bark": Color(0.13, 0.105, 0.08), "gnarl": 0.45, "hang": 0.2, "spread": 1.1},
	"fig": {"tile": 2, "trunk": 0.9, "radius": 0.17, "crown": Vector2(2.2, 1.45), "lift": 1.1, "points": 60, "sprigs": 760, "size": 0.46,
		"leaf": Color(0.08, 0.14, 0.035), "bark": Color(0.2, 0.185, 0.165), "gnarl": 0.6, "hang": 0.15, "spread": 1.0, "stems": 2},
	"tamarisk": {"tile": 3, "trunk": 0.7, "radius": 0.1, "crown": Vector2(1.6, 1.5), "lift": 1.2, "points": 60, "sprigs": 1100, "size": 0.48,
		"leaf": Color(0.115, 0.155, 0.095), "bark": Color(0.14, 0.095, 0.075), "gnarl": 0.5, "hang": 0.45, "spread": 0.8, "stems": 3},
	# The dark flame of the Mediterranean cypress, and the flat-topped pine.
	"cypress": {"tile": 3, "trunk": 0.55, "radius": 0.18, "crown": Vector2(1.0, 4.3), "lift": 4.1, "points": 170, "sprigs": 3200, "size": 0.55,
		"leaf": Color(0.04, 0.072, 0.03), "bark": Color(0.16, 0.13, 0.105), "gnarl": 0.0, "hang": -0.75, "spread": 0.4, "flame": true},
	"pine": {"tile": 4, "trunk": 5.4, "radius": 0.29, "crown": Vector2(3.9, 1.15), "lift": 1.55, "points": 130, "sprigs": 2000, "size": 0.5,
		"leaf": Color(0.07, 0.115, 0.04), "bark": Color(0.2, 0.125, 0.085), "gnarl": 0.25, "hang": -0.5, "spread": 0.8},
	# The groves of Persephone (Odyssey 10.510): tall black poplars, and
	# willows.
	"poplar": {"tile": 5, "trunk": 1.9, "radius": 0.24, "crown": Vector2(1.45, 4.7), "lift": 4.4, "points": 170, "sprigs": 2600, "size": 0.42,
		"leaf": Color(0.075, 0.088, 0.066), "bark": Color(0.16, 0.155, 0.145), "gnarl": 0.1, "hang": -0.3, "spread": 0.7, "flame": true},
	"willow": {"tile": 0, "trunk": 2.4, "radius": 0.36, "crown": Vector2(2.9, 1.6), "lift": 1.4, "points": 70, "sprigs": 420, "size": 0.5,
		"leaf": Color(0.09, 0.105, 0.075), "bark": Color(0.14, 0.13, 0.115), "gnarl": 0.6, "hang": 0.8, "spread": 0.8, "weep": 3.0},
}
## The bushes of the maquis and the plain, a metre across at scale 1.
const BUSHES := {
	"lentisk": {"tile": 6, "leaf": Color(0.06, 0.098, 0.028), "sprigs": 130, "size": 0.29, "high": 0.62},
	"thorn": {"tile": 7, "leaf": Color(0.115, 0.12, 0.055), "sprigs": 100, "size": 0.38, "high": 0.6},
	"wild_olive": {"tile": 0, "leaf": Color(0.105, 0.128, 0.075), "sprigs": 120, "size": 0.3, "high": 0.72},
}
## Metres off by which each coarser drawing is (on a screen a thousand pixels
## high, about a thousandth of the distance it is first used at), and the
## share of the sprigs left in it.
const COARSER := [[0.05, 0.42], [0.13, 0.15], [0.32, 0.05]]
## A phone starts from this share of the sprigs, each so much larger.
const LITE_SHARE := 0.45

static var _leaf_material: ShaderMaterial
static var _bark_material: ShaderMaterial
static var _bush_material: ShaderMaterial
static var _made: Dictionary = {}


static func leaf_material() -> ShaderMaterial:
	if _leaf_material == null:
		_leaf_material = ShaderMaterial.new()
		_leaf_material.shader = load("res://assets/shaders/leaves.gdshader")
		_leaf_material.set_shader_parameter("leaf_tex", load(LEAVES))
	return _leaf_material


## The leaves of bushes: like the trees', and pushed aside by whoever wades
## through them (Clutter.part_grass).
static func bush_material() -> ShaderMaterial:
	if _bush_material == null:
		_bush_material = ShaderMaterial.new()
		_bush_material.shader = load("res://assets/shaders/bush.gdshader")
		_bush_material.set_shader_parameter("leaf_tex", load(LEAVES))
		var wind: Array = Data.tune("wind.over_ground", [1.9, 0.8])
		_bush_material.set_shader_parameter("wind", Vector2(wind[0], wind[1]))
		_bush_material.set_shader_parameter("give", 0.25)
	return _bush_material


static func bark_material() -> ShaderMaterial:
	if _bark_material == null:
		_bark_material = ShaderMaterial.new()
		_bark_material.shader = load("res://assets/shaders/bark.gdshader")
		if Mats.photo_wanted():
			Mats.apply_photo(_bark_material, {"photo": ["bark", 0.0]})
	return _bark_material


## A tree of [param kind] ([constant KINDS]); the same [param seed_value]
## grows the same tree. Its foot is at the origin; its last surface is its
## leaves.
static func tree(kind: String, seed_value: int) -> ArrayMesh:
	var key := "%s/%d/%s" % [kind, seed_value, Game.lite]
	if not _made.has(key):
		_made[key] = _grow(kind, seed_value)
	return _made[key]


## A bush of [param kind] ([constant BUSHES]), a metre across.
static func bush(kind: String, seed_value: int) -> ArrayMesh:
	var key := "%s/%d/%s" % [kind, seed_value, Game.lite]
	if not _made.has(key):
		_made[key] = _bush(kind, seed_value)
	return _made[key]


## Stands bushes of every kind where [param xforms] say (a metre across at
## scale 1), in turn: as [method Clutter._scatter], which this calls.
static func plant(parent: Node3D, xforms: Array[Transform3D], node_name: String, range_end: float, shadow: bool, tile: float) -> void:
	var kinds: Array = BUSHES.keys()
	for i in kinds.size():
		var some: Array[Transform3D] = []
		for j in range(i, xforms.size(), kinds.size()):
			some.append(xforms[j])
		if not some.is_empty():
			Clutter._scatter(parent, bush(kinds[i], 11 + i), some, "%s_%s" % [node_name, kinds[i]], range_end, shadow, tile)


## Forgets every tree made (tests).
static func reset() -> void:
	_made.clear()
	_leaf_material = null
	_bark_material = null
	_bush_material = null


# --- wood --------------------------------------------------------------------

class Wood:
	var at := PackedVector3Array()
	var from := PackedInt32Array()
	var run := PackedFloat32Array() # metres of wood back to the root
	var load_ := PackedInt32Array() # ends of boughs beyond it
	var thick := PackedFloat32Array()

	func add(p: Vector3, parent: int) -> int:
		at.append(p)
		from.append(parent)
		run.append(0.0 if parent < 0 else run[parent] + p.distance_to(at[parent]))
		load_.append(0)
		thick.append(0.0)
		return at.size() - 1

	func way(i: int) -> Vector3:
		var p := from[i]
		return Vector3.UP if p < 0 else (at[i] - at[p]).normalized()


## The point of the crown's outside in direction [param d] (a unit vector in a
## round crown of 1 m), from its middle: lumpy, as a tree is.
static func _reach(k: Dictionary, d: Vector3, salt: float) -> Vector3:
	var half: Vector2 = k["crown"]
	var wide := half.x
	if k.get("flame", false):
		# Widest a third of the way up, drawn out to a point.
		var v := clampf(d.y * 0.5 + 0.5, 0.0, 1.0)
		wide *= lerpf(0.75, 1.0, smoothstep(0.0, 0.3, v)) * lerpf(1.0, 0.5, smoothstep(0.35, 1.0, v))
	var lumps := sin(d.x * 4.1 + salt) * sin(d.z * 3.7 + salt * 1.7) * 0.6 + sin(d.y * 6.3 + d.x * 5.0 + salt * 2.3) * 0.4
	return Vector3(d.x * wide, d.y * half.y, d.z * wide) * (0.86 + (0.07 if k.get("flame", false) else 0.2) * lumps)


static func _grow(kind: String, seed_value: int) -> ArrayMesh:
	var k: Dictionary = KINDS[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d" % [kind, seed_value])
	var salt := rng.randf() * TAU
	var gnarl: float = k["gnarl"]
	var trunk: float = k["trunk"]
	var radius: float = k["radius"]
	var flame: bool = k.get("flame", false)
	var wood := Wood.new()
	# The trunk or trunks, leaning a little and leaning back.
	var stems: int = k.get("stems", 1)
	var tops: Array[int] = []
	var middle := Vector3(0.0, trunk + float(k["lift"]), 0.0)
	for s in stems:
		var out := Vector3.ZERO if stems == 1 else Vector3(cos(salt + TAU * s / stems), 0.0, sin(salt + TAU * s / stems))
		var p := out * radius * 0.7 - Vector3(0, 0.35, 0)
		var last := wood.add(p, -1)
		var bent := Vector3(rng.randf_range(-1, 1), 0.0, rng.randf_range(-1, 1)) * 0.18 * (0.3 + gnarl) + out * 0.45
		var steps := maxi(4, ceili((trunk + 0.35) / 0.32))
		for i in range(1, steps + 1):
			var t := float(i) / steps
			var y := lerpf(-0.35, trunk * (1.0 + 0.2 * s), t)
			var off := bent * trunk * (t * t * 0.7 + 0.3 * sin(t * PI)) + Vector3(sin(t * 5.0 + salt), 0.0, cos(t * 4.0 + salt * 1.3)) * 0.05 * gnarl * trunk * t
			last = wood.add(Vector3(p.x + off.x, y, p.z + off.z), last)
		tops.append(last)
		middle += (wood.at[last] * Vector3(1, 0, 1)) / stems
	if flame:
		# The stem goes on up through the crown.
		var up := wood.at[tops[0]]
		var last := tops[0]
		for i in range(1, 15):
			last = wood.add(up + Vector3(sin(i * 0.7 + salt) * 0.05, (float(k["lift"]) + (k["crown"] as Vector2).y * 0.8) * i / 14.0, cos(i * 0.9 + salt) * 0.05), last)
	# Where the boughs will end, nearest the trunk's top first.
	var ends: Array[Vector3] = []
	var low := middle.y - (k["crown"] as Vector2).y * 0.8
	while ends.size() < int(k["points"]):
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var p := middle + _reach(k, d, salt) * (0.4 + 0.55 * sqrt(rng.randf()))
		if p.y > maxf(low, 0.35):
			ends.append(p)
	var top := wood.at[tops[0]]
	ends.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(top) < b.distance_squared_to(top))
	var last_wood: Array[int] = []
	var first_bough := maxi(0, tops[0] - 2)
	for e in ends:
		var best := tops[0]
		var least := INF
		for i in wood.at.size():
			if i < first_bough or wood.at[i].y > e.y + 0.4:
				continue
			var cost := wood.at[i].distance_to(e) + 0.28 * wood.run[i]
			if cost < least:
				least = cost
				best = i
		# From there by a curve that leaves as the bough was going, and ends
		# turning up to the light.
		var a := wood.at[best]
		var far := a.distance_to(e)
		var c := a + (wood.way(best) * 0.55 + (e - a).normalized() * 0.45).normalized() * far * 0.45 + Vector3(0, -0.06 * far, 0)
		var steps := maxi(2, ceili(far / 0.42))
		var last := best
		for i in range(1, steps + 1):
			var t := float(i) / steps
			var p := a.lerp(c, t).lerp(c.lerp(e, t), t)
			if i < steps:
				p += Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.035 * (0.4 + gnarl) * minf(far, 1.5)
			last = wood.add(p, last)
		last_wood.append(last)
	for e in last_wood:
		var i := e
		while i >= 0:
			wood.load_[i] += 1
			i = wood.from[i]
	# As thick as what it carries.
	var whole := float(ends.size()) / stems
	for i in wood.at.size():
		var share := clampf(wood.load_[i] / whole, 0.0, 1.0)
		wood.thick[i] = maxf(radius * pow(share, 0.52) * lerpf(1.0, 0.82, clampf(wood.at[i].y / maxf(trunk, 0.1), 0.0, 1.0)), 0.006)
	var mesh := ArrayMesh.new()
	_wood_surface(mesh, wood, k, salt)
	_leaves(mesh, wood, last_wood, k, middle, rng, salt)
	return mesh


## The boughs as tubes along the wood, each on from its thickest child.
static func _wood_surface(mesh: ArrayMesh, wood: Wood, k: Dictionary, salt: float) -> void:
	var heir := PackedInt32Array()
	heir.resize(wood.at.size())
	heir.fill(-1)
	for i in wood.at.size():
		var p := wood.from[i]
		if p >= 0 and (heir[p] < 0 or wood.load_[i] > wood.load_[heir[p]]):
			heir[p] = i
	var st := {"v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedFloat32Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var levels: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for i in wood.at.size():
		var p := wood.from[i]
		if p >= 0 and heir[p] == i:
			continue
		# A bough begins here (in its parent) and goes on to its end.
		var line := PackedVector3Array()
		var thick := PackedFloat32Array()
		if p >= 0:
			line.append(wood.at[p])
			thick.append(minf(wood.thick[i] * 1.25, wood.thick[p]))
		var j := i
		while j >= 0:
			line.append(wood.at[j])
			thick.append(wood.thick[j])
			j = heir[j]
		if line.size() < 2:
			continue
		if p >= 0 or k.get("flame", false):
			thick[thick.size() - 1] = 0.004
		_bough(st, levels, line, thick, k, salt, p < 0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = st["v"]
	arrays[Mesh.ARRAY_NORMAL] = st["n"]
	arrays[Mesh.ARRAY_TANGENT] = st["t"]
	arrays[Mesh.ARRAY_TEX_UV] = st["uv"]
	arrays[Mesh.ARRAY_COLOR] = st["c"]
	arrays[Mesh.ARRAY_INDEX] = levels[0]
	# (A slim tree may have nothing to leave out at the next distance.)
	var lods := {}
	var finer := levels[0].size()
	for l in COARSER.size():
		var coarse := levels[l + 1].size()
		if coarse > 0 and coarse < finer:
			lods[float(COARSER[l][0])] = levels[l + 1]
			finer = coarse
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
	mesh.surface_set_material(mesh.get_surface_count() - 1, bark_material())


static func _bough(st: Dictionary, levels: Array[PackedInt32Array], line: PackedVector3Array, thick: PackedFloat32Array, k: Dictionary, salt: float, foot: bool) -> void:
	var v: PackedVector3Array = st["v"]
	var n: PackedVector3Array = st["n"]
	var tan: PackedFloat32Array = st["t"]
	var uv: PackedVector2Array = st["uv"]
	var c: PackedColorArray = st["c"]
	var big := thick[0]
	var sides := clampi(roundi(5.0 + big * 26.0), 5, 9 if Game.lite else 16)
	var finer := 1 if big < 0.05 or Game.lite else (2 if big < 0.12 else 4)
	var bark: Color = k["bark"]
	var gnarl: float = k["gnarl"]
	# A frame carried along, so the tube does not twist where it turns.
	var way := (line[1] - line[0]).normalized()
	var side := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.BACK).normalized()
	var rows := (line.size() - 1) * finer + 1
	var first := v.size()
	var gone := 0.0
	var repeats := maxf(1.0, roundf(TAU * big))
	var squeeze := maxf(TAU * big / repeats, 0.35)
	var before := line[0]
	for r in rows:
		var f := float(r) / finer
		var i := mini(int(f), line.size() - 2)
		var t := f - i
		var p0 := line[maxi(i - 1, 0)]
		var p3 := line[mini(i + 2, line.size() - 1)]
		var p := line[i].cubic_interpolate(line[i + 1], p0, p3, t)
		var ahead := line[i].cubic_interpolate(line[i + 1], p0, p3, minf(t + 0.05, 1.0)) - line[i].cubic_interpolate(line[i + 1], p0, p3, maxf(t - 0.05, 0.0))
		if ahead.length() > 1e-4:
			way = ahead.normalized()
		side = (side - way * side.dot(way)).normalized()
		var other := way.cross(side)
		gone += p.distance_to(before)
		before = p
		var round_ := lerpf(thick[i], thick[i + 1], t)
		for s in sides + 1:
			var a := TAU * s / sides
			var wide := round_
			if foot:
				# Roots run out from the foot, and the trunk is fluted above them.
				var h := maxf(p.y, 0.0)
				var root := exp(-h / (0.55 * big + 0.12))
				wide *= 1.0 + root * (0.55 + 0.5 * sin(a * 5.0 + salt) * sin(a * 2.0 + salt * 2.1))
				wide *= 1.0 + gnarl * (0.13 * sin(a * 3.0 + h * 2.6 + salt) + 0.07 * sin(a * 7.0 - h * 3.4))
			elif big > 0.04:
				wide *= 1.0 + 0.1 * gnarl * sin(a * 2.0 + gone * 5.0 + salt)
			var d := side * cos(a) + other * sin(a)
			v.append(p + d * wide)
			n.append(d)
			var along := other * cos(a) - side * sin(a)
			tan.append_array([along.x, along.y, along.z, signf(d.cross(along).dot(way))])
			uv.append(Vector2(repeats * s / sides, gone / squeeze))
			var dim := 0.62 + 0.38 * smoothstep(-0.1, 0.7, p.y)
			c.append(Color(bark.r, bark.g, bark.b, dim))
	# Coarser: every other side and ring; then the thin boughs go.
	for l in levels.size():
		if (l == 1 and big < 0.022) or (l == 2 and big < 0.06) or (l == 3 and big < 0.12):
			continue
		var skip := 1 if l == 0 or sides < 8 else 2
		var hop := 1 if l == 0 else finer
		if l == 3:
			hop = finer * 2
		if sides % skip != 0:
			skip = 1
		var r := 0
		while r < rows - 1:
			var q := mini(r + hop, rows - 1)
			for s in range(0, sides, skip):
				var a := first + r * (sides + 1) + s
				var b := first + q * (sides + 1) + s
				levels[l].append_array([a, b, a + skip, a + skip, b, b + skip])
			r = q
	st["v"] = v
	st["n"] = n
	st["t"] = tan
	st["uv"] = uv
	st["c"] = c


# --- leaves --------------------------------------------------------------------

class Cards:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var levels: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]

	## A sprig from [param foot] going [param way], [param size] long, its face
	## to [param face], bent toward [param droop] at its tip.
	func sprig(foot: Vector3, way: Vector3, face: Vector3, size: float, tile: int, colour: Color, out: Vector3, droop: Vector3, own: float, sway: float, level: int, rows: int) -> void:
		var side := way.cross(face)
		if side.length() < 0.05:
			side = way.cross(Vector3.RIGHT)
		side = side.normalized() * size * 0.5
		var from := v.size()
		var u0 := (tile % 4) * 0.25
		var v0 := (tile / 4) * 0.5
		for r in rows + 1:
			var t := float(r) / rows
			var p := foot + way * size * t + droop * size * t * t
			for s in 2:
				v.append(p + side * (s * 2.0 - 1.0))
				n.append(out)
				uv.append(Vector2(u0 + (0.004 + 0.242 * s), v0 + 0.496 - 0.492 * t))
				uv2.append(Vector2(own, sway * (0.25 + 0.75 * t)))
				c.append(colour)
		for r in rows:
			var a := from + r * 2
			levels[level].append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])

	func surface(mesh: ArrayMesh, material: Material) -> void:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_INDEX] = levels[0]
		var lods := {}
		for l in COARSER.size():
			if not levels[l + 1].is_empty():
				lods[float(COARSER[l][0])] = levels[l + 1]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)


static func _leaves(mesh: ArrayMesh, wood: Wood, ends: Array[int], k: Dictionary, middle: Vector3, rng: RandomNumberGenerator, salt: float) -> void:
	# The outer wood: three steps back from each bough's end.
	var twigs: Array[int] = []
	for e in ends:
		var i := e
		for back in 4:
			if i >= 0 and wood.at[i].y > 0.3 and wood.load_[i] <= 6:
				twigs.append(i)
				i = wood.from[i]
	var cards := Cards.new()
	var half: Vector2 = k["crown"]
	var leaf: Color = k["leaf"]
	var tile: int = k["tile"]
	var hang: float = k["hang"]
	var share := LITE_SHARE if Game.lite else 1.0
	for l in levels_of():
		var part: float = 1.0 if l == 0 else COARSER[l - 1][1]
		var count := int(float(k["sprigs"]) * part * share)
		# (As much leaf in all, or near it: the fewer, the larger.)
		var size: float = float(k["size"]) * pow(part * share, -0.42)
		for i in count:
			var tw := twigs[rng.randi() % twigs.size()]
			var way := wood.way(tw)
			var foot := wood.at[tw] - way * rng.randf() * 0.3
			var around := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			var goes := (way + around * float(k["spread"])).normalized()
			goes = goes.lerp(Vector3(0, -signf(hang), 0), absf(hang) * rng.randf_range(0.4, 1.0)).normalized()
			if foot.y + (goes.y - 0.45) * size < 0.15:
				# (None hangs into the earth.)
				goes = (goes * Vector3(1, 0, 1) + Vector3(0, 0.75, 0)).normalized()
				foot.y = maxf(foot.y, 0.1)
			var d := foot + goes * size * 0.5 - middle
			var norm := Vector3(d.x / half.x, d.y / half.y, d.z / half.x)
			var deep := clampf(norm.length(), 0.0, 1.0)
			var out := (Vector3(norm.x / half.x, norm.y / half.y, norm.z / half.x).normalized() + Vector3(0, 0.25, 0) + around * 0.35).normalized()
			# Dim within and beneath, open at the top and outside.
			var open := clampf(0.22 + 0.62 * smoothstep(0.25, 0.95, deep) + 0.22 * norm.y, 0.16, 1.0)
			var tone := rng.randf_range(0.8, 1.22) * (1.0 + 0.14 * sin(foot.x * 1.3 + salt) * sin(foot.z * 1.1 + foot.y))
			var colour := Color(leaf.r * tone * rng.randf_range(0.9, 1.16), leaf.g * tone, leaf.b * tone * rng.randf_range(0.85, 1.1), open)
			var face := (out + around * 1.5).normalized()
			cards.sprig(foot, goes, face, size * rng.randf_range(0.78, 1.2), tile, colour, out, Vector3(0, -0.16 - 0.2 * maxf(hang, 0.0), 0), rng.randf(), 1.0, l, 2 if l == 0 and not Game.lite else 1)
	if k.has("weep"):
		_weep(cards, k, middle, rng, share)
	cards.surface(mesh, leaf_material())


static func levels_of() -> Array:
	return range(COARSER.size() + 1)


## A willow's switches, hung from the crown's edge almost to the ground.
static func _weep(cards: Cards, k: Dictionary, middle: Vector3, rng: RandomNumberGenerator, share: float) -> void:
	var half: Vector2 = k["crown"]
	var leaf: Color = k["leaf"]
	for l in levels_of():
		var part: float = 1.0 if l == 0 else COARSER[l - 1][1]
		for i in int(230 * part * share):
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf_range(0.1, 1.0))
			var out := Vector3(cos(a), 0.0, sin(a))
			var p := middle + out * r * half.x * 1.08 + Vector3(0, half.y * 0.75 * sqrt(1.0 - r * r * 0.9) + rng.randf_range(-0.3, 0.2), 0)
			var length := minf(float(k["weep"]) * rng.randf_range(0.55, 1.1) * (0.5 + 0.5 * r), p.y - 0.25)
			var size := 0.62 * pow(part * share, -0.3)
			var pieces := maxi(1, roundi(length / (size * 0.72)))
			var face := out.rotated(Vector3.UP, rng.randf_range(-1.0, 1.0))
			for j in pieces:
				var t := float(j) / pieces
				var tone := rng.randf_range(0.8, 1.2) * (1.0 - 0.3 * t)
				var colour := Color(leaf.r * tone, leaf.g * tone, leaf.b * tone, clampf(0.45 + 0.5 * r, 0.0, 1.0))
				cards.sprig(p + out * 0.22 * t - Vector3(0, length * t, 0), Vector3(out.x * 0.05, -1, out.z * 0.05), face, size * rng.randf_range(0.9, 1.15), int(k["tile"]), colour,
					(out + Vector3(0, 0.35, 0)).normalized(), out * 0.03, rng.randf(), 0.6 + 1.6 * t, l, 1)


static func _bush(kind: String, seed_value: int) -> ArrayMesh:
	var k: Dictionary = BUSHES[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %d" % [kind, seed_value])
	var cards := Cards.new()
	var leaf: Color = k["leaf"]
	var high: float = k["high"]
	var share := LITE_SHARE if Game.lite else 1.0
	for l in levels_of():
		var part: float = [1.0, 0.45, 0.2, 0.09][l]
		var count := maxi(5, int(float(k["sprigs"]) * part * share))
		var size: float = float(k["size"]) * pow(part * share, -0.36)
		for i in count:
			# Sprigs on a dome, their feet nearer the middle, some low about it.
			var a := i * 2.39996 + rng.randf_range(-0.4, 0.4)
			var up := pow(rng.randf(), 0.8)
			var r := sqrt(1.0 - up * up * 0.92)
			var out := Vector3(cos(a), 0.0, sin(a))
			var tip := out * r * 0.5 * rng.randf_range(0.75, 1.1) + Vector3(0, high * (0.1 + 0.9 * up) * rng.randf_range(0.8, 1.1), 0)
			var way := (out * r * 0.8 + Vector3(0, 0.45 + 0.6 * up, 0) + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.18).normalized()
			var long := size * rng.randf_range(0.8, 1.2)
			var foot := tip - way * long * 0.85
			foot.y = maxf(foot.y, -0.03)
			var norm := (out * r + Vector3(0, up + 0.3, 0)).normalized()
			var tone := rng.randf_range(0.75, 1.25)
			var colour := Color(leaf.r * tone * rng.randf_range(0.9, 1.2), leaf.g * tone, leaf.b * tone, clampf(0.35 + 0.75 * up + 0.15 * r, 0.3, 1.0))
			cards.sprig(foot, way, (norm + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.75).normalized(), long, int(k["tile"]), colour, norm, Vector3(0, -0.12, 0), rng.randf(), 1.0, l, 1)
	var mesh := ArrayMesh.new()
	cards.surface(mesh, bush_material())
	return mesh
