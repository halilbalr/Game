class_name Prowess
extends RefCounted
## The hero's prowess, and his day of glory: the aristeia. Parries, riposte
## blows, finishing blows and kills fill a meter; a wound empties it. A full
## meter starts an aristeia, a short spell in which his blows hit harder and
## come faster, cost him no stamina, and the men about him take heart (see
## Player). In it the meter is the time he has left, so it drains away as he
## fights. Pure rules, no scene access: the numbers are in tuning.json
## ("prowess") and the rules are unit-tested (tests/unit/combat).
##
##   var p := Prowess.new()
##   if p.gain(&"parry", cfg):      # true when this one started an aristeia
##       ...
##   p.tick(delta, cfg)             # &"ended" on the tick it runs out

## The meter, 0 to 1. In an aristeia, the share of its time left.
var meter: float = 0.0
## Seconds of aristeia left (0 when there is none).
var time_left: float = 0.0
## Seconds since he last gained or lost prowess.
var _idle: float = 0.0


## True while an aristeia is running.
func active() -> bool:
	return time_left > 0.0


## Adds the prowess of [param feat] (a key of cfg["gains"]). Ignored in an
## aristeia. Returns true when this gain fills the meter and starts one.
func gain(feat: StringName, cfg: Dictionary) -> bool:
	if active():
		return false
	var gains: Dictionary = cfg.get("gains", {})
	meter = clampf(meter + float(gains.get(str(feat), 0.0)), 0.0, 1.0)
	_idle = 0.0
	if meter < 1.0:
		return false
	meter = 1.0
	time_left = float(cfg.get("duration", 7.0))
	return true


## He is wounded: [param share] is the share of his full life the blow took
## (0 to 1). Outside an aristeia it costs meter; in one it costs time, and
## a deep enough wound ends it. Returns true when it ends the aristeia.
func hurt(share: float, cfg: Dictionary) -> bool:
	_idle = 0.0
	if active():
		time_left = maxf(time_left - share * float(cfg.get("hurt_seconds", 30.0)), 0.0)
		meter = time_left / maxf(float(cfg.get("duration", 7.0)), 0.001)
		return not active()
	meter = maxf(meter - share * float(cfg.get("hurt_meter", 1.2)), 0.0)
	return false


## Time passes: an aristeia runs down (returns &"ended" on the tick it runs
## out), and idle prowess fades once he has been idle for a while.
func tick(delta: float, cfg: Dictionary) -> StringName:
	if active():
		time_left = maxf(time_left - delta, 0.0)
		meter = time_left / maxf(float(cfg.get("duration", 7.0)), 0.001)
		if time_left <= 0.0:
			meter = 0.0
			return &"ended"
		return &""
	_idle += delta
	if _idle > float(cfg.get("idle_time", 6.0)):
		meter = maxf(meter - float(cfg.get("idle_decay", 0.02)) * delta, 0.0)
	return &""


## Multiplier on the damage of his blows: more in an aristeia.
func damage_scale(cfg: Dictionary) -> float:
	return float(cfg.get("damage_mult", 1.35)) if active() else 1.0


## Multiplier on the wind-up of his blows: quicker in an aristeia.
func windup_scale(cfg: Dictionary) -> float:
	return float(cfg.get("windup_mult", 0.75)) if active() else 1.0


## True when his blows cost no stamina (in an aristeia).
func stamina_free() -> bool:
	return active()
