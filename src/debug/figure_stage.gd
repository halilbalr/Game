extends Node3D
## Debug stage: a line-up of every outfit in a few poses, for screenshots.
## Launched with `-- --scene=figures` (add `--talk` to set every mouth moving,
## `--only=3,6` for just those figures, `--who=achilles,hector_last` for a
## line-up of those outfits instead, `--nomh` for the sculpted bodies,
## `--strike=slash` to have every armed man strike and hold the blow,
## `--mood=angry --talk` to set every face speaking in one mood).


func _ready() -> void:
	if Game.args.has("lod"):
		get_viewport().mesh_lod_threshold = float(Game.args["lod"])
	var atmo := Atmosphere.new()
	add_child(atmo)
	atmo.apply(Game.args.get("preset", "day"), Game.settings["quality"])
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	ground.mesh = plane
	ground.material_override = Mats.get_mat(&"paving")
	add_child(ground)
	var outfits: Dictionary = Data.characters.get("outfits", {})
	var ids := ["odysseus", "menelaus", "diomedes", "patroclus", "achaean", "achaean", "achaean", "myrmidon",
		"hector", "deiphobus", "paris", "trojan", "trojan", "trojan", "trojan_watch", "andromache", "townswoman",
		"townsman", "priam", "paris_armed"]
	var stances: Array[StringName] = [&"guard", &"guard", &"guard", &"guard", &"guard", &"sentry", &"guard", &"guard",
		&"guard", &"guard", &"idle", &"guard", &"sentry", &"guard", &"sit", &"hold_child", &"idle", &"idle", &"idle", &"guard"]
	if Game.args.has("who"):
		ids = Array(str(Game.args["who"]).split(","))
		stances.resize(ids.size())
		stances.fill(&"idle" if Game.args.has("ease") else &"guard")
	for i in ids.size():
		if Game.args.has("only") and str(i) not in str(Game.args["only"]).split(","):
			continue
		var h := Humanoid.new()
		add_child(h)
		var weapon := "spear"
		if ids[i] in ["andromache", "townswoman", "townsman", "priam"] or (Game.args.has("who") and Game.args.has("ease")):
			weapon = ""
		elif i % 5 == 2:
			weapon = "sword"
		var outfit: Dictionary = (outfits.get(ids[i], {}) as Dictionary).duplicate()
		if Game.args.has("bare"):
			# Harness: --bare takes helmet, shield and weapon away.
			outfit["helmet"] = "none"
			outfit["shield"] = "none"
			weapon = ""
		h.setup(ids[i], outfit, i, weapon)
		var row := i / 10
		# Harness: --gap=0.7 stands them that far apart, about the middle.
		var gap := float(Game.args.get("gap", 1.5))
		h.position = Vector3((i % 10) * gap - (6.75 if not Game.args.has("gap") else (mini(ids.size(), 10) - 1) * gap * 0.5), 0, -row * 2.4)
		h.rotation.y = PI
		if i == 6 and not Game.args.has("noblock"):
			h.blocking = true
		if i == 7:
			h.speed = 4.0
		if i == 13:
			h.lie_dead(true)
		if Game.args.has("talk"):
			# Harness: every figure speaking, to see the mouths move.
			h.set("_talk_until", 1e9)
		if Game.args.has("strike") and weapon != "":
			# Harness: each armed man strikes ("slash", "thrust" or "stab") and
			# holds the blow, to see the hand on the hilt mid-swing.
			h.attack(StringName(str(Game.args["strike"])), 0.3, 0.15, 1e4)
		if Game.args.has("walk"):
			# Harness: --walk=x,y sets every figure stepping that way (x to his
			# right, y ahead) at a walk, to see the legs follow the direction.
			var w: PackedStringArray = str(Game.args["walk"]).split(",")
			h.stride = Vector2(float(w[0]), float(w[1])).normalized()
			h.speed = 1.8
		if Game.args.has("stance"):
			# Harness: --stance=spent sets every figure in that stance.
			h.stance = StringName(str(Game.args["stance"]))
		if Game.args.has("mood"):
			# Harness: every face in one mood (see FaceExpression), with --talk
			# as he speaks.
			h.mood = StringName(str(Game.args["mood"]))

