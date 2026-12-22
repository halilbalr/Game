extends Node
## Autoload "Data": loads the JSON files under assets/data once at boot.
## Gameplay numbers live in those files, not in scripts.

const DIR := "res://assets/data/"

var tuning: Dictionary = {}
var weapons: Dictionary = {}
## The blows each weapon can strike (see assets/data/combat_moves.json):
## "sets" (per weapon: the chain of light blows, the heavy, the running and
## the finishing blow) and "moves" (each blow's numbers).
var moves: Dictionary = {}
var characters: Dictionary = {}
var codex: Dictionary = {}
## The two poems the missions are told in (see [Campaign]).
var campaigns: Dictionary = {}
var _missions: Dictionary = {}
## Remembered answers of [method tune], and the tuning they were read from.
var _tuned: Dictionary = {}
var _tune_src: Dictionary = {}


func _ready() -> void:
	tuning = load_json(DIR + "tuning.json")
	weapons = load_json(DIR + "weapons.json")
	moves = load_json(DIR + "combat_moves.json")
	characters = load_json(DIR + "characters.json")
	codex = load_json(DIR + "codex.json")
	campaigns = load_json(DIR + "campaigns.json")


## Reads a JSON object from [param path]; returns an empty dictionary on failure.
static func load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("Data: missing %s" % path)
		return {}
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("Data: %s is not a JSON object" % path)
	return {}


## Script and objective text for a mission, by id.
func mission(id: String) -> Dictionary:
	if not _missions.has(id):
		_missions[id] = load_json(DIR + "missions/%s.json" % id)
	return _missions[id]


## A tuning value addressed as "section.key", with a fallback. Looked up once
## per path and remembered: the scripts ask for some every frame.
func tune(path: String, fallback: Variant = 0.0) -> Variant:
	if not is_same(_tune_src, tuning):
		_tune_src = tuning
		_tuned.clear()
	if _tuned.has(path):
		var hit: Variant = _tuned[path]
		return fallback if hit == null else hit
	var found: Variant = _lookup(path)
	_tuned[path] = found
	return fallback if found == null else found


func _lookup(path: String) -> Variant:
	var node: Variant = tuning
	for part in path.split("."):
		if node is Dictionary and (node as Dictionary).has(part):
			node = (node as Dictionary)[part]
		else:
			return null
	return node
