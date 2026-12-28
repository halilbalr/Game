class_name Corslet
extends RefCounted
## The body armour that is not of plate: quilted linen, hide, or scales sewn
## on hide. A tube laced round the trunk up to the armpits, with a bib before
## and behind, two straps that come over the shoulders from the back and are
## tied down on the breast, and flaps hanging from its foot. It is worn over a
## draped tunic (see [Garment]), which it presses flat beneath it: the sleeves,
## the neck and the skirts of the cloth come out from under it.
##
## Points are measured from the spine's joint, as the figure's trunk is; the
## measures come from the body's own ([MHBody], "fit").

## The armour of an outfit that is made this way.
const KINDS: Array[String] = ["linen", "leather", "scale"]
## What a garment's key ends with when such a corslet is worn over it.
const WORN := "/corslet"
## Its foot (m from the spine's joint), and how far it stands off the body.
const FOOT := -0.04
const OFF := 0.0125
## How far off the body the cloth lies beneath it.
const PRESSED := 0.003
## Half the width of the bib, and over how much it runs down to the armholes.
const BIB := 0.108
const SCYE := 0.05
## Under the arm the cloth goes in at its edge: how deep below that (m), and how
## far off the trunk (as a share of it), the sleeve's pit is still tucked in.
const PIT := 0.1
const NEAR := 1.12
## The flaps: how many go round, and how long the short and the long ones are.
const FLAPS := 15
const SHORT := 0.105
const LONG := 0.155
## Hide tanned and oiled for wear, and its edges.
const HIDE := Color(0.235, 0.165, 0.112)
const HIDE_DARK := Color(0.105, 0.075, 0.056)


## The trunk of [param body] grown by [param off], from below the foot up over
## the shoulders: rings as [method Sculpt.loft_point] takes them.
static func rings(body: String, off: float) -> Array:
	var out := []
	for r: Array in MHBody.info(body)["fit"]["trunk"]:
		if float(r[0]) >= -0.075:
			out.append([float(r[0]), float(r[1]) + off, float(r[2]) + off, float(r[3]) + off, float(r[4]), float(r[5]), float(r[6])])
	return out


## Half width, front, back and squareness of [param shape] at height [param y].
static func _at(shape: Array, y: float) -> PackedFloat32Array:
	var lo: Array = shape[0]
	for hi: Array in shape:
		if y <= float(hi[0]):
			var t := clampf((y - float(lo[0])) / maxf(float(hi[0]) - float(lo[0]), 1e-5), 0.0, 1.0)
			return PackedFloat32Array([lerpf(lo[1], hi[1], t), lerpf(lo[2], hi[2], t), lerpf(lo[3], hi[3], t), lerpf(lo[5], hi[5], t), lerpf(lo[6], hi[6], t)])
		lo = hi
	return PackedFloat32Array([lo[1], lo[2], lo[3], lo[5], lo[6]])


## How far out [param p] is, as a share of [param shape] there: 1 on it.
static func _share(shape: Array, p: Vector3) -> float:
	var r := _at(shape, p.y)
	var z := p.z - r[3]
	return pow(pow(absf(p.x) / r[0], r[4]) + pow(absf(z) / (r[2] if z > 0.0 else r[1]), r[4]), 1.0 / r[4])


## The height of its upper edge at [param x] across, before or [param behind].
static func top(body: String, x: float, behind: bool) -> float:
	var fit: Dictionary = MHBody.info(body)["fit"]
	var arm := (MHBody.joint(body, "arm_l") - MHBody.joint(body, "spine")).y - 0.082
	var bib := float(fit["neckline"]) - (0.035 if behind else 0.062)
	return lerpf(bib, arm, smoothstep(BIB, BIB + SCYE, absf(x)))


## How firmly the corslet holds the point [param p] of the cloth beneath it (0
## to 1); [param arm] is how much of that goes with an arm: a sleeve comes out
## at the armhole, but none of it lower down.
static func hold(body: String, p: Vector3, arm: float) -> float:
	var high := top(body, p.x, p.z > 0.0)
	var free := smoothstep(0.25, 0.8, arm) * smoothstep(high - 0.1, high - 0.03, p.y)
	return smoothstep(FOOT - 0.012, FOOT + 0.02, p.y) * smoothstep(high + 0.004, high - 0.026, p.y) * (1.0 - free)


## Where the point [param p] of a sleeve is tucked in, over a trunk of
## [param shape]: in the pit of the arm, no lower than the corslet's edge. Left
## lower down it comes out through the hide as a rag when the arm is raised.
static func tuck(body: String, shape: Array, p: Vector3) -> Vector3:
	var edge := top(body, p.x, p.z > 0.0) - 0.006
	return Vector3(p.x, edge, p.z) if p.y < edge and p.y > edge - PIT and _share(shape, p) < NEAR else p


## [param p] as the corslet lets it lie, held so [param firmly], over a trunk
## of [param shape] (see [method rings]).
static func press(shape: Array, p: Vector3, firmly: float) -> Vector3:
	var out := _share(shape, p)
	if out <= 1.0 or firmly <= 0.0:
		return p
	var z := _at(shape, p.y)[3]
	var k := lerpf(1.0, 1.0 / out, firmly)
	return Vector3(p.x * k, p.y, z + (p.z - z) * k)


## Adds it to a trunk being built: the corslet of [param look] on [param body],
## over the garment [param key].
static func build(gb: GeoBuilder, body: String, key: String, look: Dictionary) -> void:
	var kind := str(look["armor"])
	var trim: Color = look["kilt"]
	var shape := rings(body, OFF)
	var mat: StringName = {"linen": &"wool", "leather": &"hide", "scale": &"bronze_scale"}[kind]
	var ground: Color = {"linen": FigureMesh.LINEN, "leather": HIDE, "scale": Color.WHITE}[kind]
	var border: Color = {"linen": trim, "leather": HIDE_DARK, "scale": HIDE_DARK}[kind]
	var nu := Sculpt._nb(44)
	var rows := Sculpt._nb(20)
	# Up the outside, and over the edge.
	var body_of := func(u: float, v: float) -> Vector3:
		var lip := maxf(v - 0.92, 0.0) / 0.08
		var up := minf(v / 0.92, 1.0)
		var side := cos(u * TAU)
		var e := 0.5
		var x := signf(side) * pow(absf(side), e) * _at(shape, 0.3)[0]
		var high := top(body, x, sin(u * TAU) > 0.0)
		var y := lerpf(FOOT, high, up)
		var r := _at(shape, y)
		var s := sin(u * TAU)
		var ee := 2.0 / r[4]
		# It opens a little at the foot, to stride in, and its edge is rounded.
		var flare := 1.0 + 0.055 * smoothstep(0.05, FOOT, y) - 0.012 * smoothstep(0.9, 1.0, up)
		var p := Vector3(signf(side) * pow(absf(side), ee) * r[0] * flare, y, r[3] + signf(s) * pow(absf(s), ee) * (r[2] if s > 0.0 else r[1]) * flare)
		var inward := Vector3(p.x, 0.0, p.z - r[3]).normalized()
		return p - inward * 0.012 * lip + Vector3(0.0, 0.004 * sin(lip * PI) - 0.008 * lip, 0.0)
	var paint := func(u: float, v: float) -> Color:
		var up := v / 0.92
		if up < 0.07 or up > 0.94:
			return border
		if kind == "linen":
			# Sewn through in rows, with a dyed band under the breast.
			if absf(up - 0.62) < 0.035:
				return trim
			return ground.darkened(0.14 * float(roundi(up * rows * 0.92) % 2))
		if kind == "leather":
			# Two hides thick at the breast, darker where it is handled.
			if absf(up - 0.62) < 0.035:
				return ground.darkened(0.4)
			var worn := Sculpt.noise(floorf(u * nu), floorf(v * rows))
			return ground.lerp(ground.lightened(0.16), worn * 0.7) if up > 0.62 else ground.darkened(0.12 + 0.12 * worn)
		return ground
	Sculpt.grid(gb, mat, nu, rows, body_of, paint, true, null)
	if kind == "leather" and Sculpt.trimmings():
		# Studded along the join.
		for k in 22:
			var at: Vector3 = body_of.call((k + 0.5) / 22.0, 0.57)
			FigureMesh._stud(gb, &"bronze_dull", at, Vector3(at.x, 0.0, at.z).normalized(), 0.0062)
	if kind == "scale":
		# Bound in hide at the foot and round its upper edge.
		for part: Array in [[0.0, 0.075, 0.0025], [0.86, 1.0, 0.0025]]:
			var bound := func(u: float, v: float) -> Vector3:
				var p: Vector3 = body_of.call(u, lerpf(part[0], part[1], v))
				return p + Vector3(p.x, 0.0, p.z).normalized() * float(part[2])
			Sculpt.grid(gb, &"hide", nu, 3, bound, border, true, null)
	_straps(gb, body, key, shape, kind, ground if kind != "scale" else HIDE, border)
	_lacing(gb, body_of, border)


## The two straps: from the bib behind, over the shoulder, down on the breast,
## where a cord ties each to a ring below it.
static func _straps(gb: GeoBuilder, body: String, key: String, shape: Array, kind: String, ground: Color, border: Color) -> void:
	var high := float(MHBody.info(body)["fit"]["neckline"])
	var nu := 4
	var nv := Sculpt._nb(22)
	var mat: StringName = &"wool" if kind == "linen" else &"hide"
	for sx: float in [-1.0, 1.0]:
		var at := PackedVector3Array()
		var way := PackedVector3Array()
		for j in nv + 1:
			var t := float(j) / nv
			# Round a middle behind the collarbone, from down the back to the
			# breast.
			var a := lerpf(-0.62, PI + 0.5, t)
			var x := lerpf(0.07, 0.112, sin(clampf(t, 0.0, 1.0) * PI)) - 0.012 * smoothstep(0.6, 1.0, t)
			var half := lerpf(0.034, 0.026, smoothstep(0.55, 1.0, t))
			for i in nu + 1:
				var across := (float(i) / nu - 0.5) * 2.0
				var middle := Vector3(sx * (x + across * half), high - 0.1, 0.0)
				var to := Vector3(0.0, sin(a), cos(a))
				var r := 0.26
				while r > 0.03 and (middle.y + to.y * r > high or _share(shape, middle + to * r) > 1.0):
					r -= 0.004
				var p := middle + to * (r + 0.006)
				if p.y > top(body, p.x, p.z > 0.0) - 0.012:
					p = Garment.over(key, p, 0.011)
				at.append(p)
				way.append(to)
		for round_ in 4:
			var was := at.duplicate()
			for j in range(1, nv):
				for i in nu + 1:
					var k := j * (nu + 1) + i
					at[k] = was[k] * 0.5 + (was[k - nu - 1] + was[k + nu + 1]) * 0.25
		# A band as thick as a finger is deep: its top, its edges turned under.
		var band := func(u: float, v: float) -> Vector3:
			var j := clampi(roundi(v * nv), 0, nv)
			var i := clampi(roundi(u * (nu + 2)) - 1, 0, nu)
			var p := at[j * (nu + 1) + i]
			if u < 0.01 or u > 0.99:
				p -= way[j * (nu + 1) + i] * 0.011
			return p
		var paint := func(u: float, v: float) -> Color:
			return border if u < 0.3 or u > 0.7 or v < 0.04 or v > 0.95 else ground
		Sculpt.grid(gb, mat, nu + 2, nv, band, paint, false, Vector3(sx * 0.1, high - 0.1, 0.0))
		# Its end, and the knot.
		var last := at[nv * (nu + 1) + nu / 2]
		var out := Vector3(0.0, 0.1, -1.0).normalized()
		FigureMesh._brooch(gb, last + Vector3(0.0, 0.012, -0.003), out, 0.013)
		var ring := Vector3(sx * 0.045, last.y - 0.075, 0.0)
		ring.z = -_at(shape, ring.y)[1] * pow(1.0 - pow(absf(ring.x) / _at(shape, ring.y)[0], _at(shape, ring.y)[4]), 1.0 / _at(shape, ring.y)[4]) - 0.002
		FigureMesh._brooch(gb, ring, out, 0.01)
		for side: float in [-0.35, 0.35]:
			var cord := func(u: float, v: float) -> Vector3:
				var from := last + Vector3(side * 0.012, 0.0, -0.004)
				var p := from.lerp(ring + Vector3(side * 0.008, 0.0, -0.002), v)
				return p + Vector3(cos(u * TAU), sin(u * TAU) * 0.4, sin(u * TAU)) * 0.0022 + Vector3(side * 0.012 * sin(v * PI), 0.0, -0.003 * sin(v * PI))
			Sculpt.grid(gb, &"hide", 5, 4, cord, HIDE_DARK, true, null)


## Where it closes, down his left side: a seam laced across.
static func _lacing(gb: GeoBuilder, body_of: Callable, border: Color) -> void:
	if not Sculpt.trimmings():
		return
	var at := 0.565
	for k in 7:
		for cross: float in [-1.0, 1.0]:
			var v0 := 0.1 + k * 0.072
			var cord := func(u: float, v: float) -> Vector3:
				var p: Vector3 = body_of.call(at + cross * (v - 0.5) * 0.034, v0 + v * 0.06)
				var out := Vector3(p.x, 0.0, p.z).normalized()
				return p + out * (0.001 + 0.0022 * (1.0 + cos(u * TAU))) + Vector3(0.0, sin(u * TAU) * 0.0022, 0.0)
			Sculpt.grid(gb, &"hide", 4, 3, cord, border.darkened(0.25), true, null)


static var _flaps: Dictionary = {}


## The flaps at its foot, in the skeleton's space: two rows, the lower one
## behind the gaps of the upper. They hang on the bones of the skirts beneath
## them (see [Skirts]), and swing as those do.
static func flaps(body: String, key: String, look: Dictionary) -> ArrayMesh:
	var kind := str(look["armor"])
	var trim: Color = look["kilt"]
	var id := "%s:%s:%s:%.2f" % [key, kind, trim.to_html(false) if kind == "linen" else "", Sculpt.detail]
	if _flaps.has(id):
		return _flaps[id]
	var t0 := Time.get_ticks_msec()
	var spine := MHBody.joint(body, "spine")
	var ground := FigureMesh.LINEN if kind == "linen" else HIDE
	var border := trim if kind == "linen" else HIDE_DARK
	var shape := rings(body, OFF)
	var foot := _at(shape, FOOT)
	var gb := GeoBuilder.new()
	# How far out the cloth beneath stands, all the way round and down: they
	# lie on its folds, and do not follow them in.
	var cloth := Garment.mesh(key).surface_get_arrays(0)
	var near: PackedVector3Array = cloth[Mesh.ARRAY_VERTEX]
	const ROUND := 40
	const DOWN := 6
	const STEP := (LONG + 0.03) / (DOWN - 1)
	var stands := PackedFloat32Array()
	stands.resize(ROUND * DOWN)
	stands.fill(1.03)
	# (Only the cloth about the hips is looked through.)
	var hips := PackedInt32Array()
	for i in near.size():
		var p := near[i] - spine
		if p.y > FOOT + 0.02 or p.y < FOOT - LONG - 0.05:
			continue
		hips.append(i)
		var at := posmod(floori(atan2(p.z - foot[3], p.x) / TAU * ROUND), ROUND)
		var row := clampi(roundi((FOOT + 0.01 - p.y) / STEP), 0, DOWN - 1)
		stands[row * ROUND + at] = maxf(stands[row * ROUND + at], _share([[p.y, foot[0], foot[1], foot[2], 0.0, foot[3], 3.0]], p))
	for round_ in 3:
		var was := stands.duplicate()
		for i in stands.size():
			var row := i / ROUND
			var l := was[row * ROUND + posmod(i % ROUND - 1, ROUND)]
			var r := was[row * ROUND + (i % ROUND + 1) % ROUND]
			var up := was[maxi(row - 1, 0) * ROUND + i % ROUND]
			var mean := was[i] * 0.4 + (l + r) * 0.2 + up * 0.2
			# (First over the ridges, then evened.)
			stands[i] = maxf(was[i], maxf(l, r) - 0.03) if round_ == 0 else mean
	var around := func(turn: float, y: float, off: float) -> Vector3:
		var s := sin(turn * TAU)
		var c := cos(turn * TAU)
		var e := 2.0 / 3.0
		var way := Vector3(signf(c) * pow(absf(c), e) * foot[0], 0.0, signf(s) * pow(absf(s), e) * (foot[2] if s > 0.0 else foot[1]))
		var at := fposmod(atan2(way.z, way.x) / TAU * ROUND - 0.5, float(ROUND))
		var row := clampf((FOOT + 0.01 - y) / STEP, 0.0, DOWN - 1.001)
		var i := int(at)
		var j := int(row)
		var hi := lerpf(stands[j * ROUND + i], stands[j * ROUND + (i + 1) % ROUND], at - i)
		var lo := lerpf(stands[(j + 1) * ROUND + i], stands[(j + 1) * ROUND + (i + 1) % ROUND], at - i)
		# Under the corslet's foot at the top; from there they hang, and do
		# not come in again.
		var out := lerpf(1.0, lerpf(hi, lo, row - j), smoothstep(FOOT + 0.012, FOOT - 0.03, y))
		return way * out + way.normalized() * off + Vector3(0.0, y, foot[3])
	for row in 2:
		var long := LONG if row == 0 else SHORT
		for k in FLAPS:
			var mid := (k + 0.5 * row) / FLAPS
			var wide := 0.46 / FLAPS
			var strip := func(u: float, v: float) -> Vector3:
				# Its foot is cut to a blunt point.
				var x := (u - 0.5) * 2.0
				var y := FOOT + 0.012 - (long - 0.012 * absf(x) * smoothstep(0.6, 1.0, v)) * v
				return around.call(mid + x * wide, y, (0.007 if row == 0 else 0.013) + 0.002 * (1.0 - x * x))
			var paint := func(u: float, v: float) -> Color:
				if v > 0.86 or u < 0.2 or u > 0.8:
					return border
				return ground.darkened(0.06 * (k % 2) + (0.12 if row == 0 else 0.0))
			Sculpt.grid(gb, &"wool_2s", 4, 4, strip, paint, false, Vector3(0.0, 0.1, foot[3]))
	var plain := gb.build_mesh(Mats.all())
	var arrays := plain.surface_get_arrays(0)
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var cloth_bones: PackedInt32Array = cloth[Mesh.ARRAY_BONES]
	var cloth_weights: PackedFloat32Array = cloth[Mesh.ARRAY_WEIGHTS]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for i in pos.size():
		pos[i] += spine
		var best := hips[0]
		var least := INF
		for h in hips:
			var d := near[h].distance_squared_to(pos[i])
			if d < least:
				least = d
				best = h
		bones.append_array(cloth_bones.slice(best * 4, best * 4 + 4))
		weights.append_array(cloth_weights.slice(best * 4, best * 4 + 4))
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, plain.surface_get_material(0))
	_flaps[id] = mesh
	Humanoid.build_ms += Time.get_ticks_msec() - t0
	return mesh
