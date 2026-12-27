class_name Shipwright
extends RefCounted
## The carpentry of the ships: planks laid edge to edge and pegged, ribs,
## thwarts, rope and paint, all drawn by one material (shipwood.gdshader) and
## gathered into one mesh a ship. The lines of the hull are those of [Ship]
## (its _hull_point): this is what they are built of.
##
## [codeblock]
## var hull := MeshInstance3D.new()
## hull.mesh = Shipwright.hull(true, true)   # at sea, mast stepped
## var fleet := Shipwright.hull(false, true) # drawn up, mast laid down
## [/codeblock]

## What a surface is, for the shader.
enum Stuff { WOOD, ROPE, PAINT, LEATHER }

## Strakes from gunwale to gunwale.
const STRAKES := 16.0
const OAK := Color(0.44, 0.31, 0.19)
const PALE := Color(0.55, 0.42, 0.27)
const DARK := Color(0.27, 0.18, 0.11)
const HEMP := Color(0.42, 0.34, 0.22)
const RED := Color(0.50, 0.10, 0.06)

## How far (m) above her own place a ship drawn up on land is built, so that
## her keel lies on the ground there.
const LIFT := 1.05

static var _material: ShaderMaterial
static var _ashore: ShaderMaterial
static var _made: Dictionary = {}

var _at := PackedVector3Array()
var _normal := PackedVector3Array()
var _uv := PackedVector2Array()
var _kind := PackedVector2Array()
var _tint := PackedColorArray()
var _index := PackedInt32Array()
var _salt := 0.0
## The long ropes, kept apart: what thins a mesh for the distance would cut
## them into dashes.
var _stays: Shipwright


## What every ship is drawn with.
static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = Mats.shader("shipwood.gdshader")
		_material.set_shader_parameter("local_space", true)
		if Mats.photo_wanted():
			var p := Mats.photo_params("photo", "timber")
			for key: String in p:
				_material.set_shader_parameter(key, p[key])
			_material.set_shader_parameter("use_photo", not p.is_empty())
	return _material


## Forgets what was made (tests, and a change of the graphics settings).
static func reset() -> void:
	_made.clear()
	_material = null
	_ashore = null


## The same for a ship raised by [constant LIFT].
static func material_ashore() -> ShaderMaterial:
	if _ashore == null:
		_ashore = material().duplicate() as ShaderMaterial
		_ashore.set_shader_parameter("waterline", 0.12 + LIFT)
	return _ashore


## One oar, pivoting at the gunwale, its blade out over the water (+X) and its
## handle reaching 1.3 m inboard (-X), worn dark by hands and sleeved with
## leather where it works against the pin.
static func oar() -> ArrayMesh:
	if not _made.has("oar"):
		var w := Shipwright.new()
		w.rod(PackedVector3Array([Vector3(-1.32, 0, 0), Vector3(-1.2, 0, 0), Vector3(-0.65, 0, 0), Vector3(-0.5, 0, 0), Vector3(1.4, 0, 0), Vector3(3.3, 0, 0)]),
			PackedFloat32Array([0.018, 0.021, 0.022, 0.034, 0.033, 0.024]), 10, Color(PALE.r, PALE.g, PALE.b, 0.0))
		w.rod(PackedVector3Array([Vector3(-0.17, 0, 0), Vector3(0.17, 0, 0)]), PackedFloat32Array([0.039, 0.039]), 10, Color(0.20, 0.12, 0.07, 0.0), 1.0, Stuff.LEATHER)
		var spine := PackedVector3Array()
		var wide := PackedFloat32Array()
		for i in 9:
			var t := i / 8.0
			spine.append(Vector3(lerpf(3.0, 4.1, t), 0, 0))
			wide.append(lerpf(0.022, 0.105, smoothstep(0.0, 0.5, t)) * (1.0 - 0.35 * smoothstep(0.8, 1.0, t)))
		w.leaf(spine, wide, Vector3.BACK, 0.016, Color(PALE.r, PALE.g, PALE.b, 0.0))
		_made["oar"] = w.mesh()
	return _made["oar"]


## The tiller: a bar from the head of the steering oar in toward the helmsman
## (-X), pinned and lashed into the loom.
static func tiller() -> ArrayMesh:
	if not _made.has("tiller"):
		var w := Shipwright.new()
		var tilt := Basis(Vector3(0, 0, 1), 0.04)
		var mid := Vector3(-0.72, -0.03, 0.06)
		w.rod(PackedVector3Array([mid + tilt * Vector3(-0.77, 0, 0), mid + tilt * Vector3(-0.7, 0, 0), mid + tilt * Vector3(0.2, 0, 0), mid + tilt * Vector3(0.78, 0, 0)]),
			PackedFloat32Array([0.026, 0.024, 0.03, 0.04]), 10, Color(PALE.r, PALE.g, PALE.b, 0.0))
		w.rod(PackedVector3Array([Vector3(0, -0.34, 0.0), Vector3(0, 0.0, 0.0), Vector3(0, 0.1, 0.0)]), PackedFloat32Array([0.058, 0.07, 0.045]), 12, Color(OAK.r, OAK.g, OAK.b, 0.0))
		w.lashing(Vector3(-0.02, -0.13, 0.0), Vector3.UP, 0.066, 4)
		_made["tiller"] = w.mesh()
	return _made["tiller"]


## The ropes about the sail: its bolt rope, the sheets from its lower corners
## and the brails that gather it to the yard. [param cloth](u, v) is where the
## sail lies (u across, v down).
static func sail_ropes(cloth: Callable) -> ArrayMesh:
	var w := Shipwright.new()
	for side: float in [0.0, 1.0]:
		var edge := PackedVector3Array()
		for i in 17:
			edge.append(cloth.call(side, i / 16.0))
		w.stay(edge, 0.014)
		var foot: Vector3 = cloth.call(side, 1.0)
		w.line(foot, Ship._hull_point(side, 0.70, 0.05) - Vector3(0, 0, -1.0), 0.012, 0.12)
	var hem := PackedVector3Array()
	for i in 25:
		hem.append(cloth.call(i / 24.0, 1.0))
	w.stay(hem, 0.014)
	for k in range(1, 8):
		# Up the face of the sail through its rings, and over the yard.
		var brail := PackedVector3Array()
		for i in 13:
			brail.append((cloth.call(k / 8.0, 1.0 - i / 12.0) as Vector3) + Vector3(0, 0, -0.018))
		w.stay(brail, 0.007)
		w.lashing((cloth.call(k / 8.0, 0.0) as Vector3) + Vector3(0, 0.1, -0.1), Vector3.RIGHT, 0.075, 2)
	return w.mesh()


## A ship's hull with all that is fixed to it. [param rigged]: afloat, the
## mast stepped and stayed and the steering oar down; else drawn up on land,
## the mast lowered into its crutch, the oars laid inboard and the hull shored
## upright. [param red]: "red-cheeked", the bows painted.
static func hull(rigged: bool, red: bool) -> ArrayMesh:
	var key := "%s%s%s" % [rigged, red, Game.lite]
	if not _made.has(key):
		var w := Shipwright.new()
		w._planking(red)
		w._frames()
		w._posts(red)
		w._decks()
		if rigged:
			w._rig()
		else:
			w._laid_up()
			for i in w._at.size():
				w._at[i].y += LIFT
		_made[key] = w.mesh(material() if rigged else material_ashore())
	return _made[key]


# --- the parts of a ship ------------------------------------------------------

## Half the room (m) inside the hull at [param z] along it and [param y] up.
static func room(z: float, y: float) -> float:
	var v := clampf(z / Ship.LENGTH + 0.5, 0.0, 1.0)
	var low := Ship._hull_point(0.5, v, 0.1).y
	var top := Ship._sheer(v)
	if y <= low:
		return 0.0
	var c := pow(clampf((top - y) / (top - low), 0.0, 1.0), 1.0 / 1.4)
	return maxf(Ship._half_beam(v) - 0.1, 0.0) * sqrt(1.0 - c * c)


func _planking(red: bool) -> void:
	var fine := 1 if Game.lite else 2
	var nu := 14 * fine
	var nv := 36 * fine
	var girth := func(v: float) -> float:
		return maxf((Ship._half_beam(v) + 1.3) * 2.0 / STRAKES, 0.04)
	# Outside: tarred black, the bows red.
	grid(nu, nv, func(u: float, v: float) -> Vector3: return Ship._hull_point(u, v, 0.0),
		func(u: float, v: float) -> Vector2: return Vector2(v * Ship.LENGTH, u * STRAKES),
		func(u: float, v: float) -> Color:
			var up := absf(u - 0.5) * 2.0
			if red and v < 0.13 - 0.03 * (1.0 - up) and up > 0.3:
				return Color(RED.r, RED.g, RED.b, 0.0)
			return Color(DARK.r, DARK.g, DARK.b, 1.0),
		Stuff.WOOD, func(_u: float, v: float) -> float: return girth.call(v), false)
	# Inside, bare and worn.
	grid(nu, nv, func(u: float, v: float) -> Vector3: return Ship._hull_point(u, v, 0.09),
		func(u: float, v: float) -> Vector2: return Vector2(v * Ship.LENGTH + 3.0, u * STRAKES + 40.0),
		func(_u: float, _v: float) -> Color: return Color(OAK.r, OAK.g, OAK.b, 0.0),
		Stuff.WOOD, func(_u: float, v: float) -> float: return girth.call(v), true)
	for side: float in [-1.0, 1.0]:
		var u := 0.5 + 0.5 * side
		# The gunwale: a cap over both skins.
		var line := PackedVector3Array()
		for i in 49:
			line.append(Ship._hull_point(u, i / 48.0, 0.045) + Vector3(0.0, 0.015, 0.0))
		strap(line, Vector2(0.17, 0.055), Color(OAK.r, OAK.g, OAK.b, 0.0), Vector3.UP)
		# Two rubbing strakes that stiffen the side.
		for low: Array in [[0.14, 0.075, 0.6], [0.27, 0.06, 1.0]]:
			var run := PackedVector3Array()
			for i in 45:
				var v := lerpf(0.02, 0.98, i / 44.0)
				run.append(Ship._hull_point(0.5 + side * (0.5 - float(low[0]) * 0.5), v, -0.02))
			strap(run, Vector2(float(low[1]), 0.06), Color(DARK.r, DARK.g, DARK.b, float(low[2])), Vector3.UP)
		# An eye at each bow, to see her way by: the white, a ring, the pupil.
		for ring: Array in [[0.0, 1.0, Color(0.86, 0.82, 0.70)], [0.004, 0.56, Color(0.06, 0.05, 0.05)], [0.008, 0.26, Color(0.72, 0.56, 0.20)]]:
			var lift: float = ring[0]
			var r: float = ring[1]
			var col: Color = ring[2]
			var eye := func(a: float, k: float) -> Vector3:
				# Almond-shaped, drawn out to its corners.
				var x := cos(a * TAU) * (0.0185 if r > 0.9 else 0.0135) * r * k
				var narrow := 0.8 * pow(absf(sin(a * TAU)), 0.7) if r > 0.9 else 1.0
				var y := sin(a * TAU) * 0.052 * r * k * narrow
				return Ship._hull_point(0.5 + side * (0.335 + y), 0.064 + x, -0.012 - lift)
			grid(28, 2, eye, func(a: float, k: float) -> Vector2: return Vector2(a, k), func(_a: float, _k: float) -> Color: return Color(col.r, col.g, col.b, 0.0),
				Stuff.PAINT, func(_u: float, _v: float) -> float: return 0.2, side < 0.0)
	# The keel under her, from forefoot to stern.
	var keel := PackedVector3Array()
	for i in 41:
		keel.append(Ship._hull_point(0.5, i / 40.0, -0.05))
	strap(keel, Vector2(0.14, 0.17), Color(DARK.r, DARK.g, DARK.b, 0.9), Vector3.UP)


## Ribs inside the planking, thwarts on their knees, thole pins and loops.
func _frames() -> void:
	var step := 0.05 if Game.lite else 0.033
	var v := 0.09
	while v < 0.93:
		var rib := PackedVector3Array()
		for i in 13:
			rib.append(Ship._hull_point(lerpf(0.015, 0.985, i / 12.0), v, 0.12))
		strap(rib, Vector2(0.09, 0.07), Color(OAK.r * 0.86, OAK.g * 0.84, OAK.b * 0.8, 0.0), Vector3.BACK)
		v += step
	for k in range(1, Ship.OARS_A_SIDE - 1):
		var z := Ship.station_z(k) - 0.55
		var half := room(z, 0.42)
		board(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0.45, z)), Vector3(0.3, 0.06, half * 2.0), PALE)
		for side: float in [-1.0, 1.0]:
			# The knee under its end, and a post at its middle.
			rod(PackedVector3Array([Vector3(side * (room(z, 0.72) - 0.02), 0.72, z), Vector3(side * (half - 0.1), 0.52, z), Vector3(side * (half - 0.42), 0.45, z)]),
				PackedFloat32Array([0.035, 0.05, 0.02]), 6, Color(OAK.r, OAK.g, OAK.b, 0.0))
		board(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.28, z)), Vector3(0.09, 0.07, 0.3), OAK)
	for k in Ship.OARS_A_SIDE:
		var z := Ship.station_z(k)
		for side: float in [-1.0, 1.0]:
			var x := side * (Ship._half_beam(z / Ship.LENGTH + 0.5) - 0.05)
			var y := Ship._sheer(z / Ship.LENGTH + 0.5)
			rod(PackedVector3Array([Vector3(x, y - 0.06, z - 0.07), Vector3(x + side * 0.012, y + 0.2, z - 0.07)]), PackedFloat32Array([0.026, 0.018]), 8, Color(PALE.r, PALE.g, PALE.b, 0.0))
			# The leather loop that holds the oar to its pin.
			var loop := PackedVector3Array()
			for i in 11:
				var a := TAU * i / 10.0
				loop.append(Vector3(x + side * 0.01, y + 0.075 + 0.045 * sin(a), z - 0.01 + 0.075 * cos(a)))
			strap(loop, Vector2(0.022, 0.008), Color(0.20, 0.12, 0.07, 0.0), Vector3.RIGHT, Stuff.LEATHER)


## The stem with its horn, and the stern that curls up over the helmsman to a
## goose's head.
func _posts(red: bool) -> void:
	var half := Ship.LENGTH * 0.5
	var bow := RED if red else DARK
	var stem := PackedVector3Array([Ship._hull_point(0.5, 0.11, -0.02), Ship._hull_point(0.5, 0.055, -0.03), Ship._hull_point(0.5, 0.012, -0.03), Vector3(0, 0.4, -half - 0.03),
		Vector3(0, 1.4, -half - 0.05), Vector3(0, 2.05, -half - 0.2), Vector3(0, 2.55, -half - 0.52), Vector3(0, 2.86, -half - 0.98)])
	rod(smooth(stem, 4), PackedFloat32Array([0.06, 0.1, 0.13, 0.14, 0.14, 0.13, 0.1, 0.035]), 10, Color(bow.r, bow.g, bow.b, 0.0 if red else 0.9), 1.5)
	var top := Ship._sheer(1.0)
	var stern := PackedVector3Array([Ship._hull_point(0.5, 0.87, -0.02), Ship._hull_point(0.5, 0.94, -0.03), Ship._hull_point(0.5, 0.988, -0.03), Vector3(0, 0.6, half + 0.03),
		Vector3(0, top - 0.6, half + 0.06), Vector3(0, top + 0.5, half + 0.07), Vector3(0, top + 1.2, half - 0.38), Vector3(0, top + 1.42, half - 1.05),
		Vector3(0, top + 1.18, half - 1.55), Vector3(0, top + 0.88, half - 1.62)])
	rod(smooth(stern, 4), PackedFloat32Array([0.06, 0.11, 0.14, 0.14, 0.13, 0.115, 0.095, 0.08, 0.075, 0.07]), 10, Color(DARK.r, DARK.g, DARK.b, 0.85), 1.5)
	# The goose's head and bill at its end, looking forward along the ship.
	var neck := Vector3(0, top + 0.88, half - 1.62)
	rod(smooth(PackedVector3Array([neck + Vector3(0, 0.05, 0.02), neck + Vector3(0, -0.09, -0.02), neck + Vector3(0, -0.17, -0.14), neck + Vector3(0, -0.2, -0.32), neck + Vector3(0, -0.21, -0.44)]), 4),
		PackedFloat32Array([0.07, 0.1, 0.105, 0.045, 0.012]), 10, Color(0.60, 0.50, 0.33, 0.0), 0.8, Stuff.PAINT)
	for side: float in [-1.0, 1.0]:
		rod(PackedVector3Array([neck + Vector3(side * 0.075, -0.13, -0.13), neck + Vector3(side * 0.092, -0.13, -0.13)]), PackedFloat32Array([0.022, 0.012]), 8, Color(0.05, 0.04, 0.04, 0.0), 1.0, Stuff.PAINT)
		# A rail either side of the helmsman, sweeping up into the stern.
		var rail := PackedVector3Array()
		for i in 13:
			var v := lerpf(0.76, 0.985, i / 12.0)
			rail.append(Ship._hull_point(0.5 + side * 0.5, v, 0.05) + Vector3(0, 0.42 * smoothstep(0.76, 0.82, v), 0))
		rod(rail, PackedFloat32Array([0.028, 0.03, 0.028]), 8, Color(PALE.r, PALE.g, PALE.b, 0.0))
		for v: float in [0.80, 0.84, 0.88, 0.92, 0.955]:
			var foot := Ship._hull_point(0.5 + side * 0.5, v, 0.05)
			rod(PackedVector3Array([foot, foot + Vector3(0, 0.42, 0)]), PackedFloat32Array([0.022, 0.018]), 7, Color(PALE.r, PALE.g, PALE.b, 0.0))


## The floor she is walked on: a gangway of planks down her middle, and the
## half decks at bow and stern on their beams.
func _decks() -> void:
	var lay := func(middle: Vector3, wide: float, long: float, pieces: int, across: int) -> void:
		for i in across:
			for j in pieces:
				var salt := Sculpt.noise(i * 7.0 + middle.z, j * 3.0)
				var x := (i - (across - 1) * 0.5) * wide / across
				var at := middle + Vector3(x, 0.006 * salt, (j - (pieces - 1) * 0.5) * long / pieces)
				# Cut to the hull where she narrows.
				var ends := [at.z - long / pieces * 0.5, at.z + long / pieces * 0.5]
				var need := absf(x) + wide / across * 0.5
				while ends[1] - ends[0] > 0.2 and room(ends[0], middle.y - 0.03) < need:
					ends[0] += 0.05
				while ends[1] - ends[0] > 0.2 and room(ends[1], middle.y - 0.03) < need:
					ends[1] -= 0.05
				if ends[1] - ends[0] < 0.25:
					continue
				at.z = (ends[0] + ends[1]) * 0.5
				board(Transform3D(Basis(Vector3.UP, 0.004 * (salt - 0.5)), at), Vector3(wide / across - 0.012, 0.045, ends[1] - ends[0] - 0.012),
					PALE.lerp(OAK, 0.3 + 0.6 * salt))
	lay.call(Vector3(0, 0.12, 0), Ship.BEAM * 0.6, Ship.LENGTH * 0.72, 4, 10)
	lay.call(Vector3(0, 0.3, Ship.LENGTH * 0.5 - 3.2), 2.2, 2.6, 1, 11)
	lay.call(Vector3(0, 0.55, -Ship.LENGTH * 0.5 + 2.6), 1.6, 2.4, 1, 8)
	for one: Array in [[0.21, Ship.LENGTH * 0.5 - 4.5], [0.21, Ship.LENGTH * 0.5 - 1.95], [0.46, -Ship.LENGTH * 0.5 + 3.8], [0.46, -Ship.LENGTH * 0.5 + 1.5]]:
		board(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, one[0], one[1])), Vector3(0.12, 0.12, room(one[1], float(one[0]) - 0.06) * 2.0), OAK)
	# What a crew stows: rope in coils, a jar or two lashed by the mast.
	for c: Array in [[Vector3(0.62, 0.17, -2.1), 0.2], [Vector3(-0.55, 0.6, -Ship.LENGTH * 0.5 + 2.9), 0.17], [Vector3(-0.72, 0.35, Ship.LENGTH * 0.5 - 4.0), 0.18]]:
		coil(c[0], c[1], 4)


func _rig() -> void:
	# The mast in its box, bound with rope where it is scarfed.
	var z := -1.0
	rod(PackedVector3Array([Vector3(0, 0.05, z), Vector3(0, 3.0, z), Vector3(0, 6.0, z), Vector3(0, 9.0, z), Vector3(0, 9.25, z)]),
		PackedFloat32Array([0.135, 0.125, 0.105, 0.08, 0.05]), 14, Color(PALE.r, PALE.g, PALE.b, 0.0))
	for y: float in [0.62, 2.35, 4.6, 7.0, 8.75]:
		lashing(Vector3(0, y, z), Vector3.UP, lerpf(0.137, 0.085, y / 9.0), 5)
	for side: float in [-1.0, 1.0]:
		board(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(side * 0.2, 0.32, z)), Vector3(0.09, 0.34, 0.42), OAK)
	# The yard: thick at its middle, a spar scarfed of two.
	rod(PackedVector3Array([Vector3(-3.9, 8.44, z - 0.12), Vector3(-1.9, 8.42, z - 0.12), Vector3(0, 8.4, z - 0.12), Vector3(1.9, 8.42, z - 0.12), Vector3(3.9, 8.44, z - 0.12)]),
		PackedFloat32Array([0.04, 0.062, 0.078, 0.062, 0.04]), 12, Color(OAK.r, OAK.g, OAK.b, 0.0))
	lashing(Vector3(-0.0, 8.41, z - 0.1), Vector3.RIGHT, 0.1, 6)
	var masthead := Vector3(0, 9.0, z)
	# The forestay, two backstays that leave the helmsman his view, lifts to
	# the yard's ends and the halyard down to its cleat.
	line(masthead, Vector3(0, 1.75, -Ship.LENGTH * 0.5 + 0.35), 0.013, 0.12)
	for side: float in [-1.0, 1.0]:
		line(masthead, Ship._hull_point(0.5 + side * 0.5, 0.80, 0.05), 0.012, 0.16)
		line(masthead, Ship._hull_point(0.5 + side * 0.5, 0.52, 0.05), 0.012, 0.06)
		line(masthead, Vector3(side * 3.75, 8.45, z - 0.12), 0.009, 0.1)
		# Braces from the yard's ends to the quarters.
		line(Vector3(side * 3.8, 8.42, z - 0.1), Ship._hull_point(0.5 + side * 0.5, 0.86, 0.05) + Vector3(0, 0.35, 0), 0.009, 0.5)
	line(masthead + Vector3(0.09, -0.1, 0.05), Vector3(0.24, 0.75, z + 0.35), 0.011, 0.03)
	line(masthead + Vector3(-0.09, -0.1, 0.05), Vector3(-0.24, 0.75, z + 0.35), 0.011, 0.03)
	_steering_oar(Vector3(Ship.BEAM * 0.5 + 0.12, 0.2, Ship.LENGTH * 0.5 - 2.6), Basis(Vector3.RIGHT, 0.55))


## The steering oar on the quarter, its loom through a loop of rope.
func _steering_oar(at: Vector3, turn: Basis) -> void:
	rod(PackedVector3Array([at + turn * Vector3(0, 0, -2.1), at + turn * Vector3(0, 0, 0.4), at + turn * Vector3(0, 0, 2.3)]), PackedFloat32Array([0.05, 0.06, 0.045]), 12,
		Color(PALE.r, PALE.g, PALE.b, 0.0))
	var blade := PackedVector3Array()
	var wide := PackedFloat32Array()
	for i in 9:
		var t := i / 8.0
		blade.append(at + turn * Vector3(0, 0, lerpf(1.0, 2.7, t)))
		wide.append(lerpf(0.06, 0.3, smoothstep(0.0, 0.45, t)) * (1.0 - 0.25 * smoothstep(0.75, 1.0, t)))
	leaf(blade, wide, turn * Vector3.UP, 0.028, Color(OAK.r, OAK.g, OAK.b, 0.25))
	lashing(at + turn * Vector3(0, 0, -0.62), turn * Vector3.BACK, 0.068, 6)


## Drawn up on land: her mast down in its crutch, sail and yard bound along
## it, oars under the thwarts, shores against her sides and stones by her keel.
func _laid_up() -> void:
	rod(PackedVector3Array([Vector3(0.28, 0.72, -5.2), Vector3(0.24, 1.0, -1.0), Vector3(0.18, 1.62, 7.6)]), PackedFloat32Array([0.13, 0.12, 0.075]), 12, Color(PALE.r, PALE.g, PALE.b, 0.0))
	rod(PackedVector3Array([Vector3(-0.12, 0.84, -3.6), Vector3(-0.1, 1.18, 0.5), Vector3(-0.08, 1.42, 4.0)]), PackedFloat32Array([0.05, 0.08, 0.045]), 10, Color(OAK.r, OAK.g, OAK.b, 0.0))
	# The sail rolled on its yard.
	var roll := PackedVector3Array()
	var fat := PackedFloat32Array()
	for i in 25:
		var t := i / 24.0
		roll.append(Vector3(-0.12 + 0.02 * sin(t * 23.0), lerpf(0.92, 1.42, t), lerpf(-3.3, 3.7, t)))
		fat.append(0.17 * (0.45 + 0.55 * sin(PI * clampf(t * 1.04, 0.0, 1.0))) * (1.0 + 0.13 * sin(t * 37.0) + 0.09 * sin(t * 61.0)))
	rod(roll, fat, 14, Color(0.72, 0.67, 0.55, 0.0), 0.8, Stuff.PAINT)
	for i in 7:
		var t := lerpf(0.1, 0.9, i / 6.0)
		lashing(Vector3(-0.12, lerpf(0.92, 1.42, t) , lerpf(-3.3, 3.7, t)), Vector3(0, 0.07, 1).normalized(), 0.165, 2)
	# The crutch.
	for side: float in [-1.0, 1.0]:
		rod(PackedVector3Array([Vector3(side * 0.42, 0.3, 6.6), Vector3(0.18 - side * 0.16, 1.78, 6.6)]), PackedFloat32Array([0.045, 0.04]), 8, Color(OAK.r, OAK.g, OAK.b, 0.0))
	lashing(Vector3(0.18, 1.5, 6.6), Vector3.BACK, 0.12, 4)
	for side: float in [-1.0, 1.0]:
		for i in 5:
			var x := side * (0.95 + 0.075 * i)
			rod(PackedVector3Array([Vector3(x, 0.56 + 0.03 * (i % 2), -4.8 + 0.2 * i), Vector3(x + side * 0.05, 0.6 + 0.035 * (i % 3), 0.9 + 0.2 * i)]), PackedFloat32Array([0.03, 0.026]), 7, Color(PALE.r, PALE.g, PALE.b, 0.0))
		# Shores: trunks set against the rubbing strake, their feet in the sand.
		for v: float in [0.24, 0.42, 0.6, 0.77]:
			var head := Ship._hull_point(0.5 + side * 0.42, v, -0.06)
			var foot := Vector3(head.x + side * 1.0, -1.05, head.z + 0.25 * sin(v * 40.0))
			rod(PackedVector3Array([foot, head]), PackedFloat32Array([0.085, 0.065]), 8, Color(DARK.r * 1.3, DARK.g * 1.25, DARK.b * 1.1, 0.0))
	_steering_oar(Vector3(0.75, 0.66, 4.6), Basis(Vector3.RIGHT, -0.05) * Basis(Vector3.BACK, PI * 0.5))


# --- joinery --------------------------------------------------------------------

## A surface [param pos](u, v), [param nu] by [param nv]; [param uv](u, v) is
## metres along the grain and, across it, boards (its whole part which board,
## the rest how far over it); [param width] the metres of a board there.
func grid(nu: int, nv: int, pos: Callable, uv: Callable, col: Callable, stuff: Stuff, width: Callable, flip: bool) -> void:
	var first := _at.size()
	for j in nv + 1:
		var v := float(j) / nv
		for i in nu + 1:
			var u := float(i) / nu
			var p: Vector3 = pos.call(u, v)
			var du: Vector3 = (pos.call(minf(u + 0.004, 1.0), v) as Vector3) - (pos.call(maxf(u - 0.004, 0.0), v) as Vector3)
			var dv: Vector3 = (pos.call(u, minf(v + 0.004, 1.0)) as Vector3) - (pos.call(u, maxf(v - 0.004, 0.0)) as Vector3)
			var n := du.cross(dv).normalized()
			_put(p, -n if flip else n, uv.call(u, v), stuff, width.call(u, v), col.call(u, v))
	for j in nv:
		for i in nu:
			var a := first + j * (nu + 1) + i
			_quad(a, a + 1, a + nu + 2, a + nu + 1)


## A board [param size] (across, thick, along its grain).
func board(xf: Transform3D, size: Vector3, col: Color) -> void:
	_salt += 1.0
	var h := size * 0.5
	var c := Color(col.r, col.g, col.b, 0.0)
	# Its four long sides, then its ends.
	for f: Array in [[Vector3.UP, Vector3.RIGHT, h.y, h.x], [Vector3.DOWN, Vector3.LEFT, h.y, h.x], [Vector3.RIGHT, Vector3.DOWN, h.x, h.y], [Vector3.LEFT, Vector3.UP, h.x, h.y]]:
		var n: Vector3 = f[0]
		var side: Vector3 = f[1]
		var first := _at.size()
		for q: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
			var p: Vector3 = n * float(f[2]) + side * float(f[3]) * float(q[0]) + Vector3.BACK * h.z * float(q[1])
			_put(xf * p, xf.basis * n, Vector2(p.z + _salt * 1.7, _salt + 0.5 + 0.5 * float(q[0])), Stuff.WOOD, float(f[3]) * 2.0, c)
		_quad(first, first + 1, first + 2, first + 3)
	for end: float in [-1.0, 1.0]:
		var first := _at.size()
		for q: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
			_put(xf * Vector3(h.x * float(q[0]), h.y * float(q[1]), h.z * end), xf.basis * Vector3(0, 0, end), Vector2(_salt * 1.7 + h.y * float(q[1]), _salt + 0.5 + 0.4 * float(q[0])), Stuff.WOOD,
				h.x * 2.0, c.darkened(0.25))
		_quad(first, first + 1, first + 2, first + 3)


## A round piece along [param path], as thick as [param radii] (spread evenly
## over it) and [param deep] times as deep as wide.
func rod(path: PackedVector3Array, radii: PackedFloat32Array, sides: int, col: Color, deep: float = 1.0, stuff: Stuff = Stuff.WOOD) -> void:
	_salt += 1.0
	if Game.lite:
		sides = maxi(sides * 2 / 3, 5)
	var first := _at.size()
	var along := 0.0
	var side := Vector3.RIGHT
	for j in path.size():
		var way := (path[mini(j + 1, path.size() - 1)] - path[maxi(j - 1, 0)]).normalized()
		if j == 0 and absf(way.dot(side)) > 0.9:
			side = Vector3.UP
		side = (side - way * way.dot(side)).normalized()
		var up := way.cross(side)
		if j > 0:
			along += path[j].distance_to(path[j - 1])
		var t := float(j) / (path.size() - 1) * (radii.size() - 1)
		var k := mini(int(t), radii.size() - 2)
		var r := lerpf(radii[k], radii[k + 1], t - k)
		for i in sides + 1:
			var a := TAU * i / sides
			var off := side * cos(a) + up * sin(a) * deep
			# (Round the rod the board's own edges never show.)
			_put(path[j] + off * r, (side * cos(a) * deep + up * sin(a)).normalized(), Vector2(along + _salt * 1.3, _salt + 0.12 + 0.76 * absf(i * 2.0 / sides - 1.0)), stuff, TAU * r, col)
	for j in path.size() - 1:
		for i in sides:
			var a := first + j * (sides + 1) + i
			_quad(a, a + 1, a + sides + 2, a + sides + 1)
	# Its ends closed.
	for end in 2:
		var j := 0 if end == 0 else path.size() - 1
		var n := (path[0] - path[1]).normalized() if end == 0 else (path[-1] - path[-2]).normalized()
		var mid := _put(path[j], n, Vector2(_salt * 1.3, _salt + 0.5), stuff, 0.1, col.darkened(0.2))
		var ring := first + j * (sides + 1)
		for i in sides:
			_face(mid, ring + i, ring + i + 1)


## A flat strip [param size] (across, thick) laid along [param path], its
## broad face toward [param face].
func strap(path: PackedVector3Array, size: Vector2, col: Color, face: Vector3, stuff: Stuff = Stuff.WOOD) -> void:
	_salt += 1.0
	var first := _at.size()
	var along := 0.0
	for j in path.size():
		var way := (path[mini(j + 1, path.size() - 1)] - path[maxi(j - 1, 0)]).normalized()
		var side := way.cross(face).normalized()
		var up := side.cross(way)
		if j > 0:
			along += path[j].distance_to(path[j - 1])
		var corner := [side * size.x - up * size.y, side * size.x + up * size.y, -side * size.x + up * size.y, -side * size.x - up * size.y]
		for i in 4:
			var a: Vector3 = corner[i] * 0.5
			var b: Vector3 = corner[(i + 1) % 4] * 0.5
			var n := (a + b).normalized()
			_put(path[j] + a, n, Vector2(along + _salt, _salt * 3.0), stuff, a.distance_to(b), col)
			_put(path[j] + b, n, Vector2(along + _salt, _salt * 3.0 + 0.999), stuff, a.distance_to(b), col)
	for j in path.size() - 1:
		for i in 4:
			var a := first + j * 8 + i * 2
			_quad(a, a + 1, a + 9, a + 8)


## A blade: [param wide] m across along [param path], [param thick] m through.
func leaf(path: PackedVector3Array, wide: PackedFloat32Array, up: Vector3, thick: float, col: Color) -> void:
	for f: float in [-1.0, 1.0]:
		_salt += 1.0
		var first := _at.size()
		for j in path.size():
			var way := (path[mini(j + 1, path.size() - 1)] - path[maxi(j - 1, 0)]).normalized()
			var side := way.cross(up).normalized()
			for i in 5:
				var k := i / 4.0 * 2.0 - 1.0
				# (Its broad side stands up: it is a rudder, not a paddle.)
				_put(path[j] + up * wide[j] * k + side * f * thick * (1.0 - k * k * k * k), (side * f + up * k * 0.25).normalized(),
					Vector2(j * 0.2 + _salt, _salt + 0.06 + 0.22 * i), Stuff.WOOD, wide[j] * 2.0, col)
		for j in path.size() - 1:
			for i in 4:
				var a := first + j * 5 + i
				_quad(a, a + 1, a + 6, a + 5)


## Rope from [param a] to [param b], [param r] m thick, sagging [param sag] m.
func line(a: Vector3, b: Vector3, r: float, sag: float) -> void:
	var path := PackedVector3Array()
	for i in 9:
		var t := i / 8.0
		path.append(a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	stay(path, r)


## Rope along [param path], [param r] m thick.
func stay(path: PackedVector3Array, r: float) -> void:
	if _stays == null:
		_stays = Shipwright.new()
	_stays._salt += 1.0
	_stays.rod(path, PackedFloat32Array([r, r]), 7, Color(HEMP.r, HEMP.g, HEMP.b, 0.0), 1.0, Stuff.ROPE)


## [param turns] of rope round a spar of radius [param r] at [param at].
func lashing(at: Vector3, axis: Vector3, r: float, turns: int) -> void:
	var side := axis.cross(Vector3.UP if absf(axis.y) < 0.8 else Vector3.RIGHT).normalized()
	var over := axis.cross(side)
	var path := PackedVector3Array()
	var steps := turns * (8 if Game.lite else 12)
	for i in steps + 1:
		var a := TAU * turns * i / steps
		path.append(at + axis * 0.021 * (turns * float(i) / steps - turns * 0.5) + (side * cos(a) + over * sin(a)) * (r + 0.008))
	rod(path, PackedFloat32Array([0.011, 0.011]), 6, Color(HEMP.r, HEMP.g, HEMP.b, 0.0), 1.0, Stuff.ROPE)


## Rope coiled down on a deck.
func coil(at: Vector3, r: float, turns: int) -> void:
	var path := PackedVector3Array()
	var steps := turns * 14
	for i in steps + 1:
		var t := float(i) / steps
		var a := TAU * turns * t
		var out := r * (1.0 - 0.12 * absf(fposmod(t * turns * 0.5, 1.0) * 2.0 - 1.0))
		path.append(at + Vector3(cos(a) * out, 0.022 * turns * t + 0.004 * sin(a * 3.0), sin(a) * out))
	rod(path, PackedFloat32Array([0.016, 0.016]), 6, Color(HEMP.r, HEMP.g, HEMP.b, 0.0), 1.0, Stuff.ROPE)


## [param path] drawn smooth, [param per] pieces to each of its own.
static func smooth(path: PackedVector3Array, per: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in path.size() - 1:
		for k in per:
			out.append(path[i].cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, path.size() - 1)], float(k) / per))
	out.append(path[-1])
	return out


func _put(p: Vector3, n: Vector3, uv: Vector2, stuff: Stuff, width: float, col: Color) -> int:
	_at.append(p)
	_normal.append(n)
	_uv.append(uv)
	_kind.append(Vector2(width, float(stuff)))
	_tint.append(col)
	return _at.size() - 1


## Two faces turned the way their corners' normals look.
func _quad(a: int, b: int, c: int, d: int) -> void:
	_face(a, b, c)
	_face(a, c, d)


func _face(a: int, b: int, c: int) -> void:
	var g := (_at[b] - _at[a]).cross(_at[c] - _at[a])
	if g.length_squared() < 1e-16:
		return
	if g.dot(_normal[a] + _normal[b] + _normal[c]) > 0.0:
		_index.append_array([a, c, b])
	else:
		_index.append_array([a, b, c])


## All of it, with the levels of detail made as an imported model's are.
func mesh(with: Material = null) -> ArrayMesh:
	var stuff := with if with != null else material()
	var made := ImporterMesh.new()
	made.add_surface(Mesh.PRIMITIVE_TRIANGLES, _arrays(), [], {}, stuff)
	made.generate_lods(30.0, 60.0, [])
	var whole := made.get_mesh()
	if _stays != null:
		whole.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _stays._arrays())
		whole.surface_set_material(whole.get_surface_count() - 1, stuff)
	return whole


func _arrays() -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _at
	arrays[Mesh.ARRAY_NORMAL] = _normal
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _kind
	arrays[Mesh.ARRAY_COLOR] = _tint
	arrays[Mesh.ARRAY_INDEX] = _index
	return arrays
