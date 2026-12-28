class_name Hall
extends Node3D
## The hall of Odysseus on Ithaca: a long room of painted plaster on a stone
## footing, four red columns round a great round hearth under a smoke hole,
## a raised stone threshold at the porch end and closed doors beyond it, a
## side door to the passage and the storeroom, a stair to the upper chamber,
## tables and benches for the suitors, and twelve axes set up in a row.
## Built in code with its collision; [member markers] names its places.
## Sources: Odyssey 20.257-259, 21.42-66, 21.120-123, 22.126-143; the throne
## room of the palace at Pylos.
##
## [codeblock]
## var hall := Hall.new()
## add_child(hall)
## hall.build()
## hall.bake_navigation()
## var stool: Vector3 = hall.markers["stool"]
## [/codeblock]

## Inner half-width (x), and the far wall and the threshold along z.
const HALF_W := 6.0
const FAR_Z := -11.0
const DOOR_Z := 11.0
const WALL := 0.7
## Height to the underside of the roof.
const HEIGHT := 6.0
## Where Telemachus set Odysseus's stool, by the threshold (Odyssey 20.257).
const STOOL := Vector3(-3.6, 0.0, 8.6)
## How high the seats are: the stool's, and the suitors' benches' (metres).
const STOOL_TOP := 0.44
const BENCH_TOP := 0.43
## The line of the axes, from the seated archer's eye to beyond the last.
const AXES_FROM_Z := 6.2
const AXES_SPACING := 1.0
const AXES := 12
const LINE_END := Vector3(-3.6, 1.15, -6.5)

## Named places: Vector3 points, and lists of them.
var markers: Dictionary = {}
var nav_region: NavigationRegion3D
## The stone footing of the walls, how far its coping stands out, and the
## painted band's foot and height (see fresco.gdshader's band_height), in m.
const FOOTING := 1.1
const COPING := 0.045
const BAND_Y := 3.3
const BAND := 0.62
## The wine jugs on the tables (see [Pottery]).
var _jugs: Array[Transform3D] = []


## The point on the line of the axes at [param z], seen from an eye at
## [param eye] (the archer standing at the stool).
static func line_point(eye: Vector3, z: float) -> Vector3:
	var t := (z - eye.z) / (LINE_END.z - eye.z)
	return eye.lerp(LINE_END, t)


## The centres of the rings of the twelve axes, nearest first, for an eye at
## [param eye].
static func ring_centres(eye: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in AXES:
		out.append(line_point(eye, AXES_FROM_Z - i * AXES_SPACING))
	return out


## True when an arrow loosed from [param origin] along [param dir] passes
## every ring of [param rings] (nearest first), give or take
## [param tolerance_deg] degrees of aim. An archer standing off the line the
## axes were set out along cannot pass them, however he aims.
static func through_rings(origin: Vector3, dir: Vector3, rings: Array[Vector3], tolerance_deg: float) -> bool:
	var along := (rings[rings.size() - 1] - origin).normalized()
	if (rings[0] - origin).normalized().angle_to(along) > 0.06:
		return false
	return dir.normalized().angle_to(along) <= deg_to_rad(tolerance_deg)


## Builds the hall, its furniture and its collision. [param eye_height] is
## the archer's eye above the floor, which sets the line of the axes.
func build(eye_height: float = 1.62) -> void:
	name = "Hall"
	var gb := GeoBuilder.new()
	# Small pieces, so that a phone lights each with the fires near it.
	gb.chunk_size = 8.0
	_shell(gb)
	_columns(gb)
	_hearth(gb)
	_furniture(gb)
	var eye := STOOL + Vector3(0.0, eye_height, 0.0)
	_axes(gb, eye)
	gb.commit(self, Mats.all())
	Pottery.stand(self, _jugs, ["jug"] as Array[String], "Jugs", 30.0)
	_benches()
	markers["stool"] = STOOL
	markers["eye"] = eye
	markers["rings"] = ring_centres(eye)
	markers["threshold"] = Vector3(0.0, 0.2, DOOR_Z + 0.35)
	markers["hearth"] = Vector3(0.0, 0.32, 0.0)
	markers["side_door"] = Vector3(-HALF_W + 0.6, 0.0, -8.7)
	markers["passage"] = Vector3(-HALF_W - 2.0, 0.0, -8.7)
	markers["penelope"] = Vector3(2.1, 0.0, -6.2)
	markers["stair_foot"] = Vector3(4.9, 0.0, -4.6)
	markers["stair_top"] = Vector3(4.9, 2.6, -9.6)
	markers["braziers"] = [Vector3(-4.6, 1.05, -9.8), Vector3(3.3, 1.05, -10.2), Vector3(-4.6, 1.05, 9.6),
		Vector3(4.2, 1.05, 9.6)] as Array[Vector3]


## Floor, walls with their doors, the porch, the roof with its smoke hole.
func _shell(gb: GeoBuilder) -> void:
	var outer := HALF_W + WALL
	# The floor of the hall and the porch: polished stone.
	gb.block(&"flags", Vector3(-outer - 3.0, -0.3, FAR_Z - WALL), Vector3((outer + 3.0) * 2.0, 0.3, DOOR_Z + 4.4 - FAR_Z + WALL),
		Color.WHITE, 0.0, Vector3.ZERO, true, 8)
	# Walls: a stone footing to the height of a man's waist with a coping on
	# it, lime plaster above, and a painted band round the room.
	var wall := func(min_corner: Vector3, size: Vector3) -> void:
		var foot := minf(size.y, FOOTING) if min_corner.y < 0.1 else 0.0
		if foot > 0.0:
			gb.block(&"ashlar_fine", min_corner, Vector3(size.x, foot, size.z), Color.WHITE, 0.0, Vector3.ZERO, true, 8)
			gb.block(&"limestone", min_corner + Vector3(-COPING, foot - 0.05, -COPING), Vector3(size.x + COPING * 2.0, 0.09, size.z + COPING * 2.0),
				Color(1.0, 0.98, 0.94), 0.0, Vector3.ZERO, false, 0)
		gb.block(&"lime", min_corner + Vector3(0, foot, 0), Vector3(size.x, size.y - foot, size.z), Color.WHITE,
			0.0, Vector3.ZERO, true, 8)
	# The far wall, and the long walls (the left one with the side door).
	wall.call(Vector3(-outer, 0.0, FAR_Z - WALL), Vector3(outer * 2.0, HEIGHT, WALL))
	wall.call(Vector3(HALF_W, 0.0, FAR_Z), Vector3(WALL, HEIGHT, DOOR_Z - FAR_Z))
	wall.call(Vector3(-outer, 0.0, -8.0), Vector3(WALL, HEIGHT, DOOR_Z + 8.0))
	wall.call(Vector3(-outer, 0.0, FAR_Z), Vector3(WALL, HEIGHT, 1.6))
	wall.call(Vector3(-outer, 2.4, -9.4), Vector3(WALL, HEIGHT - 2.4, 1.4))
	# The threshold wall, with the great doorway in it.
	wall.call(Vector3(-outer, 0.0, DOOR_Z), Vector3(outer - 1.4, HEIGHT, WALL))
	wall.call(Vector3(1.4, 0.0, DOOR_Z), Vector3(outer - 1.4, HEIGHT, WALL))
	wall.call(Vector3(-1.4, 3.2, DOOR_Z), Vector3(2.8, HEIGHT - 3.2, WALL))
	for z: float in [FAR_Z + 0.02, DOOR_Z - 0.04]:
		gb.block(&"fresco", Vector3(-HALF_W, BAND_Y, z), Vector3(HALF_W * 2.0, BAND, 0.02), Color(1, 1, 1, 0), 0.0, Vector3.ZERO, false, 8, Color.WHITE)
	for x: float in [-HALF_W, HALF_W - 0.02]:
		gb.block(&"fresco", Vector3(x, BAND_Y, FAR_Z), Vector3(0.02, BAND, DOOR_Z - FAR_Z), Color(1, 1, 1, 0), 0.0, Vector3.ZERO, false, 8, Color.WHITE)
	# The stone threshold, raised a hand's breadth, its edges bevelled.
	gb.frustum(&"limestone", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, DOOR_Z + 0.35)), Vector2(3.4, 1.7), Vector2(2.8, 1.1), 0.18)
	# The porch beyond, its doors shut and barred.
	gb.block(&"lime", Vector3(-2.6, 0.0, DOOR_Z + WALL), Vector3(0.5, 4.0, 3.2), Color.WHITE, 0.0, Vector3.ZERO, true, 8)
	gb.block(&"lime", Vector3(2.1, 0.0, DOOR_Z + WALL), Vector3(0.5, 4.0, 3.2), Color.WHITE, 0.0, Vector3.ZERO, true, 8)
	gb.block(&"wood_door", Vector3(-2.1, 0.0, DOOR_Z + 3.7), Vector3(4.2, 3.4, 0.2), Color.WHITE, 0.0, Vector3.ZERO, true, 8)
	gb.block(&"wood_dark", Vector3(-2.2, 1.5, DOOR_Z + 3.55), Vector3(4.4, 0.14, 0.14), Color.WHITE, 0.0, Vector3.ZERO, false, 8)
	gb.block(&"roof", Vector3(-2.6, 4.0, DOOR_Z + WALL), Vector3(5.2, 0.3, 3.2), Color.WHITE, 0.0, Vector3.ZERO, true, 0)
	# The passage behind the side door, and the storeroom's door at its end.
	gb.block(&"lime", Vector3(-outer - 2.8, 0.0, -10.0), Vector3(2.8, 2.6, 0.4), Color.WHITE, 0.0, Vector3.ZERO, true, 8)
	gb.block(&"lime", Vector3(-outer - 2.8, 0.0, -7.8), Vector3(2.8, 2.6, 0.4), Color.WHITE, 0.0, Vector3.ZERO, true, 8)
	gb.block(&"wood_door", Vector3(-outer - 3.0, 0.0, -9.6), Vector3(0.2, 2.4, 1.8), Color.WHITE, 0.0, Vector3.ZERO, true, 8)
	gb.block(&"roof", Vector3(-outer - 3.0, 2.6, -10.0), Vector3(3.0, 0.3, 2.6), Color.WHITE, 0.0, Vector3.ZERO, true, 0)
	# The roof, open over the hearth for the smoke.
	var hole := 1.6
	var roof := func(min_corner: Vector3, size: Vector3) -> void:
		gb.block(&"roof", min_corner, size, Color.WHITE, 0.0, Vector3.ZERO, true, 0)
	roof.call(Vector3(-outer, HEIGHT, FAR_Z - WALL), Vector3(outer * 2.0, 0.4, -hole - (FAR_Z - WALL)))
	roof.call(Vector3(-outer, HEIGHT, hole), Vector3(outer * 2.0, 0.4, DOOR_Z + WALL - hole))
	roof.call(Vector3(-outer, HEIGHT, -hole), Vector3(outer - hole, 0.4, hole * 2.0))
	roof.call(Vector3(hole, HEIGHT, -hole), Vector3(outer - hole, 0.4, hole * 2.0))
	# Beams across the hall under the roof.
	var z := FAR_Z + 1.2
	while z < DOOR_Z:
		gb.block(&"wood_dark", Vector3(-HALF_W, HEIGHT - 0.4, z), Vector3(HALF_W * 2.0, 0.4, 0.32), Color.WHITE, 0.0, Vector3.ZERO, false, 8)
		z += 2.4


## Four columns round the hearth: wooden shafts painted red, wider at the
## top, on stone bases, under black cushion capitals.
func _columns(gb: GeoBuilder) -> void:
	for x: float in [-2.8, 2.8]:
		for z: float in [-3.6, 3.6]:
			var base := Vector3(x, 0.0, z)
			gb.cylinder(&"limestone", base, 0.5, 0.48, 0.14, 14, Color.WHITE, true)
			gb.cylinder(&"wood_red", base + Vector3(0, 0.14, 0), 0.26, 0.33, 4.9, 14, Color.WHITE, true, false)
			gb.cylinder(&"wood_dark", base + Vector3(0, 5.04, 0), 0.34, 0.46, 0.32, 14, Color.WHITE, false)
			gb.box(&"wood_dark", Transform3D(Basis.IDENTITY, base + Vector3(0, 5.48, 0)), Vector3(0.95, 0.24, 0.95), Color.WHITE, false, 0)


## The great round hearth in the middle of the hall, its rim painted.
func _hearth(gb: GeoBuilder) -> void:
	gb.cylinder(&"plaster", Vector3.ZERO, 1.8, 1.8, 0.22, 24, Color.WHITE, true)
	gb.cylinder(&"wood_red", Vector3(0, 0.22, 0), 1.82, 1.82, 0.05, 24, Color.WHITE, false)
	gb.cylinder(&"rubble", Vector3(0, 0.22, 0), 1.35, 1.35, 0.1, 20, Color.WHITE, false)


## Tables down both long walls, a mixing bowl for the wine, and the stair to
## the upper chamber in the far corner.
func _furniture(gb: GeoBuilder) -> void:
	var cloths: Array[Color] = [Color(0.82, 0.76, 0.62), Color(0.62, 0.2, 0.18), Color(0.3, 0.38, 0.5)]
	var seats: Array = []
	for side: float in [-1.0, 1.0]:
		for i in 4:
			if side > 0.0 and i == 0:
				# The stair stands there.
				continue
			var z := -7.4 + i * 4.8
			var at := Vector3(side * 4.4, 0.0, z)
			# A board on trestles, its cloth hanging to the floor; room behind
			# it for a man to get up from the bench and out.
			gb.box(&"wood_pale", Transform3D(Basis.IDENTITY, at + Vector3(0, 0.78, 0)), Vector3(0.76, 0.05, 2.2), Color.WHITE, true, 0)
			_table(gb, at, cloths[(i + (1 if side > 0 else 0)) % cloths.size()], i + side * 4.0)
			# The suitors sat with their backs to the wall, facing the hall.
			for k in 2:
				seats.append([Vector3(side * 5.45, 0.0, z - 0.55 + k * 1.1), PI * 0.5 * side])
	markers["seats"] = seats
	# The stool by the threshold, plain and worn, where the beggar sits.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			gb.box(&"wood_dark", Transform3D(Basis.from_euler(Vector3(sz * 0.1, 0.0, -sx * 0.1)), STOOL + Vector3(sx * 0.17, STOOL_TOP * 0.5 - 0.02, sz * 0.15)),
				Vector3(0.05, STOOL_TOP - 0.03, 0.05), Color.WHITE, false, 0)
	gb.box(&"wood_dark", Transform3D(Basis.IDENTITY, STOOL + Vector3(0, STOOL_TOP - 0.025, 0)), Vector3(0.46, 0.05, 0.4), Color.WHITE, false, 0)
	# The mixing bowl for the wine on its stand, near the far end.
	var krater := Vector3(-1.6, 0.0, -8.6)
	gb.cylinder(&"wood_dark", krater, 0.18, 0.12, 0.7, 10, Color.WHITE, true)
	gb.lathe(&"bronze", Transform3D(Basis.IDENTITY, krater + Vector3(0, 0.7, 0)), PackedVector2Array([Vector2(0.12, 0.0),
		Vector2(0.38, 0.18), Vector2(0.46, 0.42), Vector2(0.4, 0.62), Vector2(0.44, 0.66)]), 16, Color.WHITE, false)
	markers["krater"] = krater
	# The stair up to the upper chamber, where Penelope goes.
	gb.stairs(&"ashlar_fine", Transform3D(Basis(Vector3.UP, PI), Vector3(4.9, 0.0, -5.4)), 1.3, 2.6, 4.0, 10)
	gb.block(&"ashlar_fine", Vector3(4.25, 0.0, -11.0), Vector3(1.3, 2.6, 1.6), Color.WHITE, 0.0, Vector3.ZERO, true, 8)
	gb.block(&"wood_door", Vector3(HALF_W - 0.08, 2.6, -10.8), Vector3(0.1, 2.2, 1.2), Color.WHITE, 0.0, Vector3.ZERO, false, 8)
	# Stands for the fires that lit the hall at night (Odyssey 18.307).
	for p: Vector3 in [Vector3(-4.6, 0.0, -9.8), Vector3(3.3, 0.0, -10.2), Vector3(-4.6, 0.0, 9.6), Vector3(4.2, 0.0, 9.6)]:
		_brazier(gb, p)


## A bronze tripod on the floor at [param at] with a basin for a fire on it:
## three bowed legs on clawed feet, tied by a hoop half way up.
func _brazier(gb: GeoBuilder, at: Vector3) -> void:
	# Smoked dark above, worn bright below.
	var metal := Color(0.62, 0.60, 0.58)
	for i in 3:
		var turn := Basis(Vector3.UP, TAU * i / 3.0 + 0.4)
		var spine := func(v: float) -> Vector3:
			var out := 0.235 + 0.11 * pow(1.0 - v, 3.0) - 0.05 * sin(v * PI)
			return at + turn * Vector3(out, 0.03 + 0.93 * v, 0.0)
		var leg := func(u: float, v: float) -> Vector3:
			var c: Vector3 = spine.call(v)
			var thick := 0.017 + 0.02 * pow(1.0 - v, 9.0) + 0.006 * smoothstep(0.9, 1.0, v)
			return c + turn * Vector3(cos(u * TAU) * thick * 0.7, -0.03 * pow(1.0 - v, 12.0) * maxf(-sin(u * TAU), 0.0), sin(u * TAU) * thick)
		Sculpt.grid(gb, &"bronze", 9, 18, leg, metal, true, func(_u: float, v: float) -> Vector3: return spine.call(v))
		# Its claw.
		Sculpt.lathe(gb, &"bronze", Transform3D(turn, at + turn * Vector3(0.352, 0.0, 0.0)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.046, 0.002), Vector2(0.05, 0.022), Vector2(0.03, 0.048), Vector2(0.0, 0.056)]), 10, metal, 1.35, 2)
	for hoop: Array in [[0.40, 0.205, 0.009], [0.955, 0.262, 0.013]]:
		var ring := func(u: float, v: float) -> Vector3:
			var a := v * TAU
			var r: float = float(hoop[1]) + cos(u * TAU) * float(hoop[2])
			return at + Vector3(cos(a) * r, float(hoop[0]) + sin(u * TAU) * float(hoop[2]), sin(a) * r)
		Sculpt.grid(gb, &"bronze", 7, 30, ring, metal, true, func(_u: float, v: float) -> Vector3:
			return at + Vector3(cos(v * TAU) * float(hoop[1]), float(hoop[0]), sin(v * TAU) * float(hoop[1])))
	# The basin: hammered, its lip turned out.
	Sculpt.lathe(gb, &"bronze", Transform3D(Basis.IDENTITY, at + Vector3(0, 0.90, 0)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.12, 0.008), Vector2(0.24, 0.06),
		Vector2(0.305, 0.15), Vector2(0.325, 0.19), Vector2(0.352, 0.2), Vector2(0.35, 0.207), Vector2(0.315, 0.2), Vector2(0.28, 0.14), Vector2(0.0, 0.1)]), 30, metal.darkened(0.15), 1.0, 2)


## What is under and on a table at [param at]: trestles, a cloth in the dye
## [param col], and what the suitors are eating.
func _table(gb: GeoBuilder, at: Vector3, col: Color, salt: float) -> void:
	# (Nobody walks through it, and no arrow.)
	gb.solid(Transform3D(Basis.IDENTITY, at + Vector3(0, 0.4, 0)), Vector3(0.72, 0.8, 2.16))
	for z: float in [-0.82, 0.82]:
		for sx: float in [-1.0, 1.0]:
			var lean := Basis(Vector3.BACK, sx * 0.24)
			gb.box(&"wood_dark", Transform3D(lean, at + Vector3(sx * 0.2, 0.375, z)), Vector3(0.07, 0.79, 0.07), Color.WHITE, false, 0)
		gb.box(&"wood_dark", Transform3D(Basis.IDENTITY, at + Vector3(0, 0.73, z)), Vector3(0.6, 0.06, 0.09), Color.WHITE, false, 0)
	gb.box(&"wood_dark", Transform3D(Basis.IDENTITY, at + Vector3(0, 0.3, 0)), Vector3(0.05, 0.08, 1.7), Color.WHITE, false, 0)
	Draped.table_cloth(gb, &"wool_2s", Transform3D(Basis.IDENTITY, at + Vector3(0, 0.806, 0)), Vector2(0.8, 2.24), 0.42, col, salt)
	var top := at + Vector3(0, 0.815, 0)
	for k in 7:
		var r := Sculpt.noise(k, salt + 20.0)
		var p := top + Vector3((Sculpt.noise(k, salt + 21.0) - 0.5) * 0.44, 0.0, -0.92 + k * 0.3)
		match k % 4:
			0:
				# A drinking bowl on its foot, red-brown within.
				Sculpt.lathe_hard(gb, &"bronze", Transform3D(Basis.IDENTITY, p), PackedVector2Array([Vector2(0.034, 0.0), Vector2(0.03, 0.008), Vector2(0.012, 0.018),
					Vector2(0.014, 0.036), Vector2(0.06, 0.052), Vector2(0.078, 0.08)]), 18)
				gb.cylinder(&"tint", p + Vector3(0, 0.066, 0), 0.066, 0.066, 0.001, 14, Color(0.2, 0.02, 0.04), false, true)
			1:
				# A round loaf, scored across, dusty with flour.
				var loaf := func(u: float, v: float) -> Vector3:
					var t := u * TAU
					var rise := sin(v * PI * 0.5)
					var cut := 0.006 * smoothstep(0.02, 0.0, minf(absf(cos(t)), absf(sin(t))) * rise) * (1.0 - v * 0.4)
					return p + Vector3(cos(t) * 0.105 * rise, 0.062 * pow(cos(v * PI * 0.5), 0.6) - cut, sin(t) * 0.098 * rise)
				var crust := func(u: float, v: float) -> Color:
					return Color(0.66, 0.42, 0.2).lerp(Color(0.86, 0.74, 0.54), 0.6 * Sculpt.noise(floorf(u * 24.0), floorf(v * 8.0) + salt))
				Sculpt.grid(gb, &"tint", 26, 8, loaf, crust, true, p - Vector3(0, 0.1, 0))
			2:
				# A platter with a joint of meat on it, its bone at one end.
				Sculpt.lathe_hard(gb, &"wood_pale", Transform3D(Basis.IDENTITY, p), PackedVector2Array([Vector2(0.0, 0.006), Vector2(0.12, 0.006), Vector2(0.15, 0.022), Vector2(0.155, 0.018)]), 22)
				var turn := Basis(Vector3.UP, r * TAU)
				Sculpt.lathe(gb, &"tint", Transform3D(turn * Basis(Vector3.BACK, PI * 0.5), p + Vector3(0, 0.045, 0) + turn * Vector3(0.09, 0, 0)), PackedVector2Array([Vector2(0.0, 0.0),
					Vector2(0.04, 0.02), Vector2(0.052, 0.07), Vector2(0.03, 0.14), Vector2(0.012, 0.165), Vector2(0.01, 0.21), Vector2(0.0, 0.215)]), 12,
					func(u: float, v: float) -> Color:
						return Color(0.82, 0.76, 0.62) if v > 0.72 else Color(0.36, 0.16, 0.08).lerp(Color(0.62, 0.34, 0.16), Sculpt.noise(floorf(u * 9.0), floorf(v * 9.0))), 1.0, 3)
			3:
				# A wine jug.
				_jugs.append(Transform3D(Basis(Vector3.UP, r * TAU), p - Vector3(0, 0.008, 0)))


## Benches behind the tables, for the suitors' seats.
func _benches() -> void:
	var xfs: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		for i in 4:
			if side > 0.0 and i == 0:
				continue
			xfs.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(side * 5.45, 0.0, -7.4 + i * 4.8)))
	Props._multimesh(self, Clutter.bench_mesh(), xfs, "Benches")


## Twelve axes set up in a trench in a straight line, their heads at the
## height of the archer's line, each with a ring for the arrow to pass
## (Odyssey 21.120-123, 21.420-423).
func _axes(gb: GeoBuilder, eye: Vector3) -> void:
	var first := line_point(eye, AXES_FROM_Z)
	var last := line_point(eye, AXES_FROM_Z - (AXES - 1) * AXES_SPACING)
	# The trench dug for them, its earth stamped down.
	gb.block(&"rubble", Vector3(first.x - 0.18, 0.0, last.z - 0.4), Vector3(0.36, 0.02, first.z - last.z + 0.8),
		Color.WHITE, 0.0, Vector3.ZERO, false, 8)
	for c: Vector3 in ring_centres(eye):
		# The haft, up into the head from below.
		gb.cylinder(&"wood_pale", Vector3(c.x, 0.0, c.z), 0.025, 0.022, c.y - 0.06, 6, Color.WHITE, false)
		# A double axe of bronze, its two blades flaring from a narrow waist
		# to either side of the line.
		for side: float in [-1.0, 1.0]:
			for k in 6:
				var t0 := k / 6.0
				var t1 := (k + 1) / 6.0
				var inner0 := Vector3(c.x + side * 0.045, c.y + lerpf(-0.035, 0.035, t0), c.z)
				var inner1 := Vector3(c.x + side * 0.045, c.y + lerpf(-0.035, 0.035, t1), c.z)
				var a0 := lerpf(-1.1, 1.1, t0)
				var a1 := lerpf(-1.1, 1.1, t1)
				var outer0 := Vector3(c.x + side * (0.11 + 0.13 * cos(a0)), c.y + 0.15 * sin(a0), c.z)
				var outer1 := Vector3(c.x + side * (0.11 + 0.13 * cos(a1)), c.y + 0.15 * sin(a1), c.z)
				for dz: float in [-0.01, 0.01]:
					var off := Vector3(0, 0, dz)
					if (dz > 0.0) == (side > 0.0):
						gb.quad(&"bronze", inner0 + off, outer0 + off, outer1 + off, inner1 + off, Color.WHITE, false)
					else:
						gb.quad(&"bronze", inner1 + off, outer1 + off, outer0 + off, inner0 + off, Color.WHITE, false)
		# The ring at the head, which the arrow must pass through.
		gb.lathe(&"bronze", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3(0, 0, 0.012)),
			PackedVector2Array([Vector2(0.075, 0.0), Vector2(0.075, 0.024)]), 14, Color.WHITE, false)
		gb.lathe(&"bronze", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3(0, 0, -0.012)),
			PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.06, 0.024)]), 14, Color.WHITE, false)


## Bakes where men can walk in the hall.
func bake_navigation() -> void:
	var navmesh := NavigationMesh.new()
	# Whole cells, so that nothing is rounded.
	navmesh.cell_size = 0.25
	navmesh.cell_height = 0.25
	navmesh.agent_radius = 0.25
	navmesh.agent_height = 1.75
	navmesh.agent_max_climb = 0.25
	navmesh.agent_max_slope = 40.0
	navmesh.region_min_size = 4.0
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_collision_mask = 1
	navmesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	navmesh.filter_baking_aabb = AABB(Vector3(-HALF_W - 3.5, -0.5, FAR_Z - 0.5), Vector3(HALF_W * 2.0 + 4.0, 3.5, DOOR_Z - FAR_Z + 4.0))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(navmesh, source, self)
	NavigationServer3D.bake_from_source_geometry_data(navmesh, source)
	nav_region = NavigationRegion3D.new()
	nav_region.navigation_mesh = navmesh
	add_child(nav_region)
