class_name Water
extends RefCounted
## Whatever water a man may stand in, asked in one place: the river of the
## plain ([River]) or the sea along a shore ([SeaWorld]).


## How deep it is at the feet at [param p] (m), 0 on dry ground.
static func depth_at(p: Vector3) -> float:
	return maxf(River.depth_at(p), SeaWorld.shore_depth(p))


## Height of its surface over [param p], or [param p]'s own where it is dry.
static func surface_at(p: Vector3) -> float:
	return p.y + depth_at(p)
