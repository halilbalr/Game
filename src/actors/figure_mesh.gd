class_name FigureMesh
extends RefCounted
## Sculpts the parts of a figure: head and face, trunk, limbs, armour and
## dress. Everything is smooth geometry from [Sculpt]; colour is painted per
## vertex and the materials add grain, weave and hammer marks.
##
## Each part is built in its joint's own space (see [Humanoid.setup]) from a
## resolved look (see [method Humanoid.resolve_look]). Front is -Z.

const HEAD_C := Vector3(0.0, 0.125, -0.004)
## Locks of long hair, and rivets round each edging band of a bronze corslet
## (see Sculpt.trimmings).
const LOCKS := 16
const RIVETS := 18
const HEAD_R := Vector3(0.087, 0.116, 0.097)
## Share of the way from chin to crown at seven even steps up the grid: the
## middle rows crowd into the face.
static var _face_rows := PackedVector2Array([Vector2(0, 0.0), Vector2(0, 0.25), Vector2(0, 0.36), Vector2(0, 0.45),
	Vector2(0, 0.54), Vector2(0, 0.63), Vector2(0, 1.0)])
const LEATHER := Color(0.30, 0.19, 0.11)
const LEATHER_DARK := Color(0.17, 0.11, 0.07)
const LINEN := Color(0.86, 0.82, 0.72)


static func _gb() -> GeoBuilder:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	return gb


static func _dir(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z).normalized()


## Traits of one face, steady for a given look: 1 is average.
static func face(look: Dictionary) -> Dictionary:
	var v := float(int(look.get("face", 0)) * 7 + str(look.get("id", "")).hash() % 97)
	var female: bool = look.get("female", false)
	return {
		"nose": (0.9 if female else 1.12) * (0.86 + 0.3 * Sculpt.noise(v, 1.0)),
		"jaw": (0.8 if female else 1.0) * (0.9 + 0.22 * Sculpt.noise(v, 2.0)),
		"brow": (0.45 if female else 1.0) * (0.8 + 0.4 * Sculpt.noise(v, 3.0)),
		"cheek": 0.8 + 0.5 * Sculpt.noise(v, 4.0),
		"chin": (0.7 if female else 1.0) * (0.85 + 0.35 * Sculpt.noise(v, 5.0)),
		"lips": 1.45 if female else 1.15,
		"female": female,
		"cyclops": bool(look.get("cyclops", false)),
	}


## The surface of the bare head in direction [param d] (a unit vector from
## the middle of the skull).
static func head_point(d: Vector3, f: Dictionary) -> Vector3:
	var base := d * HEAD_R
	var low := clampf(-d.y, 0.0, 1.0)
	# The face in thirds, brow to nose to chin: the chin sits higher than an
	# egg's bottom would put it.
	base.y *= 1.0 - 0.1 * smoothstep(0.4, 1.0, low)
	# The jaw narrows toward the chin and the back of the neck tucks in.
	base.x *= 1.0 - (0.2 if f["female"] else 0.13) * smoothstep(0.3, 1.0, low) / float(f["jaw"])
	if d.z > 0.0:
		base.z *= 1.0 - 0.3 * smoothstep(0.2, 1.0, low)
	var front := smoothstep(0.0, 0.5, -d.z)
	var s := 1.0
	s += 0.07 * float(f["chin"]) * Sculpt.bump(d, _dir(0.0, -0.78, -0.62), 0.42)
	if not f["female"]:
		# A man's chin is squarer: two swells either side of the middle.
		s += 0.025 * float(f["chin"]) * (Sculpt.bump(d, _dir(0.24, -0.82, -0.52), 0.16) + Sculpt.bump(d, _dir(-0.24, -0.82, -0.52), 0.16))
	# The corners of the jaw.
	s += 0.09 * float(f["jaw"]) * (Sculpt.bump(d, _dir(0.78, -0.55, -0.12), 0.24) + Sculpt.bump(d, _dir(-0.78, -0.55, -0.12), 0.24))
	s += 0.06 * Sculpt.bump(d, _dir(0.0, 0.25, 0.97), 0.6)
	s += 0.065 * float(f["brow"]) * (Sculpt.bump(d, _dir(0.27, 0.27, -0.92), 0.2) + Sculpt.bump(d, _dir(-0.27, 0.27, -0.92), 0.2))
	if f.get("cyclops", false):
		# One great eye in the middle of the brow (Odyssey 9).
		s -= 0.13 * Sculpt.bump(d, _dir(0.0, 0.2, -0.98), 0.2)
	else:
		s -= 0.11 * (Sculpt.bump(d, _dir(0.35, 0.13, -0.93), 0.165) + Sculpt.bump(d, _dir(-0.35, 0.13, -0.93), 0.165))
	s += 0.068 * float(f["cheek"]) * (Sculpt.bump(d, _dir(0.6, -0.02, -0.8), 0.2) + Sculpt.bump(d, _dir(-0.6, -0.02, -0.8), 0.2))
	for sx: float in [-1.0, 1.0]:
		# The cheekbone's arch running back to the ear, and the hollow under it.
		s += 0.025 * Sculpt.bump(d, _dir(sx * 0.86, 0.02, -0.42), 0.2)
		s -= 0.042 * Sculpt.bump(d, _dir(sx * 0.6, -0.34, -0.72), 0.17) / float(f["cheek"])
		# The temples, flat above the arch.
		s -= 0.028 * Sculpt.bump(d, _dir(sx * 0.82, 0.38, -0.38), 0.22)
	# A flatter, broader forehead than an egg's; the crease above the chin.
	s += 0.025 * Sculpt.bump(d, _dir(0.0, 0.5, -0.86), 0.35)
	s -= 0.014 * Sculpt.bump(d, _dir(0.0, -0.58, -0.81), 0.09)
	# The groove from under the nose to the upper lip, and its two ridges.
	s -= 0.008 * exp(-pow(d.x / 0.025, 2.0)) * exp(-pow((d.y + 0.29) / 0.035, 2.0)) * front
	s += 0.005 * (exp(-pow((d.x - 0.04) / 0.018, 2.0)) + exp(-pow((d.x + 0.04) / 0.018, 2.0))) * exp(-pow((d.y + 0.29) / 0.035, 2.0)) * front
	# Soft fullness below the eyes, over the cheekbone, as in a living face.
	for sx2: float in [-1.0, 1.0]:
		s += 0.012 * Sculpt.bump(d, _dir(sx2 * 0.36, -0.06, -0.93), 0.09)
	# A slight swell where the nose and mouth sit; they are sculpted apart
	# (see _nose and _lips), finer than this surface could hold them.
	s += 0.03 * exp(-pow(d.x / 0.22, 2.0)) * exp(-pow((d.y + 0.2) / 0.3, 2.0)) * front
	return HEAD_C + base * s


## Unit direction for grid coordinates: v runs chin to crown, u round the
## head with the face (u = 0) given more of the grid than the back.
## With [param even] the rows are spread evenly instead (for hair).
static func head_dir(u: float, v: float, even: bool = false) -> Vector3:
	var phi := TAU * u - 0.55 * sin(TAU * u)
	# More rows through the face (brow to chin) than over the crown or under the jaw.
	var theta := PI * (v if even else clampf(Sculpt.spline2(_face_rows, v).y, 0.0, 1.0))
	return Vector3(sin(theta) * sin(phi), -cos(theta), -sin(theta) * cos(phi))


static func _skin_tone(d: Vector3, skin: Color, f: Dictionary) -> Color:
	var c := skin
	# Blood near the surface in the cheeks. Shadow in the sockets.
	var flush := Sculpt.bump(d, _dir(0.55, -0.12, -0.8), 0.3) + Sculpt.bump(d, _dir(-0.55, -0.12, -0.8), 0.3)
	c = c.lerp(skin * Color(1.05, 0.86, 0.82), clampf(flush, 0.0, 1.0) * 0.3)
	var socket := Sculpt.bump(d, _dir(0.35, 0.13, -0.93), 0.13) + Sculpt.bump(d, _dir(-0.35, 0.13, -0.93), 0.13)
	c = c.lerp(skin * Color(0.74, 0.6, 0.58), clampf(socket, 0.0, 1.0) * 0.45)
	# The mouth's shadow, behind the lips.
	var mouth := exp(-pow((d.y + 0.37) / 0.05, 2.0)) * exp(-pow(d.x / 0.17, 2.0)) * (1.0 if d.z < 0.0 else 0.0)
	c = c.lerp(skin * Color(0.4, 0.24, 0.22), mouth * 0.85)
	# The planes of the face, as a painter models them: the sides of the face
	# turn away into a cooler shade below the cheekbone and along the jaw, and
	# the top of the cheekbone and the bridge of the nose catch the light.
	if d.z < 0.0:
		var side := smoothstep(0.42, 0.75, absf(d.x)) * smoothstep(0.2, -0.3, d.y) * smoothstep(-0.95, -0.55, d.y)
		c = c.lerp(skin * Color(0.8, 0.7, 0.7), side * 0.35)
		var bone := Sculpt.bump(d, _dir(0.52, 0.0, -0.85), 0.12) + Sculpt.bump(d, _dir(-0.52, 0.0, -0.85), 0.12)
		c = c.lerp(skin.lightened(0.1), clampf(bone, 0.0, 1.0) * 0.35)
		var temple := Sculpt.bump(d, _dir(0.7, 0.35, -0.62), 0.16) + Sculpt.bump(d, _dir(-0.7, 0.35, -0.62), 0.16)
		c = c.lerp(skin * Color(0.85, 0.78, 0.78), clampf(temple, 0.0, 1.0) * 0.3)
	# Under the jaw sits in its own shade.
	c = c.darkened(0.22 * smoothstep(0.7, 1.0, -d.y))
	if d.z < 0.0:
		# The folds from the wings of the nose to the corners of the mouth.
		var p := Vector2(absf(d.x), d.y)
		var a := Vector2(0.19, -0.2)
		var b := Vector2(0.27, -0.4)
		var k := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var fold := exp(-pow(p.distance_to(a.lerp(b, k)) / 0.025, 2.0))
		c = c.lerp(skin * Color(0.72, 0.58, 0.55), fold * (0.3 if f["female"] else 0.42))
		# The lids and the inner corners of the eyes a little warmer.
		var lidwarm := Sculpt.bump(d, _dir(0.3, 0.2, -0.93), 0.08) + Sculpt.bump(d, _dir(-0.3, 0.2, -0.93), 0.08)
		c = c.lerp(skin * Color(1.0, 0.82, 0.8), clampf(lidwarm, 0.0, 1.0) * 0.25)
		# The nose's tip and wings carry more blood than the cheeks.
		var nose := exp(-pow(d.x / 0.12, 2.0)) * exp(-pow((d.y + 0.17) / 0.07, 2.0))
		c = c.lerp(skin * Color(1.04, 0.84, 0.8), nose * 0.3)
		# The chin catches a little light and colour.
		c = c.lerp(skin * Color(1.03, 0.9, 0.87), Sculpt.bump(d, _dir(0.0, -0.75, -0.66), 0.14) * 0.2)
		# A little shadow under the eyes.
		var under := Sculpt.bump(d, _dir(0.33, -0.02, -0.94), 0.09) + Sculpt.bump(d, _dir(-0.33, -0.02, -0.94), 0.09)
		c = c.lerp(skin * Color(0.8, 0.68, 0.68), clampf(under, 0.0, 1.0) * 0.3)
		# A man's shaved jaw shows the beard under the skin.
		if not f["female"]:
			c = c.lerp(c * Color(0.78, 0.76, 0.78), _beard(d) * 0.45)
	return c


## How much hair grows in direction [param d]: 0 none, 1 full.
static func _scalp(d: Vector3, long_hair: bool) -> float:
	var s := sqrt(maxf(1.0 - d.y * d.y, 1e-6))
	var back := (d.z / s + 1.0) * 0.5
	var line := lerpf(0.5, -0.92 if long_hair else -0.5, smoothstep(0.22, 0.78, back))
	# Clear of the ears' front edge, and a temple's recess.
	line += 0.1 * Sculpt.bump(d, _dir(0.75, 0.3, -0.6), 0.2) + 0.1 * Sculpt.bump(d, _dir(-0.75, 0.3, -0.6), 0.2)
	# Locks falling unevenly over the brow, not a fringe cut straight.
	var round := atan2(d.x, -d.z)
	line += (0.035 * sin(round * 5.0 + 0.7) + 0.012 * sin(round * 11.0)) * (1.0 - smoothstep(0.2, 0.7, back))
	return smoothstep(line, line + 0.14, d.y)


static func _beard(d: Vector3) -> float:
	if d.z > 0.35:
		return 0.0
	var ax := absf(d.x)
	# The top of the beard: under the nose for the moustache, falling to the
	# cheeks either side, then rising again into the sideburns by the ears.
	var top := -0.27 + 0.1 * smoothstep(0.12, 0.3, ax) - 0.04 * smoothstep(0.3, 0.5, ax) + 0.28 * smoothstep(0.55, 0.9, ax)
	top += 0.015 * sin(ax * 40.0)
	var grow := smoothstep(top + 0.035, top - 0.035, d.y)
	# The lips stay bare.
	var mouth := exp(-pow((d.y + 0.375) / 0.035, 2.0)) * exp(-pow(d.x / 0.16, 2.0))
	return clampf(grow - mouth * 1.2, 0.0, 1.0)


## Long hair falling in locks at the back and sides of the head, each a
## tapering twist (below the rim of a helmet, if one is worn): the
## "long-haired Achaeans". Drawn where there is power for it (see
## Sculpt.trimmings).
static func _locks(gb: GeoBuilder, f: Dictionary, hair: Color, covered: bool) -> void:
	for i in LOCKS:
		var phi := lerpf(0.42, 1.58, (i + 0.5) / LOCKS) * PI + 0.08 * sin(i * 2.7)
		var drop := (-0.62 if covered else -0.42) - 0.12 * Sculpt.noise(i, 61.0)
		var s := sqrt(1.0 - drop * drop)
		var d := Vector3(s * sin(phi), drop, -s * cos(phi))
		var root := head_point(d, f) + d * 0.012
		var out := Vector3(d.x, 0.0, d.z).normalized()
		var side := Vector3.UP.cross(out)
		var length := 0.07 + 0.06 * Sculpt.noise(i, 62.0)
		var twist := Sculpt.noise(i, 63.0) * TAU
		var lock := func(u: float, v: float) -> Vector3:
			var r := lerpf(0.011, 0.002, v)
			var c := root + Vector3(0.0, -length * v, 0.0) + out * (0.012 * v) + side * (0.006 * sin(v * PI * 1.5 + twist))
			return c + (side * cos(u * TAU) + out * sin(u * TAU)) * r
		var tone := func(u: float, v: float) -> Color:
			return _streak(hair, u * 6.0 + i, v * 4.0, 0.35).darkened(0.15 * v)
		Sculpt.grid(gb, &"hair", 6, 5, lock, tone, true, null)


static func _streak(col: Color, a: float, b: float, amount: float = 0.3) -> Color:
	return col.darkened(amount * Sculpt.noise(floorf(a), floorf(b))).lightened(0.08 * Sculpt.noise(floorf(a) + 9.0, b))


## The helmet's inner form at angle [param phi] (0 at the face) and height.
static func _helm(phi: float, y: float, grow: float = 0.0) -> Vector3:
	var r := 0.094 + grow
	if y < 0.155:
		r -= (0.155 - y) * 0.1
	return Vector3(sin(phi) * r, y, -cos(phi) * r * 1.2)


## How far a helmet's side swells out at [param phi] round the head and
## height [param y], to leave the ears room under it.
static func _ear_room(phi: float, y: float) -> float:
	# (Farther below the middle of the ear than above it: the lobe hangs.)
	var tall := 0.045 if y > 0.117 else 0.06
	return 0.029 * exp(-pow((absf(wrapf(phi, -PI, PI)) - 1.62) / 0.5, 2.0)) * exp(-pow((y - 0.117) / tall, 2.0))


static func _cheek_piece(gb: GeoBuilder, mat: StringName, col: Color, sx: float, drop: float = 0.15) -> void:
	var pos := func(u: float, v: float) -> Vector3:
		var narrow := 1.0 - 0.55 * v * v
		var phi := sx * (1.3 + (u - 0.5) * 0.9 * narrow)
		var y := 0.162 - v * drop
		return _helm(phi, y, 0.004 + _ear_room(phi, y))
	Sculpt.grid(gb, mat, 9, 12, pos, col, false, HEAD_C)


## The colour of an old boar's tusk, and of the leather it is sewn to.
const TUSK := Color(0.80, 0.70, 0.52)
const TUSK_LEATHER := Color(0.13, 0.082, 0.05)


## Boar's tusks split lengthwise and sewn side by side on leather, [param
## plates] to a row in [param rows] rows, each row curving the other way from
## the last (Iliad 10.263-265). [param on] gives the place on the leather at
## (u, v), raised by so many metres.
static func _tusks(gb: GeoBuilder, plates: int, rows: int, wrap: bool, inside: Variant, on: Callable) -> void:
	# Across a plate: its edge, its round back, its other edge.
	# (There are ninety-six of them round the cap: a phone rounds them less.)
	var across := 5 if Sculpt.detail >= 0.95 else (3 if Sculpt.detail >= 0.8 else 2)
	var up := PackedFloat32Array([0.0, 0.25, 0.75])
	if across == 5:
		up = PackedFloat32Array([0.0, 0.07, 0.3, 0.6, 0.88])
	elif across == 3:
		up = PackedFloat32Array([0.0, 0.1, 0.45, 0.82])
	var at := func(u: float, v: float) -> Array:
		var i := int(round(u * plates * across))
		var j := int(round(v * rows * up.size()))
		@warning_ignore("integer_division")
		var row := j / up.size()
		var h := up[j % up.size()]
		# How far over the leather: nothing at the seams, most along its back.
		var x := float(i % across) / across
		var back := sin(PI * x) if i % across != 0 else 0.0
		var end := minf(1.0, 1.9 * sqrt(sin(PI * h))) if j % up.size() != 0 else 0.0
		return [(row + h) / rows, row, back * end, h, i / across]
	var pos := func(u: float, v: float) -> Vector3:
		var a: Array = at.call(u, v)
		var bend := 0.32 / plates * sin(PI * float(a[3])) * (1.0 if int(a[1]) % 2 == 0 else -1.0)
		return on.call(u + (bend if wrap else bend * sin(PI * u)), minf(a[0], 1.0), 0.0055 * float(a[2]))
	var tone := func(u: float, v: float) -> Color:
		var a: Array = at.call(u, v)
		var old := Sculpt.noise(float(a[4]) * 3.7 + 0.5, float(a[1]) * 5.1 + 0.5)
		var tusk := TUSK.lerp(Color(0.62, 0.47, 0.29), 0.55 * old).darkened(0.18 * float(a[3]) * old)
		return TUSK_LEATHER.lerp(tusk, smoothstep(0.05, 0.55, float(a[2])))
	Sculpt.grid(gb, &"ivory", plates * across, rows * up.size(), pos, tone, wrap, inside)


## A horsehair crest: a fan standing along [param path] (z, y points from
## brow to tail), [param height] tall at its fullest.
static func _crest(gb: GeoBuilder, path: PackedVector2Array, height: float, col: Color) -> void:
	var pos := func(u: float, v: float) -> Vector3:
		var p := Sculpt.spline2(path, v)
		var q := Sculpt.spline2(path, minf(v + 0.02, 1.0)) - Sculpt.spline2(path, maxf(v - 0.02, 0.0))
		var out := Vector2(-q.y, q.x).normalized()
		var h := height * (0.35 + 0.65 * sin(PI * clampf(v * 1.15, 0.0, 1.0))) * (0.6 + 0.4 * Sculpt.noise(floorf(v * 40.0), 3.0))
		var lift := 0.5 * (1.0 - cos(u * TAU))
		var side := sin(u * TAU) * 0.013 * (1.0 - 0.6 * lift)
		return Vector3(side, p.y + out.y * h * lift, p.x + out.x * h * lift)
	var tone := func(u: float, v: float) -> Color:
		return _streak(col, v * 46.0, 1.0, 0.35).darkened(0.25 * (1.0 - 0.5 * (1.0 - cos(u * TAU))))
	Sculpt.grid(gb, &"crest", 6, Sculpt._n(18), pos, tone, true, null)


## The nose: a ridge from between the brows that swells to the tip and
## nostrils, then tucks back under.
static func _nose(gb: GeoBuilder, skin: Color, f: Dictionary) -> void:
	var size := float(f["nose"])
	# The bridge, narrow between the eyes, running down to a rounded tip that
	# tucks under toward the lip. Its section is fuller than half an ellipse,
	# so the sides are rounded, not flat like a wedge.
	var shape := func(t: float) -> Vector2:
		var tip := exp(-pow((t - 0.86) / 0.09, 2.0))
		var w := (0.0052 + 0.0045 * pow(t, 1.5) + 0.0042 * tip) * size
		var h := (0.0035 + 0.0205 * pow(t, 1.1) + 0.0042 * tip) * size * (1.0 - smoothstep(0.92, 1.0, t))
		return Vector2(w, h)
	var pos := func(u: float, v: float) -> Vector3:
		var t := v
		var root := head_point(_dir(0.0, lerpf(0.2, -0.19, t), -1.0), f)
		var wh: Vector2 = shape.call(t)
		var a := PI * u
		return root + Vector3(-cos(a) * wh.x, -0.004 * smoothstep(0.9, 1.0, t), -pow(sin(a), 0.6) * wh.y + 0.0015)
	var tone := func(_u: float, v: float) -> Color:
		return skin.lerp(skin * Color(1.06, 0.86, 0.82), 0.4 * smoothstep(0.6, 0.9, v))
	Sculpt.grid(gb, &"skin", 12, 12, pos, tone, false, HEAD_C)
	# The wings of the nostrils either side of the tip, and the nostrils under it.
	var base := head_point(_dir(0.0, -0.155, -1.0), f)
	var tip: Vector2 = shape.call(0.88)
	for sx: float in [-1.0, 1.0]:
		var wing_at := base + Vector3(sx * tip.x * 0.92, -0.002, -tip.y * 0.3)
		var wing := func(u: float, v: float) -> Vector3:
			var th := PI * v
			return wing_at + Vector3(sin(th) * cos(u * TAU) * 0.0052, -cos(th) * 0.0048, sin(th) * sin(u * TAU) * 0.0066) * size
		Sculpt.grid(gb, &"skin", 8, 5, wing, skin * Color(1.03, 0.86, 0.83), true, null)
		var hole_at := base + Vector3(sx * tip.x * 0.42, -0.0075, -tip.y * 0.55)
		var hole := func(u: float, v: float) -> Vector3:
			var th := PI * v
			return hole_at + Vector3(sin(th) * cos(u * TAU) * 0.0026, -cos(th) * 0.001, sin(th) * sin(u * TAU) * 0.0036) * size
		Sculpt.grid(gb, &"skin", 6, 3, hole, skin * Color(0.35, 0.22, 0.2), true, null)


## Lips: two soft rolls over the mouth's shadow.
static func _lips(gb: GeoBuilder, skin: Color, f: Dictionary) -> void:
	var full := float(f["lips"])
	var red := skin * (Color(0.9, 0.56, 0.52) if f["female"] else Color(0.8, 0.58, 0.53))
	for upper: bool in [true, false]:
		# The lower lip fuller and catching more light; the border where lip
		# meets skin a shade darker; the line between them darkest.
		var tone := func(_u: float, v: float) -> Color:
			var c: Color = red.lightened(0.06) if not upper else red.darkened(0.04)
			var meet := v < 0.25 if upper else v > 0.75
			if meet:
				return c.darkened(0.35)
			if (v > 0.85) if upper else (v < 0.15):
				return c.lerp(skin, 0.4)
			return c
		var pos := func(u: float, v: float) -> Vector3:
			var x := lerpf(-0.3, 0.3, u)
			var edge := sin(PI * u)
			var mid := -0.37 + (0.012 if upper else -0.012) * edge
			var y := mid + (v - 0.5) * 0.054 * full * edge * (1.0 if upper else 1.3)
			# The upper lip dips in the middle; the corners turn down a touch.
			if upper:
				y -= 0.008 * exp(-pow((u - 0.5) / 0.08, 2.0)) * v
			var d := _dir(x, y - 0.012 * (1.0 - edge), -0.93)
			return head_point(d, f) + d * (0.0005 + 0.0054 * full * sin(PI * v) * edge)
		Sculpt.grid(gb, &"skin", 12, 5, pos, tone, false, HEAD_C)


## Centre of the eyeball on side [param sx] (0 for the Cyclops's one eye).
static func _eye_centre(f: Dictionary, sx: float) -> Vector3:
	var socket := head_point(_dir(0.0, 0.2, -0.98) if sx == 0.0 else _dir(sx * 0.35, 0.13, -0.93), f)
	return socket + Vector3(-sx * 0.001, -0.001, 0.0062)


static func _eye(gb: GeoBuilder, look: Dictionary, f: Dictionary, sx: float) -> void:
	var skin: Color = look["skin"]
	var hair: Color = look["hair"]
	var cyclops := sx == 0.0
	var eye := _eye_centre(f, sx)
	var big := 1.9 if cyclops else 1.13
	if look.get("blind", false):
		big = 0.0
	# Brown for most, as round the Aegean; hazel, grey-green or amber for some.
	var irises := [Color(0.2, 0.11, 0.05), Color(0.26, 0.16, 0.07), Color(0.14, 0.08, 0.04), Color(0.24, 0.24, 0.15), Color(0.3, 0.19, 0.08)]
	var iris: Color = irises[(int(look.get("face", 0)) + str(look.get("id", "")).length()) % irises.size()]
	if int(look.get("face", 0)) == 3:
		iris = Color(0.22, 0.26, 0.19)
	var ball := func(u: float, v: float) -> Vector3:
		var th := PI * v
		return eye + Vector3(sin(th) * cos(u * TAU), sin(th) * sin(u * TAU), -cos(th)) * 0.0134 * big
	var ball_col := func(u: float, v: float) -> Color:
		# A catchlight: the sky in the wet of the eye, up and to one side.
		var glint := Vector2(cos(u * TAU), sin(u * TAU)) * v
		if glint.distance_to(Vector2(-0.13, 0.13)) < 0.05:
			return Color(1.0, 1.0, 0.97)
		if v < 0.09:
			return Color(0.015, 0.012, 0.012)
		if v < 0.26:
			# Fibres running out from the pupil, a little lighter near it, and
			# a dark ring at the iris's edge.
			var inner := 1.0 - (v - 0.09) / 0.17
			var fibre := 0.88 + 0.24 * absf(sin(u * TAU * 13.0)) * inner
			var ring := smoothstep(0.21, 0.26, v)
			return (iris.lightened(0.1 * inner) * fibre).lerp(iris.darkened(0.65), ring)
		# The white: warmer and darker toward the corners.
		return Color(0.9, 0.87, 0.82).lerp(Color(0.78, 0.66, 0.62), smoothstep(0.45, 0.85, v) * 0.6)
	if big > 0.0:
		Sculpt.grid(gb, &"eye", 10, 8, ball, ball_col, true, null)
	else:
		# Put out: a raw, dark wound.
		var wound := func(u: float, v: float) -> Vector3:
			var th := PI * v
			return eye + Vector3(sin(th) * cos(u * TAU), sin(th) * sin(u * TAU), -cos(th) * 0.4) * 0.02
		Sculpt.grid(gb, &"skin", 8, 6, wound, Color(0.35, 0.05, 0.04), true, null)
	var lid := func(u: float, v: float) -> Vector3:
		var a := lerpf(0.15, PI - 0.15, u)
		var e := lerpf(0.3, 1.14, v)
		return eye + Vector3(cos(a) * sin(e), cos(e), -sin(a) * sin(e)).normalized() * 0.0166
	# The lashes darken the lid's edge; a crease sits in shadow above it.
	var lid_col := func(_u: float, v: float) -> Color:
		# v runs from above the lid (0) down to its edge over the eye (1).
		if v > 0.84:
			return hair.darkened(0.45)
		if v > 0.12 and v < 0.3:
			return skin * Color(0.66, 0.54, 0.52)
		return skin.darkened(0.06)
	Sculpt.grid(gb, &"skin", 8, 6, lid, lid_col, false, HEAD_C)
	var lower := func(u: float, v: float) -> Vector3:
		var a := lerpf(0.15, PI - 0.15, u)
		var e := lerpf(PI - 0.35, PI - 1.0, v)
		return eye + Vector3(cos(a) * sin(e), cos(e), -sin(a) * sin(e)).normalized() * 0.0164
	Sculpt.grid(gb, &"skin", 6, 2, lower, skin.darkened(0.05), false, HEAD_C)
	var thick := 0.034 if f["female"] else 0.05
	var brow := func(u: float, v: float) -> Vector3:
		# Thick at the inner end, arching and tapering to the outer.
		var y := 0.24 + 0.045 * sin(PI * pow(u, 0.8)) - 0.025 * u + (v - 0.5) * thick * (1.2 - 0.7 * u)
		var d := _dir((lerpf(-0.36, 0.36, u) if cyclops else sx * lerpf(0.12, 0.52, u)), y + (0.06 if cyclops else 0.0), -0.93)
		return head_point(d, f) + d * (0.0012 + 0.0032 * sin(PI * v) * (1.0 - 0.5 * u))
	var brow_col := func(u: float, v: float) -> Color:
		# Hairs lying outward, the skin showing between them at the edges.
		var hairs := 0.75 + 0.25 * sin(u * 90.0 + v * 7.0)
		return hair.darkened(0.12).lerp(skin * Color(0.8, 0.7, 0.66), (1.0 - sin(PI * v)) * 0.45) * hairs
	Sculpt.grid(gb, &"hair", 12, 4, brow, brow_col, false, HEAD_C)
	if not cyclops and big > 0.0:
		# Lashes along the upper lid's edge, curling out and up; longer on women.
		var reach := 0.0042 if f["female"] else 0.003
		var lash := func(u: float, v: float) -> Vector3:
			var a := lerpf(0.25, PI - 0.25, u)
			var e := 1.12
			var edge := eye + Vector3(cos(a) * sin(e), cos(e), -sin(a) * sin(e)).normalized() * 0.0166
			var out := (edge - eye).normalized()
			var k := reach * v * (0.6 + 0.4 * sin(PI * u))
			return edge + out * k + Vector3(0.0, k * 0.9, 0.0)
		Sculpt.grid(gb, &"hair", 10, 2, lash, hair.darkened(0.55), false, eye + Vector3(0.0, -0.012, 0.012))
	if cyclops:
		return
	var at := head_point(_dir(sx * 0.99, 0.02, 0.12), f) + Vector3(sx * 0.004, 0.0, 0.0)
	var ear := func(u: float, v: float) -> Vector3:
		var th := PI * v
		# Broader above than at the lobe, standing a little off the head.
		var r := 0.017 * (1.0 + 0.25 * smoothstep(0.5, 1.0, v))
		return at + Vector3(sin(th) * cos(u * TAU) * 0.0085 + sx * 0.003 * sin(th), -cos(th) * 0.031, sin(th) * sin(u * TAU) * r)
	var ear_col := func(u: float, v: float) -> Color:
		# The bowl of the ear in shadow, the rim catching the light.
		var bowl := cos(u * TAU) * sx > 0.3 and v > 0.25 and v < 0.8
		return skin * (Color(0.66, 0.5, 0.47) if bowl else Color(1.0, 0.86, 0.82))
	Sculpt.grid(gb, &"skin", 8, 6, ear, ear_col, true, null)


## The eyelids shut, drawn over the eyes for a blink (in the head's space).
static func lids(look: Dictionary, mats: Dictionary) -> ArrayMesh:
	var gb := _gb()
	var f := face(look)
	var skin: Color = look["skin"]
	var hair: Color = look["hair"]
	for sx: float in ([0.0] if f.get("cyclops", false) else [-1.0, 1.0]):
		var eye := _eye_centre(f, sx)
		var r := 0.0169 * (1.68 if sx == 0.0 else 1.0)
		var lid := func(u: float, v: float) -> Vector3:
			var a := lerpf(0.12, PI - 0.12, u)
			var e := lerpf(0.25, PI - 0.4, v)
			return eye + Vector3(cos(a) * sin(e), cos(e), -sin(a) * sin(e)).normalized() * r
		var col := func(_u: float, v: float) -> Color:
			# The lashes meet a little below the middle.
			return hair.darkened(0.4) if absf(v - 0.58) < 0.06 else skin.darkened(0.08)
		Sculpt.grid(gb, &"skin", 8, 6, lid, col, false, eye + Vector3(0, 0, 0.02))
	return gb.build_mesh(mats)


## The inside of the mouth seen when the lips part in speech: the dark of
## it, the upper teeth along the top and the lower along the bottom. Built
## round its own middle, so that scaling it opens and shuts it in place; it
## sits at [method mouth_point], behind the lips, and is shown only while
## its owner speaks (see Humanoid).
static func mouth(look: Dictionary, mats: Dictionary) -> ArrayMesh:
	var gb := _gb()
	var inside := func(u: float, v: float) -> Vector3:
		var th := PI * v
		return Vector3(sin(th) * cos(u * TAU) * 0.0185, -cos(th) * 0.0075, sin(th) * sin(u * TAU) * 0.0025)
	var dark := func(u: float, v: float) -> Color:
		# Teeth stand in a row, a little apart, not as one white band.
		var gap := absf(fposmod(cos(u * TAU) * 7.0, 1.0) - 0.5) > 0.44
		if v > 0.78:
			return Color(0.78, 0.74, 0.66) if not gap else Color(0.5, 0.44, 0.4)
		if v < 0.17:
			return Color(0.7, 0.66, 0.6) if not gap else Color(0.45, 0.4, 0.36)
		# The tongue lies low in the dark.
		return Color(0.42, 0.14, 0.13) if v < 0.38 else Color(0.1, 0.03, 0.03)
	Sculpt.grid(gb, &"tint", 14, 8, inside, dark, true, null)
	return gb.build_mesh(mats)


## Where the lips meet on the bare face (head space): the middle of the jaw's
## movement in figure.gdshader.
static func mouth_base(look: Dictionary) -> Vector3:
	return head_point(_dir(0.0, -0.37, -0.93), face(look))


## The marks an expression moves on this face (head space, its right side;
## see figure.gdshader): the centre of the eye, the brow's inner and outer
## ends, the corner of the mouth and the top of the cheek.
static func face_marks(look: Dictionary) -> Dictionary:
	var f := face(look)
	var one := f.get("cyclops", false) as bool
	return {
		"eye_at": _eye_centre(f, 0.0 if one else 1.0),
		"brow_in": head_point(_dir(0.0 if one else 0.12, 0.3 if one else 0.24, -0.93), f),
		"brow_out": head_point(_dir(0.36 if one else 0.52, 0.27 if one else 0.215, -0.93), f),
		"corner_at": head_point(_dir(0.3, -0.37, -0.93), f),
		"cheek_at": head_point(_dir(0.5, -0.2, -0.85), f),
	}


## Where the inside of the mouth sits: on the face where the lips meet, just
## behind their rolls (head space).
static func mouth_point(look: Dictionary) -> Vector3:
	var d := _dir(0.0, -0.37, -0.93)
	return mouth_base(look) + d * 0.0008


static func _ring(gb: GeoBuilder, mat: StringName, r: float, y: float, h: float, col: Color = Color.WHITE, squash: float = 1.2, segs: int = 20) -> void:
	Sculpt.lathe_hard(gb, mat, Transform3D.IDENTITY, PackedVector2Array([Vector2(r, y), Vector2(r + h * 0.35, y + h * 0.5),
		Vector2(r, y + h)]), segs, col, squash)


## A band bound round a MakeHuman head [param thick] metres thick, from
## [param y] up [param h] metres: drawn tight about his own hair and brow
## (see MHBody.bound), so that no lock of it comes through.
static func _hair_band(gb: GeoBuilder, look: Dictionary, mat: StringName, y: float, h: float, thick: float, col: Color = Color.WHITE) -> void:
	var rows: Array[PackedFloat32Array] = []
	for k in 3:
		rows.append(MHBody.bound(look["body"], y + h * 0.5 * k))
	# Its section: from under its lower edge, up the outside, and in again.
	var section := [Vector3(0.0, -0.002, 0.0), Vector3(0.0, thick, 0.04), Vector3(1.0, thick * 1.25, 0.5), Vector3(2.0, thick, 0.96), Vector3(2.0, -0.002, 1.0)]
	var n := rows[0].size()
	var pos := func(u: float, v: float) -> Vector3:
		var at := v * (section.size() - 1)
		var i := mini(int(at), section.size() - 2)
		var s: Vector3 = (section[i] as Vector3).lerp(section[i + 1], at - i)
		var row := mini(int(s.x), 1)
		var k := fposmod(u, 1.0) * n
		var j := int(k)
		var low := lerpf(rows[row][j % n], rows[row][(j + 1) % n], k - j)
		var high := lerpf(rows[row + 1][j % n], rows[row + 1][(j + 1) % n], k - j)
		var r := lerpf(low, high, s.x - row) + s.y
		return Vector3(sin(u * TAU) * r, y + h * s.z, -cos(u * TAU) * r)
	Sculpt.grid(gb, mat, Sculpt._n(36), section.size() - 1, pos, col, true, Vector3(0.0, y + h * 0.5, 0.0))


## Head, face, hair and whatever is worn on it.
static func head(look: Dictionary, mats: Dictionary) -> ArrayMesh:
	var gb := _gb()
	var skin: Color = look["skin"]
	var hair: Color = look["hair"]
	var crest: Color = look["crest"]
	var f := face(look)
	var helmet: String = look["helmet"]
	var covered := helmet in ["boar_tusk", "bronze_crest", "bronze_crest_tall", "bronze_gold", "anatolian", "leather"]
	var long_hair: bool = look.get("long_hair", true)

	# On a MakeHuman body (see MHBody) the face, scalp hair and beard are its
	# own; only the locks and the helmet are sculpted here, and set on its
	# head by MHBody.sculpt_fit.
	var mh: bool = look.get("mh", false)
	var face_pos := func(u: float, v: float) -> Vector3:
		return head_point(head_dir(u, v), f)
	var face_col := func(u: float, v: float) -> Color:
		return _skin_tone(head_dir(u, v), skin, f)
	# Fine enough for the planes of a face in a close-up; further LODs thin it.
	if not mh:
		Sculpt.grid(gb, &"skin", Sculpt._n(50), Sculpt._n(40), face_pos, face_col, true, null)
		if f.get("cyclops", false):
			_eye(gb, look, f, 0.0)
		else:
			for sx: float in [-1.0, 1.0]:
				_eye(gb, look, f, sx)
		_nose(gb, skin, f)
		_lips(gb, skin, f)

	# Hair: a shell over the scalp that sinks into the head where none grows.
	var hair_pos := func(u: float, v: float) -> Vector3:
		var d := head_dir(u, v, true)
		var m := _scalp(d, long_hair)
		# Locks of hair: thickness wanders smoothly round the head, not in steps.
		var thick := 0.013 + 0.007 * (0.5 + 0.5 * sin(u * TAU * 11.0 + v * 7.0)) * (0.6 + 0.4 * sin(u * TAU * 3.0 + 1.3))
		# More on the crown than at the temples.
		thick += 0.007 * smoothstep(0.2, 0.9, d.y)
		if long_hair and d.y < 0.0:
			thick += 0.02 * smoothstep(0.0, -0.6, d.y)
		if covered and d.y > -0.2:
			thick = minf(thick, 0.008)
		return head_point(d, f) + d * lerpf(-0.02, thick, smoothstep(0.0, 0.3, m))
	var hair_col := func(u: float, _v: float) -> Color:
		return _streak(hair, u * 60.0, 2.0)
	if not mh:
		Sculpt.grid(gb, &"hair", Sculpt._n(36), Sculpt._n(22), hair_pos, hair_col, true, null)
	if look["beard"] and not mh:
		var beard_pos := func(u: float, v: float) -> Vector3:
			var d := head_dir(u * 0.62 - 0.31, 0.02 + v * 0.52)
			var m := _beard(d)
			# Close on the cheeks, full and curling at the chin.
			var full := 0.005 + 0.017 * smoothstep(-0.35, -0.92, d.y)
			full += 0.0035 * sin(u * 70.0) * sin(v * 28.0 + u * 9.0)
			var q := head_point(d, f) + d * lerpf(-0.02, full, smoothstep(0.0, 0.35, m))
			# It hangs: the chin's beard drops a little below the jaw.
			q.y -= 0.028 * m * smoothstep(-0.55, -0.95, d.y)
			return q
		# Black hair still shows grey and brown where the light runs along it.
		var tone := hair.lightened(0.14) if hair.get_luminance() < 0.12 else hair
		var beard_col := func(u: float, v: float) -> Color:
			return _streak(tone, u * 64.0, v * 6.0, 0.45).darkened(0.25 * (1.0 - v))
		Sculpt.grid(gb, &"hair", Sculpt._n(28), Sculpt._n(16), beard_pos, beard_col, false, HEAD_C)

	# (A MakeHuman head's long hair is its scalp's shell, down the nape.)
	if long_hair and Sculpt.trimmings() and not mh:
		_locks(gb, f, hair, covered)

	var dome := PackedVector2Array([Vector2(0.097, 0.15), Vector2(0.1, 0.185), Vector2(0.09, 0.225), Vector2(0.055, 0.262), Vector2(0.0, 0.278)])
	match helmet:
		"boar_tusk":
			# Rows of split boar tusks sewn to a leather cap, each row
			# curving the other way from the last (Iliad 10.261-265).
			_tusks(gb, 24, 4, true, null, func(u: float, v: float, rise: float) -> Vector3:
				var q := Sculpt.spline2(dome, v)
				var r := q.x + rise * minf(q.x * 25.0, 1.0)
				return Vector3(cos(u * TAU) * r, q.y + rise * 0.5 * v, sin(u * TAU) * r * 1.2))
			for sx: float in [-1.0, 1.0]:
				_tusks(gb, 6, 3, false, HEAD_C, func(u: float, v: float, rise: float) -> Vector3:
					var phi := sx * (1.3 + (u - 0.5) * 0.9 * (1.0 - 0.55 * v * v))
					var y := 0.158 - v * 0.146
					return _helm(phi, y, 0.004 + rise + _ear_room(phi, y)))
			_ring(gb, &"hide", 0.1, 0.143, 0.016, TUSK_LEATHER.lightened(0.1))
			Sculpt.lathe(gb, &"ivory", Transform3D(Basis.IDENTITY, Vector3(0, 0.272, 0)), PackedVector2Array([Vector2(0.02, 0.0),
				Vector2(0.014, 0.012), Vector2(0.024, 0.03), Vector2(0.0, 0.04)]), 8, TUSK)
		"bronze_crest", "bronze_crest_tall", "bronze_gold":
			Sculpt.lathe(gb, &"bronze", Transform3D.IDENTITY, dome, 20, Color.WHITE, 1.2)
			_ring(gb, &"gold" if helmet == "bronze_gold" else &"bronze_dull", 0.099, 0.147, 0.015)
			for sx: float in [-1.0, 1.0]:
				_cheek_piece(gb, &"bronze", Color.WHITE, sx)
			var nasal := func(u: float, v: float) -> Vector3:
				# Standing clear of the nose all the way down.
				return _helm((u - 0.5) * 0.16, 0.158 - v * 0.075, 0.006 + v * 0.02)
			Sculpt.grid(gb, &"bronze", 2, 3, nasal, Color.WHITE, false, HEAD_C)
			var nape := func(u: float, v: float) -> Vector3:
				var phi := PI + (u - 0.5) * 3.05
				var y := 0.16 - v * 0.125
				return _helm(phi, y, 0.005 + v * 0.014 + _ear_room(phi, y))
			Sculpt.grid(gb, &"bronze", 14, 5, nape, Color.WHITE, false, HEAD_C)
			var tall := helmet != "bronze_crest"
			var lift := 0.06 if tall else 0.0
			if tall:
				Sculpt.lathe_hard(gb, &"gold" if helmet == "bronze_gold" else &"bronze", Transform3D(Basis.IDENTITY, Vector3(0, 0.27, 0.0)),
					PackedVector2Array([Vector2(0.016, 0.0), Vector2(0.011, 0.02), Vector2(0.011, lift), Vector2(0.02, lift + 0.012)]), 8)
			_crest(gb, PackedVector2Array([Vector2(-0.1, 0.235 + lift), Vector2(-0.04, 0.28 + lift), Vector2(0.05, 0.278 + lift),
				Vector2(0.125, 0.2 + lift * 0.6), Vector2(0.15, 0.04), Vector2(0.165, -0.12)]), 0.1 if tall else 0.075, crest)
			if helmet == "bronze_gold":
				_ring(gb, &"gold", 0.093, 0.215, 0.014)
		"anatolian":
			# Tall pointed helmet with a plume down the back, as on the
			# warrior of the King's Gate at Hattusa.
			var cone := PackedVector2Array([Vector2(0.097, 0.15), Vector2(0.098, 0.19), Vector2(0.068, 0.265), Vector2(0.03, 0.34), Vector2(0.0, 0.362)])
			Sculpt.lathe(gb, &"bronze_dull", Transform3D.IDENTITY, cone, 20, Color.WHITE, 1.2)
			_ring(gb, &"bronze", 0.099, 0.147, 0.02)
			for sx: float in [-1.0, 1.0]:
				_cheek_piece(gb, &"hide", LEATHER, sx, 0.15)
			var plume := PackedVector2Array([Vector2(0.0, 0.36), Vector2(0.07, 0.34), Vector2(0.125, 0.21), Vector2(0.14, 0.03)])
			var plume_pos := func(u: float, v: float) -> Vector3:
				var q := Sculpt.spline2(plume, v)
				var r := 0.014 * (0.5 + 0.9 * sin(PI * clampf(v * 0.9 + 0.1, 0.0, 1.0)))
				return Vector3(cos(u * TAU) * r, q.y + sin(u * TAU) * r, q.x)
			var plume_col := func(_u: float, v: float) -> Color:
				return _streak(crest, v * 30.0, 6.0)
			Sculpt.grid(gb, &"hair", 6, 10, plume_pos, plume_col, true, null)
		"leather":
			var cap_col := func(u: float, _v: float) -> Color:
				return LEATHER.darkened(0.5) if fposmod(u * 6.0, 1.0) < 0.05 else LEATHER
			Sculpt.lathe(gb, &"hide", Transform3D.IDENTITY, dome, 20, cap_col, 1.2)
			_ring(gb, &"bronze_dull", 0.099, 0.147, 0.02)
			Sculpt.lathe(gb, &"bronze_dull", Transform3D(Basis.IDENTITY, Vector3(0, 0.27, 0)), PackedVector2Array([Vector2(0.03, 0.0),
				Vector2(0.02, 0.014), Vector2(0.0, 0.022)]), 8, Color.WHITE)
			for sx: float in [-1.0, 1.0]:
				_cheek_piece(gb, &"hide", LEATHER, sx, 0.13)
		"veil" when str(look.get("veil", "")) != "":
			# Of real cloth, over head and shoulders: see Garment.
			pass
		"veil":
			# A veil over the hair, falling to the shoulders behind.
			var veil_pos := func(u: float, v: float) -> Vector3:
				var phi := PI + (u - 0.5) * lerpf(4.3, 3.3, v)
				var y := lerpf(0.28, -0.3, v * v * 0.6 + v * 0.4)
				var r := 0.0
				if y > 0.15:
					r = Sculpt.spline2(dome, clampf((y - 0.15) / 0.128, 0.0, 1.0)).x + 0.015
				else:
					r = 0.112 + (0.15 - y) * 0.18 + 0.006 * sin(phi * 9.0) * (0.15 - y) * 3.0
				return Vector3(sin(phi) * r, y, -cos(phi) * r * 1.2)
			var veil_col := func(u: float, _v: float) -> Color:
				return crest.darkened(0.12 * absf(sin(u * 30.0)))
			Sculpt.grid(gb, &"wool_2s", Sculpt._n(24), 14, veil_pos, veil_col, false, HEAD_C)
		"diadem" when mh:
			_hair_band(gb, look, &"gold", 0.174, 0.026, 0.0035)
		"diadem":
			_ring(gb, &"gold", 0.086, 0.176, 0.024)
		_ when mh:
			match str(look.get("band", "none")):
				"wool":
					_hair_band(gb, look, &"wool", 0.197, 0.011, 0.002, Color(0.42, 0.14, 0.1))
				"leather":
					_hair_band(gb, look, &"hide", 0.198, 0.008, 0.0018, LEATHER)
				"gold":
					_hair_band(gb, look, &"gold", 0.198, 0.009, 0.0016)
		_:
			_ring(gb, &"wool", 0.088, 0.172, 0.016, Color(0.5, 0.2, 0.14), 1.2, 16)
	return Sculpt.mesh_with_lods(gb, mats)


## Rings of the trunk for [method Sculpt.loft], grown outward by [param grow].
static func _trunk(grow: float, female: bool) -> Array:
	var waist := 0.9 if female else 1.0
	var chest := 1.08 if female else 1.0
	return [
		[-0.03, 0.03, 0.03, 0.03, 0.0, 0.0, 2.0],
		[0.0, 0.135 * waist + grow, 0.09 + grow, 0.085 + grow, 0.0, 0.0, 2.3],
		[0.12, 0.146 * waist + grow, 0.098 + grow, 0.09 + grow, 0.0, 0.0, 2.3],
		[0.26, 0.17 + grow, 0.116 * chest + grow, 0.1 + grow, 0.0, 0.0, 2.4],
		[0.38, 0.188 + grow, 0.124 * chest + grow, 0.106 + grow, 0.0, 0.0, 2.5],
		[0.455, 0.18 + grow, 0.1 + grow, 0.1 + grow, 0.0, 0.006, 2.5],
		[0.5, 0.105 + grow, 0.072 + grow, 0.084 + grow, 0.0, 0.01, 2.2],
		[0.53, 0.064 + grow * 0.4, 0.06 + grow * 0.4, 0.064 + grow * 0.4, 0.0, 0.006, 2.0],
		[0.61, 0.058, 0.057, 0.059, 0.0, 0.0, 2.0],
	]


## The trunk's rings grown by [param grow]: this body's own when the figure
## is a MakeHuman body (measured by the bake, see MHBody), else the
## sculpted figure's.
static func _rings(look: Dictionary, grow: float) -> Array:
	var fit: Variant = look.get("fit")
	if fit is Dictionary:
		var out := []
		for r: Array in fit["trunk"]:
			out.append([float(r[0]), float(r[1]) + grow, float(r[2]) + grow, float(r[3]) + grow, float(r[4]), float(r[5]), float(r[6])])
		return out
	return _trunk(grow, look.get("female", false))


## Half-width, front and back depth of [param rings] at height [param y].
static func _ring_at(rings: Array, y: float) -> Vector3:
	var lo: Array = rings[0]
	if y <= float(lo[0]):
		return Vector3(lo[1], lo[2], lo[3])
	for i in range(1, rings.size()):
		var hi: Array = rings[i]
		if y <= float(hi[0]):
			var t := (y - float(lo[0])) / maxf(float(hi[0]) - float(lo[0]), 1e-5)
			return Vector3(lerpf(lo[1], hi[1], t), lerpf(lo[2], hi[2], t), lerpf(lo[3], hi[3], t))
		lo = hi
	return Vector3(lo[1], lo[2], lo[3])


## The rings of what is worn over the trunk of a MakeHuman body, [param grow]
## outside it: from the waist up over the shoulders, where it is lifted clear
## of them as much as it is grown, to the collar ([param neck] = 1) or to a
## wider opening for the neck.
static func _shell(look: Dictionary, grow: float, neck: float) -> Array:
	var rings := _rings(look, grow)
	var top: Array = rings.back()
	var tip: Array = rings[rings.size() - 2]
	var out := []
	for r: Array in rings:
		if float(r[0]) >= -0.035 and r != top:
			var up: Array = r.duplicate()
			up[0] = float(r[0]) + grow * smoothstep(float(tip[0]) - 0.05, float(tip[0]), float(r[0]))
			# Its foot stands out over the kilt.
			var foot := 0.014 * smoothstep(0.03, -0.03, float(r[0]))
			for k in [1, 2, 3]:
				up[k] = float(up[k]) + foot
			out.append(up)
	var rim := []
	for i in top.size():
		rim.append(lerpf(float(tip[i]), float(top[i]), neck))
	rim[0] = float(rim[0]) + grow
	out.append(rim)
	return out


## A guard hung over the shoulder, in the upper arm's own space: a dome that
## goes with the arm and holds the top of the sleeve inside it, with a rim
## of [param edge]. The sleeve's own measure is [param fit]'s "sleeve_l".
static func _shoulder_guard(gb: GeoBuilder, edge: StringName, fit: Dictionary) -> void:
	var deep := 0.0
	var wide := 0.0
	var high := 0.0
	for r: Array in fit["sleeve_l"]:
		var y := float(r[0])
		if y < -0.05:
			continue
		deep = maxf(deep, Vector2(maxf(float(r[2]), float(r[3])), y).length())
		wide = maxf(wide, Vector2(float(r[1]), y).length())
		high = maxf(high, y)
	deep += 0.012
	wide += 0.014
	high += 0.02
	var rings := [[-0.07, wide + 0.004, deep + 0.004, deep + 0.004, 0.0, 0.0, 2.0], [-0.035, wide, deep, deep, 0.0, 0.0, 2.0]]
	var sleeve := _fit_rings(fit["sleeve_l"], 0.0)
	for step: float in [0.12, 0.42, 0.68, 0.88, 0.985]:
		var k := sqrt(1.0 - step * step)
		# Round, but nowhere closer to the cloth than a finger's breadth.
		var cloth := _fit_ring_at(sleeve, high * step, 0.014)
		var sides := maxf(wide * k, float(cloth[1]))
		rings.append([high * step, sides, maxf(deep * k, float(cloth[2])), maxf(deep * k, float(cloth[3])), 0.0, 0.0, 2.0])
	rings.append([high, 0.004, 0.004, 0.004, 0.0, 0.0, 2.0])
	Sculpt.loft(gb, &"bronze", Transform3D.IDENTITY, rings, 14, Color.WHITE, 1)
	# Its hollow, lined with hide, seen when he lifts his arm: else one looks
	# out through it.
	Sculpt.inward = true
	Sculpt.loft(gb, &"hide", Transform3D.IDENTITY, rings.map(func(r: Array) -> Array:
		return [float(r[0]) - 0.003, maxf(float(r[1]) - 0.005, 0.002), maxf(float(r[2]) - 0.005, 0.002), maxf(float(r[3]) - 0.005, 0.002), 0.0, 0.0, 2.0]),
		14, Color(0.4, 0.27, 0.17), 1)
	Sculpt.inward = false
	Sculpt.loft(gb, edge, Transform3D.IDENTITY, [[-0.06, wide - 0.007, deep - 0.007, deep - 0.007, 0.0, 0.0, 2.0],
		[-0.078, wide - 0.003, deep - 0.003, deep - 0.003, 0.0, 0.0, 2.0],
		[-0.078, wide + 0.003, deep + 0.003, deep + 0.003, 0.0, 0.0, 2.0],
		[-0.069, wide + 0.009, deep + 0.009, deep + 0.009, 0.0, 0.0, 2.0],
		[-0.06, wide + 0.003, deep + 0.003, deep + 0.003, 0.0, 0.0, 2.0]], 14, Color.WHITE, 1)


## A band round the trunk at height [param y], as square at the corners as
## the trunk is ([param e], see [method Sculpt.loft_point]).
static func _band(gb: GeoBuilder, mat: StringName, y: float, w: float, df: float, db: float, col: Color = Color.WHITE, e: float = 2.3) -> void:
	Sculpt.loft(gb, mat, Transform3D.IDENTITY, [[y - 0.016, w - 0.003, df - 0.003, db - 0.003, 0, 0, e], [y, w, df, db, 0, 0, e],
		[y + 0.016, w - 0.003, df - 0.003, db - 0.003, 0, 0, e]], 22, col, 1)


static func _stud(gb: GeoBuilder, mat: StringName, at: Vector3, out: Vector3, r: float) -> void:
	var up := Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT
	var x := up.cross(out).normalized()
	var basis := Basis(x, out, x.cross(out))
	# A domed head, rounder the larger it is: a rivet is never seen near.
	var fine := r > 0.01 and Sculpt.trimmings()
	var dome := func(u: float, v: float) -> Vector3:
		var rr := r * cos(v * PI * 0.5)
		return at + basis * Vector3(cos(u * TAU) * rr, r * 0.6 * sin(v * PI * 0.5), sin(u * TAU) * rr)
	Sculpt.grid(gb, mat, 14 if fine else 6, 4 if fine else 2, dome, Color.WHITE, true, at - out * r)


## A round brooch of radius [param r] at [param at], facing [param out]: a
## domed middle in a beaded rim, of the material [param of]. (It is seen as near as a face is.)
static func _brooch(gb: GeoBuilder, at: Vector3, out: Vector3, r: float, of: StringName = &"gold") -> void:
	var up := Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT
	var x := up.cross(out).normalized()
	var basis := Basis(x, out, x.cross(out))
	# Its outline from the edge in, as [share of the radius, height].
	var rise: Array[Vector2] = [Vector2(0.94, -0.12), Vector2(1.0, 0.06), Vector2(0.93, 0.2), Vector2(0.8, 0.2), Vector2(0.72, 0.09),
		Vector2(0.6, 0.12), Vector2(0.5, 0.34), Vector2(0.28, 0.48), Vector2(0.0, 0.53)]
	var face := func(u: float, v: float) -> Vector3:
		var k := rise[clampi(roundi(v * (rise.size() - 1)), 0, rise.size() - 1)]
		var bead := 0.05 * cos(u * TAU * 9.0) if absf(k.x - 0.86) < 0.08 else 0.0
		return at + basis * Vector3(cos(u * TAU) * r * k.x, r * (k.y + bead), sin(u * TAU) * r * k.x)
	Sculpt.grid(gb, of, 18, rise.size() - 1, face, Color.WHITE, true, at - out * r)


## Trunk, neck and body armour.
static func torso(look: Dictionary, mats: Dictionary) -> ArrayMesh:
	var gb := _gb()
	var tunic: Color = look["tunic"]
	var skin: Color = look["skin"]
	var female: bool = look.get("female", false)
	# Cut to a MakeHuman body's own measurements (see MHBody), whose neck is
	# its own skin; else the sculpted figure's trunk and neck.
	var fitted: bool = look.get("fit") is Dictionary
	var rings := _rings(look, 0.0)
	var neckline: float = float(look["fit"]["neckline"]) if fitted else 0.49
	var trim: Color = look["kilt"]
	var cloth := func(u: float, v: float) -> Color:
		var y := Sculpt.loft_point(rings, u, v).y
		if y > neckline - (0.012 if fitted else 0.0):
			return trim
		return tunic.darkened(0.07 * absf(sin(u * TAU * 9.0)) * smoothstep(0.3, 0.0, y))
	# Under draped cloth (see Garment) only what is worn over it is sculpted.
	var draped := Garment.info(str(look.get("draped", "")))
	var armor: String = look["armor"]
	var plated := armor in ["bronze", "bronze_gold"]
	if draped.is_empty():
		var worn := rings if fitted else rings.slice(0, 8)
		if plated:
			# (Under plate only its neck is seen: its foot would come out over
			# the bronze about his hips when he bends.)
			worn = worn.filter(func(r: Array) -> bool: return float(r[0]) > 0.05)
		Sculpt.loft(gb, &"wool", Transform3D.IDENTITY, worn, 22, cloth)
	if not fitted:
		# The neck: as thick as a man's under a head drawn a touch large, a
		# little slimmer on a woman.
		var nk := 0.93 if female else 1.0
		Sculpt.loft(gb, &"skin", Transform3D.IDENTITY, [[0.5, 0.072 * nk, 0.066 * nk, 0.07 * nk, 0.0, 0.008, 2.0],
			[0.535, 0.066 * nk, 0.061 * nk, 0.065 * nk, 0.0, 0.006, 2.0],
			[0.61, 0.059 * nk, 0.058 * nk, 0.06 * nk, 0.0, 0.0, 2.0]], 14, skin.darkened(0.05), 2)
	# Bronze closes round the neck; hide, quilting and scales leave it room.
	var shell := _shell(look, 0.011, 1.0 if plated else 0.5) if fitted else _trunk(0.011, female).slice(1, 7)
	# Heights and sizes of the waist band and the chest band.
	var waist := _ring_at(shell, 0.004) + Vector3.ONE * 0.006 if fitted else Vector3(0.153, 0.109, 0.103)
	var chest_y := neckline * 0.525 if fitted else 0.257
	var chest := _ring_at(shell, chest_y) + Vector3.ONE * 0.006 if fitted else Vector3(0.187, 0.133, 0.116)
	var square: float = float(rings[rings.size() / 2][6]) if fitted else 2.3
	var plain := _ring_at(rings, 0.004) + Vector3.ONE * 0.008 if fitted else Vector3(0.143, 0.099, 0.093)
	var shoulder: Vector3 = Vector3(0.205, 0.43, 0.0)
	if fitted:
		var sh: Array = look["fit"].get("shoulder", [0.205, 0.43, 0.0])
		shoulder = Vector3(absf(float(sh[0])), float(sh[1]), float(sh[2]))
	# What a cloak lies on: the cloth, or the corslet over it.
	var under := str(look.get("draped", ""))
	if not draped.is_empty() and armor in Corslet.KINDS:
		Corslet.build(gb, str(look["body"]), str(look["draped"]), look)
		under = "%s+%s" % [look["draped"], armor]
		Garment.layer(under, str(look["draped"]), gb.corners(), Vector3(0.0, neckline - 0.16, 0.0))
	match armor if draped.is_empty() or plated else "worn" if armor != "none" else "none":
		"bronze", "bronze_gold":
			# A bronze corslet of front and back plates, with wide shoulder
			# pieces and a collar, after the panoply found at Dendra.
			Sculpt.loft(gb, &"bronze", Transform3D.IDENTITY, shell, 22, Color.WHITE)
			var edge: StringName = &"gold" if armor == "bronze_gold" else &"bronze_dull"
			_band(gb, edge, 0.004, waist.x, waist.y, waist.z, Color.WHITE, square)
			_band(gb, edge, chest_y, chest.x, chest.y, chest.z, Color.WHITE, square)
			if Sculpt.trimmings():
				# Rivets along both edging bands, where the plates were laced.
				for band: Array in [[0.004, waist.x, waist.y, waist.z], [chest_y, chest.x, chest.y, chest.z]]:
					for k in RIVETS:
						var t := TAU * (k + 0.5) / RIVETS
						var ring := [band[0], band[1], band[2], band[3], 0.0, 0.0, square]
						var at := Sculpt.loft_point([ring, ring], t / TAU, 0.5)
						_stud(gb, edge, at, Vector3(at.x, 0.0, at.z).normalized(), 0.007)
			if fitted:
				# A collar standing round this body's neck.
				var nr: Array = rings[rings.size() - 1]
				var r0 := maxf(float(nr[1]), (float(nr[2]) + float(nr[3])) * 0.5) + 0.002
				Sculpt.lathe_hard(gb, &"bronze", Transform3D(Basis.IDENTITY, Vector3(0, 0, float(nr[5]) + (float(nr[3]) - float(nr[2])) * 0.5)),
					PackedVector2Array([Vector2(r0 + 0.018, neckline + 0.004), Vector2(r0 + 0.005, neckline + 0.014), Vector2(r0 + 0.009, neckline + 0.032)]),
					14, Color.WHITE, 1.0)
			else:
				Sculpt.lathe_hard(gb, &"bronze", Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.008)), PackedVector2Array([Vector2(0.066, 0.515),
					Vector2(0.074, 0.55), Vector2(0.08, 0.575)]), 14, Color.WHITE, 1.05)
			# (A fitted body's shoulder guards hang on its arms: see sleeve_fit.)
			for sx: float in ([] if fitted else [-1.0, 1.0]):
				var tilt := Transform3D(Basis(Vector3(0, 0, 1), -sx * 0.42), Vector3(sx * (shoulder.x - 0.005), shoulder.y + 0.015, shoulder.z + 0.004))
				Sculpt.lathe(gb, &"bronze", tilt, PackedVector2Array([Vector2(0.098, -0.07), Vector2(0.094, -0.01), Vector2(0.066, 0.04),
					Vector2(0.0, 0.056)]), 12, Color.WHITE, 1.05)
				Sculpt.lathe_hard(gb, edge, tilt, PackedVector2Array([Vector2(0.097, -0.078), Vector2(0.101, -0.07), Vector2(0.097, -0.062)]),
					12, Color.WHITE, 1.05)
			if armor == "bronze_gold":
				# The stars on the breastplate of Achilles (Iliad 16.134).
				for i in 5:
					var at := Sculpt.loft_point(shell, 0.75 + (i - 2) * 0.045, 0.62 - absf(i - 2.0) * 0.05)
					_stud(gb, &"gold", at, Vector3(at.x * 0.6, 0.0, -1.0).normalized(), 0.015)
		"linen":
			# A quilted linen corslet, edged in the colour of the kilt.
			var quilt := func(u: float, v: float) -> Color:
				if v < 0.05 or v > 0.93:
					return trim
				var line := absf(fposmod(u * 26.0, 1.0) - 0.5) > 0.42 or absf(fposmod(v * 7.0, 1.0) - 0.5) > 0.44
				return LINEN.darkened(0.3) if line else LINEN
			Sculpt.loft(gb, &"wool", Transform3D.IDENTITY, shell, 26, quilt)
		"leather":
			var hide := func(u: float, v: float) -> Color:
				if v < 0.06 or v > 0.93 or absf(fposmod(v * 4.0, 1.0) - 0.5) > 0.46:
					return LEATHER_DARK
				return LEATHER.darkened(0.15 * Sculpt.noise(floorf(u * 8.0), floorf(v * 4.0)))
			Sculpt.loft(gb, &"hide", Transform3D.IDENTITY, shell, 22, hide)
			for i in 8:
				var at := Sculpt.loft_point(shell, (i + 0.5) / 8.0, 0.5)
				_stud(gb, &"bronze", at, Vector3(at.x, 0.0, at.z).normalized(), 0.016)
		"worn":
			pass
		"scale":
			Sculpt.loft(gb, &"bronze_scale", Transform3D.IDENTITY, shell, 22, Color.WHITE)
			_band(gb, &"hide", 0.004, waist.x, waist.y, waist.z, LEATHER_DARK, square)
		_:
			# A belt over the plain tunic.
			if draped.is_empty():
				_band(gb, &"hide", 0.004, plain.x, plain.y, plain.z, LEATHER, square)
				_stud(gb, &"bronze_dull", Vector3(0.0, 0.004, -plain.y), Vector3(0, 0, -1), 0.016)
			elif draped.get("kind", "") != "smock":
				_girdle(gb, draped["belt"])
	var cloak: Variant = look["cloak"]
	if cloak is Array:
		var cc := Humanoid._color(cloak)
		# Hung from the shoulders, pinned at the breast, falling in folds.
		var lift := neckline - 0.49
		var wide := (shoulder.x + 0.02) / 0.225 if fitted else 1.0
		# (Draped cloth stands off him further than a sculpted tunic did.)
		var over := _shell(look, 0.02 if draped.is_empty() else 0.036, 1.0) if fitted else _rings(look, 0.02)
		var from_collar: bool = fitted and plated
		var fall := func(u: float, v: float) -> Vector3:
			var a := (u - 0.5) * lerpf(1.0 if from_collar else 2.5, 2.9, v)
			var r := (lerpf(0.19, 0.3, v) + 0.014 * sin(a * 11.0) * v) * wide
			var out := cos(a) * r * lerpf(0.5, 0.75, v)
			if from_collar:
				# Over bronze it lies on the plate from the collar down and
				# falls from there, inside the shoulder guards.
				var y := lerpf(float(over.back()[0]) + 0.004, -0.46, v)
				var plate := _ring_at(over, y)
				var free := smoothstep(0.12, 0.45, v)
				# (The plate is squarer than round: see Sculpt.loft_point.)
				var on := Vector3(signf(a) * pow(absf(sin(a)), 2.0 / square) * (plate.x + 0.006), y, pow(cos(a), 2.0 / square) * (plate.z + 0.012))
				return on.lerp(Vector3(sin(a) * r, y, 0.03 + out), free)
			return Vector3(sin(a) * r, lerpf(0.5 + lift, -0.46, v) - 0.03 * cos(a) * (1.0 - v), 0.03 + out)
		var fold := func(u: float, v: float) -> Color:
			return cc.darkened(0.1 + 0.16 * v + 0.1 * absf(sin((u - 0.5) * 16.0)))
		if not draped.is_empty():
			_mantle(gb, cc, under, shoulder, neckline, StringName(str(look.get("pins", "gold"))))
		else:
			Sculpt.grid(gb, &"cloak", Sculpt._nb(14), Sculpt._nb(14 if from_collar else 10), fall, fold, false, Vector3(0, 0.1, 0))
			var y0 := 0.66 if not fitted else 0.76
			var y1 := 0.73 if not fitted else 0.88
			for sx: float in ([] if from_collar else [-1.0, 1.0]):
				var yoke := func(u: float, v: float) -> Vector3:
					return Sculpt.loft_point(over, 0.25 + sx * (0.25 - v * 0.47), lerpf(y0, y1, u))
				Sculpt.grid(gb, &"wool_2s", 3, 4, yoke, cc, false, Vector3(0, 0.3, 0))
			var pin := _ring_at(over, neckline - 0.02).y + 0.005 if fitted else 0.105
			_stud(gb, &"gold", Vector3(0.0, neckline - 0.02, -pin), Vector3(0, 0.3, -1).normalized(), 0.02)
	return Sculpt.mesh_with_lods(gb, mats)


## A cloak worn over a draped garment [param key]: laid over both shoulders,
## pinned to the cloth before each, and falling behind in folds that start at
## the pins.
static func _mantle(gb: GeoBuilder, dye: Color, key: String, shoulder: Vector3, neckline: float, pins_of: StringName = &"gold") -> void:
	var nu := Sculpt._nb(30)
	var nv := Sculpt._nb(20)
	var cols := nu + 1
	# Clear of the cloth, or of the corslet over it.
	var clear := Garment.beyond if key.contains("+") else Garment.over
	var points := PackedVector3Array()
	points.resize(cols * (nv + 1))
	for j in nv + 1:
		for i in cols:
			var s := (float(i) / nu - 0.5) * 2.0
			var v := float(j) / nv
			# Along the top it goes from pin to pin round the back of the neck.
			var top := Vector3(s * (shoulder.x - 0.062), neckline + 0.012 - 0.035 * s * s, 0.08 - 0.155 * absf(s * s * s))
			var back := Vector3(s * (shoulder.x - 0.012), neckline - 0.13 - 0.03 * (1.0 - s * s), 0.1 - 0.035 * s * s)
			var a := s * lerpf(1.15, 1.35, v)
			var r := lerpf(0.2, 0.33, v)
			var gather := 0.024 * v * sin(s * 13.0 + 0.7 * sin(s * 5.0)) + 0.008 * v * sin(s * 31.0)
			var hang := Vector3(sin(a) * (r + gather), lerpf(neckline, -0.5, v) + 0.012 * sin(s * 6.0) * v,
				0.045 + cos(a) * (r * lerpf(0.5, 0.72, v) + gather))
			points[j * cols + i] = top.lerp(back, smoothstep(0.0, 0.15, v)).lerp(hang, smoothstep(0.12, 0.4, v))
	# Let down upon the shoulders, which slope: no more than 9 cm.
	for i in cols:
		var fell := 0.0
		while fell < 0.09:
			var p := points[i] - Vector3(0.0, fell + 0.006, 0.0)
			if (clear.call(key, p, 0.007 if key.contains("+") else 0.011) as Vector3).distance_to(p) > 0.001:
				break
			fell += 0.006
		for j in nv + 1:
			points[j * cols + i].y -= fell * smoothstep(0.3, 0.0, float(j) / nv)
	# Laid on the cloth beneath, and evened, till it does both.
	for round_ in 3:
		for i in points.size():
			points[i] = clear.call(key, points[i], 0.009 if key.contains("+") else 0.013)
		var was := points.duplicate()
		for j in range(1, nv):
			for i in range(1, nu):
				var k := j * cols + i
				points[k] = was[k] * 0.4 + (was[k - 1] + was[k + 1] + was[k - cols] + was[k + cols]) * 0.15
		# (Its edges are evened along themselves: a hem runs smooth.)
		for i in range(1, nu):
			points[i] = was[i] * 0.4 + (was[i - 1] + was[i + 1]) * 0.3
		for j in range(1, nv):
			for k: int in [j * cols, j * cols + nu]:
				points[k] = was[k] * 0.4 + (was[k - cols] + was[k + cols]) * 0.3
	# Gathered into its pins: the corners are drawn together under them, and
	# pleats run out from there.
	var pins := PackedVector3Array([points[1], points[nu - 1]])
	for j in nv + 1:
		for i in cols:
			var s := (float(i) / nu - 0.5) * 2.0
			var pin := pins[0] if s < 0.0 else pins[1]
			var off := Vector2((1.0 - absf(s)) * 1.1, float(j) / nv * 2.6)
			var held := smoothstep(0.55, 0.05, off.length())
			var p := points[j * cols + i]
			var pleat := 0.006 * sin(atan2(off.y, off.x) * 9.0) * smoothstep(0.0, 0.25, off.length()) * held
			points[j * cols + i] = pin + (p - pin) * lerpf(1.0, 0.2, held) + (p - Vector3(0.0, p.y, 0.02)).normalized() * pleat
			if key.contains("+"):
				points[j * cols + i] = clear.call(key, points[j * cols + i], 0.005)
	var fall := func(u: float, v: float) -> Vector3:
		return points[clampi(roundi(v * nv), 0, nv) * cols + clampi(roundi(u * nu), 0, nu)]
	var fold := func(u: float, v: float) -> Color:
		var s := (u - 0.5) * 2.0
		if v > 0.965 or absf(s) > 0.975:
			return dye.lightened(0.18)
		return dye.darkened(0.06 + 0.2 * maxf(-sin(s * 13.0 + 0.7 * sin(s * 5.0)), 0.0) * smoothstep(0.05, 0.4, v))
	Sculpt.grid(gb, &"cloak", nu, nv, fall, fold, false, Vector3(0, 0.1, 0))
	for pin in pins:
		_brooch(gb, pin + Vector3(0, 0.002, -0.004), Vector3(signf(pin.x) * 0.25, 0.75, -0.8).normalized(), 0.0165, pins_of)


## The belt that gathers a draped garment: [param ring] is [y, w, df, db, z, e]
## as the cloth was girt (see tools/makehuman/bake_clothes.py). Its end hangs
## from the knot.
static func _girdle(gb: GeoBuilder, ring: Array) -> void:
	var y := float(ring[0])
	var grow := 0.0035
	var at := func(h: float, out: float) -> Array:
		return [y + h, float(ring[1]) + out, float(ring[2]) + out, float(ring[3]) + out, 0.0, float(ring[4]), float(ring[5])]
	Sculpt.loft(gb, &"hide", Transform3D.IDENTITY, [at.call(-0.019, -0.008), at.call(-0.017, grow), at.call(-0.013, grow + 0.0022),
		at.call(0.013, grow + 0.0022), at.call(0.017, grow), at.call(0.019, -0.008)], 26, LEATHER, 1)
	var front := float(ring[4]) - float(ring[2]) - grow
	_stud(gb, &"bronze_dull", Vector3(0.012, y, front - 0.001), Vector3(0, 0, -1), 0.017)
	var tail := func(u: float, v: float) -> Vector3:
		return Vector3(-0.012 - 0.012 * v + (u - 0.5) * 0.024 * (1.0 - 0.2 * v), y + 0.004 - 0.17 * v, front - 0.007 - 0.012 * sin(v * 2.2))
	Sculpt.grid(gb, &"hide", 2, 6, tail, LEATHER.darkened(0.08), false, Vector3(0, 0, 1.0))


## Hips: the kilt or robe, and the skirt of the armour over it.
static func pelvis(look: Dictionary, mats: Dictionary, hang: Callable = Callable()) -> ArrayMesh:
	var gb := _gb()
	var kilt: Color = look["kilt"]
	var robe: bool = look["robe"]
	var hem := -0.86 if robe else -0.37
	var flare := 0.235 if robe else 0.2
	# On a MakeHuman body (see MHBody): as wide as its waist and hips, the
	# kilt's hem a hand above the knee, the robe's above the ankle.
	var fit: Variant = look.get("fit")
	var xf := Transform3D.IDENTITY
	if fit is Dictionary:
		var w: Array = fit["waist"]
		var seat: Array = fit["seat"]
		var kx := maxf(float(w[0]) + 0.014, float(seat[0]) + 0.006) / 0.15
		var front := maxf(float(w[1]), float(seat[1])) + 0.012
		var back := maxf(float(w[2]), float(seat[2])) + 0.012
		var kz := (front + back) * 0.5 / (0.15 * 0.82)
		xf = Transform3D(Basis.from_scale(Vector3(kx, 1.0, kz)), Vector3(0.0, 0.0, (back - front) * 0.5))
		hem = float(fit["ankle_y"]) + 0.06 if robe else float(fit["knee_y"]) + 0.1
	var armoured: bool = str(look["armor"]) != "none"
	var skirt := func(u: float, v: float) -> Vector3:
		if v < 0.08:
			return Vector3(cos(u * TAU) * 0.05, 0.07, sin(u * TAU) * 0.04)
		var t := (v - 0.08) / 0.92
		# Folds: broad ones falling from the girdle, deepening toward the hem,
		# finer ones between them, and a hem that is never quite even.
		var folds := 0.07 * sin(u * TAU * 9.0 + 0.6 * sin(u * TAU * 2.0)) + 0.025 * sin(u * TAU * 21.0)
		var r := lerpf(0.15, flare * (1.12 if robe else 1.0), pow(t, 0.5 if robe else 0.8)) * (1.0 + folds * t * (1.0 if robe else 0.6))
		if armoured:
			# Its girdle is under the corslet.
			r *= lerpf(0.88, 1.0, smoothstep(0.1, 0.35, t))
		# A robe hangs full enough to walk in.
		var y := lerpf(0.05, hem, t) + 0.012 * sin(u * TAU * 5.0) * t * (1.0 if robe else 0.0)
		return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r * (1.0 if robe else 0.82))
	var skirt_col := func(u: float, v: float) -> Color:
		if v > 0.93:
			return kilt.lightened(0.45)
		if v > 0.84 and v < 0.88:
			return kilt.darkened(0.35)
		# Shade in the hollows of the folds, light on their ridges.
		var fold := sin(u * TAU * 9.0 + 0.6 * sin(u * TAU * 2.0))
		return kilt.darkened(0.14 * maxf(-fold, 0.0) * v).lightened(0.05 * maxf(fold, 0.0) * v)
	Sculpt.grid(gb, &"wool", Sculpt._nb(28), Sculpt._nb(10), skirt, skirt_col, true, null, xf)
	# Shade inside the skirt, so the hem does not look hollow from below. (One
	# that is lifted by his thighs would show it: there it is up between them.)
	var shade := hem + 0.05 if not hang.is_valid() else -0.02
	var wide := flare if not hang.is_valid() else 0.13
	var under := func(u: float, v: float) -> Vector3:
		return Vector3(cos(u * TAU) * wide * 0.96 * v, shade, sin(u * TAU) * wide * 0.8 * v)
	Sculpt.grid(gb, &"dark", 10, 1, under, Color.WHITE, true, Vector3(0, shade + 1.0, 0), xf)
	match str(look["armor"]):
		"bronze", "bronze_gold":
			# Hoops of bronze hung from the corslet.
			for i in 3:
				var y := 0.02 - i * 0.075
				var r := 0.168 + i * 0.016
				Sculpt.lathe_hard(gb, &"bronze", xf, PackedVector2Array([Vector2(r + 0.012, y - 0.092), Vector2(r + 0.014, y - 0.085),
					Vector2(r, y), Vector2(r - 0.004, y + 0.004)]), 22, Color.WHITE, 0.84)
		"linen", "leather", "scale":
			# Strips of stiffened linen or leather.
			var leather := str(look["armor"]) != "linen"
			var base := LEATHER if leather else LINEN
			var strips := func(u: float, v: float) -> Vector3:
				var r := 0.158 + v * 0.03
				var notch := 0.0 if absf(fposmod(u * 14.0, 1.0) - 0.5) < 0.4 else 0.6
				return Vector3(cos(u * TAU) * r, 0.03 - v * 0.2 * (1.0 - notch * v), sin(u * TAU) * r * 0.83)
			var strips_col := func(u: float, _v: float) -> Color:
				if absf(fposmod(u * 14.0, 1.0) - 0.5) > 0.4:
					return base.darkened(0.45)
				return base.darkened(0.1 * (int(floorf(u * 14.0)) % 2))
			Sculpt.grid(gb, &"hide" if leather else &"wool", Sculpt._nb(28), 3, strips, strips_col, true, null, xf)
	return Sculpt.mesh_with_lods(gb, mats, hang)


## The same on a MakeHuman body, hung on the bones round its hips (see
## [Skirts] and [method Garment.hang]) in its skeleton's space: a thigh that is
## lifted lifts the kilt and the bronze over it.
static func pelvis_hung(look: Dictionary, mats: Dictionary) -> ArrayMesh:
	return pelvis(look, mats, Garment.hang.bind(str(look["body"]), bool(look["robe"])))


## Upper arm (with its sleeve) or forearm (with hand and bracer); the
## [param left] matters only to what is cut to a MakeHuman body's forearm.
static func arm(look: Dictionary, upper: bool, mats: Dictionary, relaxed: bool = false, bare: bool = false, left: bool = false) -> ArrayMesh:
	var gb := _gb()
	var skin: Color = look["skin"]
	var fit: Variant = look.get("fit")
	if fit is Dictionary:
		# A MakeHuman body's arm is its own skin (see MHBody): only the
		# sleeve or the bracer, cut to it.
		if look.get("body", "") == MHBody.INFANT:
			# (A small child goes with his arms and feet bare.)
			pass
		elif upper:
			sleeve_fit(gb, look, fit)
		else:
			bracer_fit(gb, look, fit, str(look["body"]), left)
		return Sculpt.mesh_with_lods(gb, mats)
	if upper:
		# The elbow, the biceps swelling in front and the triceps behind, the
		# deltoid capping the shoulder.
		Sculpt.loft(gb, &"skin", Transform3D.IDENTITY, [[-0.31, 0.02, 0.02, 0.02, 0, 0, 2], [-0.29, 0.04, 0.04, 0.043, 0, 0, 2],
			[-0.26, 0.044, 0.044, 0.048, 0, 0, 2], [-0.2, 0.047, 0.053, 0.05, 0, 0, 2], [-0.14, 0.051, 0.062, 0.055, 0, -0.004, 2],
			[-0.08, 0.055, 0.058, 0.06, 0, 0, 2], [-0.02, 0.064, 0.06, 0.062, 0, 0, 2], [0.03, 0.058, 0.057, 0.058, 0, 0, 2],
			[0.062, 0.02, 0.02, 0.02, 0, 0, 2]], 12, skin, 2)
		var cuff := -0.25 if look["robe"] else -0.13
		var edge: Color = look["kilt"]
		var cloth: Color = look["tunic"]
		var sleeve := func(_u: float, v: float) -> Color:
			return edge if v < 0.12 else cloth
		Sculpt.loft(gb, &"wool", Transform3D.IDENTITY, [[cuff, 0.066, 0.068, 0.066, 0, 0, 2], [cuff + 0.02, 0.063, 0.066, 0.064, 0, 0, 2],
			[-0.03, 0.069, 0.069, 0.067, 0, 0, 2], [0.04, 0.062, 0.064, 0.064, 0, 0, 2], [0.07, 0.022, 0.022, 0.022, 0, 0, 2]], 10, sleeve, 2)
	else:
		forearm(gb, look, relaxed, relaxed, not bare)
	return Sculpt.mesh_with_lods(gb, mats)


## Measured rings [y, w, df, db, x, z, e] of a MakeHuman body (see MHBody),
## grown by [param grow], lowest first.
static func _fit_rings(rings: Array, grow: float) -> Array:
	var out := []
	for r: Array in rings:
		out.append([float(r[0]), float(r[1]) + grow, float(r[2]) + grow, float(r[3]) + grow, float(r[4]), float(r[5]), float(r[6])])
	out.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return out


## A ring of [param rings] at height [param y], grown by [param grow].
static func _fit_ring_at(rings: Array, y: float, grow: float) -> Array:
	var d := _ring_at(rings, y)
	return [y, d.x + grow, d.y + grow, d.z + grow, 0.0, 0.0, 2.0]


## The sleeve on a MakeHuman body's upper arm: from the cuff to over the
## shoulder, a little loose about the arm.
static func sleeve_fit(gb: GeoBuilder, look: Dictionary, fit: Dictionary) -> void:
	var arm := _fit_rings(fit["sleeve_l"], 0.0)
	var cuff := -0.25 if look["robe"] else -0.13
	var rings := [_fit_ring_at(arm, cuff, 0.008), _fit_ring_at(arm, cuff + 0.02, 0.004)]
	for r: Array in arm:
		if float(r[0]) > cuff + 0.035:
			rings.append([r[0], float(r[1]) + 0.004, float(r[2]) + 0.004, float(r[3]) + 0.004, 0.0, 0.0, 2.0])
	var edge: Color = look["kilt"]
	var cloth: Color = look["tunic"]
	var sleeve := func(_u: float, v: float) -> Color:
		return edge if v < 0.12 else cloth
	Sculpt.loft(gb, &"wool", Transform3D.IDENTITY, rings, 10, sleeve, 2)
	if str(look["armor"]) in ["bronze", "bronze_gold"]:
		_shoulder_guard(gb, &"gold" if look["armor"] == "bronze_gold" else &"bronze_dull", fit)


## How a strap or a plate stands off the skin from its one edge to the other:
## metres along the arm from the nearer edge, and metres out. The edges are
## rolled, and turn in under the skin so that no one looks into it.
const BAND_EDGE: Array[Vector2] = [Vector2(-0.003, -0.007), Vector2(-0.003, 0.0022), Vector2(0.0, 0.0042),
	Vector2(0.004, 0.0044), Vector2(0.007, 0.0028)]


## The bracer on a MakeHuman body's forearm: bronze from wrist to near the
## elbow with the bronze corslet, else a leather band at the wrist. It lies on
## the skin all the way round, as it is there and not as an ellipse has it.
static func bracer_fit(gb: GeoBuilder, look: Dictionary, fit: Dictionary, body: String, left: bool) -> void:
	var fore := _fit_rings(fit["bracer_l"], 0.0)
	var bronze: bool = look.get("armor", "none") in ["bronze", "bronze_gold"]
	var lo: float = fore[1][0]
	var hi: float = fore[fore.size() - 2][0] if bronze else fore[2][0] + 0.006
	# [height, metres out] from the wrist up.
	var rings: Array[Vector2] = []
	for p in BAND_EDGE:
		rings.append(Vector2(lo + p.x, p.y))
	var between := 5 if bronze else 2
	for i in between:
		rings.append(Vector2(lerpf(lo, hi, (i + 1.0) / (between + 1.0)), 0.003))
	for i in range(BAND_EDGE.size() - 1, -1, -1):
		rings.append(Vector2(hi - BAND_EDGE[i].x, BAND_EDGE[i].y))
	var round_it: Array[PackedVector2Array] = []
	for r in rings:
		round_it.append(MHBody.arm_round(body, clampf(r.x, lo, hi), left))
	var last := rings.size() - 1
	var pos := func(u: float, v: float) -> Vector3:
		var i := clampi(roundi(v * last), 0, last)
		var way := Vector2(cos(u * TAU), sin(u * TAU))
		var line := round_it[i]
		var mid := Vector2.ZERO
		for p in line:
			mid += p / line.size()
		var out := mid
		for k in line.size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(mid, mid + way * 0.3, line[k], line[k + 1])
			if hit != null:
				out = hit
				break
		out += way * rings[i].y
		return Vector3(out.x, rings[i].x, out.y)
	# The leather is worn pale at its edges and dark in the groove beside them.
	var hide := func(_u: float, v: float) -> Color:
		var i := clampi(roundi(v * last), 0, last)
		var groove := i == BAND_EDGE.size() - 1 or i == last - BAND_EDGE.size() + 1
		return LEATHER_DARK.darkened(0.35) if groove else (LEATHER_DARK.lerp(LEATHER, 0.55) if rings[i].y > 0.004 else LEATHER_DARK.lerp(LEATHER, 0.2))
	if bronze:
		Sculpt.grid(gb, &"bronze", Sculpt._nb(14), last, pos, Color.WHITE)
	else:
		Sculpt.grid(gb, &"hide", Sculpt._nb(14), last, pos, hide)


## Sandals and greaves on a MakeHuman body's shin and foot, which are its
## own skin (see MHBody).
static func leg_fit(gb: GeoBuilder, look: Dictionary, fit: Dictionary) -> void:
	var sole: Dictionary = fit["sole_l"]
	var heel: float = sole["heel"]
	var toe: float = sole["toe"]
	var sa := (heel - toe) / 0.27
	var sw := float(sole["width"]) / 0.108
	var ground: float = sole["ground_y"]
	var x: float = sole["x"]
	var fwd := Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(sw, sa, sw))
	var z0 := heel - 0.08 * sa
	var outline := PackedVector2Array([Vector2(0.0, -0.08), Vector2(0.04, -0.066), Vector2(0.046, 0.0), Vector2(0.054, 0.1),
		Vector2(0.044, 0.17), Vector2(0.0, 0.19)])
	Sculpt.lathe(gb, &"hide", Transform3D(fwd, Vector3(x, ground + 0.009, z0)), outline, 10, LEATHER_DARK, 0.2, 2)
	# The strap over the instep, and the one round the ankle.
	Sculpt.lathe_hard(gb, &"hide", Transform3D(fwd, Vector3(x, ground + 0.04, z0)), PackedVector2Array([Vector2(0.049, 0.07),
		Vector2(0.051, 0.082), Vector2(0.049, 0.094)]), 10, LEATHER, 0.7)
	var shin := _fit_rings(fit["greave_l"], 0.0)
	var ankle: float = sole["ankle_y"]
	var a := _ring_at(shin, ankle + 0.04) + Vector3.ONE * 0.004
	_band(gb, &"hide", ankle + 0.04, a.x, a.y, a.z, LEATHER)
	if look["greaves"]:
		# Bronze greaves: the "well-greaved Achaeans".
		var rings := []
		for r: Array in shin:
			rings.append([r[0], float(r[1]) + 0.005, float(r[2]) + 0.005, float(r[3]) + 0.005, 0.0, 0.0, 2.0])
		Sculpt.loft(gb, &"bronze", Transform3D.IDENTITY, rings, 10, Color.WHITE, 2)
	else:
		var c := _ring_at(shin, ankle + 0.1) + Vector3.ONE * 0.004
		_band(gb, &"hide", ankle + 0.1, c.x, c.y, c.z, LEATHER)


## A hand closed round a grip that runs along Z through the origin (see
## [method hand]), on its own: set on a weapon's grip and turned with it at
## the wrist, so the shaft always lies in the fingers.
static func fist(look: Dictionary, mats: Dictionary) -> ArrayMesh:
	var gb := _gb()
	hand(gb, look.get("skin", Color(0.7, 0.5, 0.36)), Vector3.ZERO)
	return Sculpt.mesh_with_lods(gb, mats)


## A forearm with its hand and bracer, hanging down -Y from the elbow. Also
## used for the first-person arms.
static func forearm(gb: GeoBuilder, look: Dictionary, open: bool = false, relaxed: bool = false, with_hand: bool = true) -> void:
	var skin: Color = look.get("skin", Color(0.7, 0.5, 0.36))
	# Full below the elbow where the muscles lie, tapering to a wrist wider
	# than it is deep.
	Sculpt.loft(gb, &"skin", Transform3D.IDENTITY, [[-0.272, 0.012, 0.012, 0.012, 0, 0, 2], [-0.25, 0.031, 0.024, 0.026, 0, 0, 2],
		[-0.21, 0.034, 0.028, 0.03, 0, 0, 2], [-0.15, 0.04, 0.036, 0.038, 0, 0, 2], [-0.09, 0.048, 0.045, 0.047, 0, 0, 2],
		[-0.04, 0.051, 0.049, 0.05, 0, 0, 2], [0.0, 0.046, 0.046, 0.047, 0, 0, 2], [0.03, 0.02, 0.02, 0.02, 0, 0, 2]], 12, skin, 2)
	if not with_hand:
		pass
	elif open:
		# Relaxed, a hand hanging at rest curls its fingers about halfway.
		open_hand(gb, skin, Vector3(0.0, -0.3, -0.008), 0.05 if relaxed else 0.018)
	else:
		hand(gb, skin, Vector3(0.0, -0.3, -0.008))
	if look.get("armor", "none") in ["bronze", "bronze_gold"]:
		Sculpt.loft(gb, &"bronze", Transform3D.IDENTITY, [[-0.235, 0.036, 0.034, 0.036, 0, 0, 2], [-0.225, 0.04, 0.038, 0.04, 0, 0, 2],
			[-0.15, 0.047, 0.045, 0.047, 0, 0, 2], [-0.07, 0.055, 0.053, 0.056, 0, 0, 2], [-0.06, 0.052, 0.05, 0.053, 0, 0, 2]], 10, Color.WHITE, 1)
	else:
		Sculpt.loft(gb, &"hide", Transform3D.IDENTITY, [[-0.235, 0.033, 0.031, 0.033, 0, 0, 2], [-0.225, 0.037, 0.035, 0.037, 0, 0, 2],
			[-0.16, 0.044, 0.042, 0.044, 0, 0, 2], [-0.15, 0.041, 0.039, 0.041, 0, 0, 2]], 10, LEATHER_DARK, 1)


## A hand closed round a shaft that runs along Z through [param at]: the
## back of the hand and its knuckles on top (toward the wrist, +Y) and to
## the outside (+X), four fingers wrapped round under the shaft with their
## tips pressed into the palm, and the thumb laid over the first finger.
## Index finger at -Z, little finger at +Z.
static func hand(gb: GeoBuilder, skin: Color, at: Vector3) -> void:
	# Drawn a little large about the grip, as hands are in a heroic style,
	# so that they read at a glance.
	var big := func(q: Vector3) -> Vector3:
		return at + (q - at) * 1.12
	var shaft := 0.017
	var knuckle := skin * Color(0.92, 0.82, 0.78)
	# The palm and the back of the hand: a broad, slightly cupped block.
	var palm := func(u: float, v: float) -> Vector3:
		var th := PI * v
		var q := Vector3(sin(th) * cos(u * TAU) * 0.03, -cos(th) * 0.027, sin(th) * sin(u * TAU) * 0.045)
		# Flatter across the back, fuller at the heel of the hand.
		q.x *= 1.0 - 0.25 * smoothstep(0.0, 0.03, q.x)
		return big.call(at + Vector3(0.004, 0.03, 0.002) + q)
	var palm_col := func(u: float, v: float) -> Color:
		# The tendons and knuckle ridge on the back of the hand.
		var back := cos(u * TAU) > 0.5
		return skin.darkened(0.06) if back and v < 0.35 else skin
	Sculpt.grid(gb, &"skin", 12, 8, palm, palm_col, true, null)
	# Fingers: each wrapped round the shaft from its knuckle on the back of
	# the hand to its tip in the palm, thicker at the joints.
	var widths := [0.0092, 0.0096, 0.009, 0.0078]
	var sweeps := [4.05, 4.25, 4.05, 3.7]
	for k in 4:
		var r: float = widths[k]
		var sweep: float = sweeps[k]
		var z := -0.03 + k * 0.02
		var ring := shaft + r
		var start := 0.42
		var finger := func(u: float, v: float) -> Vector3:
			var th := start - sweep * v
			var radial := Vector3(cos(th), sin(th), 0.0)
			var joints := 0.13 * (exp(-pow(v / 0.08, 2.0)) + exp(-pow((v - 0.46) / 0.07, 2.0)) + exp(-pow((v - 0.76) / 0.06, 2.0)))
			var rr := r * (1.0 - 0.28 * v + joints)
			return big.call(at + radial * ring + (radial * cos(u * TAU) + Vector3(0, 0, 1) * sin(u * TAU)) * rr + Vector3(0, 0, z))
		var finger_col := func(u: float, v: float) -> Color:
			var outer := cos(u * TAU) > 0.3
			if outer and (absf(v - 0.46) < 0.035 or absf(v - 0.76) < 0.03):
				return knuckle
			# The nail, pale on the last joint.
			if outer and v > 0.86:
				return skin.lightened(0.18)
			return skin
		Sculpt.grid(gb, &"skin", 8, 12, finger, finger_col, true, null)
		var tip_th := start - sweep
		var tip_at := at + Vector3(cos(tip_th), sin(tip_th), 0.0) * ring + Vector3(0, 0, z)
		var tip := func(u: float, v: float) -> Vector3:
			var th := PI * v
			return big.call(tip_at + Vector3(sin(th) * cos(u * TAU), -cos(th), sin(th) * sin(u * TAU)) * r * 0.74)
		Sculpt.grid(gb, &"skin", 6, 4, tip, skin, true, null)
	# The thumb: from the heel of the hand down over the first finger.
	var base := at + Vector3(-0.018, 0.034, -0.036)
	var end := at + Vector3(-0.03, -0.004, -0.014)
	var thumb := func(u: float, v: float) -> Vector3:
		var c := base.lerp(end, v) + Vector3(-0.006 * sin(PI * v), 0.0, -0.004 * sin(PI * v))
		var dir := (end - base).normalized()
		var side := dir.cross(Vector3(0, 0, 1)).normalized()
		var up := side.cross(dir)
		var rr := 0.0115 * (1.0 - 0.25 * v + 0.12 * exp(-pow((v - 0.55) / 0.08, 2.0)))
		return big.call(c + (side * cos(u * TAU) + up * sin(u * TAU)) * rr)
	Sculpt.grid(gb, &"skin", 8, 8, thumb, skin, true, null)
	var thumb_tip := func(u: float, v: float) -> Vector3:
		var th := PI * v
		return big.call(end + Vector3(sin(th) * cos(u * TAU), -cos(th), sin(th) * sin(u * TAU)) * 0.0088)
	Sculpt.grid(gb, &"skin", 6, 4, thumb_tip, skin.lightened(0.05), true, null)


## An open hand laid flat on something (a mouth, a brow): the palm faces -X
## and its surface lies about 3 cm from [param at]; the fingers run on past
## the knuckles (-Y, away from the wrist), a little curled toward the palm,
## and the thumb lies along the side at -Z. Index finger at -Z.
static func open_hand(gb: GeoBuilder, skin: Color, at: Vector3, curl: float = 0.018) -> void:
	var big := func(q: Vector3) -> Vector3:
		return at + (q - at) * 1.12
	var knuckle := skin * Color(0.92, 0.82, 0.78)
	var palm := func(u: float, v: float) -> Vector3:
		var th := PI * v
		var q := Vector3(sin(th) * cos(u * TAU) * 0.026, -cos(th) * 0.034, sin(th) * sin(u * TAU) * 0.044)
		q.x *= 1.0 - 0.3 * smoothstep(0.0, 0.026, q.x)
		return big.call(at + Vector3(0.0, 0.03, 0.0) + q)
	var palm_col := func(u: float, v: float) -> Color:
		return skin.darkened(0.06) if cos(u * TAU) > 0.5 and v < 0.4 else skin
	Sculpt.grid(gb, &"skin", 12, 8, palm, palm_col, true, null)
	var widths := [0.0088, 0.0092, 0.0087, 0.0075]
	var lengths := [0.074, 0.082, 0.077, 0.062]
	for k in 4:
		var r: float = widths[k]
		var length: float = lengths[k]
		var z := -0.03 + k * 0.02
		var root := at + Vector3(-0.004, 0.0, z * 1.05)
		# Along the finger: straight out, the last joints curling in toward the palm.
		var centre := func(v: float) -> Vector3:
			return root + Vector3(-curl * v * v, -length * v * (1.0 - curl * 2.5 * v), z * 0.12 * v)
		var finger := func(u: float, v: float) -> Vector3:
			var c: Vector3 = centre.call(v)
			var joints := 0.12 * (exp(-pow(v / 0.08, 2.0)) + exp(-pow((v - 0.5) / 0.07, 2.0)) + exp(-pow((v - 0.78) / 0.06, 2.0)))
			var rr := r * (1.0 - 0.25 * v + joints)
			return big.call(c + Vector3(cos(u * TAU) * rr * 0.85, 0.0, sin(u * TAU) * rr))
		var finger_col := func(u: float, v: float) -> Color:
			var back := cos(u * TAU) > 0.3
			if back and (absf(v - 0.5) < 0.035 or absf(v - 0.78) < 0.03):
				return knuckle
			if back and v > 0.86:
				return skin.lightened(0.18)
			return skin
		Sculpt.grid(gb, &"skin", 8, 10, finger, finger_col, true, null)
		var tip_at: Vector3 = centre.call(1.0)
		var tip := func(u: float, v: float) -> Vector3:
			var th := PI * v
			return big.call(tip_at + Vector3(sin(th) * cos(u * TAU) * 0.85, -cos(th), sin(th) * sin(u * TAU)) * r * 0.75)
		Sculpt.grid(gb, &"skin", 6, 4, tip, skin, true, null)
	# The thumb, out along the side of the hand.
	var base := at + Vector3(-0.012, 0.036, -0.04)
	var end := at + Vector3(-0.02, -0.02, -0.062)
	var thumb := func(u: float, v: float) -> Vector3:
		var c := base.lerp(end, v)
		var dir := (end - base).normalized()
		var side := dir.cross(Vector3(1, 0, 0)).normalized()
		var up := side.cross(dir)
		var rr := 0.011 * (1.0 - 0.25 * v + 0.12 * exp(-pow((v - 0.55) / 0.08, 2.0)))
		return big.call(c + (side * cos(u * TAU) + up * sin(u * TAU)) * rr)
	Sculpt.grid(gb, &"skin", 8, 8, thumb, skin, true, null)
	var thumb_tip := func(u: float, v: float) -> Vector3:
		var th := PI * v
		return big.call(end + Vector3(sin(th) * cos(u * TAU), -cos(th), sin(th) * sin(u * TAU)) * 0.0085)
	Sculpt.grid(gb, &"skin", 6, 4, thumb_tip, skin.lightened(0.05), true, null)


## Thigh, or shin with foot, sandal and greave.
static func leg(look: Dictionary, upper: bool, mats: Dictionary) -> ArrayMesh:
	var gb := _gb()
	var skin: Color = look["skin"]
	var fit: Variant = look.get("fit")
	if fit is Dictionary and not upper:
		if look.get("body", "") != MHBody.INFANT:
			leg_fit(gb, look, fit)
		return Sculpt.mesh_with_lods(gb, mats)
	if upper:
		# The knee, the long muscles of the thigh swelling in front and behind.
		Sculpt.loft(gb, &"skin", Transform3D.IDENTITY, [[-0.482, 0.001, 0.001, 0.001, 0, 0, 2], [-0.468, 0.034, 0.036, 0.034, 0, 0, 2], [-0.44, 0.054, 0.058, 0.054, 0, 0, 2],
			[-0.4, 0.058, 0.062, 0.058, 0, 0, 2], [-0.33, 0.064, 0.072, 0.066, 0, 0, 2], [-0.24, 0.072, 0.084, 0.074, 0, 0, 2],
			[-0.13, 0.082, 0.094, 0.085, 0, 0, 2], [-0.04, 0.086, 0.09, 0.088, 0, 0, 2], [0.0, 0.085, 0.088, 0.088, 0, 0, 2],
			[0.05, 0.03, 0.03, 0.03, 0, 0, 2]], 14, skin, 2)
		return Sculpt.mesh_with_lods(gb, mats)
	# The calf swelling behind the shin's flat bone, the narrow ankle.
	Sculpt.loft(gb, &"skin", Transform3D.IDENTITY, [[-0.44, 0.03, 0.032, 0.032, 0, 0, 2], [-0.4, 0.032, 0.035, 0.034, 0, 0, 2],
		[-0.34, 0.034, 0.036, 0.038, 0, 0, 2], [-0.26, 0.04, 0.04, 0.05, 0, 0, 2], [-0.18, 0.048, 0.045, 0.065, 0, 0, 2],
		[-0.11, 0.055, 0.05, 0.072, 0, 0, 2], [-0.05, 0.054, 0.052, 0.062, 0, 0, 2], [0.0, 0.054, 0.056, 0.054, 0, 0, 2],
		[0.03, 0.034, 0.034, 0.034, 0, 0, 2], [0.044, 0.001, 0.001, 0.001, 0, 0, 2]], 12, skin, 2)
	var fwd := Basis(Vector3.RIGHT, -PI * 0.5)
	var foot := PackedVector2Array([Vector2(0.0, -0.072), Vector2(0.034, -0.06), Vector2(0.04, 0.0), Vector2(0.047, 0.1),
		Vector2(0.038, 0.16), Vector2(0.0, 0.178)])
	var toes := func(_u: float, v: float) -> Color:
		return skin.darkened(0.25) if v > 0.86 and fposmod(v * 40.0, 1.0) < 0.3 else skin
	Sculpt.lathe(gb, &"skin", Transform3D(fwd, Vector3(0, -0.452, 0.005)), foot, 10, toes, 0.62, 2)
	var sole := PackedVector2Array([Vector2(0.0, -0.08), Vector2(0.04, -0.066), Vector2(0.046, 0.0), Vector2(0.054, 0.1),
		Vector2(0.044, 0.17), Vector2(0.0, 0.19)])
	Sculpt.lathe(gb, &"hide", Transform3D(fwd, Vector3(0, -0.484, 0.005)), sole, 10, LEATHER_DARK, 0.2, 2)
	# Sandal straps: over the instep and round the ankle.
	Sculpt.lathe_hard(gb, &"hide", Transform3D(fwd, Vector3(0, -0.452, 0.005)), PackedVector2Array([Vector2(0.049, 0.06), Vector2(0.05, 0.072),
		Vector2(0.049, 0.084)]), 10, LEATHER, 0.66)
	_ring(gb, &"hide", 0.037, -0.405, 0.02, LEATHER, 1.0, 10)
	if look["greaves"]:
		# Bronze greaves: the "well-greaved Achaeans".
		Sculpt.loft(gb, &"bronze", Transform3D.IDENTITY, [[-0.385, 0.04, 0.043, 0.042, 0, 0, 2], [-0.37, 0.042, 0.045, 0.044, 0, 0, 2],
			[-0.25, 0.049, 0.05, 0.059, 0, 0, 2], [-0.11, 0.062, 0.059, 0.077, 0, 0, 2], [-0.02, 0.06, 0.066, 0.06, 0, -0.004, 2],
			[0.02, 0.05, 0.062, 0.04, 0, -0.008, 2]], 10, Color.WHITE, 2)
	else:
		_ring(gb, &"hide", 0.041, -0.34, 0.02, LEATHER, 1.0, 10)
	return Sculpt.mesh_with_lods(gb, mats)
