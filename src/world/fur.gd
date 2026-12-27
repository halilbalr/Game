class_name Fur
extends RefCounted
## Fleeces and shaggy hides (assets/shaders/fur.gdshader): a mesh drawn in
## shells, each a little farther out, as one chain of materials.

static var _made: Dictionary = {}


## How many shells there are over the hide, for the graphics settings.
static func shells() -> int:
	return [0, 5, 7][clampi(int(Game.settings.get("quality", 1)), 0, 2)] if Game.lite else [6, 10, 14][clampi(int(Game.settings.get("quality", 1)), 0, 2)]


## Wool of [param colour], [param long] metres deep in locks [param lock]
## metres wide. [param in_place]: textured by its place in the mesh, for what
## has no place on a body (see garment.gdshader's CUSTOM0). Shared.
static func material(colour: Color, long: float = 0.035, lock: float = 0.016, in_place: bool = false, dirt := Color(0.3, 0.23, 0.16)) -> ShaderMaterial:
	var many := shells()
	var key := "%s:%.3f:%.3f:%s:%s:%d" % [colour.to_html(false), long, lock, in_place, dirt.to_html(false), many]
	if not _made.has(key):
		var above: ShaderMaterial = null
		for i in range(many, -1, -1):
			var m := ShaderMaterial.new()
			m.shader = Mats.shader("fur.gdshader")
			m.set_shader_parameter("wool", Vector3(colour.r, colour.g, colour.b))
			m.set_shader_parameter("root", Vector3(dirt.r, dirt.g, dirt.b))
			m.set_shader_parameter("shell", i / float(maxi(many, 1)))
			m.set_shader_parameter("long_hair", long)
			m.set_shader_parameter("lock_size", lock)
			m.set_shader_parameter("by_place", in_place)
			m.next_pass = above
			above = m
		_made[key] = above
	return _made[key]


## Forgets them (for the harness).
static func reset() -> void:
	_made.clear()
