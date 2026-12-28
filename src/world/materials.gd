class_name Mats
extends RefCounted
## The game's material library: shaders in assets/shaders plus a few
## standard materials for metal, skin and fire. The world's stone, plaster,
## timber and ground are drawn from photographed Poly Haven sets (CC0,
## assets/polyhaven/, see [method photo_params]); each shader keeps its
## procedural surface for when they are missing or switched off
## ("photo.enabled" in tuning.json).

const _SHADER_DIR := "res://assets/shaders/"
const _PHOTO_DIR := "res://assets/polyhaven/"

## The photographed set each world material is drawn from: material ->
## {shader slot: [set in assets/polyhaven/sets.json, metres one repeat of the
## picture covers (0: the size it was photographed at)]}. Courses and planks
## are scaled to the sizes the procedural walls had; the limestone and ashlar
## blocks are stone_wall.gdshader's own, their sets the face of each block.
const PHOTO := {
	&"limestone": {"photo": ["limestone", 0.0]},
	&"ashlar": {"photo": ["ashlar", 0.0]},
	&"mudbrick": {"photo": ["mud", 2.0]},
	&"plaster": {"photo": ["mud", 2.0]},
	&"plaster_fine": {"photo": ["mud", 2.5]},
	&"roof": {"photo": ["mud", 3.0]},
	&"trodden": {"photo": ["earth", 0.0]},
	&"rubble": {"photo": ["fieldstone", 0.0]},
	&"paving": {"photo": ["paving", 2.5]},
	&"flags": {"photo": ["paving", 2.5]},
	&"ashlar_fine": {"photo": ["ashlar", 0.0]},
	&"wood": {"photo": ["timber", 0.0]},
	&"wood_dark": {"photo": ["timber", 0.0]},
	&"wood_pale": {"photo": ["timber", 0.0]},
	&"wood_red": {"photo": ["timber", 0.0]},
	&"wood_door": {"photo": ["timber", 0.0]},
	&"loose_rock": {"cliff": ["cliff", 6.0]},
	&"ground": {"grass": ["grass", 0.0], "earth": ["earth", 0.0], "scree": ["scree", 0.0]},
}
## The islands' sets (island.gdshader): grass on the slopes, limestone
## cliffs, beach sand.
const ISLAND_PHOTO := {"grass": ["grass", 0.0], "cliff": ["cliff", 6.0], "sand": ["sand", 0.0]}

## Materials of figures and their gear: name -> [shader file, parameters].
## Shared with the first-person view (see [Viewmodel.materials]).
const FIGURE := {
	&"figure": ["figure.gdshader", {}],
	&"metal": ["metal.gdshader", {"base_color": Color.WHITE}],
	&"skin": ["figure.gdshader", {"rough": 0.58, "grain": 0.07, "grain_size": 90.0, "sheen": 0.22}],
	&"mh_skin": ["skin.gdshader", {}],
	&"mh_hair": ["hair.gdshader", {}],
	&"hair": ["figure.gdshader", {"rough": 0.72, "grain": 0.12, "strands": 0.85, "sheen": 0.1}],
	&"scalp": ["figure.gdshader", {"rough": 0.72, "grain": 0.04, "strands": 0.85, "sheen": 0.1, "flow": 1.0}],
	&"eye": ["figure.gdshader", {"rough": 0.12, "grain": 0.0}],
	&"wool": ["figure.gdshader", {"rough": 0.92, "grain": 0.1, "grain_size": 25.0, "weave": 900.0}],
	&"tint": ["figure.gdshader", {"rough": 0.8, "grain": 0.08}],
	&"hide": ["figure.gdshader", {"rough": 0.74, "grain": 0.2, "grain_size": 40.0}],
	&"oxhide": ["figure.gdshader", {"rough": 0.7, "grain": 0.14, "grain_size": 30.0, "dapple": 1.0}],
	&"ivory": ["figure.gdshader", {"rough": 0.4, "grain": 0.08, "grain_size": 50.0}],
	&"bronze": ["metal.gdshader", {}],
	&"bronze_dull": ["metal.gdshader", {"base_color": Color(0.58, 0.41, 0.22), "rough": 0.5, "tarnish": 0.55}],
	&"bronze_scale": ["metal.gdshader", {"base_color": Color(0.7, 0.48, 0.25), "rough": 0.38, "scales": 34.0, "hammer": 0.4}],
	&"gold": ["metal.gdshader", {"base_color": Color(1.0, 0.78, 0.32), "rough": 0.24, "tarnish": 0.05, "hammer": 0.6}],
	&"silver": ["metal.gdshader", {"base_color": Color(0.85, 0.85, 0.82), "rough": 0.3, "tarnish": 0.35, "hammer": 0.5}],
}

## Shaders without per-instance values, for the Compatibility renderer.
static var _plain: Dictionary = {}
static var _lib: Dictionary = {}
static var _local: Dictionary = {}
static var _sooty: Array[ShaderMaterial] = []
static var _detail: float = 1.0
static var _sets: Dictionary = {}


## The shader in [param file]. The Compatibility renderer has room for the
## per-instance values of only a few hundred meshes (a browser, of as few as
## 64), so there they are plain uniforms, shared by all who share a material;
## [method set_own] gives a mesh its own.
static func shader(file: String) -> Shader:
	var sh := load(_SHADER_DIR + file) as Shader
	if per_instance() or not "instance uniform" in sh.code:
		return sh
	if not _plain.has(file):
		var copy := Shader.new()
		copy.code = RegEx.create_from_string(" : instance_index\\(\\d+\\)").sub(sh.code, "", true).replace("instance uniform", "uniform")
		copy.resource_name = file
		_plain[file] = copy
	return _plain[file]


## Whether a mesh can carry shader values of its own (see [method shader]).
static func per_instance() -> bool:
	if _per_instance < 0:
		_per_instance = 0 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 1
	return _per_instance == 1


static var _per_instance: int = -1


## Forgets the material copies [method set_own] made for [param mi], before
## it is given another mesh.
static func drop_own(mi: MeshInstance3D) -> void:
	for i in mi.get_surface_override_material_count():
		var m := mi.get_surface_override_material(i)
		if m != null and m.has_meta(&"own"):
			mi.set_surface_override_material(i, null)


## Sets the shader value [param key] of [param mi] alone: per instance, or on
## its own copies of its materials where the renderer has no room for that.
static func set_own(mi: MeshInstance3D, key: StringName, value: Variant) -> void:
	if per_instance():
		mi.set_instance_shader_parameter(key, value)
		return
	var over := mi.material_override as ShaderMaterial
	if over != null:
		# (What lies over the whole mesh is what is drawn, whatever its
		# surfaces are given.)
		if not over.has_meta(&"own"):
			over = over.duplicate() as ShaderMaterial
			over.set_meta(&"own", true)
			mi.material_override = over
		over.set_shader_parameter(key, value)
		return
	if mi.mesh == null:
		return
	for i in mi.mesh.get_surface_count():
		var m := mi.get_active_material(i) as ShaderMaterial
		if m == null:
			continue
		if not m.has_meta(&"own"):
			m = m.duplicate() as ShaderMaterial
			m.set_meta(&"own", true)
			mi.set_surface_override_material(i, m)
		m.set_shader_parameter(key, value)


static func _shader(file: String, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(file)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


## A copy of [param m] seen from both sides: for one thickness of cloth (a
## cloak, a veil, an awning, a sail), which also lets some light through.
static func _two_sided(m: ShaderMaterial) -> ShaderMaterial:
	var copy := m.duplicate() as ShaderMaterial
	var sh := Shader.new()
	sh.code = m.shader.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_disabled;") \
		.replace("\tRIM_TINT = 0.6;", "\tRIM_TINT = 0.6;\n\tif (!FRONT_FACING) {\n\t\tNORMAL = -NORMAL;\n\t}")
	copy.shader = sh
	copy.set_shader_parameter("translucent", 0.45)
	return copy


static func _std(albedo: Color, metallic: float, roughness: float, vertex_color: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.metallic = metallic
	m.roughness = roughness
	m.vertex_color_use_as_albedo = vertex_color
	m.vertex_color_is_srgb = true
	return m


## The sets on disk, from assets/polyhaven/sets.json: name -> asset, authors,
## size_m (metres one repeat covers) and mean_albedo (linear).
static func photo_sets() -> Dictionary:
	if _sets.is_empty() and FileAccess.file_exists(_PHOTO_DIR + "sets.json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PHOTO_DIR + "sets.json"))
		if parsed is Dictionary:
			_sets = parsed
	return _sets


## The shader parameters that draw slot [param prefix] from the set
## [param set_name], one repeat [param size] metres across (0: the size it
## was photographed at): its three maps, its size and its mean colour.
## Empty when the set or one of its maps is not there.
static func photo_params(prefix: String, set_name: String, size: float = 0.0) -> Dictionary:
	var info: Dictionary = photo_sets().get(set_name, {})
	if info.is_empty():
		return {}
	var out := {}
	for map: String in ["albedo", "normal", "arm"]:
		var path := "%s%s/%s.jpg" % [_PHOTO_DIR, set_name, map]
		if not ResourceLoader.exists(path):
			return {}
		out["%s_%s" % [prefix, map]] = load(path)
	var mean: Array = info.get("mean_albedo", [0.3, 0.3, 0.3])
	out[prefix + "_size"] = size if size > 0.0 else float(info.get("size_m", 2.0))
	out[prefix + "_mean"] = Vector3(float(mean[0]), float(mean[1]), float(mean[2]))
	return out


## Whether the world is drawn from its photographs: "photo.enabled" in
## tuning.json, and not the harness flag --nophoto (for before/after shots).
static func photo_wanted() -> bool:
	return bool(Data.tune("photo.enabled", true)) and not Game.args.has("nophoto")


## Draws [param m] from the sets in [param spec] (slot -> [set, size], as in
## [constant PHOTO]) and switches its photographed surface on. Leaves it
## procedural, and returns false, when any set is missing.
static func apply_photo(m: ShaderMaterial, spec: Dictionary) -> bool:
	var params := {}
	for prefix: String in spec:
		var p := photo_params(prefix, spec[prefix][0], float(spec[prefix][1]))
		if p.is_empty():
			return false
		params.merge(p)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	m.set_shader_parameter("use_photo", true)
	return true


static func _build() -> void:
	_lib.clear()
	_local.clear()
	_sooty.clear()
	# Citadel ashlar: large pale limestone blocks.
	_lib[&"limestone"] = _shader("stone_wall.gdshader")
	# Undressed: a stone that is rolled or thrown.
	_lib[&"loose_rock"] = _shader("loose_rock.gdshader")
	# Finer dressed stone for the great houses, palace and temple.
	_lib[&"ashlar"] = _shader("stone_wall.gdshader", {
		"block_size": Vector2(0.62, 0.31), "base_color": Color(0.80, 0.75, 0.63),
		"variation": 0.10, "weathering": 0.3, "bevel": 0.02})
	_lib[&"mudbrick"] = _shader("plaster.gdshader", {
		"plaster_color": Color(0.70, 0.58, 0.42), "reveal": 0.75})
	_lib[&"plaster"] = _shader("plaster.gdshader")
	_lib[&"plaster_fine"] = _shader("plaster.gdshader", {
		"plaster_color": Color(0.90, 0.86, 0.76), "reveal": 0.0, "bump": 0.5})
	# A lord's rooms within: smooth lime plaster, and the painted band on it.
	_lib[&"lime"] = _shader("fresco.gdshader")
	_lib[&"fresco"] = _shader("fresco.gdshader", {"painted": true})
	_lib[&"ashlar_fine"] = _shader("stone_wall.gdshader", {
		"block_size": Vector2(0.74, 0.37), "base_color": Color(0.78, 0.72, 0.60), "joint_color": Color(0.36, 0.32, 0.26),
		"variation": 0.12, "weathering": 0.15, "bevel": 0.009})
	_lib[&"roof"] = _shader("plaster.gdshader", {
		"plaster_color": Color(0.60, 0.50, 0.37), "reveal": 0.0, "bump": 1.4})
	# Earth trodden hard underfoot: a yard, a hut's or a cave's floor.
	_lib[&"trodden"] = _shader("plaster.gdshader", {
		"plaster_color": Color(0.36, 0.28, 0.19), "reveal": 0.0, "bump": 1.2})
	_lib[&"rubble"] = _shader("rubble.gdshader", {"stone_scale": 4.0, "joint_width": 0.03, "moss": 0.7, "grime": 0.6})
	_lib[&"paving"] = _shader("rubble.gdshader", {
		"base_color": Color(0.60, 0.56, 0.48), "stone_scale": 2.3, "joint_width": 0.022,
		"variation": 0.16, "polish": 0.5, "bump": 0.7, "moss": 0.28, "grime": 1.0})
	# The same flags under a roof, trodden smooth and swept.
	_lib[&"flags"] = _shader("rubble.gdshader", {
		"base_color": Color(0.56, 0.50, 0.41), "stone_scale": 1.7, "joint_width": 0.014,
		"variation": 0.14, "polish": 0.75, "bump": 0.5, "moss": 0.0, "grime": 0.5})
	_lib[&"wood"] = _shader("wood.gdshader")
	_lib[&"wood_dark"] = _shader("wood.gdshader", {
		"base_color": Color(0.20, 0.13, 0.08), "weathered": 0.15})
	_lib[&"wood_pale"] = _shader("wood.gdshader", {
		"base_color": Color(0.55, 0.40, 0.24), "weathered": 0.05, "plank_width": 0.3})
	_lib[&"wood_red"] = _shader("wood.gdshader", {
		"base_color": Color(0.52, 0.12, 0.08), "weathered": 0.1, "grain_vertical": true})
	_lib[&"wood_door"] = _shader("wood.gdshader", {
		"base_color": Color(0.30, 0.19, 0.11), "grain_vertical": true, "plank_width": 0.28})
	_lib[&"cloth"] = _shader("cloth.gdshader")
	_lib[&"cloth_stripe"] = _shader("cloth.gdshader", {"stripe": 1.6})
	_lib[&"cloth_sway"] = _shader("cloth.gdshader", {"sway": 1.0})
	_lib[&"ground"] = _shader("ground.gdshader")
	var wind: Array = Data.tune("wind.over_ground", [1.9, 0.8])
	_lib[&"grass"] = _shader("foliage.gdshader", {"wind": Vector2(wind[0], wind[1])})
	_lib[&"meadow"] = _shader("meadow.gdshader", {"wind": Vector2(wind[0], wind[1])})
	_lib[&"water"] = _shader("water.gdshader")

	if photo_wanted():
		for key: StringName in PHOTO:
			apply_photo(_lib[key], PHOTO[key])

	for key: StringName in FIGURE:
		var spec: Array = FIGURE[key]
		_lib[key] = _shader(spec[0], spec[1])
	_lib[&"wool_2s"] = _two_sided(_lib[&"wool"])
	_lib[&"figure_2s"] = _two_sided(_lib[&"figure"])
	_lib[&"tint_2s"] = _two_sided(_lib[&"tint"])
	_lib[&"dark"] = _shader("dark.gdshader")
	_lib[&"ember"] = _shader("ember.gdshader")

	for key: StringName in _lib:
		var sm := _lib[key] as ShaderMaterial
		if sm != null and sm.shader != null and "soot" in sm.shader.code:
			_sooty.append(sm)


## Returns the shared material named [param id].
static func get_mat(id: StringName) -> Material:
	if _lib.is_empty():
		_build()
	return _lib.get(id)


## Returns the whole library, for [method GeoBuilder.commit].
static func all() -> Dictionary:
	if _lib.is_empty():
		_build()
	return _lib


## Library variant whose shaders texture in object space, for anything that
## moves (doors, the horse, carried shields) so the grain does not swim.
static func all_local() -> Dictionary:
	if _lib.is_empty():
		_build()
	if _local.is_empty():
		for key: StringName in _lib:
			var sm := _lib[key] as ShaderMaterial
			if sm != null:
				var copy := sm.duplicate() as ShaderMaterial
				copy.set_shader_parameter("local_space", true)
				copy.set_shader_parameter("detail_scale", _detail)
				_local[key] = copy
			else:
				_local[key] = _lib[key]
	return _local


## Blackens stone, plaster and timber as the city burns (0 clean, 1 charred).
static func set_soot(amount: float) -> void:
	if _lib.is_empty():
		_build()
	for sm in _sooty:
		sm.set_shader_parameter("soot", amount)


## Sets shader detail for every procedural material: 1 full, 0 the phone
## tier (no bump pass, fewer noise octaves).
static func set_detail(scale: float) -> void:
	_detail = scale
	if _lib.is_empty():
		_build()
	for table: Dictionary in [_lib, _local]:
		for key: StringName in table:
			var sm := table[key] as ShaderMaterial
			if sm != null:
				sm.set_shader_parameter("detail_scale", scale)
	MHBody.set_detail(scale)
	HairGroom.set_detail(scale)


## Drops cached materials so a new session starts clean.
static func reset() -> void:
	_sets.clear()
	_lib.clear()
	_local.clear()
	_sooty.clear()
