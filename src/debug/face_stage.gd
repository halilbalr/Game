extends Node3D
## Debug stage: every mood of [FaceExpression] on one face after another, for
## screenshots. `-- --scene=faces` (`--who=andromache` for whose face,
## `--still` for faces that do not speak, `--tears=1`, `--turn=0.5` to turn
## them (radians), `--near=sad,angry` for only those moods, `--bare` for no helmets,
## `--mouths` for the nine shapes of speech, A to H and X, instead of moods,
## `--mouths=A,G` for some of them).


func _ready() -> void:
	var atmo := Atmosphere.new()
	add_child(atmo)
	atmo.apply(Game.args.get("preset", "day"), Game.settings["quality"])
	var who: PackedStringArray = str(Game.args.get("who", "andromache")).split(",")
	var moods: Array = FaceExpression.MOODS.keys()
	if Game.args.has("near"):
		moods = Array(str(Game.args["near"]).split(","))
	var mouths: Array = Viseme.SHAPES.keys() if Game.args.has("mouths") else []
	if str(Game.args.get("mouths", "true")).length() < 4 or str(Game.args.get("mouths", "")).contains(","):
		mouths = Array(str(Game.args["mouths"]).split(","))
	if not mouths.is_empty():
		moods = []
		for m in mouths:
			moods.append("neutral")
	var cols := mini(5, moods.size())
	var rows := ceili(moods.size() / float(cols))
	for i in moods.size():
		var h := Humanoid.new()
		add_child(h)
		var id := who[i % who.size()]
		var outfit: Dictionary = (Data.characters["outfits"].get(id, {}) as Dictionary).duplicate()
		outfit["shield"] = ["none"]
		if Game.args.has("bare"):
			outfit["helmet"] = ["none"]
		h.setup(id, outfit, i, "")
		h.watching = false
		h.position = Vector3((i % cols - (cols - 1) * 0.5) * 0.3, -(i / cols) * 0.4, (i / cols) * 0.5)
		h.rotation.y = PI + float(Game.args.get("turn", "0.35"))
		h.mood = StringName(str(moods[i]))
		h.tears = float(Game.args.get("tears", "0"))
		h.set("_shown", h.mood)
		if Game.args.has("still"):
			h.set("_talk_until", 0.0)
			h.set("_face", FaceExpression.preset(h.mood))
			if not mouths.is_empty():
				var made := Viseme.at(str(mouths[i]).repeat(20), 30, 0.33, 0.8)
				h.set("_said", made)
				h.set("_jaw", made[Viseme.JAW])
			h.set_process(false)
			h.call("_shape_mouth")
		else:
			h.set("_talk_until", 1e9)
	await get_tree().process_frame
	var mid := Vector3.ZERO
	for h in Humanoid.everyone:
		mid += h.head_position() / Humanoid.everyone.size()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = float(Game.args.get("fov", "14" if rows > 1 else "8.2"))
	cam.position = mid + Vector3(0, 0.05, 6.0)
	cam.look_at(mid)
	cam.make_current()
	Humanoid.watched = cam
