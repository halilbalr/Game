class_name MenuPages
extends Control
## The title screen's interface: a first page with the two poems (and the
## walk through the city, the options and quit), and a page for each poem
## with its episodes in the order they are told. What is told is marked, and
## a poem's page opens on the first episode that is not. The view behind it
## belongs to main_menu.gd, which listens to [signal turned].

## The page now open: "", "iliad" or "odyssey".
signal turned(page: String)

var page: String = ""
var _column: VBoxContainer
var _quote: Label
var _entries: Array[Button] = []
## Mission id -> its button on the open page.
var _by_id: Dictionary = {}
var _options: Control
var _first: Button
var _first_id: String = ""


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Shade the left so the text reads against the sky.
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment() {\n\tfloat a = smoothstep(0.62, 0.0, UV.x) * 0.82 + smoothstep(0.7, 1.0, UV.y) * 0.5;\n\tCOLOR = vec4(0.02, 0.016, 0.012, clamp(a, 0.0, 0.9));\n}\n"
	sm.shader = sh
	shade.material = sm
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_column = VBoxContainer.new()
	_column.position = Vector2(48, 12) if Game.phone else Vector2(110, 60 if Game.mobile else 84)
	_column.custom_minimum_size = Vector2(560 if Game.phone else 700, 0)
	_column.add_theme_constant_override("separation", 5 if Game.phone else 12)
	add_child(_column)
	_quote = Ui.label("", 15 if Game.phone else 20, Ui.DIM)
	_quote.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_quote.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_quote.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_quote.offset_right = -28.0 if Game.phone else -64.0
	_quote.offset_bottom = -18.0 if Game.phone else -48.0
	add_child(_quote)
	_build_options()


func _ready() -> void:
	open(page)


## Turns to [param to]: "" for the first page, or a poem's id.
func open(to: String) -> void:
	page = to if not Campaign.poem(Data.campaigns, to).is_empty() else ""
	for c in _column.get_children():
		_column.remove_child(c)
		c.queue_free()
	_entries.clear()
	_by_id.clear()
	_first = null
	_first_id = ""
	if page == "":
		_first_page()
	else:
		_poem_page(page)
	if _first != null and is_inside_tree():
		_first.grab_focus()
	turned.emit(page)


## The buttons of the episodes on the open page.
func entries() -> Array[Button]:
	return _entries


## The mission id the open page has chosen beforehand ("" on the first page).
func first_choice() -> String:
	return _first_id


## The lowest point the open page's column reaches, in pixels.
func content_bottom() -> float:
	return _column.position.y + _column.get_combined_minimum_size().y


## Shows or hides the options.
func toggle_options() -> void:
	_options.visible = not _options.visible


func _heading(title: String, sub: String) -> void:
	var big := 50 if Game.phone else 76
	_column.add_child(Ui.label(title, big, Ui.GOLD))
	_column.add_child(Ui.label(sub, 19 if Game.phone else 27, Ui.PALE))
	_gap(2.0 if Game.phone else (14.0 if Game.mobile else 20.0))


func _first_page() -> void:
	_heading("THE ILIAD & THE ODYSSEY", "TWO POEMS OF THE WAR AT TROY AND THE VOYAGE HOME")
	for p: String in Campaign.poems(Data.campaigns):
		var poem := Campaign.poem(Data.campaigns, p)
		var told := Campaign.told(Data.campaigns, p, Game.told)
		var b := _card(str(poem["title"]), str(poem["sub"]), "%d of %d told" % [told.x, told.y] if told.x > 0 else
			"%d episodes" % told.y, 40)
		b.pressed.connect(open.bind(p))
		if _first == null:
			_first = b
	_plain("WALK THE CITY", func() -> void: Game.start_mission("roam"))
	_plain("OPTIONS", toggle_options)
	if not Game.web:
		_plain("QUIT", Game.quit)
	_quote.text = str(Campaign.poem(Data.campaigns, "odyssey").get("quote", ""))


func _poem_page(p: String) -> void:
	var poem := Campaign.poem(Data.campaigns, p)
	_heading(str(poem["title"]), str(poem["sub"]))
	var next := Campaign.resume(Data.campaigns, p, Game.told)
	for m: Dictionary in poem["missions"]:
		var id := str(m["id"])
		var mark := ""
		if Game.told.has(id):
			var t: Dictionary = Game.told[id]
			mark = "TOLD" + ("  ·  feats %d of %d" % [int(t.get("feats", 0)), int(t["of"])] if int(t.get("of", 0)) > 0 else "")
		var b := _card(str(m["name"]), str(m["book"]) + "  ·  " + str(m["note"]), mark, 28)
		b.pressed.connect(func() -> void: Game.start_mission(id))
		_entries.append(b)
		_by_id[id] = b
		if id == next:
			_first = b
			_first_id = id
	_plain("BACK", open.bind(""))
	_quote.text = str(poem.get("quote", ""))


## A button of two lines, a name and what it is, with a note at its right.
func _card(title: String, line: String, mark: String, size: int) -> Button:
	var b := Ui.button("", 20)
	var k := 0.72 if Game.phone else 1.0
	var pad := 6.0 if Game.phone else 12.0
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", -2 if Game.phone else 2)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_l := Ui.label(title, maxi(28, roundi(size * k)), Ui.PALE)
	if Game.phone:
		name_l.add_theme_font_size_override("font_size", roundi(size * k))
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_l)
	if mark != "":
		var m := Ui.label(mark, 13 if Game.phone else 17, Ui.GOLD, false)
		m.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		top.add_child(m)
	box.add_child(top)
	box.add_child(Ui.label(line, 13 if Game.phone else 18, Ui.DIM, false))
	b.add_child(box)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 20.0
	box.offset_right = -20.0
	box.offset_top = pad
	box.offset_bottom = -pad
	# A button does not grow with what is put in it, and the lines are only
	# measured in full once they are on the screen.
	var fit := func() -> void: b.custom_minimum_size.y = box.get_combined_minimum_size().y + pad * 2.0
	box.minimum_size_changed.connect(fit)
	fit.call()
	var lit := func(on: bool) -> void: name_l.add_theme_color_override("font_color", Ui.GOLD if on else Ui.PALE)
	b.focus_entered.connect(lit.bind(true))
	b.focus_exited.connect(lit.bind(false))
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	_column.add_child(b)
	return b


func _plain(text: String, action: Callable) -> Button:
	var b := Ui.button(text, 18 if Game.phone else 24)
	b.pressed.connect(action)
	if Game.phone:
		for state: String in ["normal", "hover", "focus", "pressed"]:
			var sb := (b.get_theme_stylebox(state) as StyleBoxFlat).duplicate() as StyleBoxFlat
			sb.content_margin_top = 7.0
			sb.content_margin_bottom = 7.0
			b.add_theme_stylebox_override(state, sb)
	_column.add_child(b)
	return b


func _gap(height: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, height)
	_column.add_child(gap)


func _build_options() -> void:
	var panel := Ui.panel()
	var pbox := VBoxContainer.new()
	pbox.add_theme_constant_override("separation", 10)
	var done := Ui.button("Done", 20)
	done.pressed.connect(func() -> void:
		panel.visible = false
		Game.save_settings())
	if Game.mobile:
		# Taller than a phone screen: the panel fills the right side and scrolls.
		panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		panel.offset_left = -720.0
		panel.offset_right = -24.0
		panel.offset_top = 16.0
		panel.offset_bottom = -16.0
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		panel.add_child(scroll)
		pbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(pbox)
		pbox.add_child(done)
	else:
		panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		panel.position = Vector2(-700, -400)
		panel.custom_minimum_size = Vector2(600, 0)
		panel.add_child(pbox)
	add_child(panel)
	pbox.add_child(Ui.label("OPTIONS", 28, Ui.GOLD))
	pbox.add_child(OptionsPanel.new())
	pbox.add_child(Ui.label("CONTROLS", 28, Ui.GOLD))
	pbox.add_child(Ui.label(OptionsPanel.controls_text(), 17, Ui.DIM, false))
	if not Game.mobile:
		pbox.add_child(done)
	panel.visible = false
	_options = panel
