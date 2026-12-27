class_name Battlefield
extends Node3D
## Everyone fighting in a mission: spawning, target queries, the limit on how
## many enemies may press the player at once, corpses and dropped spears.

signal soldier_died(soldier: Soldier, killer: Node3D)
signal sentry_alerted(soldier: Soldier)

var player: Player
var soldiers: Array[Soldier] = []
## True while the story's camera is out (see [member Mission.cinematic]): no
## man strikes at the hero, whatever goes on around him.
var staging: bool = false
## Set once a navigation mesh covers the play area.
var nav_ready: bool = false
var _corpses: Array[Soldier] = []
var _player_slots: Array[Soldier] = []
var _variant: int = 0
var _enemy_cache: Dictionary = {}
var _cache_frame: int = -1
## The living soldiers and where they stand, gathered once per physics step
## for [method separation] (each soldier asks every step).
var _alive: Array[Soldier] = []
var _alive_at: PackedVector3Array = []
var _alive_frame: int = -1
## Who is after whom, and who follows whom, gathered once per physics step
## for the men's tactics (see [method pressing], [method waiting_for],
## [method followers_of]).
var _by_target: Dictionary = {}
var _by_leader: Dictionary = {}
var _index_frame: int = -1


func _init() -> void:
	name = "Battlefield"


## Those who wade nearest the eye part the grass (see [method
## Clutter.part_grass]): the hero, and on a computer the three nearest men.
func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return
	var wide := float(Data.tune("wind.parts_grass", 0.75))
	var eye := get_viewport().get_camera_3d()
	var from := eye.global_position if eye != null else player.global_position
	var feet: Array[Vector4] = [_feet(player, wide)]
	if not Game.lite:
		var near: Array = []
		for s in soldiers:
			if is_instance_valid(s) and s.is_inside_tree():
				var d := s.global_position.distance_squared_to(from)
				if d < 225.0:
					near.append([d, s])
		near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for i in mini(near.size(), 3):
			feet.append(_feet(near[i][1], wide))
	Clutter.part_grass(feet)


static func _feet(who: Node3D, wide: float) -> Vector4:
	var p := who.global_position
	return Vector4(p.x, p.y, p.z, wide)


## Spawns a soldier of the given role. Options: variant, stance, aware,
## asleep, hold, patrol, goal, leader, name, invulnerable, health.
func spawn(role_id: String, pos: Vector3, yaw: float = 0.0, opts: Dictionary = {}) -> Soldier:
	var roles: Dictionary = Data.characters.get("roles", {})
	if not roles.has(role_id):
		push_error("Battlefield: unknown role '%s'" % role_id)
		return null
	_variant += 1
	var s := Soldier.new()
	s.battle = self
	s.configure(role_id, roles[role_id], opts.get("variant", _variant))
	add_child(s)
	s.global_position = pos
	s.rotation.y = yaw
	s.apply_options(opts)
	soldiers.append(s)
	s.died.connect(_on_died)
	s.alerted.connect(func(who: Soldier) -> void: sentry_alerted.emit(who))
	return s


func _on_died(s: Soldier, killer: Node3D) -> void:
	soldiers.erase(s)
	_player_slots.erase(s)
	# The men near him see him fall: their captain's fall is felt further off.
	var captain := s.captain or s.hero
	var reach := float(Data.tune("tactics.captain_shock_radius" if captain else "tactics.ally_shock_radius", 24.0 if captain else 10.0))
	for o in soldiers:
		if o.side == s.side and o.is_alive() and o.global_position.distance_squared_to(s.global_position) < reach * reach:
			o.comrade_down(captain)
	_corpses.append(s)
	var limit := int(Data.tune("combat.corpse_limit", 70))
	while _corpses.size() > limit:
		var old: Soldier = _corpses.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	soldier_died.emit(s, killer)


## Living soldiers of one side.
func living(side: StringName) -> Array[Soldier]:
	var out: Array[Soldier] = []
	for s in soldiers:
		if s.side == side and s.is_alive():
			out.append(s)
	return out


## The wall between two people, breast to breast (the hit of a ray), or an
## empty dictionary if there is none: nobody strikes, kicks or seizes a man
## round a corner.
func wall_between(a: Node3D, b: Node3D) -> Dictionary:
	var up := Vector3(0, 1.2, 0)
	return get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(a.global_position + up, b.global_position + up, 1))


## What the player's blade can meet that is no soldier (the shades about the
## pit, see [BloodWatch]): each has is_alive(), body_line() and receive_hit().
var others: Array[Node3D] = []


## Everything hostile to [param side] that can be struck: soldiers and the
## player. The list is built once per physics tick and shared: do not modify it.
func enemies_of(side: StringName) -> Array[Node3D]:
	var frame := Engine.get_physics_frames()
	if frame != _cache_frame:
		_cache_frame = frame
		_enemy_cache.clear()
	if _enemy_cache.has(side):
		return _enemy_cache[side]
	var out: Array[Node3D] = []
	for s in soldiers:
		if s.side != side and s.is_alive() and not s.civilian:
			out.append(s)
	if player != null and player.side != side and player.is_alive():
		out.append(player)
	if player != null and player.side == side:
		for o in others:
			if is_instance_valid(o) and o.is_alive():
				out.append(o)
	_enemy_cache[side] = out
	return out


## Nearest living enemy of [param side] within [param max_range] of [param from].
func nearest_enemy(from: Vector3, side: StringName, max_range: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_range * max_range
	for e in enemies_of(side):
		var d := from.distance_squared_to(e.global_position)
		# The player draws a little less attention so allies get their share.
		if e is Player:
			d *= 1.25
		if d < best_d:
			best_d = d
			best = e
	return best


## Grants or refuses one of the few places from which the player may be attacked.
func take_player_slot(s: Soldier) -> bool:
	var live: Array[Soldier] = []
	for o in _player_slots:
		if is_instance_valid(o) and o.is_alive() and o.target == player:
			live.append(o)
	_player_slots = live
	if s in _player_slots:
		return true
	if _player_slots.size() < int(Data.tune("combat.max_attackers_on_player", 3)):
		_player_slots.append(s)
		return true
	return false


## Gives up the place [param s] had among those striking at the player.
func leave_player_slot(s: Soldier) -> void:
	_player_slots.erase(s)


## True where men fight high up with nothing to keep them from falling (the
## decks of ships): they look to their feet, and stop at an edge.
var edges: bool = false


## What is underfoot at [param pos]: the ground, a deck or a floor, found
## from a little over it; [param pos].y where there is nothing within 3 m.
func underfoot(pos: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(pos + Vector3(0, 0.9, 0), pos - Vector3(0, 3.0, 0), 1))
	return (hit["position"] as Vector3).y if not hit.is_empty() else pos.y


func _index() -> void:
	var frame := Engine.get_physics_frames()
	if frame == _index_frame:
		return
	_index_frame = frame
	_by_target.clear()
	_by_leader.clear()
	for s in soldiers:
		if s.state == Soldier.State.DEAD:
			continue
		if s.target != null and is_instance_valid(s.target):
			if not _by_target.has(s.target):
				_by_target[s.target] = [] as Array[Soldier]
			(_by_target[s.target] as Array[Soldier]).append(s)
		if s.leader != null and is_instance_valid(s.leader):
			if not _by_leader.has(s.leader):
				_by_leader[s.leader] = [] as Array[Soldier]
			(_by_leader[s.leader] as Array[Soldier]).append(s)


## How many living men are after [param enemy].
## [codeblock]
## if battle.pressing(hero) > 2: pick someone else
## [/codeblock]
func pressing(enemy: Node3D) -> int:
	_index()
	return (_by_target.get(enemy, []) as Array).size()


## The men after the player who have no place to strike from yet (see
## [method take_player_slot]): they wait their turn round him.
func waiting_for(enemy: Node3D) -> Array[Soldier]:
	_index()
	var out: Array[Soldier] = []
	for s: Soldier in _by_target.get(enemy, []):
		if not s in _player_slots:
			out.append(s)
	return out


## The living men following [param leader], in a lasting order (see
## [method Tactics.formation_slot]).
func followers_of(leader: Node3D) -> Array[Soldier]:
	_index()
	var out: Array[Soldier] = []
	out.assign(_by_leader.get(leader, []))
	out.sort_custom(func(a: Soldier, b: Soldier) -> bool: return a.get_instance_id() < b.get_instance_id())
	return out


## True when [param s] holds one of the places the player may be struck from.
func has_player_slot(s: Soldier) -> bool:
	return s in _player_slots


## Push needed to keep [param s] from standing inside its neighbours.
func separation(s: Soldier, radius: float) -> Vector3:
	var frame := Engine.get_physics_frames()
	if frame != _alive_frame:
		_alive_frame = frame
		_alive.clear()
		_alive_at.clear()
		for o in soldiers:
			if o.state != Soldier.State.DEAD:
				_alive.append(o)
				_alive_at.append(o.global_position)
	var push := Vector3.ZERO
	var pos := s.global_position
	var r2 := radius * radius
	for i in _alive.size():
		var o := _alive_at[i]
		var dx := pos.x - o.x
		var dz := pos.z - o.z
		var l2 := dx * dx + dz * dz
		if l2 >= r2 or l2 < 1e-6 or _alive[i] == s:
			continue
		var len := sqrt(l2)
		push += Vector3(dx, 0.0, dz) * ((radius - len) * 3.0 / len)
	if player != null and player.is_alive():
		var d := pos - player.global_position
		d.y = 0.0
		var len := d.length()
		if len < radius * 0.9 and len > 0.001:
			push += d / len * (radius * 0.9 - len) * 4.0
	return push


## Number of living soldiers of [param side] within [param radius] of a point.
func count_near(side: StringName, pos: Vector3, radius: float) -> int:
	var n := 0
	for s in soldiers:
		if s.side == side and s.is_alive() and s.global_position.distance_to(pos) <= radius:
			n += 1
	return n


## Throws a spear from [param from] with the given velocity.
func throw_spear(thrower: Node3D, side: StringName, from: Vector3, velocity: Vector3, damage: float) -> void:
	var p := SpearProjectile.new()
	p.thrower = thrower
	p.side = side
	p.velocity = velocity
	p.damage = damage
	p.battle = self
	add_child(p)
	p.global_position = from
	Sfx.play_at(&"whoosh_throw", from)


## Looses an arrow from [param from] with the given velocity.
func shoot_arrow(archer: Node3D, side: StringName, from: Vector3, velocity: Vector3, damage: float) -> void:
	var p := SpearProjectile.new()
	p.arrow = true
	p.thrower = archer
	p.side = side
	p.velocity = velocity
	p.damage = damage
	p.battle = self
	add_child(p)
	p.global_position = from


## Leaves a spear lying on the ground for the player to take.
func drop_spear(pos: Vector3) -> void:
	var node := Node3D.new()
	add_child(node)
	node.add_to_group(&"shafts")
	node.global_position = Vector3(pos.x, underfoot(pos) + 0.04, pos.z)
	node.rotation = Vector3(0.0, randf() * TAU, 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = Gear.weapon_mesh("spear", Mats.all())
	node.add_child(mi)
	_attach_pickup(node, 0.2)


## Turns a spear that has stuck in the ground into a pickup.
func make_spear_pickup(spear: Node3D) -> void:
	_attach_pickup(spear, 0.3)


func _attach_pickup(node: Node3D, focus: float) -> void:
	var it := Interactable.new()
	it.prompt = "Take spear"
	it.action = &"pick"
	it.radius = 2.3
	it.focus_height = focus
	it.wanted_by = func(p: Node3D) -> bool: return p is Player and (p as Player).has_spear_room()
	node.add_child(it)
	it.used.connect(func(p: Node3D) -> void:
		if p is Player and (p as Player).add_spear():
			node.queue_free())
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		if is_instance_valid(node):
			node.queue_free())
