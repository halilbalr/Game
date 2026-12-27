class_name Shade
extends Node3D
## One of the dead (Odyssey 11): a figure of the game's own people gone to
## mist. The face is still his and speaks as anyone's does; from the waist
## down he thins to wisps and is nothing before he reaches the ground, he
## never steps, and he can gather out of the air and scatter into it. The
## look is assets/shaders/shade.gdshaderinc, put into the figure's own
## shaders ([method cloth]), and works in every renderer.
##
## [codeblock]
## var elpenor := Shade.raise("elpenor")
## add_child(elpenor)
## elpenor.stand(Vector3(0, 3, 0), PI)
## await elpenor.appear(2.0)
## elpenor.life = 1.0        # he has drunk: colour comes back to his face
## [/codeblock]

## How far over the ground his feet would be (m).
const HOVER := 0.2
## The mist about him: how many puffs, and how long each lives (s).
const PUFFS := 7
const PUFFS_LITE := 4
const PUFF_LIFE := 2.4

## The mist of the place, which he thins into (see [method set_mist]).
static var mist := Color(0.3, 0.36, 0.4)
static var _shaders: Dictionary = {}
static var _puff: QuadMesh
static var _tail: ArrayMesh
static var _smoke_shader: Shader

var figure: Humanoid
## Told when a blade goes through him, as `func(shade: Shade)`.
var struck: Callable = Callable()
## 0 scattered to nothing, 1 whole.
var gather: float = 1.0:
	set(v):
		gather = clampf(v, 0.0, 1.0)
		if absf(gather - _gather_sent) > 0.004 or (gather != _gather_sent and gather in [0.0, 1.0]):
			_gather_sent = gather
			_send("shade_gather", gather)
			if figure != null:
				figure.visible = gather > 0.02
		if _wisps != null:
			_wisps.emitting = gather > 0.35
## 0 ashen; 1 the colour of life in him, as when he has drunk the blood.
var life: float = 0.0:
	set(v):
		life = clampf(v, 0.0, 1.0)
		_send("shade_life", life)
## How he moves (m/s), for the mist that trails behind him. Whoever moves
## him by [method glide] or by hand need not set it.
var drift := Vector3.ZERO
var _mats: Array[ShaderMaterial] = []
var _face: ShaderMaterial
var _sent: Dictionary = {}
var _gather_sent: float = -1.0
var _trail_sent := Vector3.INF
var _was := Vector3.INF
var _bob: float = 0.0
var _wisps: CPUParticles3D
var _to := Vector3.INF
var _tw: Tween
var _going: Tween
var _afloat: float = HOVER
## The staff he leans on, if he has one (see [method lean_on_staff]).
var _staff: MeshInstance3D
var _gold: ShaderMaterial


## The dead man of role [param role_id] (characters.json): his outfit, his
## size and what he carries. [param variant] picks one look of an outfit
## that has many.
static func raise(role_id: String, variant: int = 0) -> Shade:
	var role: Dictionary = Data.characters["roles"].get(role_id, {})
	var outfit := str(role.get("outfit", role_id))
	var arms: Array = role.get("weapons", [])
	return of(outfit, variant, str(arms[0]) if not arms.is_empty() else "", float(role.get("scale", 1.0)))


## A shade in outfit [param outfit_id], holding [param weapon].
static func of(outfit_id: String, variant: int = 0, weapon: String = "", size: float = 1.0) -> Shade:
	var s := Shade.new()
	s.name = "Shade_" + outfit_id
	var h := Humanoid.new()
	s.figure = h
	s.add_child(h)
	h.setup(outfit_id, Data.characters["outfits"].get(outfit_id, {}), variant, weapon)
	h.scale = Vector3.ONE * size
	h.position.y = HOVER
	h.stance = &"drift"
	h.at_ease = true
	h.redress(s._dress)
	s._add_tail(h)
	var seed_value := fposmod(variant * 0.618 + outfit_id.hash() % 97 * 0.137, 1.0)
	s._bob = seed_value * TAU
	s._send("shade_seed", seed_value * 10.0)
	s._send("shade_tall", size)
	s._send("shade_mist", mist)
	s.gather = 1.0
	s._add_wisps(size)
	return s


## The colour of the mist the dead are part of: the place's own fog.
static func set_mist(c: Color) -> void:
	mist = c
	if _puff != null:
		(_puff.material as StandardMaterial3D).albedo_color = Color(c.r, c.g, c.b, 1.0)


## [param src] (a material of a figure) as a shade wears it: a copy of its
## own, its shader the same with the dead man's look put in. Shaders are
## made once for each kind of stuff.
static func cloth(src: Material) -> Material:
	var sm := src as ShaderMaterial
	if sm == null or sm.shader == null or not "float n3(" in sm.shader.code or not "void vertex() {" in sm.shader.code:
		# (The dark inside a helmet: any black cloth.)
		sm = Mats.get_mat(&"tint") as ShaderMaterial
	var key := sm.shader.get_instance_id()
	if not _shaders.has(key):
		var sh := Shader.new()
		sh.code = shade_code(sm.shader.code)
		_shaders[key] = [sh, sm.shader]
	var own := sm.duplicate() as ShaderMaterial
	own.shader = (_shaders[key] as Array)[0]
	# It is his alone (see Mats.set_own).
	own.set_meta(&"own", true)
	return own


## The code of a figure's shader [param code] with the look of the dead in it.
static func shade_code(code: String) -> String:
	var out := code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode depth_draw_always;")
	if code.contains("alpha_to_coverage"):
		# Hair is cut out strand by strand: his is, and is smoke besides.
		out = out.replace(", alpha_to_coverage", "")
		var kept := PackedStringArray()
		for line in out.split("\n"):
			if line.contains("ALPHA_SCISSOR_THRESHOLD"):
				kept.append("\tif (ALPHA < 0.5) {\n\t\tdiscard;\n\t}")
			elif not line.contains("ALPHA_ANTIALIASING_EDGE") and not line.contains("ALPHA_TEXTURE_COORDINATE"):
				kept.append(line)
		out = "\n".join(kept)
	out = out.replace("void vertex() {", "#include \"res://assets/shaders/shade.gdshaderinc\"\n\nvoid vertex() {")
	if code.contains("void hang("):
		# Down on hands and knees his cloak lies along his back.
		out = _at_end(out, "void vertex() {", "\tif (!mh && part == 1) {\n"
			+ "\t\tVERTEX.z -= shade_sink * 0.26 * clamp((0.42 - lp.y) / 0.88, 0.0, 1.0);\n\t}\n")
	out = _at_end(out, "void vertex() {", "\tshade_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\n"
		+ "\tVERTEX = shade_drift(VERTEX, NORMAL, shade_at, MODEL_MATRIX, TIME);\n")
	return _at_end(out, "void fragment() {", "\tfloat shade_facing = abs(dot(normalize(NORMAL), VIEW));\n"
		+ "\tfloat shade_s = shade_smoke(shade_at, TIME);\n"
		# Close enough to touch, there is nothing there: nobody sees his inside.
		+ "\tfloat shade_a = shade_alpha(shade_at, shade_s, shade_facing) * smoothstep(0.2, 0.65, -VERTEX.z);\n"
		+ "\tif (shade_a < 0.02) {\n\t\tdiscard;\n\t}\n"
		+ "\tcol = shade_colour(col, shade_s);\n"
		+ "\tALBEDO = OUTPUT_IS_SRGB ? pow(max(col, vec3(0.0)), vec3(1.0 / 2.2)) : col;\n"
		+ "\tEMISSION = web_out(shade_light(shade_at, shade_s, shade_facing));\n"
		+ "\tMETALLIC *= 0.25;\n\tROUGHNESS = max(ROUGHNESS, 0.45);\n\tRIM = 0.0;\n"
		+ "\tALPHA = shade_a;\n")


## [param code] with [param extra] put in as the last lines of the function
## that begins with [param head].
static func _at_end(code: String, head: String, extra: String) -> String:
	var from := code.find(head)
	if from < 0:
		return code
	# Its closing brace stands alone at the start of a line.
	var end := code.find("\n}", from)
	return code.substr(0, end + 1) + extra + code.substr(end + 1)


func _dress(m: Material) -> Material:
	var own := cloth(m)
	if own is ShaderMaterial and own != m:
		_mats.append(own)
	return own


func _send(key: StringName, value: Variant) -> void:
	_sent[key] = value
	for m in _mats:
		m.set_shader_parameter(key, value)
	if _face != null:
		_face.set_shader_parameter(key, value)
	if _gold != null and not key in [&"shade_life", &"shade_sink"]:
		_gold.set_shader_parameter(key, value)


## The smoke he goes down to from the hips: he has a tunic and knees, and
## they are gone before one can say where.
func _add_tail(h: Humanoid) -> void:
	if _tail == null:
		var gb := GeoBuilder.new()
		gb.chunk_size = 0.0
		Sculpt.lathe(gb, &"tint", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.05, -0.92), Vector2(0.13, -0.78),
			Vector2(0.2, -0.6), Vector2(0.235, -0.42), Vector2(0.24, -0.24), Vector2(0.21, -0.06), Vector2(0.17, 0.12)]),
			14, Color(0.7, 0.7, 0.7), 0.85, 2)
		_tail = gb.build_mesh(Mats.all())
	var mi := MeshInstance3D.new()
	mi.mesh = _tail
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.0
	var own := _dress(Mats.get_mat(&"tint")) as ShaderMaterial
	own.set_shader_parameter("shade_tail", 1.0)
	if _smoke_shader == null:
		# Smoke hides nothing behind it, and is seen through from both sides.
		_smoke_shader = Shader.new()
		_smoke_shader.code = own.shader.code.replace("depth_draw_always", "depth_draw_never, cull_disabled")
	own.shader = _smoke_shader
	own.render_priority = 1
	mi.material_override = own
	h.attach(&"hips", mi)


## Gives him the golden staff of Tiresias (Odyssey 11.91): it stands beside
## him and goes where he goes, his right hand closed round it.
func lean_on_staff() -> void:
	var gb := GeoBuilder.new()
	gb.chunk_size = 0.0
	Sculpt.lathe(gb, &"gold", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.010, 0.01), Vector2(0.0115, 0.6),
		Vector2(0.0125, 1.2), Vector2(0.012, 1.56), Vector2(0.018, 1.572), Vector2(0.018, 1.59), Vector2(0.012, 1.602), Vector2(0.022, 1.628),
		Vector2(0.025, 1.652), Vector2(0.019, 1.68), Vector2(0.0, 1.692)]), 12, Color.WHITE)
	_staff = MeshInstance3D.new()
	_staff.mesh = gb.build_mesh(Mats.all())
	_staff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_staff)
	_gold = cloth(_staff.get_active_material(0)) as ShaderMaterial
	_staff.set_surface_override_material(0, _gold)
	for key: StringName in _sent:
		_gold.set_shader_parameter(key, _sent[key])
	# Gold does not fade with him, nor waver.
	_gold.set_shader_parameter(&"shade_life", 0.9)
	_gold.set_shader_parameter(&"shade_sink", 1.6)
	figure.grasping = true


## Where his hand is on it: at the breast as he stands, lower as he kneels.
func _hold_staff(delta: float) -> void:
	var down := figure.stance == &"drink"
	var k := 1.0 - exp(-5.0 * delta)
	_staff.position = _staff.position.lerp(Vector3(0.31 if not down else 0.44, figure.position.y - 0.14, -0.36 if not down else -0.52), k if _staff.position != Vector3.ZERO else 1.0)
	_staff.rotation = _staff.rotation.lerp(Vector3(-0.05 - 0.6 * figure.rotation.x, 0.0, -0.06) if not down else Vector3(0.10, 0.0, -0.10), k)
	_staff.visible = figure.visible
	var hand := float(_staff.get_meta(&"hand", 1.22))
	hand = lerpf(hand, 0.55 if down else 1.22, k)
	_staff.set_meta(&"hand", hand)
	figure.reach_r = _staff.global_transform * Vector3(0.0, hand, 0.0)
	figure.reach_weight = 1.0


## Clouds his eyes: he sees nothing in the light, and everything else.
func blind() -> void:
	_send(&"clouded", 1.0)


## Puffs of the mist he goes to, about his knees and left behind him.
func _add_wisps(size: float) -> void:
	if _puff == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = Impact.soft_texture()
		m.albedo_color = Color(mist.r, mist.g, mist.b, 1.0)
		_puff = QuadMesh.new()
		_puff.size = Vector2.ONE
		_puff.material = m
	_wisps = CPUParticles3D.new()
	_wisps.mesh = _puff
	_wisps.amount = PUFFS_LITE if Game.lite else PUFFS
	_wisps.lifetime = PUFF_LIFE
	_wisps.randomness = 0.6
	_wisps.local_coords = false
	_wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_wisps.emission_box_extents = Vector3(0.22, 0.24, 0.22) * size
	_wisps.direction = Vector3.UP
	_wisps.spread = 60.0
	_wisps.gravity = Vector3.ZERO
	_wisps.initial_velocity_min = 0.03
	_wisps.initial_velocity_max = 0.14
	_wisps.angle_max = 180.0
	_wisps.scale_amount_min = 0.55 * size
	_wisps.scale_amount_max = 1.0 * size
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.45))
	grow.add_point(Vector2(1.0, 1.0))
	_wisps.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.3, Color(1, 1, 1, 0.42))
	_wisps.color_ramp = fade
	_wisps.position.y = 0.42 * size
	_wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wisps)


## Whether there is enough of him to strike at.
func is_alive() -> bool:
	return gather > 0.45 and is_visible_in_tree()


## The line of his body, for a blow to meet (see Player).
func body_line() -> PackedVector3Array:
	var low := 0.25 if figure.stance != &"drink" else 0.1
	return PackedVector3Array([global_position + Vector3(0.0, low, 0.0),
		figure.head_position() if figure.stance == &"drink" else global_position + Vector3(0.0, 1.7 * figure.scale.y, 0.0)])


## A blade has gone through him. Bronze does the dead no harm.
func receive_hit(_attacker: Node3D, _damage: float, _height: float, _dir: Vector3, _weapon: String = "",
		_heavy: bool = false, _blow: Dictionary = {}) -> Dictionary:
	if not is_alive():
		return {}
	if struck.is_valid():
		struck.call(self)
	return {"mist": true, "blocked": false, "killed": false, "damage": 0.0, "zone": &"body"}


## Sets him at [param at] (on the ground), facing [param yaw].
func stand(at: Vector3, yaw: float) -> void:
	if _going != null and _going.is_valid():
		_going.kill()
	global_position = at
	rotation.y = yaw
	_was = at
	_send("shade_ground", at.y)


## Turns him to face [param point], at once or over [param seconds].
func face(point: Vector3, seconds: float = 0.0) -> void:
	var yaw := atan2(-(point.x - global_position.x), -(point.z - global_position.z))
	if seconds <= 0.0:
		rotation.y = yaw
		return
	var tw := create_tween()
	tw.tween_property(self, "rotation:y", rotation.y + wrapf(yaw - rotation.y, -PI, PI), seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Gathers him out of the air over [param seconds].
func appear(seconds: float) -> void:
	await _to_gather(1.0, seconds)


## Scatters him into it.
func scatter(seconds: float) -> void:
	await _to_gather(0.0, seconds)


func _to_gather(to: float, seconds: float) -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	if seconds <= 0.0:
		gather = to
		return
	_tw = create_tween()
	_tw.tween_property(self, "gather", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _tw.finished


## Carries him to [param to] over [param seconds], drifting, never stepping.
func glide(to: Vector3, seconds: float) -> void:
	if _going != null and _going.is_valid():
		_going.kill()
	if seconds <= 0.0:
		global_position = to
		return
	_going = create_tween()
	_going.tween_property(self, "global_position", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _going.finished


## Colour comes (or goes) over [param seconds].
func warm(to: float, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(self, "life", to, maxf(seconds, 0.01))


func _process(delta: float) -> void:
	if figure == null:
		return
	# A face that moves wears a copy of its own: it is dressed as the rest.
	var worn := figure.face_material()
	if worn != null and worn != _face:
		_face = worn
		for key: StringName in _sent:
			worn.set_shader_parameter(key, _sent[key])
	_bob += delta
	var float_to := 0.0 if figure.stance == &"drink" else HOVER
	if absf(_afloat - float_to) > 0.001:
		_afloat = lerpf(_afloat, float_to, 1.0 - exp(-4.0 * delta))
		_send(&"shade_sink", (1.0 - _afloat / HOVER) * 1.15)
	figure.position.y = _afloat + 0.045 * sin(_bob * 1.1) + 0.02 * sin(_bob * 2.3)
	figure.rotation.z = 0.02 * sin(_bob * 0.7)
	if _staff != null:
		_hold_staff(delta)
	if _was != Vector3.INF and delta > 0.0:
		var v := (global_position - _was) / delta
		if v.length() < 20.0:
			drift = drift.lerp(v, 1.0 - exp(-3.0 * delta))
	_was = global_position
	if absf(float(_sent.get(&"shade_ground", INF)) - global_position.y) > 0.01:
		_send(&"shade_ground", global_position.y)
	var trail := trail_of(drift)
	if trail.distance_to(_trail_sent) > 0.015:
		_trail_sent = trail
		_send(&"shade_trail", trail)
		# He leans into the way he goes.
		var ahead := global_basis.inverse() * drift
		figure.rotation.x = clampf(ahead.z * 0.09, -0.32, 0.32)


## Where the mist at the feet of one who moves at [param v] lies behind him
## (m): further the faster he goes, never more than a stride and a half.
static func trail_of(v: Vector3) -> Vector3:
	var flat := Vector3(v.x, 0.0, v.z)
	return -flat.limit_length(3.0) * 0.4


## Forgets the shaders made (for the harness).
static func reset() -> void:
	_shaders.clear()
	_puff = null
	_tail = null
	_smoke_shader = null
