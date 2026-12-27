class_name Clutter
extends RefCounted
## The small things that make a town lived in and a plain alive: grass,
## scrub and stones outside the walls; baskets, benches, woodpiles, jars,
## ladders and washing against the houses; stalls and carts in the square.
## Each kind is one mesh drawn many times, so thousands cost little. None of
## it stands in the way: it is set against walls and has no collision.

const STRAW := Color(0.62, 0.56, 0.33)
const OLIVE := Color(0.36, 0.42, 0.22)
const WOOD := Color(0.4, 0.28, 0.17)
const CLAY := Color(0.62, 0.36, 0.22)
## Meadow patches on the plain (at full density), the tufts in each, and how
## far off they are drawn (m); spent spears and arrows before the gate.
const MEADOWS := 120
const MEADOW_TUFTS := 70
const MEADOW_RANGE := 55.0
const SPENT_ARMS := 260
## On a phone or in a browser: how far off the newer, smaller things are drawn (m).
const LITE_NEAR := 32.0


static func _gb() -> GeoBuilder:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	return gb


static func _rand(a: float, b: float) -> float:
	return Sculpt.noise(a, b)


## A tuft of grass, [param height] m tall: blades standing up from a hand's
## breadth of ground and bowing over, each its own length, lean and tone, some
## of them dead and pale; now and then one in ear. Beyond a stone's throw each
## blade is a single face ([constant GRASS_FAR]).
const GRASS_BLADES := 34
const LITE_BLADES := 18
## The longest edge (m) the far grass may miss: at 1080 lines it is drawn from
## about 900 times as far away.
const GRASS_FAR := 0.018


static func grass_mesh(col: Color, height: float) -> ArrayMesh:
	var s := Sward.new()
	s.blades(col, height, LITE_BLADES if Game.lite else GRASS_BLADES, 0.86)
	return s.mesh()


## Blades and flowers gathered into one mesh, with a coarse one for far away.
class Sward:
	var at := PackedVector3Array()
	var normal := PackedVector3Array()
	var tint := PackedColorArray()
	var near := PackedInt32Array()
	var far := PackedInt32Array()

	func _put(p: Vector3, n: Vector3, c: Color) -> int:
		at.append(p)
		normal.append(n)
		tint.append(c)
		return at.size() - 1

	## [param count] blades of [param col], [param height] m tall; the share
	## above [param ears] of them bear seed.
	func blades(col: Color, height: float, count: int, ears: float) -> void:
		for i in count:
			var a := TAU * i / count + Clutter._rand(i, 1.0) * 2.0
			var out := Vector3(cos(a), 0.0, sin(a))
			var lean := 0.12 + 0.6 * Clutter._rand(i, 2.0) * Clutter._rand(i, 2.5)
			var h := height * (0.5 + 0.75 * Clutter._rand(i, 3.0))
			var root := out * (0.02 + 0.09 * Clutter._rand(i, 5.0))
			var across := Vector3(-out.z, 0.0, out.x).rotated(Vector3.UP, (Clutter._rand(i, 6.0) - 0.5) * 1.6)
			var wide := (0.0055 if not Game.lite else 0.010) * (0.7 + 0.6 * Clutter._rand(i, 7.0)) * (1.0 + height)
			var ear := Clutter._rand(i, 8.0) > ears
			var tone := col.darkened(0.3 * Clutter._rand(i, 4.0))
			if Clutter._rand(i, 9.0) > 0.72:
				tone = tone.lerp(STRAW.lightened(0.12), 0.6)
			if ear:
				h *= 1.35
				tone = tone.lerp(STRAW.lightened(0.2), 0.75)
			var first := at.size()
			for k in 3:
				var t: float = [0.0, 0.42, 0.76][k]
				var w := wide * [0.9, 1.0, 0.62][k] as float
				if ear and k == 2:
					w = wide * 1.7
				# Up, then over: the bend gathers toward the tip.
				var c := root + Vector3.UP * h * (t - 0.28 * lean * t * t) + out * h * lean * (0.35 * t + 0.95 * t * t)
				var up := (Vector3.UP + out * 0.25 * t).normalized()
				for sgn: float in [-1.0, 1.0]:
					_put(c + across * w * sgn, up, tone.darkened(0.45 - 0.6 * t) if t < 0.75 else tone)
			_put(root + Vector3.UP * h * (1.0 - 0.28 * lean) + out * h * lean * 1.3, Vector3.UP, tone.lightened(0.16))
			for q in [0, 1, 2, 1, 3, 2, 2, 3, 4, 3, 5, 4, 4, 5, 6]:
				near.append(first + q)
			far.append_array([first, first + 1, first + 6])

	## A stalk from [param foot] to [param top].
	func stalk(foot: Vector3, top: Vector3, col: Color, wide: float) -> void:
		var first := at.size()
		for side: Vector3 in [Vector3(wide, 0.0, 0.0), Vector3(-wide * 0.5, 0.0, wide * 0.87), Vector3(-wide * 0.5, 0.0, -wide * 0.87)]:
			_put(foot + side, Vector3.UP, col.darkened(0.25))
			_put(top + side * 0.7, Vector3.UP, col)
		for k in 3:
			var n := (k + 1) % 3
			near.append_array([first + k * 2, first + n * 2, first + k * 2 + 1, first + n * 2, first + n * 2 + 1, first + k * 2 + 1])
		far.append_array([first, first + 2, first + 1])

	## A flower open toward [param face] at [param c]: [param petals] petals
	## [param length] m long and [param wide] m across, cupped by [param cup]
	## (0 flat, 1 a goblet), from [param deep] at the heart to [param col].
	func flower(c: Vector3, face: Vector3, petals: int, length: float, wide: float, cup: float, deep: Color, col: Color, turn: float) -> void:
		var side := face.cross(Vector3.RIGHT if absf(face.x) < 0.8 else Vector3.BACK).normalized()
		var over := face.cross(side)
		for i in petals:
			var a := TAU * i / petals + turn
			var out := side * cos(a) + over * sin(a)
			var across := face.cross(out)
			var tone := col.darkened(0.12 * Clutter._rand(i, turn))
			var first := at.size()
			var up := (Vector3.UP + face * 0.5 - out * cup * 0.4).normalized()
			_put(c, up, deep)
			var mid := c + out * length * 0.55 + face * length * cup * 0.5
			_put(mid + across * wide * 0.5, up, deep.lerp(tone, 0.75))
			_put(mid - across * wide * 0.5, up, deep.lerp(tone, 0.75))
			# The rim, frilled: its middle a little back of its corners.
			var rim := c + out * length * (0.95 - 0.1 * cup) + face * length * cup
			_put(rim + across * wide * 0.32, up, tone)
			_put(rim - across * wide * 0.32, up, tone.lightened(0.08))
			near.append_array([first, first + 1, first + 2, first + 1, first + 3, first + 2, first + 3, first + 4, first + 2])
			far.append_array([first, first + 3, first + 4])

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = at
		arrays[Mesh.ARRAY_NORMAL] = normal
		arrays[Mesh.ARRAY_COLOR] = tint
		arrays[Mesh.ARRAY_INDEX] = near
		var made := ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {GRASS_FAR: far})
		made.surface_set_material(0, Mats.get_mat(&"tint_2s"))
		return made


## A clump of meadow: green blades with flowers standing above them, red
## poppies or (with [param white]) spikes of white asphodel among chamomile.
static func meadow_mesh(white: bool) -> ArrayMesh:
	var s := Sward.new()
	s.blades(OLIVE.lerp(STRAW, 0.2), 0.24, 10 if Game.lite else 18, 1.0)
	var stem := OLIVE.darkened(0.15)
	for i in 6:
		var a := TAU * i / 6.0 + _rand(i, 54.0) * 1.3
		var foot := Vector3(cos(a), 0.0, sin(a)) * (0.05 + 0.15 * _rand(i, 55.0))
		var spike := white and i % 2 == 0
		var tall := (0.42 + 0.26 * _rand(i, 57.0)) if spike else (0.2 + 0.2 * _rand(i, 57.0))
		var top := foot + Vector3((_rand(i, 56.0) - 0.5) * 0.12, tall, (_rand(i, 58.0) - 0.5) * 0.12)
		s.stalk(foot, top, stem, 0.0035 if spike else 0.0022)
		if spike:
			# Asphodel: open stars round the stalk below, buds at its tip.
			for k in 9:
				var t := k / 8.0
				var b := a + k * 2.4
				var face := (Vector3(cos(b), 0.35 + t, sin(b))).normalized()
				var c := top.lerp(foot, 0.36 * (1.0 - t)) + Vector3(cos(b), 0.0, sin(b)) * 0.012
				var open := 1.0 - 0.7 * t
				s.flower(c, face, 6 if t < 0.7 else 3, 0.026 * open + 0.004, 0.011 * open + 0.003, 0.15 + 0.8 * t, Color(0.62, 0.5, 0.4), Color(0.95, 0.92, 0.88), b)
		elif white:
			# Chamomile: a yellow button in a ruff of white.
			var face := Vector3((_rand(i, 59.0) - 0.5) * 0.7, 1.0, (_rand(i, 60.0) - 0.5) * 0.7).normalized()
			s.flower(top, face, 9, 0.021, 0.009, -0.05, Color(0.9, 0.86, 0.7), Color(0.96, 0.95, 0.9), a)
			s.flower(top + face * 0.002, face, 6, 0.0075, 0.008, 0.3, Color(0.9, 0.66, 0.08), Color(0.95, 0.72, 0.12), a)
		else:
			# A poppy: four broad petals round a black heart, some still half shut.
			var face := Vector3((_rand(i, 59.0) - 0.5) * 1.1, 1.0, (_rand(i, 60.0) - 0.5) * 1.1).normalized()
			var cup := 0.45 + 0.5 * _rand(i, 61.0)
			s.flower(top, face, 4, 0.046, 0.058, cup, Color(0.07, 0.02, 0.03), Color(0.78, 0.075, 0.035), a)
			s.flower(top + face * 0.004, face, 4, 0.038, 0.05, cup, Color(0.05, 0.02, 0.03), Color(0.68, 0.05, 0.03), a + 0.78)
	return s.mesh()


## What nine years of fighting left in the ground before the gate: a broken
## spear driven in slantwise and a few arrows standing in the earth.
static func spent_arms_mesh() -> ArrayMesh:
	var gb := _gb()
	var shaft := Color(0.45, 0.33, 0.2)
	var lean := Basis(Vector3(1, 0, 0.3).normalized(), 0.45)
	# Ash turned round, thickest where the hand held it, weathered grey.
	gb.cylinder(&"tint", Vector3.ZERO, 0.013, 0.015, 0.7, 7, shaft, false, false, lean)
	gb.cylinder(&"tint", lean * Vector3(0.0, 0.7, 0.0), 0.015, 0.0135, 0.68, 7, shaft.lerp(Color(0.5, 0.46, 0.4), 0.4), false, true, lean)
	# The broken end, splintered: long pale slivers, one torn far down the side.
	for i in 5:
		var turn := TAU * i / 5.0 + 0.4 * _rand(i, 66.0)
		var out := lean * Vector3(cos(turn), 0.0, sin(turn))
		var side := lean * Vector3(-sin(turn), 0.0, cos(turn))
		var from := lean * Vector3(0.0, 1.37, 0.0) + out * 0.009
		var tip := lean * Vector3(0.0, 1.41 + 0.09 * _rand(i, 67.0), 0.0) + out * (0.006 + 0.014 * _rand(i, 68.0))
		gb.tri_smooth(&"tint_2s", from - side * 0.007, from + side * 0.007, tip, out, out, out,
			shaft.lightened(0.15), shaft.lightened(0.15), shaft.lightened(0.45))
	for i in 4:
		var at := Vector3(0.5 + 0.35 * _rand(i, 61.0), 0.0, -0.3 + 0.6 * _rand(i, 62.0))
		var tilt := Basis(Vector3(_rand(i, 63.0) - 0.5, 0.0, _rand(i, 64.0) - 0.5).normalized(), 0.2 + 0.35 * _rand(i, 65.0))
		gb.cylinder(&"tint", at, 0.0045, 0.0045, 0.62, 5, shaft.lightened(0.15), false, true, tilt)
		# Fletching at the top.
		var top := at + tilt * Vector3(0.0, 0.58, 0.0)
		var fl := Color(0.82, 0.8, 0.74) if i % 2 == 0 else Color(0.25, 0.22, 0.2)
		for turn in 2:
			var d := tilt * Vector3(cos(turn * PI * 0.5), 0.0, sin(turn * PI * 0.5)) * 0.03
			gb.tri_smooth(&"tint_2s", top - d, top + d, top - tilt * Vector3(0, 0.12, 0), Vector3.UP, Vector3.UP, Vector3.UP, fl, fl, fl)
	return gb.build_mesh(Mats.all())


## A clay pot by a door with a bush of herbs or a young olive in it.
static func planter_mesh() -> ArrayMesh:
	var gb := _gb()
	gb.lathe(&"tint", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.22, 0.12),
		Vector2(0.24, 0.32), Vector2(0.2, 0.42), Vector2(0.23, 0.46), Vector2(0.2, 0.47)]), 12, CLAY.darkened(0.1), false)
	for i in 4:
		var at := Vector3((_rand(i, 91.0) - 0.5) * 0.25, 0.62 + 0.18 * _rand(i, 92.0), (_rand(i, 93.0) - 0.5) * 0.25)
		var r := 0.17 + 0.08 * _rand(i, 94.0)
		var blob := func(u: float, v: float) -> Vector3:
			var th := PI * v
			var bumpy := 1.0 + 0.2 * sin(u * TAU * 6.0 + i) * sin(th * 5.0)
			return at + Vector3(sin(th) * cos(u * TAU), -cos(th) * 0.85, sin(th) * sin(u * TAU)) * r * bumpy
		var leaf := func(u: float, v: float) -> Color:
			return Color(0.24, 0.36, 0.14).darkened(0.45 - 0.45 * v).lerp(OLIVE, 0.3 * _rand(floorf(u * 8.0), i))
		Sculpt.grid(gb, &"tint", 8, 5, blob, leaf, true, null)
	return gb.build_mesh(Mats.all())


## A vine climbing a house front from the street: a twisting stem and a
## spread of leaves against the plaster (local +Z out of the wall).
static func vine_mesh() -> ArrayMesh:
	var gb := _gb()
	var bark := Color(0.32, 0.24, 0.16)
	var prev := Vector3(0.0, 0.0, 0.05)
	for k in 8:
		var next := Vector3(sin(k * 1.3) * 0.18, (k + 1) * 0.32, 0.05)
		var side := Vector3(0.025, 0.0, 0.0)
		gb.tri_smooth(&"tint_2s", prev - side, prev + side, next, Vector3.BACK, Vector3.BACK, Vector3.BACK, bark, bark, bark)
		gb.tri_smooth(&"tint_2s", next - side, prev - side, next + side, Vector3.BACK, Vector3.BACK, Vector3.BACK, bark, bark, bark)
		prev = next
	for i in 90:
		# Thick about the top of the stem, where it spreads along the wall.
		var y := 0.6 + 2.0 * sqrt(_rand(i, 95.0))
		var x := (_rand(i, 96.0) - 0.5) * (0.5 + 1.3 * (y / 2.6))
		var c := Vector3(x, y, 0.06 + 0.06 * _rand(i, 97.0))
		var r := 0.07 + 0.05 * _rand(i, 98.0)
		var a := _rand(i, 99.0) * TAU
		var d := Vector3(cos(a), sin(a), 0.0) * r
		var n := Vector3(-d.y, d.x, 0.0) * 0.6
		var green := Color(0.22, 0.38, 0.12).lerp(Color(0.42, 0.5, 0.2), _rand(i, 100.0)).darkened(0.25 * _rand(i, 101.0))
		gb.tri_smooth(&"tint_2s", c - d, c + n, c + d, Vector3.BACK, Vector3.BACK, Vector3.BACK, green, green.lightened(0.1), green)
		gb.tri_smooth(&"tint_2s", c - d, c + d, c - n, Vector3.BACK, Vector3.BACK, Vector3.BACK, green, green, green.darkened(0.15))
	return gb.build_mesh(Mats.all())


## A field stone.
static func stone_mesh() -> ArrayMesh:
	var gb := _gb()
	var pos := func(u: float, v: float) -> Vector3:
		var th := PI * v
		var lump := 1.0 + 0.2 * sin(u * TAU * 3.0 + 1.0) * sin(th * 2.0) + 0.12 * sin(u * TAU * 5.0)
		return Vector3(sin(th) * cos(u * TAU) * 0.3, -cos(th) * 0.16 + 0.08, sin(th) * sin(u * TAU) * 0.22) * lump
	var tone := func(_u: float, v: float) -> Color:
		return Color(0.56, 0.53, 0.47).darkened(0.35 * (1.0 - v))
	Sculpt.grid(gb, &"tint", 8, 5, pos, tone, true, null)
	return gb.build_mesh(Mats.all())


## A woven basket, some with a lid of fruit or grain showing.
static func basket_mesh(full: bool) -> ArrayMesh:
	var gb := _gb()
	var weave := func(u: float, v: float) -> Color:
		var over := (int(floorf(u * 24.0)) + int(floorf(v * 9.0))) % 2 == 0
		return STRAW.darkened(0.12 if over else 0.4)
	Sculpt.lathe(gb, &"tint", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.22, 0.14),
		Vector2(0.24, 0.3), Vector2(0.22, 0.34)]), 12, weave, 1.0, 3)
	if full:
		var heap := func(u: float, _v: float) -> Color:
			return Color(0.5, 0.42, 0.16).darkened(0.3 * _rand(floorf(u * 12.0), 9.0))
		Sculpt.lathe(gb, &"tint", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.215, 0.3), Vector2(0.14, 0.37), Vector2(0.0, 0.4)]), 10, heap)
	return gb.build_mesh(Mats.all())


## A plank on two stones.
static func bench_mesh() -> ArrayMesh:
	var gb := _gb()
	gb.box(&"wood", Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0)), Vector3(1.5, 0.07, 0.36), Color.WHITE, false, 0)
	for sx: float in [-0.55, 0.55]:
		gb.box(&"rubble", Transform3D(Basis.IDENTITY, Vector3(sx, 0.18, 0)), Vector3(0.3, 0.36, 0.32), Color.WHITE, false, 0)
	return gb.build_mesh(Mats.all())


## Split logs stacked against a wall.
static func woodpile_mesh() -> ArrayMesh:
	var gb := _gb()
	var along := Basis(Vector3(0, 0, 1), PI * 0.5)
	for row in 4:
		for i in 6 - row:
			var r := 0.075 + 0.02 * _rand(row, i)
			var at := Vector3(-0.55, 0.08 + row * 0.15, (i - (5 - row) * 0.5) * 0.17)
			var bark := func(u: float, _v: float) -> Color:
				return WOOD.darkened(0.2 + 0.3 * _rand(floorf(u * 6.0), i + row * 7.0))
			Sculpt.lathe(gb, &"tint", Transform3D(along, at + Vector3(1.1, 0, 0)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(r, 0.0),
				Vector2(r, 1.1), Vector2(0.0, 1.1)]), 6, bark, 1.0, 1)
			var cut := func(u: float, v: float) -> Vector3:
				return at + Vector3(0.0, sin(u * TAU) * r * v, cos(u * TAU) * r * v)
			Sculpt.grid(gb, &"tint", 6, 1, cut, Color(0.72, 0.58, 0.38), true, at + Vector3(1, 0, 0))
	return gb.build_mesh(Mats.all())


## A ladder leaning on a wall behind it (-Z).
static func ladder_mesh() -> ArrayMesh:
	var gb := _gb()
	var lean := Basis(Vector3.RIGHT, 0.24)
	for sx: float in [-0.24, 0.24]:
		gb.box(&"wood", Transform3D(lean, lean * Vector3(sx, 1.6, 0)), Vector3(0.055, 3.2, 0.055), Color.WHITE, false, 0)
	for i in 8:
		gb.box(&"wood", Transform3D(lean, lean * Vector3(0, 0.35 + i * 0.36, 0)), Vector3(0.5, 0.04, 0.04), Color.WHITE, false, 0)
	return gb.build_mesh(Mats.all())


## Washing on a line between two poles.
static func washing_mesh() -> ArrayMesh:
	var gb := _gb()
	for sx: float in [-1.4, 1.4]:
		gb.box(&"wood", Transform3D(Basis.IDENTITY, Vector3(sx, 1.0, 0)), Vector3(0.07, 2.0, 0.07), Color.WHITE, false, 0)
	gb.box(&"tint", Transform3D(Basis.IDENTITY, Vector3(0, 1.9, 0)), Vector3(2.8, 0.015, 0.015), Color(0.3, 0.25, 0.18), false, 0)
	var dyes: Array[Color] = [Color(0.85, 0.82, 0.74), Color(0.55, 0.16, 0.12), Color(0.2, 0.3, 0.5), Color(0.8, 0.62, 0.2)]
	for i in 4:
		var x0 := -1.15 + i * 0.6
		var w := 0.42 + 0.1 * _rand(i, 11.0)
		var drop := 0.7 + 0.5 * _rand(i, 12.0)
		var dye := dyes[i]
		var hang := func(u: float, v: float) -> Vector3:
			return Vector3(x0 + u * w, 1.9 - v * drop, 0.03 * sin(u * 9.0 + i) * v)
		var shade := func(u: float, v: float) -> Color:
			return dye.darkened(0.12 * absf(sin(u * 9.0 + i)) + 0.1 * v)
		Sculpt.grid(gb, &"figure_2s", 4, 3, hang, shade, false, Vector3(0, 1.5, -3))
	return gb.build_mesh(Mats.all())


## A market stall: a trestle under an awning, with jars and baskets on it.
static func stall_mesh(dye: Color) -> ArrayMesh:
	var gb := _gb()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-0.6, 0.6]:
			gb.box(&"wood", Transform3D(Basis.IDENTITY, Vector3(sx, 1.1, sz)), Vector3(0.07, 2.2, 0.07), Color.WHITE, false, 0)
	gb.box(&"wood", Transform3D(Basis.IDENTITY, Vector3(0, 0.78, 0)), Vector3(2.1, 0.06, 1.0), Color.WHITE, false, 0)
	var roof := func(u: float, v: float) -> Vector3:
		return Vector3(lerpf(-1.25, 1.25, u), 2.2 - 0.3 * v - 0.06 * sin(PI * u), lerpf(-0.75, 0.95, v))
	var stripe := func(u: float, _v: float) -> Color:
		return dye if int(floorf(u * 8.0)) % 2 == 0 else Color(0.84, 0.8, 0.7)
	Sculpt.grid(gb, &"figure_2s", 8, 3, roof, stripe, false, Vector3(0, -5, 0))
	var jar := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.12, 0.12), Vector2(0.1, 0.24), Vector2(0.06, 0.28), Vector2(0.075, 0.31)])
	for i in 5:
		Sculpt.lathe(gb, &"tint", Transform3D(Basis.IDENTITY, Vector3(-0.8 + i * 0.4, 0.81, 0.15 * sin(i * 2.0))), jar, 8,
			CLAY.lerp(Color(0.8, 0.7, 0.5), _rand(i, 13.0)), 1.0, 2)
	var heap := func(u: float, _v: float) -> Color:
		return Color(0.6, 0.3, 0.12).lerp(Color(0.5, 0.5, 0.2), _rand(floorf(u * 10.0), 14.0))
	Sculpt.lathe(gb, &"tint", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.81, -0.28)), PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.2, 0.1),
		Vector2(0.0, 0.14)]), 10, heap)
	return gb.build_mesh(Mats.all())


## A two-wheeled ox cart, its pole resting on the ground.
static func cart_mesh() -> ArrayMesh:
	var gb := _gb()
	gb.box(&"wood", Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0)), Vector3(1.2, 0.08, 2.0), Color.WHITE, false, 0)
	for sx: float in [-0.6, 0.6]:
		gb.box(&"wood", Transform3D(Basis.IDENTITY, Vector3(sx, 1.0, 0)), Vector3(0.05, 0.45, 2.0), Color.WHITE, false, 0)
		# Solid plank wheels, as on Bronze Age carts.
		Sculpt.lathe_hard(gb, &"hide", Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(sx * 1.2 + 0.04, 0.55, 0.1)),
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.55, 0.0), Vector2(0.55, 0.08), Vector2(0.0, 0.08)]), 14, WOOD.darkened(0.2))
	gb.box(&"wood", Transform3D(Basis(Vector3.RIGHT, 0.26), Vector3(0, 0.42, -2.1)), Vector3(0.09, 0.09, 2.6), Color.WHITE, false, 0)
	return gb.build_mesh(Mats.all())


static func _spot(x: float, z: float, yaw: float, scale: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), TroyLayout.ground(x, z))


## Scatters everything over the world built from [param info].
## [param density] is 1 on a desktop; phones ask for less.
static func place(world: Node3D, info: Dictionary, density: float) -> void:
	var grass: Array[Transform3D] = []
	var green: Array[Transform3D] = []
	var scrub: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	# The plain: a belt of rough ground round the town, thinning with distance.
	var count := int(20000 * density)
	for i in count:
		var a := _rand(i, 21.0) * TAU
		var out := 1.03 + pow(_rand(i, 22.0), 2.2) * 0.75
		var x := TroyLayout.LOWER_CENTER.x + cos(a) * TroyLayout.LOWER_RX * out + (_rand(i, 23.0) - 0.5) * 30.0
		var z := TroyLayout.LOWER_CENTER.y + sin(a) * TroyLayout.LOWER_RZ * out + (_rand(i, 24.0) - 0.5) * 30.0
		if TroyLayout.in_lower_town(x, z) or TroyLayout.in_citadel(x, z) or _on_road(x, z):
			continue
		var pick := _rand(i, 25.0)
		var xf := _spot(x, z, a * 7.0, 0.7 + 0.8 * _rand(i, 26.0))
		if pick < 0.6:
			grass.append(xf)
		elif pick < 0.88:
			green.append(xf)
		elif pick < 0.96:
			scrub.append(xf)
		else:
			stones.append(xf)
	# On a phone or in a browser the meadows are fewer and drawn only close
	# by: the flowers painted in the ground (ground.gdshader) carry them beyond.
	var lite := Game.lite
	var meadows := meadow_spots(density * (0.5 if lite else 1.0))
	green.append_array(meadows[2])
	_scatter(world, meadow_mesh(false), meadows[0], "MeadowPoppies", LITE_NEAR if lite else MEADOW_RANGE, false, 64.0, Mats.get_mat(&"grass"))
	_scatter(world, meadow_mesh(true), meadows[1], "MeadowAsphodel", LITE_NEAR if lite else MEADOW_RANGE, false, 64.0, Mats.get_mat(&"grass"))
	for batch in _scatter(world, spent_arms_mesh(), spent_arms(density), "SpentArms", LITE_NEAR if lite else 70.0, false):
		# The film leaves out the one that would stand before the lens.
		batch.add_to_group(&"shaft_batches")
	_scatter(world, grass_mesh(STRAW, 0.45), grass, "GrassDry", 110.0, false, 64.0, Mats.get_mat(&"grass"))
	_scatter(world, grass_mesh(OLIVE.lerp(STRAW, 0.3), 0.32), green, "GrassGreen", 110.0, false, 64.0, Mats.get_mat(&"grass"))
	Arbor.plant(world, scrub, "Scrub", 260.0, true, 64.0)
	# Photoscanned stones (Scans) where the photographed materials are drawn.
	if not (Scans.wanted() and Scans.scatter(world, "field", stones, "Stones", 160.0, false, 64.0, Scans.PLAIN)):
		_scatter(world, stone_mesh(), stones, "Stones", 160.0, false)

	# Before the houses: a thing or two against each street front, clear of
	# the door; washing hung out on the flat roofs.
	var kinds := house_spots(info["houses"], density)
	var meshes := {"basket": basket_mesh(false), "basket_full": basket_mesh(true), "bench": bench_mesh(),
		"woodpile": woodpile_mesh(), "ladder": ladder_mesh(), "washing": washing_mesh(), "weeds": grass_mesh(OLIVE, 0.3),
		"planter": planter_mesh(), "vine": vine_mesh()}
	for kind: String in kinds:
		var xfs: Array[Transform3D] = []
		xfs.assign(kinds[kind])
		if kind == "amphorae":
			Pottery.group(world, xfs, "Clutter_" + kind)
			continue
		var reach := 70.0 if kind == "weeds" else 140.0
		if Game.lite and kind in ["planter", "vine"]:
			reach = LITE_NEAR
		_scatter(world, meshes[kind], xfs, "Clutter_" + kind, reach, kind in ["washing", "ladder"],
			64.0, Mats.get_mat(&"grass") if kind == "weeds" else null)

	# The square before the citadel: a ring of stalls, and carts drawn up.
	var agora: Vector3 = (info["markers"] as Dictionary).get("agora", Vector3.ZERO)
	var dyes: Array[Color] = [Color(0.6, 0.16, 0.12), Color(0.2, 0.3, 0.5), Color(0.75, 0.56, 0.16)]
	for d in dyes.size():
		var stalls: Array[Transform3D] = []
		for i in 3:
			var a := (d * 3 + i) * TAU / 9.0 + 0.35
			# The Scaean Way and the road to the South Gate cross the square: leave them open.
			var x := agora.x + cos(a) * 15.0
			var z := agora.z + sin(a) * 13.0
			if not _on_road(x, z):
				stalls.append(_spot(x, z, -a + PI * 0.5))
		Props._multimesh(world, stall_mesh(dyes[d]), stalls, "Stalls_%d" % d, 200.0)
	var carts: Array[Transform3D] = []
	for i in 3:
		var a := 1.1 + i * 2.1
		var x := agora.x + cos(a) * 20.0
		var z := agora.z + sin(a) * 18.0
		if not _on_road(x, z):
			carts.append(_spot(x, z, a * 2.0))
	Props._multimesh(world, cart_mesh(), carts, "Carts", 200.0)


## What stands before the houses of [param houses] (as TroyBuilder records
## them), by kind: a thing or two against each street front clear of the
## door, a pot of green by it and a vine up the front, washing on the roof,
## weeds in the angle of wall and street. At [param density] (1 on a desktop).
static func house_spots(houses: Array, density: float) -> Dictionary:
	var kinds := {"basket": [], "basket_full": [], "amphorae": [], "bench": [], "woodpile": [], "ladder": [], "washing": [], "weeds": [],
		"planter": [], "vine": []}
	for i in houses.size():
		var h: Dictionary = houses[i]
		var pos: Vector3 = h["pos"]
		var yaw: float = h["yaw"]
		var basis := Basis(Vector3.UP, yaw)
		var w := float(h["w"])
		var front := float(h["d"]) * 0.5
		var door := float(h.get("door", 0.0))
		for k in 2:
			if _rand(i, 30.0 + k) > 0.75 * density:
				continue
			var kind: String = ["basket", "basket_full", "amphorae", "bench", "woodpile", "ladder", "basket", "amphorae"][int(_rand(i, 36.0 + k) * 8.0) % 8]
			var x := lerpf(-w * 0.42, w * 0.42, _rand(i, 34.0 + k))
			if absf(x - door) < 1.3:
				x = door + signf(x - door + 0.01) * 1.4
				if absf(x) > w * 0.45:
					continue
			# Flat against the wall: what lies along it faces along it.
			var gap := {"bench": 0.25, "woodpile": 0.1, "ladder": 0.55}.get(kind, 0.32) as float
			var at := pos + basis * Vector3(x, 0.0, front + gap)
			var turn := PI * 0.5 if kind in ["bench", "woodpile"] else 0.0
			(kinds[kind] as Array).append(_spot(at.x, at.z, yaw + turn))
		# A pot of green by the door, and a vine up the front.
		if _rand(i, 48.0) < 0.4 * density:
			var side := 1.0 if _rand(i, 49.0) < 0.5 else -1.0
			var px := door + side * 1.05
			if absf(px) < w * 0.46:
				var at := pos + basis * Vector3(px, 0.0, front + 0.3)
				(kinds["planter"] as Array).append(_spot(at.x, at.z, _rand(i, 50.0) * TAU, 0.9 + 0.3 * _rand(i, 51.0)))
		if _rand(i, 52.0) < 0.42 * density:
			var vx := lerpf(-w * 0.38, w * 0.38, _rand(i, 53.0))
			if absf(vx - door) > 1.5:
				var at := pos + basis * Vector3(vx, 0.0, front + 0.01)
				(kinds["vine"] as Array).append(_spot(at.x, at.z, yaw, 0.85 + 0.35 * _rand(i, 54.0)))
		if _rand(i, 38.0) < 0.22 * density:
			var roof := pos + basis * Vector3(0.0, float(h["h"]), 0.0)
			kinds["washing"].append(Transform3D(Basis(Vector3.UP, yaw + _rand(i, 39.0)), roof))
		# Weeds in the angle of wall and street.
		for k in 3:
			var at := pos + basis * Vector3(lerpf(-w * 0.48, w * 0.48, _rand(i, 40.0 + k)), 0.0, front + 0.12)
			if _rand(i, 44.0 + k) < 0.55 * density:
				(kinds["weeds"] as Array).append(_spot(at.x, at.z, _rand(i, k) * TAU, 0.6 + 0.5 * _rand(i, 46.0 + k)))
	return kinds


## Meadows: patches of green grass and flowers, thickest on the plain the
## Scaean Gate looks out on, where the battles are fought. Returns the spots
## of the poppy clumps, of the white-flowered clumps and of green tufts among
## them, at [param density] (1 on a desktop).
static func meadow_spots(density: float) -> Array:
	var meadow_red: Array[Transform3D] = []
	var meadow_white: Array[Transform3D] = []
	var green: Array[Transform3D] = []
	var scaean: Vector2 = TroyLayout.places()["scaean_gate"]
	var out_dir := TroyLayout.lower_normal(TroyLayout.SCAEAN_GATE_DEG)
	for c in int(MEADOWS * density):
		var near_gate := c % 3 != 0
		var centre := scaean + out_dir.rotated((_rand(c, 71.0) - 0.5) * 2.2) * (30.0 + 210.0 * pow(_rand(c, 72.0), 0.8)) if near_gate \
			else Vector2(TroyLayout.LOWER_CENTER.x, TroyLayout.LOWER_CENTER.y) + Vector2.from_angle(_rand(c, 73.0) * TAU) \
				* Vector2(TroyLayout.LOWER_RX, TroyLayout.LOWER_RZ) * (1.08 + 0.6 * _rand(c, 74.0))
		var white := _rand(c, 75.0) < 0.45
		for k in MEADOW_TUFTS:
			# Thick in the middle of a patch, thinning out at its edge.
			var r := 7.0 * sqrt(_rand(c * 97 + k, 76.0)) * (0.6 + 0.6 * _rand(c, 77.0))
			var a := _rand(c * 97 + k, 78.0) * TAU
			var x := centre.x + cos(a) * r
			var z := centre.y + sin(a) * r
			if TroyLayout.in_lower_town(x, z) or TroyLayout.in_citadel(x, z) or _on_road(x, z):
				continue
			var xf := _spot(x, z, a * 5.0, 0.75 + 0.6 * _rand(c * 97 + k, 79.0))
			if _rand(c * 97 + k, 80.0) < 0.35:
				green.append(xf)
			elif white:
				meadow_white.append(xf)
			else:
				meadow_red.append(xf)
	return [meadow_red, meadow_white, green]


## Spent spears and arrows in the earth before the Scaean Gate.
static func spent_arms(density: float) -> Array[Transform3D]:
	var arms: Array[Transform3D] = []
	var scaean: Vector2 = TroyLayout.places()["scaean_gate"]
	var out_dir := TroyLayout.lower_normal(TroyLayout.SCAEAN_GATE_DEG)
	for i in int(SPENT_ARMS * density):
		var at := scaean + out_dir.rotated((_rand(i, 81.0) - 0.5) * 1.6) * (14.0 + 150.0 * _rand(i, 82.0))
		if not _on_road(at.x, at.y):
			arms.append(_spot(at.x, at.y, _rand(i, 83.0) * TAU, 0.9 + 0.2 * _rand(i, 84.0)))
	return arms


## Draws [param xforms] as one batch per [param tile] metres square, each
## dropped beyond [param range_end]: one batch over the whole plain would be
## "near" from anywhere on it and never culled. A [param tile] of 0 draws
## them all as one batch, for something seen only from afar (an island
## from the sea): each batch is a draw call, and a phone pays dearly for those.
## Parts the grass round whoever walks in it: [param feet] holds up to four
## people, where they stand (xyz) and how wide they part it (w, m).
static func part_grass(feet: Array[Vector4]) -> void:
	var at := PackedVector4Array()
	at.resize(4)
	for i in mini(feet.size(), 4):
		at[i] = feet[i]
	if at == _parted:
		return
	_parted = at
	for key: StringName in [&"grass", &"meadow"]:
		(Mats.get_mat(key) as ShaderMaterial).set_shader_parameter("walkers", at)
	Arbor.bush_material().set_shader_parameter("walkers", at)


static var _parted := PackedVector4Array()


static func _scatter(world: Node3D, mesh: Mesh, xforms: Array[Transform3D], node_name: String, range_end: float,
		shadow: bool, tile: float = 64.0, material: Material = null) -> Array[MultiMeshInstance3D]:
	var out: Array[MultiMeshInstance3D] = []
	var tiles: Dictionary = {}
	for xf in xforms:
		var key := Vector2i(floori(xf.origin.x / tile), floori(xf.origin.z / tile)) if tile > 0.0 else Vector2i.ZERO
		if not tiles.has(key):
			tiles[key] = [] as Array[Transform3D]
		(tiles[key] as Array[Transform3D]).append(xf)
	for key: Vector2i in tiles:
		var mmi := Props._multimesh(world, mesh, tiles[key], "%s_%d_%d" % [node_name, key.x, key.y], range_end)
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.material_override = material
		# Where each stands, for whoever asks: the renderer's own copy is slow
		# to read back, and there is none without a screen.
		mmi.set_meta(&"stands", tiles[key])
		out.append(mmi)
	return out


static var _roads: Array = []


## True within a street's width of its centre line.
static func _on_road(x: float, z: float) -> bool:
	if _roads.is_empty():
		_roads = TroyBuilder.street_segments()
	var q := Vector2(x, z)
	for seg: Array in _roads:
		var a: Vector2 = seg[0]
		var ab: Vector2 = (seg[1] as Vector2) - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		if q.distance_to(a + ab * t) < float(seg[2]) * 0.5 + 0.6:
			return true
	return false
