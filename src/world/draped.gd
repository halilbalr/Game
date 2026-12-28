class_name Draped
extends RefCounted
## Cloth laid over things: a cloth on a table, hanging in folds over its
## edges, and a cloak thrown over a man who lies.


## A cloth over a table top at [param top] (its middle, the long way along z),
## [param size] metres, hanging [param fall] metres over the sides, in
## surface [param mat] and [param col], folded by [param salt].
static func table_cloth(gb: GeoBuilder, mat: StringName, top: Transform3D, size: Vector2, fall: float, col: Color, salt: float = 0.0) -> void:
	var half := size * 0.5
	# From the middle out (v): over the top, round the edge, down and out in folds.
	var round_ := 2.0 * (size.x + size.y)
	var cloth := func(u: float, v: float) -> Vector3:
		var s := fposmod(u, 1.0) * round_
		var edge := Vector2.ZERO
		var out := Vector2.ZERO
		if s < size.x:
			edge = Vector2(-half.x + s, -half.y)
			out = Vector2(0, -1)
		elif s < size.x + size.y:
			edge = Vector2(half.x, -half.y + s - size.x)
			out = Vector2(1, 0)
		elif s < size.x * 2.0 + size.y:
			edge = Vector2(half.x - (s - size.x - size.y), half.y)
			out = Vector2(0, 1)
		else:
			edge = Vector2(-half.x, half.y - (s - size.x * 2.0 - size.y))
			out = Vector2(-1, 0)
		if v <= 0.4:
			var k := v / 0.4
			return top * Vector3(edge.x * k, 0.004 + 0.003 * Sculpt.noise(floorf(edge.x * k * 9.0), floorf(edge.y * k * 9.0) + salt), edge.y * k)
		var down := (v - 0.4) / 0.6
		# (How far along the edge the nearest corner is.)
		var corner := half.y - absf(edge.y) if out.x != 0.0 else half.x - absf(edge.x)
		var fold := sin(s * 21.0 + salt * 5.0 + sin(s * 6.0 + salt) * 1.7)
		var swing := (0.012 + 0.022 * down) * (0.6 + fold) * smoothstep(0.0, 0.35, down) + 0.05 * exp(-corner * 9.0) * down
		var drop := fall * down * (0.93 + 0.1 * Sculpt.noise(floorf(s * 3.0), salt)) + 0.09 * exp(-corner * 8.0) * down
		return top * Vector3(edge.x + out.x * swing, -drop, edge.y + out.y * swing)
	var shade := func(u: float, v: float) -> Color:
		if v <= 0.4:
			return col
		var s := fposmod(u, 1.0) * round_
		var fold := sin(s * 21.0 + salt * 5.0 + sin(s * 6.0 + salt) * 1.7)
		return col.darkened(0.34 * smoothstep(0.4, -0.9, fold) * smoothstep(0.4, 0.75, v))
	Sculpt.grid(gb, mat, int(round_ * (16.0 if Game.lite else 26.0)), 9, cloth, shade, true, func(u: float, v: float) -> Vector3:
		return (cloth.call(u, v) as Vector3) - top.basis.y * 0.6 if v < 0.38 else top * Vector3(0.0, -fall * 0.5, clampf((top.affine_inverse() * (cloth.call(u, v) as Vector3)).z, -half.y + 0.05, half.y - 0.05)))


## The cloth thrown over one who lies: how far it goes to either side of him,
## how fine it is woven here (cells across, and along), and how far it stands
## off what is under it (m).
const SPREAD := 0.5
const ACROSS := 38
const ALONG := 52
const CLEAR := 0.012
## Its steepest fall from what holds it up (metres down for a metre out).
const FALLS := 1.7
const NEXT_TO: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]


## A cloak over [param man] as he lies now, from his breast to his feet, in
## [param col]: a mesh in his own space, for him to wear till he moves. It
## rests on whatever of him stands highest, his folded hands, his knees and
## his toes, is drawn from one to the next, and runs out in folds on what he
## lies on.
static func cloak_over(man: Humanoid, col: Color, trim: Color) -> MeshInstance3D:
	var line := man.lying_line()
	var back := man.global_transform.affine_inverse()
	var way := line[-1] - line[0]
	way.y = 0.0
	way = way.normalized()
	var side := way.cross(Vector3.UP).normalized()
	var from := line[0] + way * 0.02
	var long := (line[-1] - from).dot(way) + 0.16
	# How high what is under it stands, cell by cell.
	var high := _heights(man.posed_points(3 if Game.lite else 2), from, way, side, long)
	var bed := INF
	for h in high:
		if h > -INF:
			bed = minf(bed, h)
	var lies := _hung(high, bed, long)
	var sheet := func(u: float, v: float) -> Vector3:
		var i := clampi(roundi(u * ACROSS), 0, ACROSS)
		var j := clampi(roundi(v * ALONG), 0, ALONG)
		var x := (u * 2.0 - 1.0) * SPREAD
		var y := lies[j * (ACROSS + 1) + i]
		# Slack where nothing holds it up: it lies in folds, and its edge wanders.
		var slack := 1.0 - smoothstep(0.02, 0.16, y - bed)
		var fold := sin(v * 34.0 + signf(x) * 2.0 + sin(v * 9.0 + x * 3.0) * 1.6 + x * 5.0)
		var rim := smoothstep(0.6, 1.0, absf(u * 2.0 - 1.0))
		y += slack * 0.022 * (fold + 1.0) * (1.0 - 0.6 * rim)
		# And small ones over him, drawn slantwise from breast to feet.
		var small := sin(x * 38.0 + v * 9.0 + sin(v * 13.0 + x * 6.0) * 1.4)
		y += (1.0 - slack) * 0.0055 * (small + 1.0) * (0.4 + 0.6 * Sculpt.noise(x * 7.0 + 20.0, v * 6.0 + 20.0))
		return back * (from + side * (x + signf(x) * rim * 0.035 * fold) + way * (v * long + 0.02 * rim * sin(v * 21.0)) + Vector3.UP * (y - from.y))
	var dye := func(u: float, v: float) -> Color:
		var rim := minf(minf(u, 1.0 - u) * 2.0 * SPREAD, minf(v, 1.0 - v) * long)
		return trim if rim > 0.02 and rim < 0.055 else col
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	Sculpt.grid(gb, &"cloak", ACROSS, ALONG, sheet, dye, false, func(u: float, v: float) -> Vector3:
		return (sheet.call(u, v) as Vector3) + back.basis * Vector3(0.0, -1.0, 0.0))
	var mi := MeshInstance3D.new()
	mi.name = "Cloak"
	mi.mesh = gb.build_mesh(Mats.all())
	man.add_child(mi)
	return mi


## The highest of [param points] in every cell of the cloth's net, that starts
## at [param from] and runs [param long] metres on [param way] and
## [constant SPREAD] to each [param side]; -INF where there is none.
static func _heights(points: PackedVector3Array, from: Vector3, way: Vector3, side: Vector3, long: float) -> PackedFloat32Array:
	var high := PackedFloat32Array()
	high.resize((ACROSS + 1) * (ALONG + 1))
	high.fill(-INF)
	for p in points:
		var off := p - from
		var i := roundi((off.dot(side) / SPREAD + 1.0) * 0.5 * ACROSS)
		var j := roundi(off.dot(way) / long * ALONG)
		if i >= 0 and i <= ACROSS and j >= 0 and j <= ALONG:
			var at := j * (ACROSS + 1) + i
			high[at] = maxf(high[at], p.y)
	# (His skin is drawn between the points of it too: every cell stands about
	# as high as those beside it.)
	for turn in 2:
		var was := high.duplicate()
		for j in ALONG + 1:
			for i in ACROSS + 1:
				var at := j * (ACROSS + 1) + i
				for d: Vector2i in NEXT_TO:
					var next := was[clampi(j + d.y, 0, ALONG) * (ACROSS + 1) + clampi(i + d.x, 0, ACROSS)]
					high[at] = maxf(high[at], next - 0.012)
	return high


## How the cloth hangs over [param high]: over every point of it, falling no
## steeper than [constant FALLS] from what holds it up, down to [param bed].
static func _hung(high: PackedFloat32Array, bed: float, long: float) -> PackedFloat32Array:
	var wide := ACROSS + 1
	var tall := ALONG + 1
	var dx := 2.0 * SPREAD / ACROSS * FALLS
	var dy := long / ALONG * FALLS
	var lies := PackedFloat32Array()
	lies.resize(high.size())
	for at in high.size():
		lies[at] = maxf(high[at], bed)
	# Out from the high places both ways, and once more, so that it is drawn
	# straight from one to the next at a slant too.
	for turn in 2:
		for j in tall:
			for i in wide:
				var at := j * wide + i
				if i > 0:
					lies[at] = maxf(lies[at], lies[at - 1] - dx)
				if j > 0:
					lies[at] = maxf(lies[at], lies[at - wide] - dy)
		for j in range(tall - 1, -1, -1):
			for i in range(wide - 1, -1, -1):
				var at := j * wide + i
				if i < wide - 1:
					lies[at] = maxf(lies[at], lies[at + 1] - dx)
				if j < tall - 1:
					lies[at] = maxf(lies[at], lies[at + wide] - dy)
	# Cloth is not a tent of planes: it is eased, and still over what it covers.
	for turn in 5:
		var was := lies.duplicate()
		for j in tall:
			for i in wide:
				var sum := 0.0
				for d: Vector2i in NEXT_TO:
					sum += was[clampi(j + d.y, 0, tall - 1) * wide + clampi(i + d.x, 0, wide - 1)]
				var at := j * wide + i
				lies[at] = lerpf(was[at], sum * 0.25, 0.6)
				if turn < 4:
					lies[at] = maxf(lies[at], high[at])
	for at in lies.size():
		lies[at] = maxf(lies[at], high[at]) + CLEAR
	return lies
