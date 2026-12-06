class_name Siren
extends Node3D
## What makes a woman one of the two Sirens on their meadow (Odyssey
## 12.39-54, 12.158-200), as the Greeks painted them: great wings on her
## back and a bird's fan of a tail, worn by an ordinary figure (outfit
## "sirens", see [Humanoid]) who sits and sings. The wings fold along her
## back at rest, lift and half open as she sings, and beat when she
## [member rising]. [method bones_mesh] is the heap of men's bones about
## them, the skin shrivelled on them.
##
## [codeblock]
## var her := Humanoid.new()
## add_child(her)
## her.setup("sirens", Data.characters.outfits.sirens, 0, "")
## her.stance = &"sit"
## Siren.dress(her)          # wings and tail; Siren.of(her).singing = true
## [/codeblock]

## Each wing's reach from her shoulder to its tip (m).
const SPAN := 2.1
## Where the wings and the tail are hung, from her chest and her hips.
const SHOULDERS := Vector3(0.0, 0.22, 0.14)
const RUMP := Vector3(0.0, -0.02, 0.16)
## Her plumage: dark flight feathers, paler tips and coverts.
const DARK := Color(0.2, 0.15, 0.11)
const TIP := Color(0.78, 0.7, 0.56)
const COVERT := Color(0.52, 0.4, 0.27)
## Material kind of a feather: hair's (streaked along its length, a sheen)
## on the two-sided figure material.
const FEATHER_ALPHA := 0.85

## True while she sings: the wings lift and half open, slowly.
var singing: bool = false
## True while she rises to fly: the wings spread and beat.
var rising: bool = false
var _wings: Array[Node3D] = []
var _open: float = 0.0
var _t: float = 0.0

static var _wing_meshes: Dictionary = {}
static var _tail_mesh: ArrayMesh


## Puts wings and a tail on [param figure]; returns them.
static func dress(figure: Humanoid) -> Siren:
	var s := Siren.new()
	s.name = "Wings"
	figure.attach(&"spine", s)
	s.position = SHOULDERS
	for side: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.09, 0.0, 0.0)
		s.add_child(pivot)
		var mi := MeshInstance3D.new()
		mi.mesh = wing_mesh(side)
		pivot.add_child(mi)
		s._wings.append(pivot)
	var tail := MeshInstance3D.new()
	tail.name = "Tail"
	tail.mesh = tail_mesh()
	figure.attach(&"hips", tail)
	tail.position = RUMP
	s._pose(0.0)
	return s


## The wings on [param figure], or null.
static func of(figure: Humanoid) -> Siren:
	return figure.find_child("Wings", true, false) as Siren


func _process(delta: float) -> void:
	_t += delta
	var want := 1.0 if rising else (0.45 if singing else 0.0)
	_open = move_toward(_open, want, delta * (1.2 if rising else 0.35))
	_pose(_open)


## Sets the wings [param open] (0 folded along her back, 1 spread wide),
## with a slow stir as she sings and a beat as she rises.
func _pose(open: float) -> void:
	var beat := sin(_t * 7.0) * 0.55 if rising else sin(_t * 1.3) * 0.06 * open
	for i in _wings.size():
		var side := -1.0 if i == 0 else 1.0
		# Folded: swept back and down along her back. Open: out to the
		# side and raised.
		var sweep := lerpf(1.25, 0.12, open)
		var lift := lerpf(-1.05, 0.35, open) + beat
		var pitch := lerpf(0.25, -0.1, open)
		_wings[i].basis = Basis(Vector3.UP, -side * sweep) * Basis(Vector3.BACK, side * lift) * Basis(Vector3.RIGHT, pitch)


# --- meshes -------------------------------------------------------------------------

## One wing, out along +X ([param side] 1, her left) or -X (-1, her right)
## from its root: the arm of the wing along the leading edge, rows of
## flight feathers raked back off it, longest at the tip, and coverts over
## their roots.
static func wing_mesh(side: float) -> ArrayMesh:
	if _wing_meshes.has(side):
		return _wing_meshes[side]
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var edge := func(s: float) -> Vector3:
		return Vector3(side * s * SPAN, 0.16 * sin(PI * s) - 0.05 * s, 0.3 * s * s)
	# Flight feathers: secondaries off the arm, primaries off the hand.
	var count := 24
	for k in count:
		var s := float(k) / (count - 1)
		var base: Vector3 = edge.call(s * 0.96)
		var out := Vector3(side * 0.95, 0.0, 0.32).normalized()
		var dir := Vector3.BACK.lerp(out, pow(s, 1.6)).normalized()
		var length := lerpf(0.62, 1.05, smoothstep(0.45, 1.0, s)) * (1.0 - 0.25 * smoothstep(0.92, 1.0, s))
		_feather(gb, base, dir, side, length, lerpf(0.15, 0.11, s), DARK.lerp(COVERT, 0.25 * (k % 2)), TIP)
	# Coverts, shorter, over the roots of the flight feathers.
	for k in 18:
		var s := float(k) / 17.0
		var base: Vector3 = edge.call(s * 0.88) + Vector3(0.0, 0.03, -0.02)
		var dir := Vector3.BACK.lerp(Vector3(side * 0.9, 0.0, 0.45).normalized(), pow(s, 1.8)).normalized()
		_feather(gb, base, dir, side, lerpf(0.36, 0.42, s), 0.13, COVERT, COVERT.lightened(0.25))
	# The arm of the wing: a feathered ridge along the leading edge.
	for k in 10:
		var a: Vector3 = edge.call(k / 10.0)
		var b: Vector3 = edge.call((k + 1) / 10.0)
		var r := lerpf(0.07, 0.025, k / 10.0)
		gb.box(&"figure_2s", Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5), Vector3(r * 2.0, r * 1.4, a.distance_to(b) * 1.15),
			Color(COVERT.r, COVERT.g, COVERT.b, FEATHER_ALPHA), false, 0)
	_wing_meshes[side] = gb.build_mesh(Mats.all())
	return _wing_meshes[side]


## The fan of her tail, hanging back and down from her hips.
static func tail_mesh() -> ArrayMesh:
	if _tail_mesh != null:
		return _tail_mesh
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	for k in 11:
		var a := lerpf(-0.6, 0.6, k / 10.0)
		var dir := Vector3(sin(a) * 0.7, -0.75, 0.6).normalized()
		_feather(gb, Vector3(sin(a) * 0.05, 0.0, 0.0), dir, 1.0 if a >= 0.0 else -1.0, 0.7 - 0.12 * absf(a), 0.13, DARK, TIP)
	_tail_mesh = gb.build_mesh(Mats.all())
	return _tail_mesh


## One feather from [param base] along [param dir]: a blade [param width]
## wide tapering to a rounded tip, its vane curving down a little, coloured
## from [param root_col] to [param tip_col].
static func _feather(gb: GeoBuilder, base: Vector3, dir: Vector3, side: float, length: float, width: float,
		root_col: Color, tip_col: Color) -> void:
	var across := dir.cross(Vector3.UP).normalized() * side
	if across.length() < 0.01:
		across = Vector3.RIGHT
	var down := across.cross(dir).normalized()
	var widths := [0.55, 1.0, 0.85, 0.35]
	var prev_l := base
	var prev_r := base
	for j in 4:
		var t := float(j + 1) / 4.0
		var c := base + dir * length * t + down * 0.06 * t * t
		var w: float = width * float(widths[j]) * 0.5
		var l := c - across * w
		var r := c + across * w * 0.55
		var col := root_col.lerp(tip_col, smoothstep(0.55, 1.0, t))
		col.a = FEATHER_ALPHA
		var prev_col := root_col.lerp(tip_col, smoothstep(0.55, 1.0, t - 0.25))
		prev_col.a = FEATHER_ALPHA
		gb.quad(&"figure_2s", prev_l, prev_r, r, l, prev_col, false, col)
		prev_l = l
		prev_r = r


## A heap of the bones of men about the Sirens' seats, skulls among them
## and the skin shrivelled on them (Odyssey 12.45-46), on ground whose
## height at (x, z) [param ground] gives, round [param centre].
static func bones_mesh(centre: Vector3, radius: float, ground: Callable, seed_value: int) -> ArrayMesh:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bone := Color(0.82, 0.77, 0.64)
	for k in 34:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * radius
		var x := centre.x + cos(a) * d
		var z := centre.z + sin(a) * d
		var at := Vector3(x, float(ground.call(x, z)) + 0.04, z) - centre
		var length := rng.randf_range(0.25, 0.48)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5 + rng.randf_range(-0.25, 0.25))
		var tone := bone.darkened(rng.randf_range(0.0, 0.35))
		# A long bone: a shaft with knuckled ends.
		Sculpt.lathe(gb, &"ivory", Transform3D(b, at - b.y * length * 0.5), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.02),
			Vector2(0.018, 0.06), Vector2(0.015, length * 0.5), Vector2(0.018, length - 0.06), Vector2(0.035, length - 0.02),
			Vector2(0.0, length)]), 5, tone, 1.0, 1)
	for k in 7:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * radius * 0.8
		var x := centre.x + cos(a) * d
		var z := centre.z + sin(a) * d
		var at := Vector3(x, float(ground.call(x, z)) + 0.07, z) - centre
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.3))
		var skull := func(u: float, v: float) -> Vector3:
			var th := PI * v
			var p := Vector3(sin(th) * cos(u * TAU) * 0.075, -cos(th) * 0.095, sin(th) * sin(u * TAU) * 0.09)
			# The face flattened, the brow over it.
			if p.z < -0.03:
				p.z = -0.03 - (p.z + 0.03) * 0.5
			return p
		var paint := func(u: float, v: float) -> Color:
			var front := sin(PI * v) * -sin(u * TAU)
			# Two dark sockets and the nose under them.
			if front > 0.75 and v > 0.45 and v < 0.62 and absf(cos(u * TAU)) > 0.12:
				return Color(0.08, 0.06, 0.05)
			return bone.darkened(0.1)
		Sculpt.grid(gb, &"ivory", 10, 8, func(u: float, v: float) -> Vector3: return b * (skull.call(u, v) as Vector3) + at,
			paint, true)
	# The skin shrivelled on them: dark leathery scraps among the bones.
	for k in 9:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * radius
		var x := centre.x + cos(a) * d
		var z := centre.z + sin(a) * d
		var at := Vector3(x, float(ground.call(x, z)) + 0.02, z) - centre
		var s := rng.randf_range(0.2, 0.4)
		var rot := Basis(Vector3.UP, rng.randf() * TAU)
		var pts: Array[Vector3] = []
		for j in 6:
			var aa := j / 6.0 * TAU
			pts.append(at + rot * Vector3(cos(aa) * s * rng.randf_range(0.6, 1.1), rng.randf_range(0.0, 0.05), sin(aa) * s * 0.6))
		gb.poly(&"figure", pts, Vector3.UP, Color(0.3, 0.2, 0.13, 0.65), false)
	return gb.build_mesh(Mats.all())
