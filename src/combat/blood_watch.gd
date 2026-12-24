class_name BloodWatch
extends Node3D
## Holding the dead off the blood (Odyssey 11.48-50, 88-89). They stand
## thick about the glade and come in toward the pit, now from this side,
## now from that. One who is faced with a drawn sword near at hand stops,
## slides away sideways and at last loses heart and goes to mist; one the
## sword goes through scatters at once; one who reaches the pit kneels and
## drinks, and the blood sinks. Nobody is hurt: only the blood can be lost.
##
## The rules are pure functions ([method held_by], [method nerve_after],
## [method blood_after], [method wave_at], [method fresh_angle]) over the
## numbers in the mission's "tuning" / "watch".
##
## [codeblock]
## var watch := BloodWatch.new()
## add_child(watch)
## watch.setup(pit, player, battle, shades, data["tuning"]["watch"])
## watch.begin("first")
## await until(func() -> bool: return watch.over())
## [/codeblock]

## One has begun to come in ([param shade] at its place in the ring).
signal came(shade: Shade)
## One was turned back: by the blade (true), or only by being faced.
signal turned(shade: Shade, by_blade: bool)
## One has bent to the blood.
signal reached(shade: Shade)
## All the blood is drunk.
signal drained
## Another wave of them sets in: number [param at] (from 0) of [param of].
signal rose(at: int, of: int)

enum Doing { STANDING, COMING, HELD, DRINKING, GONE }


## One of the dead and what he is about.
class Comer:
	extends RefCounted
	var shade: Shade
	var doing: Doing = Doing.STANDING
	## Where he is about the pit: his bearing (radians) and how far off (m).
	var angle: float = 0.0
	var away: float = 15.0
	## The place in the ring he stands at when he is not coming.
	var post: float = 15.0
	## 1 bold, 0 turned.
	var nerve: float = 1.0
	## The way he slips aside when he is faced (-1 or 1).
	var slip: float = 1.0
	var left: float = 0.0
	var phase: float = 0.0


var pit: BloodPit
## Callable(x, z) -> float: the height of the ground there.
var ground: Callable
var player: Player
var battle: Battlefield
var cfg: Dictionary = {}
var comers: Array[Comer] = []
## How much blood is left, 0 to 1.
var blood: float = 1.0
## Places the comers go round (the men at their fire, one who stands apart).
var keep_off: Array[Vector3] = []
## True while they are coming.
var on: bool = false
## How long this watch has lasted (s), and which waves it has.
var t: float = 0.0
var waves: Array = []
## How many have tasted it, and how many were turned back.
var sipped: int = 0
var turned_back: int = 0

var _rng := RandomNumberGenerator.new()
var _next_in: float = 0.0
var _still: bool = false
var _wave_n: int = -1


## Sets the watch over [param at] with the dead [param shades], standing in a
## ring about it; [param numbers] are the mission's "watch" tuning.
func setup(at: BloodPit, who: Player, field: Battlefield, shades: Array[Shade], numbers: Dictionary) -> void:
	pit = at
	player = who
	battle = field
	cfg = numbers
	_rng.seed = 1136
	for i in shades.size():
		var c := Comer.new()
		c.shade = shades[i]
		c.phase = _rng.randf() * TAU
		c.slip = 1.0 if i % 2 == 0 else -1.0
		c.shade.struck = _on_struck
		comers.append(c)
	post_all()


func _num(key: String, fallback: float) -> float:
	return float(cfg.get(key, fallback))


## Every one of them back to his place in the ring, evenly about the glade
## with the way to the shore left thinner.
func post_all() -> void:
	var n := comers.size()
	for i in n:
		var c := comers[i]
		c.angle = TAU * (i + 0.5) / n + _rng.randf_range(-0.12, 0.12)
		c.post = _num("ring", 14.0) + _rng.randf_range(-1.5, 4.5) + (3.0 if absf(wrapf(c.angle, -PI, PI)) < 0.6 else 0.0)
		c.away = c.post
		c.doing = Doing.STANDING
		c.nerve = 1.0
		_put(c, true)
		c.shade.figure.stance = &"drift"
		c.shade.figure.drive = 0.0


## They begin to come: the waves of [param name] in the tuning's "waves".
func begin(name: String) -> void:
	waves = (cfg.get("waves", {}) as Dictionary).get(name, [])
	t = 0.0
	_next_in = 0.6
	_wave_n = -1
	on = true
	_still = false


## Whether every wave of this watch has passed.
func over() -> bool:
	return t >= length_of(waves)


## They stop where they are and go back to their places: nobody moves on the
## blood, nobody crowds him ([method begin] sets them going again).
func halt() -> void:
	on = false
	for c in comers:
		if not c.doing in [Doing.STANDING, Doing.GONE]:
			_turn_back(c, false, true)


## Nobody to be seen, and the watch lets go of them (true), or all of them
## about the glade again.
func hide_all(away: bool, seconds: float = 1.2) -> void:
	_still = away
	for c in comers:
		if away:
			c.shade.scatter(seconds)
		else:
			c.shade.appear(seconds * _rng.randf_range(0.7, 1.6))


# ---- the rules ----

## True when one of the dead at [param shade] is held by the sword of a man
## at [param man] facing along [param aim]: within [param reach] m and
## [param half_angle] radians of the way he faces.
static func held_by(man: Vector3, aim: Vector3, shade: Vector3, reach: float, half_angle: float) -> bool:
	var to := Vector3(shade.x - man.x, 0.0, shade.z - man.z)
	var way := Vector3(aim.x, 0.0, aim.z)
	if to.length() > reach or way.length() < 0.01:
		return false
	return to.length() < 0.35 or way.angle_to(to) <= half_angle


## What is left of his nerve after [param dt] seconds: faced, it runs out in
## [param seconds] at arm's length and more slowly further off (down to
## half as fast at [param reach]); unwatched it comes back in [param back].
static func nerve_after(nerve: float, dt: float, held: bool, away: float, reach: float, seconds: float, back: float) -> float:
	if held:
		return maxf(nerve - dt / maxf(seconds, 0.01) * lerpf(1.0, 0.5, clampf(away / maxf(reach, 0.01), 0.0, 1.0)), 0.0)
	return minf(nerve + dt / maxf(back, 0.01), 1.0)


## What is left of the blood after [param dt] seconds with [param drinking]
## of them at it, each drinking [param sip] of it a second.
static func blood_after(level: float, drinking: int, dt: float, sip: float) -> float:
	return clampf(level - drinking * sip * dt, 0.0, 1.0)


## The wave at [param at] seconds into the waves [param list]: {"coming": how
## many at once, "speed": m/s, "every": s between two}; {} when all have passed.
static func wave_at(list: Array, at: float) -> Dictionary:
	var from := 0.0
	for w: Dictionary in list:
		from += float(w.get("seconds", 0.0))
		if at < from:
			return w
	return {}


## How long the waves [param list] last together (s).
static func length_of(list: Array) -> float:
	var sum := 0.0
	for w: Dictionary in list:
		sum += float(w.get("seconds", 0.0))
	return sum


## Which of [param bearings] (radians) sets out next, or -1: the one whose
## way in lies furthest from those already coming ([param taken]) and from
## the way the man looks ([param facing]), so they are always on another
## side. [param luck] (0 to 1) stirs it a little.
static func fresh_angle(bearings: PackedFloat32Array, taken: PackedFloat32Array, facing: float, luck: float) -> int:
	var best := -1
	var best_score := -INF
	for i in bearings.size():
		var score := absf(wrapf(bearings[i] - facing, -PI, PI)) * 0.55
		var nearest := PI
		for a in taken:
			nearest = minf(nearest, absf(wrapf(bearings[i] - a, -PI, PI)))
		score += minf(nearest, 1.6)
		score += 1.3 * fposmod(luck * 7.31 + i * 0.618, 1.0)
		if score > best_score:
			best_score = score
			best = i
	return best


# ---- the watch ----

## The one nearest the blood of those coming or drinking, or null: the one
## to turn to next.
func most_pressing() -> Shade:
	var best: Shade = null
	var best_d := INF
	for c in comers:
		if c.doing in [Doing.COMING, Doing.HELD, Doing.DRINKING]:
			var d := c.away - (2.0 if c.doing == Doing.DRINKING else 0.0) + (1.5 if c.doing == Doing.HELD else 0.0)
			if d < best_d:
				best_d = d
				best = c.shade
	return best


func count(doing: Doing) -> int:
	var n := 0
	for c in comers:
		if c.doing == doing:
			n += 1
	return n


func _armed() -> bool:
	var w: Dictionary = Data.weapons.get(player.current_weapon(), {})
	return player.is_alive() and not bool(w.get("ranged", false)) and player.combat_enabled


func _physics_process(delta: float) -> void:
	if pit == null:
		return
	if not on:
		# Sent away, they are the story's to stand where it wants them.
		if not _still:
			for c in comers:
				_idle(c, delta)
		return
	t += delta
	var wave := wave_at(waves, t)
	if not wave.is_empty() and waves.find(wave) != _wave_n:
		_wave_n = waves.find(wave)
		rose.emit(_wave_n, waves.size())
	var armed := _armed()
	var aim := -player.camera.global_basis.z
	var man := player.global_position
	var reach := _num("hold_range", 4.6)
	var half := deg_to_rad(_num("block_deg", 72.0) if player.blocking else _num("hold_deg", 34.0))
	var coming := count(Doing.COMING) + count(Doing.HELD) + count(Doing.DRINKING)
	_next_in -= delta
	if not wave.is_empty() and coming < int(wave.get("coming", 1)) and _next_in <= 0.0:
		_next_in = float(wave.get("every", 1.5)) * _rng.randf_range(0.75, 1.25)
		_send_one(aim)
	var speed := float(wave.get("speed", 1.2))
	var drinking := 0
	for c in comers:
		match c.doing:
			Doing.STANDING, Doing.GONE:
				_idle(c, delta)
			Doing.COMING, Doing.HELD:
				var held := armed and held_by(man, aim, c.shade.global_position, reach, half)
				c.nerve = nerve_after(c.nerve, delta, held, man.distance_to(c.shade.global_position), reach,
					_num("nerve_seconds", 1.6), _num("nerve_back", 4.0))
				if held:
					if c.doing == Doing.COMING:
						c.doing = Doing.HELD
						# Off to whichever side is further from the point of the blade.
						var side := aim.cross(c.shade.global_position - man).y
						c.slip = -1.0 if side < 0.0 else 1.0
					c.angle += c.slip * _num("slip", 0.32) * delta * (8.0 / maxf(c.away, 2.5)) * 0.5
					c.away = minf(c.away + _num("give", 0.35) * delta, c.post)
					if c.nerve <= 0.0:
						_turn_back(c, false)
						continue
				else:
					c.doing = Doing.COMING
					c.away -= speed * delta * (0.8 + 0.35 * sin(t * 1.3 + c.phase))
					c.angle += 0.10 * sin(t * 0.9 + c.phase * 2.0) * delta
				c.shade.figure.drive = lerpf(c.shade.figure.drive, clampf(1.0 - (c.away - 2.0) / 7.0, 0.0, 1.0), 1.0 - exp(-3.0 * delta))
				if c.away <= _num("lip", 0.95):
					c.doing = Doing.DRINKING
					c.away = _num("lip", 0.95)
					c.shade.figure.stance = &"drink"
					sipped += 1
					Sfx.play_at(&"gulp", c.shade.global_position + Vector3(0.0, 0.5, 0.0), -2.0)
					reached.emit(c.shade)
				_put(c)
			Doing.DRINKING:
				drinking += 1
				c.shade.life = minf(c.shade.life + delta * 0.45, 0.8)
				var held := armed and held_by(man, aim, c.shade.global_position, reach, half)
				c.nerve = nerve_after(c.nerve, delta, held, 0.0, reach, _num("drinker_nerve", 2.4), _num("nerve_back", 4.0))
				if c.nerve <= 0.0:
					_turn_back(c, false)
				_put(c)
	if drinking > 0:
		blood = blood_after(blood, drinking, delta, _num("sip", 0.035))
		pit.blood = blood
		if blood <= 0.0:
			on = false
			drained.emit()


## Sends in the one whose way lies most open.
func _send_one(aim: Vector3) -> void:
	var idle: Array[Comer] = []
	var bearings := PackedFloat32Array()
	var taken := PackedFloat32Array()
	for c in comers:
		if c.doing == Doing.STANDING:
			idle.append(c)
			bearings.append(c.angle)
		elif c.doing != Doing.GONE:
			taken.append(c.angle)
	var i := fresh_angle(bearings, taken, atan2(aim.x, aim.z), _rng.randf())
	if i < 0:
		return
	var c := idle[i]
	c.doing = Doing.COMING
	c.nerve = 1.0
	c.shade.appear(0.6)
	battle.others.append(c.shade)
	Sfx.play_at(&"shade_breath", c.shade.global_position + Vector3(0.0, 1.5, 0.0), 1.0)
	came.emit(c.shade)


func _on_struck(shade: Shade) -> void:
	for c in comers:
		if c.shade == shade and c.doing in [Doing.COMING, Doing.HELD, Doing.DRINKING]:
			_turn_back(c, true)
			return


## He goes to mist with a cry, and will gather again in the ring elsewhere.
func _turn_back(c: Comer, by_blade: bool, silent: bool = false) -> void:
	c.doing = Doing.GONE
	battle.others.erase(c.shade)
	c.left = _rng.randf_range(_num("away_min", 2.5), _num("away_max", 5.0))
	c.shade.scatter(0.35 if by_blade else 0.8)
	if not silent:
		turned_back += 1
		Sfx.play_at(&"shade_cry", c.shade.global_position + Vector3(0.0, 1.5, 0.0), 0.0 if by_blade else -5.0)
		turned.emit(c.shade, by_blade)


## Standing in the ring, or on the way back to it unseen.
func _idle(c: Comer, delta: float) -> void:
	c.phase += delta * 0.4
	if c.doing == Doing.GONE:
		c.left -= delta
		if c.left > 0.0 or c.shade.gather > 0.03:
			return
		c.doing = Doing.STANDING
		c.angle = wrapf(c.angle + _rng.randf_range(0.6, 2.2) * c.slip, -PI, PI)
		c.away = c.post
		c.nerve = 1.0
		c.shade.life = 0.0
		c.shade.figure.stance = &"drift"
		c.shade.figure.drive = 0.0
		_put(c, true)
		if not _still:
			c.shade.appear(1.8)
	c.angle += 0.018 * c.slip * delta
	c.away = c.post + 0.7 * sin(c.phase)
	_put(c)


## Puts him where his bearing and distance say, on the ground, facing the
## blood; never through the living man.
func _put(c: Comer, at_once: bool = false) -> void:
	var at := pit.global_position + Vector3(sin(c.angle), 0.0, cos(c.angle)) * c.away
	if c.away > 3.4:
		at.y = float(ground.call(at.x, at.z)) if ground.is_valid() else pit.global_position.y
	else:
		at.y = pit.global_position.y + BloodPit.SWELL * clampf((3.4 - c.away) / 2.4, 0.0, 1.0)
	if player != null and not at_once:
		at = _clear_of(at, player.global_position, _num("berth", 0.9))
		for k in keep_off:
			at = _clear_of(at, k, 1.7)
	if at_once:
		c.shade.stand(at, 0.0)
	else:
		c.shade.global_position = at
	c.shade.rotation.y = c.angle


## [param at], moved off [param from] so far that [param room] m lie between.
static func _clear_of(at: Vector3, from: Vector3, room: float) -> Vector3:
	var off := Vector3(at.x - from.x, 0.0, at.z - from.z)
	if off.length() >= room:
		return at
	return at + (off.normalized() if off.length() > 0.05 else Vector3.RIGHT) * (room - off.length())


## The far edge of the ring opens or closes: every post [param k] times as
## far out as the tuning says.
func widen(k: float) -> void:
	for c in comers:
		c.post = _num("ring", 14.0) * k + fposmod(c.phase * 3.7, 5.0)
