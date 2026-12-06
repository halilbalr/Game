class_name Siren
extends Node3D
## What makes a woman one of the two Sirens on their meadow (Odyssey
## 12.39-54, 12.158-200), as the Greeks painted them, half bird: great wings
## on her back, a bird's fan of a tail, her legs feathered to the ankle and
## ending in a hawk's yellow feet and black claws, and her hair loose down
## her back; worn by an ordinary figure (outfit "sirens", see [Humanoid])
## who crouches on a crag ([method crag_mesh], stance &"perch") and sings.
## The wings fold along her back at rest, lift and spread as she sings, and
## beat when she is [member rising]. [method bones_mesh] is the heap of
## men's bones about them, the skin shrivelled on them.
##
## [codeblock]
## var her := Humanoid.new()
## add_child(her)
## her.setup("sirens", Data.characters.outfits.sirens, 0, "")
## her.scale = Vector3.ONE * Siren.SIZE
## her.stance = &"perch"
## Siren.dress(her)          # Siren.of(her).singing = true
## [/codeblock]

## How much bigger than a woman a Siren is.
const SIZE := 1.25
## Each wing's reach from her shoulder to its tip (m, before [constant SIZE]).
const SPAN := 2.3
## Where the wings and the tail are hung, from her chest and her hips.
const SHOULDERS := Vector3(0.0, 0.22, 0.14)
const RUMP := Vector3(0.0, -0.02, 0.16)
## Her plumage, a barn owl's: cream coverts, the flight feathers gold
## darkening to their tips, so the wings show far off against the meadow.
const COVERT := Color(0.9, 0.84, 0.72)
const FLIGHT := Color(0.8, 0.6, 0.3)
const TIP := Color(0.2, 0.14, 0.1)
## Her feet: a hawk's, yellow and scaled (leather to the figure shader), the
## claws black (ivory).
const SCALES := Color(0.74, 0.58, 0.24)
const CLAW := Color(0.07, 0.06, 0.05)
## Vertex alpha of a feather and of a lock, the figure shader's kind (see
## Sculpt.KIND): hair's, streaked along its length, with a sheen.
const FEATHER_ALPHA := 0.85
## Her legs' feathers: a ring every [constant PLUME_STEP] down the leg (m),
## [constant PLUMES_ROUND] to a ring.
const PLUME_STEP := 0.07
const PLUMES_ROUND := 12
## How far past the knee the feathers close over its end (m).
const KNEE_CAP := 0.05
## How far back of plumb her shins lie as she perches (rad, from the
## &"perch" stance's thigh and shin): her toes are turned up the shin by as
## much, to lie flat on her rock.
const PERCH_TILT := 0.75
## How far the crown of a crag rises over its rim (m), and how far below her
## feet's level the &"perch" stance's crouch puts her toes (m, before
## [constant SIZE]): see [method perch_at].
const CROWN := 0.08
const TOE_SINK := 0.065

## True while she sings: the wings lift and spread wide, slowly, the
## feathers hanging from them so their faces turn to whoever she sings to.
var singing: bool = false
## True while she rises to fly: the wings spread and beat.
var rising: bool = false
var _wings: Array[Node3D] = []
var _open: float = 0.0
var _t: float = 0.0

static var _wing_meshes: Dictionary = {}
static var _tail_mesh: ArrayMesh
static var _plume_meshes: Dictionary = {}
static var _shin_meshes: Dictionary = {}


## Puts wings, a tail, feathered legs with a hawk's feet and long hair on
## [param figure]; returns the wings.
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
		# On a phone or in a browser only the body casts (see Humanoid).
		if Game.lite:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(mi)
		s._wings.append(pivot)
	# The rest lies within her own shadow, or is too small to cast one.
	var tail := _part(figure, &"hips", "Tail", tail_mesh())
	tail.position = RUMP
	var legs := leg_lengths(figure)
	for side: String in ["l", "r"]:
		_part(figure, StringName("thigh_" + side), "Plumes_thigh_" + side, plumes_mesh(legs.x, 0.095))
		_part(figure, StringName("shin_" + side), "Talons_" + side, shin_mesh(legs.y))
	_part(figure, &"head", "Tresses", tresses_mesh(figure.head_bounds(), figure.look.get("hair", Color(0.2, 0.1, 0.05))))
	# The song draws the eye to her from far out on the water: all of her
	# shows at any distance, not only what a phone keeps of a far figure.
	for mi: Node in figure.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visibility_range_end = 0.0
	s._pose(0.0)
	return s


## How high over the foot of a crag [param height] tall a Siren stands to
## perch on it: on its crown, raised by as much as her crouch puts her toes
## below her feet, so her claws rest on the rock and not in it.
static func perch_at(height: float) -> float:
	return height + CROWN + TOE_SINK * SIZE


## Hangs [param mesh] on [param figure]'s [param joint] as [param part_name],
## casting no shadow.
static func _part(figure: Humanoid, joint: StringName, part_name: String, mesh: ArrayMesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	figure.attach(joint, mi)
	return mi


## The wings on [param figure], or null.
static func of(figure: Humanoid) -> Siren:
	return figure.find_child("Wings", true, false) as Siren


## [param figure]'s thigh (x) and shin (y) lengths, hip to knee and knee to
## ankle (m, before its scale).
static func leg_lengths(figure: Humanoid) -> Vector2:
	var fit: Dictionary = figure.look.get("fit", {})
	var knee := -float(fit.get("knee_y", -0.44))
	var ankle := -float(fit.get("ankle_y", -0.84))
	return Vector2(knee, ankle - knee)


func _process(delta: float) -> void:
	_t += delta
	var want := 1.0 if rising or singing else 0.0
	_open = move_toward(_open, want, delta * (1.2 if rising else 0.35))
	_pose(_open)


## Sets the wings [param open] (0 folded along her back, 1 spread wide and
## raised), with a slow breath as she sings and a beat as she rises.
func _pose(open: float) -> void:
	var beat := sin(_t * 7.0) * 0.55 if rising else sin(_t * 0.9) * 0.09 * open
	for i in _wings.size():
		var side := -1.0 if i == 0 else 1.0
		# Folded: swept back and down along her back. Open: out to the
		# side and raised, turned on their length so the flight feathers
		# hang from them and their faces are to the front.
		var sweep := lerpf(1.25, 0.12, open)
		var lift := lerpf(-1.05, 0.6, open) + beat
		var pitch := lerpf(0.25, 1.3, open)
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
	var count := 28
	for k in count:
		var s := float(k) / (count - 1)
		var base: Vector3 = edge.call(s * 0.96)
		var out := Vector3(side * 0.95, 0.0, 0.32).normalized()
		var dir := Vector3.BACK.lerp(out, pow(s, 1.6)).normalized()
		var length := lerpf(0.66, 1.1, smoothstep(0.45, 1.0, s)) * (1.0 - 0.25 * smoothstep(0.92, 1.0, s))
		_feather(gb, base, dir, side, length, lerpf(0.2, 0.15, s), FLIGHT.lerp(COVERT, 0.2 * (k % 2)), TIP)
	# Coverts, shorter, over the roots of the flight feathers: two rows.
	for row in 2:
		for k in 18:
			var s := float(k) / 17.0
			var base: Vector3 = edge.call(s * (0.88 - 0.1 * row)) + Vector3(0.0, 0.03 + 0.02 * row, -0.02)
			var dir := Vector3.BACK.lerp(Vector3(side * 0.9, 0.0, 0.45).normalized(), pow(s, 1.8)).normalized()
			_feather(gb, base, dir, side, lerpf(0.4, 0.46, s) * (1.0 - 0.35 * row), 0.13, COVERT, COVERT.lerp(FLIGHT, 0.35))
	# The arm of the wing: a feathered ridge along the leading edge.
	for k in 10:
		var a: Vector3 = edge.call(k / 10.0)
		var b: Vector3 = edge.call((k + 1) / 10.0)
		var r := lerpf(0.07, 0.025, k / 10.0)
		gb.box(&"figure_2s", Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5), Vector3(r * 2.0, r * 1.4, a.distance_to(b) * 1.15),
			Color(COVERT.r, COVERT.g, COVERT.b, FEATHER_ALPHA), false, 0)
	_wing_meshes[side] = gb.build_mesh(Mats.all())
	return _wing_meshes[side]


## The fan of her tail, swept back from her hips over the rock behind her.
static func tail_mesh() -> ArrayMesh:
	if _tail_mesh != null:
		return _tail_mesh
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	for k in 13:
		var a := lerpf(-0.65, 0.65, k / 12.0)
		var dir := Vector3(sin(a) * 0.7, -0.4, 0.85).normalized()
		_feather(gb, Vector3(sin(a) * 0.05, 0.0, 0.0), dir, 1.0 if a >= 0.0 else -1.0, 0.9 - 0.15 * absf(a), 0.14, FLIGHT, TIP)
	_tail_mesh = gb.build_mesh(Mats.all())
	return _tail_mesh


## The feathers down her thigh, [param length] from the hip along -Y, laid
## in overlapping rings about it [param radius] out.
static func plumes_mesh(length: float, radius: float) -> ArrayMesh:
	var key := "%.3f:%.3f" % [length, radius]
	if _plume_meshes.has(key):
		return _plume_meshes[key]
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	_plumes(gb, length, radius, true)
	_plume_meshes[key] = gb.build_mesh(Mats.all())
	return _plume_meshes[key]


## Her shin, [param shin] long from the knee to the ankle along -Y:
## feathered down to the ankle, and a hawk's foot below it (see
## [method _talons]); one mesh, one material, to be drawn at once.
static func shin_mesh(shin: float) -> ArrayMesh:
	var key := "%.3f" % shin
	if _shin_meshes.has(key):
		return _shin_meshes[key]
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	_plumes(gb, shin - 0.08, 0.065)
	_talons(gb, Vector3(0.0, -shin, 0.0))
	_shin_meshes[key] = gb.build_mesh(Mats.all())
	return _shin_meshes[key]


## Feathers down a length of leg into [param gb]: [param length] from its
## joint along -Y, in close rings about it [param radius] out, short and
## lying down the leg, each ring overlapping the next like a hawk's
## "trousers" and barred, every other ring a shade darker; each faces out
## (so drawn one-sided, with the foot's scales).
static func _plumes(gb: GeoBuilder, length: float, radius: float, capped: bool = false) -> void:
	var rings := maxi(3, ceili(length / PLUME_STEP))
	for r in rings:
		var f := float(r) / rings
		var y := 0.03 - length * f
		var col := COVERT.lerp(FLIGHT, 0.3 + 0.4 * f).darkened(0.12 * (r % 2))
		for k in PLUMES_ROUND:
			var a := (k + 0.5 * (r % 2)) / float(PLUMES_ROUND) * TAU
			var out := Vector3(cos(a), 0.0, sin(a))
			var base := out * radius * (1.0 - 0.1 * f) + Vector3(0.0, y, 0.0)
			_blade(gb, base, (Vector3.DOWN + out * 0.12).normalized(), Vector3(-sin(a), 0.0, cos(a)), -out, 0.13, radius * 0.8,
				col, col.darkened(0.35), &"figure", out)
	if not capped:
		return
	# Its end closed over past the joint, so that seen end on (the thigh as
	# she perches, pointing at whoever looks up at her) the leg shows
	# feathers, not the skin of the knee.
	var col := COVERT.lerp(FLIGHT, 0.75)
	var end := Vector3(0.0, -length - KNEE_CAP, 0.0)
	for k in PLUMES_ROUND:
		var a := (k + 0.25) / float(PLUMES_ROUND) * TAU
		var out := Vector3(cos(a), 0.0, sin(a))
		_blade(gb, end + out * radius * 1.05, (Vector3.DOWN * 0.3 - out).normalized(), Vector3(-sin(a), 0.0, cos(a)), Vector3.DOWN,
			radius * 1.15, radius * 0.95, col, col.darkened(0.3), &"figure", (Vector3.DOWN + out * 0.5).normalized())


## A hawk's foot for her into [param gb], about her ankle at [param ankle]
## in the shin's own frame: the scaled shank over her own foot to the ball
## of it, then three toes forward and one back, each with a black hooked
## claw, laid flat on the rock she perches on (see [constant PERCH_TILT]).
static func _talons(gb: GeoBuilder, ankle: Vector3) -> void:
	var scaled := func(_u: float, v: float) -> Color:
		return SCALES.darkened(0.3 if fposmod(v * 9.0, 1.0) > 0.55 else 0.0)
	var heel := ankle + Vector3(0.0, 0.02, 0.035)
	var ball := ankle + Vector3(0.0, -0.06, -0.17)
	Sculpt.lathe(gb, &"hide", _along(heel, ball - heel), PackedVector2Array([Vector2(0.0, -0.02), Vector2(0.052, 0.0),
		Vector2(0.06, 0.06), Vector2(0.05, 0.14), Vector2(0.04, heel.distance_to(ball)), Vector2(0.0, heel.distance_to(ball) + 0.02)]),
		8, scaled, 0.85, 2)
	var toe_frame := Transform3D(Basis(Vector3.RIGHT, PERCH_TILT), ball)
	for toe: Vector2 in [Vector2(-0.42, 0.14), Vector2(0.0, 0.16), Vector2(0.42, 0.14), Vector2(PI, 0.075)]:
		var dir := Basis(Vector3.UP, toe.x) * Vector3.FORWARD
		var root := toe_frame * Vector3.ZERO
		var tip := toe_frame * (dir * toe.y)
		Sculpt.lathe(gb, &"hide", _along(root, tip - root), PackedVector2Array([Vector2(0.026, 0.0), Vector2(0.024, toe.y * 0.5),
			Vector2(0.017, toe.y), Vector2(0.0, toe.y + 0.012)]), 6, scaled, 1.0, 1)
		# The claw: hooked down over the rock in two bends.
		var down := toe_frame.basis * Vector3.DOWN
		var fwd := toe_frame.basis * dir
		var bend := tip + (fwd * 0.03 + down * 0.012)
		Sculpt.lathe(gb, &"ivory", _along(tip, bend - tip), PackedVector2Array([Vector2(0.015, 0.0), Vector2(0.012, bend.distance_to(tip))]),
			5, CLAW, 1.0, 1)
		var point := bend + (fwd * 0.012 + down * 0.04)
		Sculpt.lathe(gb, &"ivory", _along(bend, point - bend), PackedVector2Array([Vector2(0.012, 0.0), Vector2(0.0, point.distance_to(bend))]),
			5, CLAW, 1.0, 1)


## Long hair loose down her back, from about the crown of the head whose
## bounds are [param head] (in its own space, the face toward -Z), in her
## [param hair] colour.
static func tresses_mesh(head: AABB, hair: Color) -> ArrayMesh:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var c := head.get_center()
	var half := head.size * 0.5
	var root_y := c.y + 0.15 * half.y
	var count := 22
	for k in count:
		var f := float(k) / (count - 1)
		# Round the back of the head from ear to ear (0 straight back).
		var a := lerpf(-0.62, 0.62, f) * PI
		var out := Vector3(sin(a), 0.0, cos(a))
		var root := Vector3(c.x + out.x * half.x * 1.02, root_y, c.z + out.z * half.z * 1.02)
		var length := 0.5 + 0.12 * cos(a) + 0.05 * sin(k * 2.3)
		var tone := hair.lightened(0.08 * sin(k * 1.7)) if hair.get_luminance() > 0.08 else hair.lightened(0.1 + 0.05 * sin(k * 1.7))
		tone.a = FEATHER_ALPHA
		var across := Vector3(cos(a), 0.0, -sin(a))
		var prev := root
		var prev_w := 0.05
		for j in 6:
			var t := float(j + 1) / 6.0
			# Out over the back of the skull, then falling, a slow wave in it.
			var p := root + out * (0.05 * sin(minf(t * 2.5, 1.0) * PI * 0.5)) + Vector3(0.0, -length * t, 0.06 * t) \
				+ across * 0.02 * sin(t * PI * 2.0 + k)
			var w := lerpf(0.05, 0.018, t)
			gb.quad(&"figure_2s", prev - across * prev_w * 0.5, prev + across * prev_w * 0.5, p + across * w * 0.5, p - across * w * 0.5,
				tone, false, tone)
			prev = p
			prev_w = w
	return gb.build_mesh(Mats.all())


## A crag for a Siren to perch on: a pillar of weathered rock [param height]
## tall over the ground it stands sunk in, flat enough on top for her feet,
## streaked white down its sides where the birds sit (and she).
static func crag_mesh(height: float, seed_value: int) -> ArrayMesh:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	var ph := float(seed_value) * 1.7
	var pos := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var lump := 1.0 + 0.16 * sin(a * 3.0 + ph) + 0.09 * sin(a * 7.0 + ph * 2.3 + v * 4.0) + 0.05 * sin(a * 13.0 + v * 9.0)
		if v < 0.84:
			var s := v / 0.84
			# Wide at the foot, swelling a little, narrower under the top.
			var r := lerpf(1.05, 0.66, s) + 0.1 * sin(s * PI)
			return Vector3(cos(a) * r * lump, lerpf(-0.6, height, s), sin(a) * r * lump * 0.8)
		var cap := (v - 0.84) / 0.16
		var r := 0.66 * (1.0 - cap * cap)
		return Vector3(cos(a) * r * lump, height + CROWN * sin(cap * PI * 0.5), sin(a) * r * lump * 0.8)
	var tone := func(u: float, v: float) -> Color:
		var rock := Color(0.4, 0.37, 0.33).darkened(0.3 * (1.0 - v))
		var runs := sin(u * TAU * 7.0 + ph) * 0.5 + 0.5 + 0.3 * sin(u * TAU * 17.0 + ph)
		var white := smoothstep(0.7, 0.95, runs) * smoothstep(0.25, 0.95, v) + smoothstep(0.86, 0.95, v)
		return rock.lerp(Color(0.86, 0.84, 0.78), clampf(white, 0.0, 1.0) * 0.85)
	Sculpt.grid(gb, &"tint", 16, 10, pos, tone, true, null)
	return gb.build_mesh(Mats.all())


## A transform whose Y runs from [param from] along [param dir] (for a
## lathe).
static func _along(from: Vector3, dir: Vector3) -> Transform3D:
	var up := Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.BACK
	return Transform3D(Basis.looking_at(dir, up) * Basis(Vector3.RIGHT, -PI * 0.5), from)


## One feather from [param base] along [param dir]: a blade [param width]
## wide tapering to a rounded tip, its vane curving down a little, coloured
## from [param root_col] to [param tip_col].
static func _feather(gb: GeoBuilder, base: Vector3, dir: Vector3, side: float, length: float, width: float,
		root_col: Color, tip_col: Color) -> void:
	var across := dir.cross(Vector3.UP).normalized() * side
	if across.length() < 0.01:
		across = Vector3.RIGHT
	_blade(gb, base, dir, across, across.cross(dir).normalized(), length, width, root_col, tip_col)


## A feather's blade from [param base] along [param dir], its vane across
## [param across] and curling toward [param bend], in [param mat]; facing
## [param face] if one is given (for a one-sided material).
static func _blade(gb: GeoBuilder, base: Vector3, dir: Vector3, across: Vector3, bend: Vector3, length: float, width: float,
		root_col: Color, tip_col: Color, mat: StringName = &"figure_2s", face: Vector3 = Vector3.ZERO) -> void:
	var widths := [0.55, 1.0, 0.85, 0.35]
	var prev_l := base
	var prev_r := base
	for j in 4:
		var t := float(j + 1) / 4.0
		var c := base + dir * length * t + bend * 0.06 * t * t
		var w: float = width * float(widths[j]) * 0.5
		var l := c - across * w
		var r := c + across * w * 0.55
		var col := root_col.lerp(tip_col, smoothstep(0.55, 1.0, t))
		col.a = FEATHER_ALPHA
		var prev_col := root_col.lerp(tip_col, smoothstep(0.55, 1.0, t - 0.25))
		prev_col.a = FEATHER_ALPHA
		if face == Vector3.ZERO:
			gb.quad(mat, prev_l, prev_r, r, l, prev_col, false, col)
		else:
			gb.quad_h(mat, prev_l, prev_r, r, l, face, prev_col, false, col)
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
