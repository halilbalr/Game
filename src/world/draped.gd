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


## A cloak over [param man] as he lies now, from his breast to his feet, in
## [param col]: a mesh in his own space, for him to wear till he moves.
static func cloak_over(man: Humanoid, col: Color, trim: Color) -> MeshInstance3D:
	var line := man.lying_line()
	var back := man.global_transform.affine_inverse()
	var wide: Array[float] = [0.27, 0.27, 0.23, 0.185, 0.15, 0.13]
	var thick: Array[float] = [0.155, 0.14, 0.135, 0.105, 0.085, 0.13]
	var at := func(v: float) -> Array:
		var f := clampf(v, 0.0, 1.0) * (line.size() - 1)
		var i := mini(int(f), line.size() - 2)
		var k := smoothstep(0.0, 1.0, f - i)
		return [line[i].lerp(line[i + 1], f - i), lerpf(wide[i], wide[i + 1], k), lerpf(thick[i], thick[i + 1], k), (line[i + 1] - line[i]).normalized()]
	var sheet := func(u: float, v: float) -> Vector3:
		var here: Array = at.call(v)
		var way: Vector3 = here[3]
		var side := way.cross(Vector3.UP).normalized()
		var up := side.cross(way).normalized()
		var x := u * 2.0 - 1.0
		var a := absf(x)
		var w: float = here[1]
		var h: float = here[2]
		# Over him, then down at each side and out in folds.
		var over := minf(a / 0.62, 1.0)
		var hang := maxf(a - 0.62, 0.0) / 0.38
		var ripple := sin(v * 31.0 + signf(x) * 2.0 + sin(v * 9.0) * 1.5)
		var across := signf(x) * (w * sin(over * PI * 0.5) + hang * (0.035 + 0.03 * ripple))
		var rise := h * (cos(over * PI * 0.5) * 0.92 + 0.12) - hang * (h + 0.1 + 0.035 * ripple)
		rise += 0.008 * sin(v * 23.0 + x * 7.0) * (1.0 - over * 0.5)
		return back * ((here[0] as Vector3) + side * across + up * rise)
	var dye := func(u: float, v: float) -> Color:
		var rim := minf(minf(u, 1.0 - u) * 1.3, minf(v, 1.0 - v) * 1.9)
		var fold := 0.22 * smoothstep(0.62, 1.0, absf(u * 2.0 - 1.0)) * (0.5 - 0.5 * sin(v * 31.0 + signf(u - 0.5) * 2.0 + sin(v * 9.0) * 1.5))
		return (trim if rim > 0.02 and rim < 0.055 else col).darkened(fold)
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	Sculpt.grid(gb, &"cloak", 40, 46, sheet, dye, false, func(_u: float, v: float) -> Vector3:
		return back * (((at.call(v) as Array)[0] as Vector3) - Vector3(0, 0.06, 0)))
	var mi := MeshInstance3D.new()
	mi.name = "Cloak"
	mi.mesh = gb.build_mesh(Mats.all())
	man.add_child(mi)
	return mi
