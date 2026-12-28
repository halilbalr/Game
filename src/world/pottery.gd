class_name Pottery
extends RefCounted
## Jars as they were thrown: the wine jar with a handle at each shoulder, the
## stirrup jar oil was shipped in, the water jar, the wine jug of the table,
## the great pithos standing in a storeroom. Each is one mesh, its foot at the origin, painted by
## clay.gdshader.
##
## [codeblock]
## var jar := MeshInstance3D.new()
## jar.mesh = Pottery.jar("amphora")
## [/codeblock]

## The shapes: the outline from foot to lip as (radius, height) in metres and
## then down inside the neck; its handles, each from one height on the wall to
## another, how far it stands out (m), how thick, and at which quarter of the
## round; how it is painted (see clay.gdshader) and the colour of its clay.
const JARS := {
	"amphora": {"outline": [[0.0, 0.0], [0.052, 0.0], [0.056, 0.014], [0.075, 0.07], [0.128, 0.19], [0.158, 0.31], [0.15, 0.40], [0.108, 0.475],
		[0.064, 0.52], [0.053, 0.56], [0.054, 0.62], [0.072, 0.648], [0.076, 0.66], [0.066, 0.664], [0.05, 0.64], [0.046, 0.55]],
		"handles": [[0.405, 0.63, 0.052, 0.012, 0.0], [0.405, 0.63, 0.052, 0.012, 0.5]], "painted": 2, "body": Color(0.71, 0.47, 0.30)},
	"stirrup": {"outline": [[0.0, 0.0], [0.07, 0.0], [0.073, 0.014], [0.078, 0.05], [0.125, 0.15], [0.158, 0.26], [0.148, 0.34], [0.1, 0.395], [0.05, 0.415],
		[0.024, 0.425], [0.02, 0.455], [0.03, 0.47], [0.031, 0.474], [0.0, 0.474]],
		"handles": [[0.375, 0.466, 0.03, 0.011, 0.0], [0.375, 0.466, 0.03, 0.011, 0.5]], "painted": 1, "body": Color(0.76, 0.58, 0.41)},
	"hydria": {"outline": [[0.0, 0.0], [0.07, 0.0], [0.074, 0.014], [0.08, 0.04], [0.15, 0.15], [0.182, 0.27], [0.165, 0.36], [0.10, 0.425], [0.062, 0.45],
		[0.056, 0.5], [0.082, 0.545], [0.086, 0.555], [0.074, 0.558], [0.05, 0.53], [0.048, 0.45]],
		"handles": [[0.27, 0.34, 0.045, 0.013, 0.0], [0.27, 0.34, 0.045, 0.013, 0.5], [0.4, 0.54, 0.05, 0.012, 0.25]], "painted": 2, "body": Color(0.66, 0.40, 0.25)},
	"jug": {"outline": [[0.0, 0.0], [0.042, 0.0], [0.045, 0.008], [0.05, 0.022], [0.084, 0.07], [0.094, 0.115], [0.08, 0.16], [0.048, 0.19], [0.034, 0.21],
		[0.035, 0.235], [0.05, 0.262], [0.053, 0.268], [0.046, 0.269], [0.03, 0.245], [0.028, 0.2]],
		"handles": [[0.15, 0.255, 0.034, 0.0075, 0.0]], "painted": 1, "body": Color(0.70, 0.45, 0.29)},
	"pithos": {"outline": [[0.0, 0.0], [0.17, 0.0], [0.18, 0.03], [0.30, 0.24], [0.405, 0.55], [0.43, 0.80], [0.375, 1.02], [0.265, 1.13], [0.24, 1.18],
		[0.246, 1.225], [0.305, 1.262], [0.312, 1.285], [0.29, 1.298], [0.225, 1.27], [0.205, 1.16], [0.25, 1.05]],
		"handles": [[0.86, 1.04, 0.07, 0.026, 0.12], [0.86, 1.04, 0.07, 0.026, 0.62]], "painted": 3, "body": Color(0.63, 0.40, 0.27)},
}

static var _made: Dictionary = {}
static var _paint: Dictionary = {}


## The jar called [param kind] (see [constant JARS]).
static func jar(kind: String) -> ArrayMesh:
	var key := "%s/%s" % [kind, Game.lite]
	if not _made.has(key):
		_made[key] = _throw(kind)
	return _made[key]


## What it is drawn with.
static func material(kind: String) -> ShaderMaterial:
	if not _paint.has(kind):
		var m := ShaderMaterial.new()
		m.shader = Mats.shader("clay.gdshader")
		m.set_shader_parameter("painted", JARS[kind]["painted"])
		m.set_shader_parameter("body", JARS[kind]["body"])
		_paint[kind] = m
	return _paint[kind]


## Stands jars of the kinds [param kinds] where [param xforms] say, in turn,
## under [param parent]; drawn to [param range_end] m.
static func stand(parent: Node3D, xforms: Array[Transform3D], kinds: Array[String], node_name: String, range_end: float = 160.0) -> void:
	for i in kinds.size():
		var some: Array[Transform3D] = []
		for j in range(i, xforms.size(), kinds.size()):
			some.append(xforms[j])
		if not some.is_empty():
			Clutter._scatter(parent, jar(kinds[i]), some, "%s_%d_%s" % [node_name, i, kinds[i]], range_end, not Game.lite, 0.0)


## Three jars that stand or lean together against a wall, within half a metre.
static func group(parent: Node3D, xforms: Array[Transform3D], node_name: String, range_end: float = 140.0) -> void:
	var places := [Transform3D.IDENTITY, Transform3D(Basis(Vector3(1.0, 0.0, 0.3).normalized(), 0.05), Vector3(0.36, 0.0, 0.05)),
		Transform3D(Basis(Vector3(1.0, 0.0, 0.3).normalized(), -0.24), Vector3(0.16, 0.0, 0.36))]
	var kinds: Array[String] = ["amphora", "hydria", "stirrup"]
	for k in 3:
		var some: Array[Transform3D] = []
		for xf in xforms:
			some.append(xf * (places[k] as Transform3D))
		if not some.is_empty():
			Clutter._scatter(parent, jar(kinds[k]), some, "%s_%s" % [node_name, kinds[k]], range_end, false)


## A jar of [param kind] lying on its side at [param at], turned [param yaw]:
## belly and foot on the ground.
static func fallen(kind: String, at: Vector3, yaw: float) -> Transform3D:
	var widest := Vector2.ZERO
	for p: Array in JARS[kind]["outline"]:
		if float(p[0]) > widest.x:
			widest = Vector2(p[0], p[1])
	var foot := Vector2(JARS[kind]["outline"][1][0], 0.0)
	var tilt := atan2(widest.x - foot.x, widest.y)
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5 - tilt), at + Vector3.UP * foot.x * cos(tilt))


## Forgets what was made (tests).
static func reset() -> void:
	_made.clear()
	_paint.clear()


static func _throw(kind: String) -> ArrayMesh:
	var spec: Dictionary = JARS[kind]
	var raw: Array = spec["outline"]
	var round_ := 20 if Game.lite else 36
	# The outline drawn smooth through its points.
	var line := PackedVector2Array()
	for i in raw.size() - 1:
		var p := func(k: int) -> Vector2:
			var q: Array = raw[clampi(k, 0, raw.size() - 1)]
			return Vector2(q[0], q[1])
		var steps := 3
		for s in steps:
			var t := float(s) / steps
			var a: Vector2 = p.call(i)
			var b: Vector2 = p.call(i + 1)
			# Flat under the foot; a curve elsewhere.
			line.append(a.lerp(b, t) if i < 2 else a.cubic_interpolate(b, p.call(i - 1), p.call(i + 2), t))
	line.append(Vector2(raw[-1][0], raw[-1][1]))
	var tall := 0.0
	var lip := 0
	for i in line.size():
		line[i].x = maxf(line[i].x, 0.0)
		if line[i].y > tall:
			tall = line[i].y
			lip = i
	var at := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var shade := PackedColorArray()
	var index := PackedInt32Array()
	for j in line.size():
		var way := (line[mini(j + 1, line.size() - 1)] - line[maxi(j - 1, 0)]).normalized()
		for i in round_ + 1:
			var a := TAU * (i % round_) / round_
			at.append(Vector3(cos(a) * line[j].x, line[j].y, sin(a) * line[j].x))
			normal.append(Vector3(cos(a) * way.y, -way.x, sin(a) * way.y).normalized())
			uv.append(Vector2(float(i) / round_, line[j].y / tall))
			# Black inside the neck.
			shade.append(Color.WHITE * (1.0 if j <= lip else maxf(0.05, 1.0 - (tall - line[j].y) * 14.0)))
	for j in line.size() - 1:
		for i in round_:
			var k := j * (round_ + 1) + i
			index.append_array([k, k + 1, k + round_ + 1, k + 1, k + round_ + 2, k + round_ + 1])
	# The handles: rolled clay, pressed flat where it joins.
	var wall := func(y: float) -> float:
		for j in lip:
			if line[j + 1].y >= y and line[j].y < y:
				return lerpf(line[j].x, line[j + 1].x, (y - line[j].y) / maxf(line[j + 1].y - line[j].y, 1e-5))
		return line[lip].x
	for h: Array in spec["handles"]:
		var low := Vector2(wall.call(h[0]), h[0])
		var high := Vector2(wall.call(h[1]), h[1])
		var out := maxf(low.x, high.x) + float(h[2])
		var turn := Basis(Vector3.UP, -float(h[4]) * TAU)
		var rows := 12
		var sides := 8
		var first := at.size()
		var c: Array[Vector2] = []
		for j in rows + 1:
			var t := float(j) / rows
			c.append(low.bezier_interpolate(Vector2(out + 0.02, low.y - 0.01), Vector2(out + 0.01, high.y + 0.045), high, t))
		for j in rows + 1:
			var t := float(j) / rows
			var way := (c[mini(j + 1, rows)] - c[maxi(j - 1, 0)]).normalized()
			var across := Vector3(way.y, -way.x, 0.0)
			var press := 1.0 + 0.9 * pow(absf(t - 0.5) * 2.0, 6.0)
			for i in sides + 1:
				var a := TAU * (i % sides) / sides
				# A strap: twice as wide as thick.
				var off := across * cos(a) * float(h[3]) * 0.75 + Vector3.BACK * sin(a) * float(h[3]) * 1.35 * press
				at.append(turn * (Vector3(c[j].x, c[j].y, 0.0) + off))
				normal.append((turn * (across * cos(a) * 1.35 + Vector3.BACK * sin(a) * 0.75)).normalized())
				uv.append(Vector2(2.0 + float(i) / sides, t))
				shade.append(Color.WHITE)
		for j in rows:
			for i in sides:
				var k := first + j * (sides + 1) + i
				index.append_array([k, k + sides + 1, k + 1, k + 1, k + sides + 1, k + sides + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_NORMAL] = normal
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = shade
	arrays[Mesh.ARRAY_INDEX] = index
	var made := ImporterMesh.new()
	made.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, material(kind))
	made.generate_lods(25.0, 60.0, [])
	return made.get_mesh()
