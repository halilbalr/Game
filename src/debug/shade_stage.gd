extends Node3D
## Debug stage: a line-up of the dead (see [Shade]) in the dark of their own
## place, for screenshots. Launched with `-- --scene=shades` (`--who=a,b` for
## those outfits, `--gather=0..1`, `--life=0..1`, `--want=0..1` hands out,
## `--talk`, `--moving` to see the mist trail, `--preset=<name>`).

var _all: Array[Shade] = []


func _ready() -> void:
	var atmo := Atmosphere.new()
	atmo.fog_floor = 0.0
	add_child(atmo)
	var preset: String = Game.args.get("preset", "erebus")
	atmo.apply(preset, Game.settings["quality"], Game.lite, Game.lite_tier() if Game.lite else {})
	Shade.set_mist(Atmosphere.PRESETS[preset]["fog_color"])
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	ground.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.09, 0.09, 0.085)
	ground.material_override = m
	add_child(ground)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.45, 0.16)
	glow.light_energy = 3.0
	glow.omni_range = 14.0
	glow.position = Vector3(-6.0, 2.0, -4.0)
	add_child(glow)
	var ids := Array(str(Game.args.get("who", "tiresias,anticleia,elpenor,achilles,ajax,townswoman,trojan,achaean")).split(","))
	for i in ids.size():
		var s := Shade.of(str(ids[i]), i, "")
		add_child(s)
		s.stand(Vector3((i - (ids.size() - 1) * 0.5) * 1.3, 0.0, -0.4 * (i % 2)), PI)
		s.gather = float(Game.args.get("gather", "1"))
		s.life = float(Game.args.get("life", "0"))
		s.figure.drive = float(Game.args.get("want", "0"))
		if Game.args.has("stance"):
			s.figure.stance = StringName(str(Game.args["stance"]))
		if str(ids[i]) == "tiresias":
			s.lean_on_staff()
			s.blind()
		if Game.args.has("talk"):
			s.figure.set("_talk_until", 1e9)
		if Game.args.has("mood"):
			s.figure.mood = StringName(str(Game.args["mood"]))
		_all.append(s)


func _process(delta: float) -> void:
	if Game.args.has("moving"):
		for s in _all:
			s.global_position += Vector3(0.9, 0.0, 0.5) * delta
