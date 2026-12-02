extends TestCase
## Prowess and the hero's day of glory, the aristeia (Iliad 5, 11, 16: a
## warrior at his height kills and is not touched). The rules are pure
## functions of [Prowess]; the numbers here are their own, not the file's.

const CFG := {
	"duration": 7.0,
	"gains": {"parry": 0.16, "riposte": 0.12, "guard_broken": 0.06, "combo": 0.05, "critical": 0.08,
		"finisher": 0.12, "kill": 0.08},
	"hurt_meter": 1.2,
	"hurt_seconds": 30.0,
	"idle_time": 6.0,
	"idle_decay": 0.02,
	"damage_mult": 1.35,
	"windup_mult": 0.75,
}


func test_a_clean_parry_adds_its_prowess() -> void:
	# Arrange
	var p := Prowess.new()
	# Act
	var started := p.gain(&"parry", CFG)
	# Assert
	near(p.meter, 0.16, 0.0001, "a parry adds 0.16")
	check(not started, "one parry does not fill the meter")
	check(not p.active(), "and does not start an aristeia")


func test_a_killing_blow_adds_its_prowess() -> void:
	var p := Prowess.new()
	p.gain(&"kill", CFG)
	near(p.meter, 0.08, 0.0001, "a kill adds 0.08")


func test_a_gain_the_rules_do_not_name_adds_nothing() -> void:
	var p := Prowess.new()
	p.gain(&"no such feat", CFG)
	near(p.meter, 0.0, 0.0001, "unknown feats are ignored")


func test_a_full_meter_starts_an_aristeia() -> void:
	# Arrange: enough parries to nearly fill it.
	var p := Prowess.new()
	for i in 6:
		p.gain(&"parry", CFG)
	check(not p.active(), "not yet at 96 %")
	# Act
	var started := p.gain(&"parry", CFG)
	# Assert
	check(started, "the gain that fills the meter starts the aristeia")
	check(p.active(), "and he is in it")
	near(p.meter, 1.0, 0.0001, "the meter reads full as it starts")


func test_prowess_is_capped_at_one() -> void:
	var p := Prowess.new()
	for i in 20:
		p.gain(&"finisher", CFG)
		p.tick(0.0, CFG)
	check(p.meter <= 1.0, "the meter never reads above full (%.2f)" % p.meter)


func test_being_hurt_takes_prowess_in_proportion_to_the_damage() -> void:
	# Arrange
	var p := Prowess.new()
	p.meter = 0.5
	# Act: a quarter of his life taken.
	p.hurt(0.25, CFG)
	# Assert
	near(p.meter, 0.5 - 0.25 * 1.2, 0.0001, "a quarter of his life costs 0.3 of the meter")


func test_prowess_never_goes_below_zero() -> void:
	var p := Prowess.new()
	p.meter = 0.1
	p.hurt(1.0, CFG)
	near(p.meter, 0.0, 0.0001, "a killing wound empties the meter, no further")


func test_an_aristeia_drains_and_ends_after_its_duration() -> void:
	# Arrange
	var p := Prowess.new()
	for i in 7:
		p.gain(&"parry", CFG)
	check(p.active(), "started")
	# Act: half its time.
	p.tick(3.5, CFG)
	# Assert
	check(p.active(), "still in it at half time")
	near(p.meter, 0.5, 0.01, "the meter shows the time left (half)")
	# Act: the rest of it.
	var ended := p.tick(3.6, CFG)
	# Assert
	eq(ended, &"ended", "the tick that runs it out says so")
	check(not p.active(), "he is out of it")
	near(p.meter, 0.0, 0.0001, "and the meter is empty")


func test_gains_made_during_an_aristeia_are_ignored() -> void:
	# Arrange
	var p := Prowess.new()
	for i in 7:
		p.gain(&"parry", CFG)
	# Act: kills while he is in it.
	p.gain(&"kill", CFG)
	p.gain(&"finisher", CFG)
	# Assert: the meter is still the time left, not a new charge.
	check(p.active(), "still in it")
	near(p.meter, 1.0, 0.0001, "the meter did not climb past full, nor restart")
	p.tick(7.0, CFG)
	check(not p.active(), "and it ends on the time it had")


func test_being_hurt_in_an_aristeia_shortens_it() -> void:
	# Arrange
	var p := Prowess.new()
	for i in 7:
		p.gain(&"parry", CFG)
	# Act: half his life taken (a wound that would break anyone).
	p.hurt(0.5, CFG)
	# Assert: 30 s per full life, so 15 s would be gone: the aristeia ends.
	check(not p.active(), "a wound that takes half his life ends it")


func test_idle_prowess_fades_only_after_the_idle_time() -> void:
	# Arrange
	var p := Prowess.new()
	p.meter = 0.5
	# Act: just under the idle time.
	p.tick(5.9, CFG)
	# Assert
	near(p.meter, 0.5, 0.0001, "no fading yet")
	# Act: a while longer.
	p.tick(2.0, CFG)
	# Assert
	check(p.meter < 0.5, "it fades once he has been idle long enough (%.3f)" % p.meter)


func test_a_gain_resets_the_idle_fade() -> void:
	var p := Prowess.new()
	p.meter = 0.5
	p.tick(5.0, CFG)
	p.gain(&"parry", CFG)
	p.tick(5.0, CFG)
	check(p.meter >= 0.5 + 0.16 - 0.0001, "the fade began again from the gain, not from before (%.3f)" % p.meter)


func test_during_an_aristeia_blows_hit_harder_and_cost_no_stamina() -> void:
	# Arrange
	var p := Prowess.new()
	# Assert: normal before.
	near(p.damage_scale(CFG), 1.0, 0.0001, "no bonus before")
	near(p.windup_scale(CFG), 1.0, 0.0001, "blows take their usual wind-up before")
	check(not p.stamina_free(), "and cost stamina before")
	# Act
	for i in 7:
		p.gain(&"parry", CFG)
	# Assert
	near(p.damage_scale(CFG), 1.35, 0.0001, "harder in it")
	near(p.windup_scale(CFG), 0.75, 0.0001, "faster in it")
	check(p.stamina_free(), "and free of stamina")


func test_the_shipped_tuning_has_the_prowess_values() -> void:
	# Arrange / Act
	var cfg: Dictionary = Data.tuning.get("prowess", {})
	# Assert
	for key: String in ["duration", "hurt_meter", "hurt_seconds", "idle_time", "idle_decay", "damage_mult", "windup_mult"]:
		check(cfg.has(key), "tuning.json prowess has %s" % key)
	var gains: Dictionary = cfg.get("gains", {})
	for feat: String in ["parry", "riposte", "guard_broken", "combo", "critical", "finisher", "kill"]:
		check(gains.has(feat), "tuning.json prowess gains has %s" % feat)
