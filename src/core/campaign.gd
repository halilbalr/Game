class_name Campaign
extends RefCounted
## The two halves of the game, the Iliad and the Odyssey: which episodes
## each poem holds, in the order they are told, and what comes next. Pure
## functions over assets/data/campaigns.json (see [member Data.campaigns]),
## unit-tested in tests/unit/data/campaigns_test.gd.


## The ids of the poems, in the order the menu shows them.
static func poems(data: Dictionary) -> Array:
	return data.get("order", [])


## One poem's entry ({} when there is none of that id).
static func poem(data: Dictionary, poem_id: String) -> Dictionary:
	return (data.get("poems", {}) as Dictionary).get(poem_id, {})


## The poem [param mission] belongs to, or "" (Walk the City is in neither).
static func poem_of(data: Dictionary, mission: String) -> String:
	for p: String in poems(data):
		for m: Dictionary in poem(data, p).get("missions", []):
			if str(m["id"]) == mission:
				return p
	return ""


## The entry of [param mission] in its poem: {"id", "name", "book", "note"},
## or {}.
static func entry(data: Dictionary, mission: String) -> Dictionary:
	for m: Dictionary in poem(data, poem_of(data, mission)).get("missions", []):
		if str(m["id"]) == mission:
			return m
	return {}


## The episode told after [param mission] in the same poem, or "" at its end.
static func next_after(data: Dictionary, mission: String) -> String:
	var found := false
	for m: Dictionary in poem(data, poem_of(data, mission)).get("missions", []):
		if found:
			return str(m["id"])
		found = str(m["id"]) == mission
	return ""


## The first episode of [param poem_id] not yet in [param done] (a
## dictionary keyed by mission id): where the poem is taken up again. When
## all are told, the first of them.
static func resume(data: Dictionary, poem_id: String, done: Dictionary) -> String:
	var missions: Array = poem(data, poem_id).get("missions", [])
	for m: Dictionary in missions:
		if not done.has(str(m["id"])):
			return str(m["id"])
	return str((missions[0] as Dictionary)["id"]) if not missions.is_empty() else ""


## How many episodes of [param poem_id] are told, out of how many.
static func told(data: Dictionary, poem_id: String, done: Dictionary) -> Vector2i:
	var missions: Array = poem(data, poem_id).get("missions", [])
	var n := 0
	for m: Dictionary in missions:
		if done.has(str(m["id"])):
			n += 1
	return Vector2i(n, missions.size())
