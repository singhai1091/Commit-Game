extends Control
## Daily life on a city map (v0.7): a week in Pune.
## Pick a place on the map, choose how to get there and what to do. Weekdays have a morning and
## an evening slot around work; weekends have three slots. At the end of the week you see what it
## cost and gave you, and can save healthy habits with life.add and life.commit.

const METERS := {"money": "Money", "career": "Career", "family": "Family", "health": "Health", "peace": "Peace"}
const METER_COLORS := {"money": "e3b341", "career": "58a6ff", "family": "f778ba", "health": "3fb950", "peace": "a371f7"}
const DAYS := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
const WEEKDAY_SLOTS := ["morning", "evening"]
const WEEKEND_SLOTS := ["morning", "afternoon", "evening"]
const SLOT_TINT := {"morning": Color(1.0, 0.95, 0.8, 0.10), "afternoon": Color(1, 1, 1, 0.0), "evening": Color(0.95, 0.55, 0.25, 0.16), "night": Color(0.05, 0.08, 0.2, 0.45)}
const LOOK_SETS := [["male_person", "malePerson"], ["female_person", "femalePerson"], ["male_adventurer", "maleAdventurer"], ["female_adventurer", "femaleAdventurer"]]
const KIND_COLORS := {"home": "e3613b", "work": "1f6feb", "park": "2f8f4e", "gym": "8957e5", "sport": "3fb950", "food": "e3a13b", "temple": "d14a8a", "mall": "c2477a", "station": "6b4e3a", "airport": "5a5f6e"}
const MAP_W := 900.0

var city := {}
var acts := {}
var places := {}
var ui_font: SystemFont
var bold_font: SystemFont
var mono_font: SystemFont

var map_view: Control
var tint: ColorRect
var token: AnimatedSprite2D
var trail: Line2D
var pin_buttons := {}
var side: Panel
var day_label: Label
var slot_box: HBoxContainer
var meter_bars := {}
var meter_labels := {}
var spent_label: Label
var context: VBoxContainer
var overlay: Control
var toast: Label
var sfx := {}

var week := 1
var day := 0
var slot := 0
var current := "home"
var selected := ""
var travel_mode := "bike"
var busy := false
var spent := 0
var week_start := {}
var week_log: Array = []
var habit_counts := {}
var repeats := {}
var travel_acc := 0.0
var declines := 0
var from_work := false
var salary := 40000.0
var autopilot := false
var auto := false
var shot := ""
var shot_path := ""


# ================================================================ setup

func _ready() -> void:
	randomize()
	var args := OS.get_cmdline_user_args()
	auto = args.has("--autorun")
	for a in args:
		if a.begins_with("--shot="):
			var p := a.trim_prefix("--shot=").split(":", true, 1)
			shot = p[0]
			shot_path = p[1]
	city = _load_json("res://data/cities/pune.json")
	acts = _load_json("res://data/activities.json")
	for pl in city["places"]:
		places[pl["id"]] = pl
	if GameState.player_name == "":
		GameState.new_life("You", "Computer Science / IT")
	salary = float(GameState.p("salary", 0))
	if salary <= 0:
		salary = float(city.get("default_salary", 40000))
	_make_fonts()
	_load_sfx()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_map()
	_build_side()
	overlay = Control.new()
	_place(overlay, self, Vector2.ZERO, Vector2(1280, 800))
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 20
	_build_toast()
	toast.z_index = 21
	if shot == "fetch" or not _already_fetched():
		_show_fetch()
	else:
		_start_week()


func _load_json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text())


func _make_fonts() -> void:
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Inter", "Segoe UI", "Roboto", "Helvetica Neue", "Arial", "DejaVu Sans"])
	bold_font = SystemFont.new()
	bold_font.font_names = ui_font.font_names
	bold_font.font_weight = 700
	mono_font = SystemFont.new()
	mono_font.font_names = PackedStringArray(["JetBrains Mono", "Cascadia Mono", "Consolas", "Menlo", "DejaVu Sans Mono"])
	var t := Theme.new()
	t.default_font = ui_font
	t.default_font_size = 15
	theme = t


func _load_sfx() -> void:
	for n in [["coin", "coin1"], ["go", "phaseJump1"], ["good", "upgrade1"], ["bad", "error3"], ["week", "upgrade2"], ["fetch", "secret2"]]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/sounds/%s.wav" % n[1])
		p.volume_db = -6.0
		add_child(p)
		sfx[n[0]] = p


func play_sfx(n: String) -> void:
	if sfx.has(n) and not auto:
		(sfx[n] as AudioStreamPlayer).play()


# ================================================================ UI helpers

func _place(node: Control, parent: Node, pos: Vector2, sz: Vector2) -> Control:
	parent.add_child(node)
	node.position = pos
	if sz != Vector2.ZERO:
		node.size = sz
	return node


func _box(bg: String, radius := 10, border := "", bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg)
	s.set_corner_radius_all(radius)
	if border != "":
		s.border_color = Color(border)
		s.set_border_width_all(bw)
	return s


func _panel(parent: Node, pos: Vector2, sz: Vector2, bg: String, radius := 12, border := "", bw := 0) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _box(bg, radius, border, bw))
	_place(p, parent, pos, sz)
	return p


func _lbl(text: String, sz := 15, color := "e8ecf4", style := "ui") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", Color(color))
	if style == "mono":
		l.add_theme_font_override("font", mono_font)
	elif style == "bold":
		l.add_theme_font_override("font", bold_font)
	return l


func _wrap(l: Label, width: float) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


func _button(text: String, bg := "151d30", fg := "e8ecf4", border := "2b3653", sz := 14, style := "ui") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", sz)
	if style == "bold":
		b.add_theme_font_override("font", bold_font)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, Color(fg))
	b.add_theme_color_override("font_disabled_color", Color("6e7681"))
	var normal := _box(bg, 10, border, 1)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 7
	normal.content_margin_bottom = 7
	var hover := normal.duplicate()
	hover.bg_color = Color(bg).lightened(0.12)
	hover.border_color = Color("7ee0a1")
	hover.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", normal)
	b.add_theme_stylebox_override("disabled", normal)
	return b


func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _money(v: float) -> String:
	var n := int(round(v))
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return String(city.get("symbol", "")) + digits + out


func _build_toast() -> void:
	toast = _lbl("", 14, "e8ecf4", "bold")
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ts := _box("0f1420", 10, "7ee0a1", 1)
	ts.content_margin_left = 14
	ts.content_margin_right = 14
	ts.content_margin_top = 7
	ts.content_margin_bottom = 7
	toast.add_theme_stylebox_override("normal", ts)
	toast.visible = false
	_place(toast, self, Vector2(150, 740), Vector2(600, 0))


func _toast(text: String, color := "7ee0a1", secs := 2.6) -> void:
	toast.text = text
	(toast.get_theme_stylebox("normal") as StyleBoxFlat).border_color = Color(color)
	toast.visible = true
	toast.modulate.a = 1.0
	toast.reset_size()
	toast.position.x = (MAP_W - toast.size.x) / 2.0
	var tw := create_tween()
	tw.tween_interval(secs)
	tw.tween_property(toast, "modulate:a", 0.0, 0.5)


func _float_text(at: Vector2, text: String, color: String) -> void:
	var l := _lbl(text, 15, color, "bold")
	l.add_theme_color_override("font_outline_color", Color("0b0f19"))
	l.add_theme_constant_override("outline_size", 5)
	_place(l, map_view, at + Vector2(-60, -70), Vector2(0, 0))
	var tw := create_tween()
	tw.tween_property(l, "position:y", l.position.y - 40, 1.2)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.2).set_delay(0.5)
	tw.tween_callback(l.queue_free)


# ================================================================ the map

class MapView extends Control:
	var city := {}
	var font: Font
	var bold: Font

	func _seg(points: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in points:
			out.append(Vector2(float(p[0]), float(p[1])))
		return out

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("efe8d6"))
		# soft grid of fields at the edges
		for i in 12:
			draw_rect(Rect2(i * 80 - 20, 690 + (i % 3) * 14, 70, 60), Color("e3dcc4"))
		for a in city.get("areas", []):
			var c := Vector2(float(a["pos"][0]), float(a["pos"][1]))
			draw_circle(c, float(a["r"]) + 6.0, Color(String(a["color"])).darkened(0.05))
			draw_circle(c, float(a["r"]), Color(String(a["color"])))
		for r in city.get("rivers", []):
			draw_polyline(_seg(r), Color("7fb6e0"), 14.0, true)
			draw_polyline(_seg(r), Color("a9d1f0"), 8.0, true)
		for r in city.get("roads", []):
			draw_polyline(_seg(r), Color("c9bfa6"), 9.0, true)
			draw_polyline(_seg(r), Color("fbf7ef"), 5.0, true)
		for a in city.get("areas", []):
			var c := Vector2(float(a["pos"][0]), float(a["pos"][1]))
			var t := String(a["name"]).to_upper()
			var w := bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			draw_string(bold, c + Vector2(-w / 2.0, -float(a["r"]) + 16.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8a7a5f"))
		# compass and city name
		draw_string(bold, Vector2(24, 44), String(city.get("name", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("6b5a40"))
		draw_string(font, Vector2(26, 68), "Stylised map · not to scale", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8a7a5f"))
		draw_circle(Vector2(850, 60), 22, Color("fbf7ef"))
		draw_colored_polygon(PackedVector2Array([Vector2(850, 40), Vector2(844, 62), Vector2(856, 62)]), Color("b62324"))
		draw_string(bold, Vector2(845, 34), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("6b5a40"))
		for pl in city.get("places", []):
			_icon(Vector2(float(pl["pos"][0]), float(pl["pos"][1])), String(pl["kind"]), pl.has("locked"))

	func _icon(p: Vector2, kind: String, locked: bool) -> void:
		var col := Color(String(KIND_COLORS.get(kind, "555555")))
		if locked:
			col = Color("9a9a9a")
		draw_circle(p + Vector2(0, 3), 21, Color(0, 0, 0, 0.18))
		draw_circle(p, 21, Color("fbf7ef"))
		draw_circle(p, 18, col)
		var w := Color("ffffff")
		match kind:
			"home":
				draw_colored_polygon(PackedVector2Array([p + Vector2(-10, -1), p + Vector2(0, -10), p + Vector2(10, -1)]), w)
				draw_rect(Rect2(p + Vector2(-7, -1), Vector2(14, 10)), w)
				draw_rect(Rect2(p + Vector2(-2, 3), Vector2(4, 6)), col)
			"work":
				draw_rect(Rect2(p + Vector2(-8, -11), Vector2(16, 21)), w)
				for i in 3:
					draw_rect(Rect2(p + Vector2(-5, -8 + i * 6), Vector2(3, 3)), col)
					draw_rect(Rect2(p + Vector2(2, -8 + i * 6), Vector2(3, 3)), col)
			"park":
				draw_circle(p + Vector2(0, -4), 8, w)
				draw_rect(Rect2(p + Vector2(-1.5, 2), Vector2(3, 8)), w)
			"gym":
				draw_rect(Rect2(p + Vector2(-9, -2), Vector2(18, 4)), w)
				draw_rect(Rect2(p + Vector2(-11, -7), Vector2(4, 14)), w)
				draw_rect(Rect2(p + Vector2(7, -7), Vector2(4, 14)), w)
			"sport":
				draw_circle(p, 8, w)
				draw_arc(p, 8, -0.6, 0.6, 8, col, 1.5)
				draw_arc(p, 8, PI - 0.6, PI + 0.6, 8, col, 1.5)
			"food":
				draw_colored_polygon(PackedVector2Array([p + Vector2(-10, -1), p + Vector2(10, -1), p + Vector2(6, 8), p + Vector2(-6, 8)]), w)
				draw_line(p + Vector2(-2, -10), p + Vector2(-4, -3), w, 2)
				draw_line(p + Vector2(3, -10), p + Vector2(1, -3), w, 2)
			"temple":
				draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 8), p + Vector2(-8, -1), p + Vector2(0, -11), p + Vector2(8, -1), p + Vector2(8, 8)]), w)
			"mall":
				draw_rect(Rect2(p + Vector2(-8, -4), Vector2(16, 13)), w)
				draw_arc(p + Vector2(0, -4), 5, PI, TAU, 8, w, 2)
			"station":
				draw_rect(Rect2(p + Vector2(-9, -8), Vector2(18, 13)), w)
				draw_rect(Rect2(p + Vector2(-6, -5), Vector2(12, 4)), col)
				draw_circle(p + Vector2(-5, 8), 2.5, w)
				draw_circle(p + Vector2(5, 8), 2.5, w)
			"airport":
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -11), p + Vector2(3, -2), p + Vector2(11, 3), p + Vector2(3, 2), p + Vector2(2, 8), p + Vector2(5, 10), p + Vector2(-5, 10), p + Vector2(-2, 8), p + Vector2(-3, 2), p + Vector2(-11, 3), p + Vector2(-3, -2)]), w)


func _build_map() -> void:
	map_view = MapView.new()
	map_view.city = city
	map_view.font = ui_font
	map_view.bold = bold_font
	_place(map_view, self, Vector2.ZERO, Vector2(MAP_W, 800))
	trail = Line2D.new()
	trail.width = 4.0
	trail.default_color = Color(0.12, 0.43, 0.92, 0.35)
	map_view.add_child(trail)
	for pl in city["places"]:
		var pos := Vector2(float(pl["pos"][0]), float(pl["pos"][1]))
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "%s, %s" % [pl["name"], pl["area"]]
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(_select.bind(String(pl["id"])))
		_place(b, map_view, pos - Vector2(24, 24), Vector2(48, 48))
		var name_l := _lbl(String(pl["name"]), 12, "3a3020", "bold")
		name_l.add_theme_color_override("font_outline_color", Color("fbf7ef"))
		name_l.add_theme_constant_override("outline_size", 5)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(name_l, map_view, pos + Vector2(-80, 22), Vector2(160, 18))
		pin_buttons[pl["id"]] = b
	tint = ColorRect.new()
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(tint, map_view, Vector2.ZERO, Vector2(MAP_W, 800))
	token = AnimatedSprite2D.new()
	token.sprite_frames = _frames(clampi(GameState.look, 0, 3))
	token.scale = Vector2(0.42, 0.42)
	token.offset = Vector2(0, -52)
	token.z_index = 5
	map_view.add_child(token)
	token.play("idle")
	_set_token(current)


func _frames(i: int) -> SpriteFrames:
	var f := SpriteFrames.new()
	var folder: String = LOOK_SETS[i][0]
	var stem: String = LOOK_SETS[i][1]
	f.add_animation("idle")
	f.add_frame("idle", load("res://assets/characters/%s/%s_idle.png" % [folder, stem]))
	f.add_animation("walk")
	f.set_animation_speed("walk", 12)
	for k in 8:
		f.add_frame("walk", load("res://assets/characters/%s/%s_walk%d.png" % [folder, stem, k]))
	return f


func _pos(id: String) -> Vector2:
	var pl: Dictionary = places[id]
	return Vector2(float(pl["pos"][0]), float(pl["pos"][1])) + Vector2(14, -6)


func _set_token(id: String) -> void:
	token.position = _pos(id)


func _km(a: String, b: String) -> float:
	return _pos(a).distance_to(_pos(b)) * float(city.get("km_per_px", 0.035))


# ================================================================ side panel

func _build_side() -> void:
	side = _panel(self, Vector2(MAP_W, 0), Vector2(1280 - MAP_W, 800), "0f1420", 0)
	day_label = _lbl("", 22, "e8ecf4", "bold")
	_place(day_label, side, Vector2(20, 14), Vector2(340, 30))
	slot_box = HBoxContainer.new()
	slot_box.add_theme_constant_override("separation", 6)
	_place(slot_box, side, Vector2(20, 48), Vector2(340, 24))
	var y := 84
	for key in METERS:
		_place(_lbl(METERS[key], 12, "aab3c5"), side, Vector2(20, y), Vector2(80, 16))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 100
		bar.add_theme_stylebox_override("background", _box("1d2536", 4))
		bar.add_theme_stylebox_override("fill", _box(METER_COLORS[key], 4))
		_place(bar, side, Vector2(90, y + 3), Vector2(230, 10))
		var v := _lbl("", 12, METER_COLORS[key], "bold")
		_place(v, side, Vector2(330, y - 1), Vector2(40, 16))
		meter_bars[key] = bar
		meter_labels[key] = v
		y += 22
	spent_label = _lbl("", 13, "e3b341")
	_place(spent_label, side, Vector2(20, y + 4), Vector2(340, 18))
	var sep := _panel(side, Vector2(20, y + 30), Vector2(340, 1), "2b3653", 0)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_place(scroll, side, Vector2(20, y + 40), Vector2(345, 800 - y - 100))
	context = VBoxContainer.new()
	context.custom_minimum_size = Vector2(330, 0)
	context.add_theme_constant_override("separation", 8)
	scroll.add_child(context)
	var back := _button("Exit to title", "0f1420", "aab3c5", "2b3653", 13)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
	_place(back, side, Vector2(20, 752), Vector2(130, 34))


func _slots() -> Array:
	return WEEKEND_SLOTS if day >= 5 else WEEKDAY_SLOTS


func _slot_name() -> String:
	var s: Array = _slots()
	return String(s[slot]) if slot < s.size() else "night"


func _refresh_hud() -> void:
	day_label.text = "Week %d · %s" % [week, DAYS[mini(day, 6)]]
	_clear(slot_box)
	var s: Array = _slots()
	for i in s.size():
		var done := i < slot
		var now := i == slot
		var chip := _lbl(String(s[i]).capitalize(), 12, "0b0f19" if now else ("7ee0a1" if done else "aab3c5"), "bold")
		var st := _box("f2a65a" if now else "151d30", 8, "2b3653", 1)
		st.content_margin_left = 8
		st.content_margin_right = 8
		st.content_margin_top = 2
		st.content_margin_bottom = 2
		chip.add_theme_stylebox_override("normal", st)
		slot_box.add_child(chip)
	if day < 5:
		var w := _lbl("work 9–6", 11, "6e7681")
		slot_box.add_child(w)
		slot_box.move_child(w, 1)
	for key in METERS:
		var v := int(GameState.meters[key])
		(meter_bars[key] as ProgressBar).value = v
		(meter_labels[key] as Label).text = str(v)
	spent_label.text = "Spent this week: %s   ·   pay %s/month" % [_money(spent), _money(salary)]
	tint.color = SLOT_TINT.get(_slot_name(), Color(0, 0, 0, 0))
	for id in pin_buttons:
		var b: Button = pin_buttons[id]
		b.modulate = Color(1, 1, 1, 1)


# ================================================================ the week

func _already_fetched() -> bool:
	if not FileAccess.file_exists("user://fetched_cities.json"):
		return false
	var d = _load_json("user://fetched_cities.json")
	return d is Array and (d as Array).has(city["id"])


func _mark_fetched() -> void:
	var list: Array = []
	if FileAccess.file_exists("user://fetched_cities.json"):
		var d = _load_json("user://fetched_cities.json")
		if d is Array:
			list = d
	if not list.has(city["id"]):
		list.append(city["id"])
	var f := FileAccess.open("user://fetched_cities.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(list))


## First visit to a city: "download" its pack, the way life.fetch would.
func _show_fetch() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.1, 0.92)
	_place(dim, overlay, Vector2.ZERO, Vector2(1280, 800))
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var p := _panel(overlay, Vector2(290, 220), Vector2(700, 330), "0d1117", 14, "2b3653", 1)
	_place(_lbl("$ life.fetch %s" % city["id"], 20, "7ee0a1", "mono"), p, Vector2(28, 24), Vector2(640, 28))
	var lines := [
		"remote: Moving to %s. Packing the city..." % city["name"],
		"remote: map, %d places, prices in %s, travel" % [city["places"].size(), city["currency"]],
		"Receiving objects: 100%% (%d/%d), done." % [city["places"].size() * 13, city["places"].size() * 13],
		"%s is ready and works offline." % city["name"],
	]
	var body := _lbl("", 15, "c9d1d9", "mono")
	_place(body, p, Vector2(28, 68), Vector2(640, 140))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", _box("1d2536", 4))
	bar.add_theme_stylebox_override("fill", _box("238636", 4))
	_place(bar, p, Vector2(28, 220), Vector2(644, 12))
	var note := _wrap(_lbl("In real git, fetch downloads what the remote has. Here it downloads a city the first time your life takes you there.", 13, "79c0ff"), 640)
	_place(note, p, Vector2(28, 250), Vector2(640, 40))
	play_sfx("fetch")
	var tw := create_tween()
	for i in lines.size():
		tw.tween_callback(func(): body.text += String(lines[i]) + "\n")
		tw.tween_property(bar, "value", 25.0 * (i + 1), 0.5 if not auto else 0.01)
	if shot == "fetch":
		tw.tween_callback(_take_shot)
		return
	tw.tween_interval(0.6 if not auto else 0.01)
	tw.tween_callback(func():
		_mark_fetched()
		_clear(overlay)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_start_week())


func _start_week() -> void:
	day = 0
	slot = 0
	spent = 0
	week_log = []
	habit_counts = {}
	repeats = {}
	declines = 0
	week_start = GameState.meters.duplicate()
	week_start["network"] = int(GameState.hidden.get("network", 50))
	current = String(city.get("home_place", "home"))
	_set_token(current)
	trail.clear_points()
	_begin_slot()


func _begin_slot() -> void:
	busy = false
	selected = ""
	_refresh_hud()
	var sname := _slot_name()
	# evening after work: sometimes work wants more, sometimes friends call
	if sname == "evening" and from_work and day < 5 and randf() < 0.22:
		_late_night()
		return
	if sname != "morning" and randf() < 0.3:
		var inv := _pick_invite()
		if not inv.is_empty():
			_invite(inv)
			return
	_prompt()


func _prompt() -> void:
	_clear(context)
	var sname := _slot_name()
	var where: Dictionary = places[current]
	var head := sname.capitalize()
	if sname == "morning" and day < 5:
		head += ", before work"
	elif sname == "evening" and day < 5:
		head += ", after work"
	context.add_child(_wrap(_lbl(head, 18, "e8ecf4", "bold"), 330))
	context.add_child(_wrap(_lbl("You're at %s, %s. Tap a place on the map to see what you can do there." % [where["name"], where["area"]], 14, "aab3c5"), 330))
	_suggestions()
	var rest := _button("Stay here and rest", "151d30", "aab3c5", "2b3653", 13)
	rest.pressed.connect(_do.bind("rest", current))
	context.add_child(rest)
	if autopilot or auto:
		_auto_choose.call_deferred()


## A few quick picks so the player doesn't have to hunt around the map.
func _suggestions() -> void:
	var sname := _slot_name()
	var picks: Array = []
	for pl in city["places"]:
		if pl.has("locked"):
			continue
		for a in pl["activities"]:
			if _allowed(String(a)) and a != "rest":
				picks.append([String(a), String(pl["id"])])
	picks.shuffle()
	if picks.is_empty():
		return
	context.add_child(_lbl("Ideas for this %s" % sname, 12, "6e7681"))
	for i in mini(3, picks.size()):
		var a: String = picks[i][0]
		var pid: String = picks[i][1]
		var b := _button("%s · %s" % [acts[a]["label"], places[pid]["area"]], "151d30", "e8ecf4", "2b3653", 13)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_select.bind(pid))
		context.add_child(b)


func _allowed(a: String) -> bool:
	if not acts.has(a):
		return false
	var ad: Dictionary = acts[a]
	var sname := _slot_name()
	if not (ad["slots"] as Array).has(sname):
		return false
	if ad.get("weekend", false) and day < 5:
		return false
	if ad.get("weekday", false) and day >= 5:
		return false
	if ad.get("friday", false) and day != 4:
		return false
	if a == "stay_late" and not from_work:
		return false
	return true


func _select(id: String) -> void:
	if busy:
		return
	selected = id
	var pl: Dictionary = places[id]
	for pid in pin_buttons:
		(pin_buttons[pid] as Button).modulate = Color(1, 1, 1, 1)
	_clear(context)
	context.add_child(_wrap(_lbl(String(pl["name"]), 19, "e8ecf4", "bold"), 330))
	context.add_child(_lbl("%s · %.1f km from you" % [pl["area"], _km(current, id)] if id != current else "%s · you're here" % pl["area"], 13, "aab3c5"))
	if pl.has("locked"):
		context.add_child(_wrap(_lbl(String(pl["locked"]), 14, "f2a65a"), 330))
		_back_button()
		return
	if id != current:
		context.add_child(_lbl("Get there by", 12, "6e7681"))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var km := _km(current, id)
		var first_ok := ""
		for m in city["travel"]:
			var td: Dictionary = city["travel"][m]
			if km > float(td.get("max_km", 99)):
				continue
			if first_ok == "":
				first_ok = m
			var cost := _travel_cost(m, km)
			var b := _button("%s\n%s" % [td["label"], "free" if cost == 0 else _money(cost)], "238636" if m == travel_mode else "151d30", "e8ecf4", "2b3653", 12)
			b.pressed.connect(func(): travel_mode = m; _select(id))
			row.add_child(b)
		if km > float(city["travel"].get(travel_mode, {}).get("max_km", 99)):
			travel_mode = first_ok
			_select.call_deferred(id)
			return
		context.add_child(row)
	context.add_child(_lbl("What do you want to do?", 12, "6e7681"))
	var any := false
	for a in pl["activities"]:
		var aid := String(a)
		if not _allowed(aid):
			continue
		any = true
		context.add_child(_activity_button(aid, id))
	if not any:
		context.add_child(_wrap(_lbl("Nothing to do here this %s. Try another place." % _slot_name(), 14, "aab3c5"), 330))
	_back_button()


func _back_button() -> void:
	var back := _button("Back", "0f1420", "aab3c5", "2b3653", 13)
	back.pressed.connect(_prompt)
	context.add_child(back)


func _activity_button(aid: String, pid: String) -> Button:
	var ad: Dictionary = acts[aid]
	var price := int(city["prices"].get(aid, 0))
	var eff := ""
	var effects: Dictionary = _effects_for(aid)
	for key in effects:
		if METERS.has(key) and int(effects[key]) != 0:
			eff += "  %s%s" % [METERS[key], "↑" if int(effects[key]) > 0 else "↓"]
	if effects.has("network") and int(effects["network"]) > 0:
		eff += "  Friends↑"
	var cost := "" if price == 0 else "  ·  " + _money(price)
	var b := _button("%s%s\n%s" % [ad["label"], cost, eff.strip_edges()], "151d30", "e8ecf4", "2b3653", 13)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(330, 0)
	b.pressed.connect(_do.bind(aid, pid))
	return b


func _travel_cost(m: String, km: float) -> int:
	var td: Dictionary = city["travel"][m]
	if km <= 0.01:
		return 0
	return int(round(float(td.get("flat", 0)) + float(td.get("per_km", 0)) * km))


## Effects after variety: the same fun thing again this week gives less.
func _effects_for(aid: String) -> Dictionary:
	var ad: Dictionary = acts[aid]
	var out: Dictionary = (ad["effects"] as Dictionary).duplicate()
	var n := int(repeats.get(aid, 0))
	if String(ad.get("kind", "")) == "fun" and n > 0 and out.has("peace"):
		out["peace"] = maxi(0, int(out["peace"]) - n)
	var price := int(city["prices"].get(aid, 0))
	if price > 0:
		var day_pay := salary / 30.0
		out["money"] = int(out.get("money", 0)) - int(round(price * 1.5 / day_pay))
	return out


func _do(aid: String, pid: String) -> void:
	if busy:
		return
	busy = true
	var km := _km(current, pid)
	var tcost := _travel_cost(travel_mode, km) if pid != current else 0
	var mode_label: String = city["travel"].get(travel_mode, {}).get("label", "")
	_move_to(pid, func(): _arrive(aid, pid, tcost, km, mode_label))


func _move_to(pid: String, then: Callable) -> void:
	if pid == current:
		then.call()
		return
	var from := token.position
	var to := _pos(pid)
	if trail.get_point_count() == 0:
		trail.add_point(from)
	trail.add_point(to)
	token.flip_h = to.x < from.x
	token.play("walk")
	play_sfx("go")
	var secs := 0.03 if auto else clampf(from.distance_to(to) / 520.0, 0.35, 1.1)
	var tw := create_tween()
	tw.tween_property(token, "position", to, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		token.play("idle")
		current = pid
		then.call())


func _arrive(aid: String, pid: String, tcost: int, km: float, mode_label: String) -> void:
	var ad: Dictionary = acts[aid]
	var effects := _effects_for(aid)
	var price := int(city["prices"].get(aid, 0))
	spent += price + tcost
	# travel wears you down a little
	if tcost > 0 or km > 0.01:
		var td: Dictionary = city["travel"].get(travel_mode, {})
		travel_acc += float(td.get("peace", 0)) * km
		if travel_acc <= -1.0:
			effects["peace"] = int(effects.get("peace", 0)) - 1
			travel_acc += 1.0
		if tcost > 0:
			var day_pay := salary / 30.0
			effects["money"] = int(effects.get("money", 0)) - int(round(tcost * 1.5 / day_pay))
	var parts := GameState.apply_effects(effects)
	repeats[aid] = int(repeats.get(aid, 0)) + 1
	if ad.has("habit"):
		habit_counts[ad["habit"]] = int(habit_counts.get(ad["habit"], 0)) + 1
	week_log.append([DAYS[day], _slot_name(), String(ad["label"]), String(places[pid]["area"]), price + tcost])
	var good := 0
	for key in effects:
		good += int(effects[key])
	play_sfx("good" if good >= 0 else "bad")
	if price + tcost > 0:
		play_sfx("coin")
	var txt := ", ".join(PackedStringArray(parts)) if not parts.is_empty() else "a quiet time"
	_float_text(token.position, txt, "7ee0a1" if good >= 0 else "ff7b72")
	var trip := "" if km <= 0.01 else " (%s, %.1f km%s)" % [mode_label, km, "" if tcost == 0 else ", " + _money(tcost)]
	_toast("%s%s" % [ad["label"], trip], "7ee0a1")
	if auto:
		print("  %s %-9s %-36s %s %s" % [DAYS[day].substr(0, 3), _slot_name(), String(ad["label"]), _money(price + tcost), parts])
	_refresh_hud()
	if ad.get("takes_day", false):
		slot = _slots().size() - 1
	var tw := create_tween()
	tw.tween_interval(0.02 if auto else 0.7)
	tw.tween_callback(_next_slot)


func _next_slot() -> void:
	var sname := _slot_name()
	from_work = false
	slot += 1
	if day < 5 and sname == "morning":
		_go_to_work()
		return
	if slot >= _slots().size():
		_end_day()
		return
	_begin_slot()


func _go_to_work() -> void:
	busy = true
	var work := String(city.get("work_place", "office"))
	_clear(context)
	context.add_child(_lbl("Off to work", 18, "e8ecf4", "bold"))
	_move_to(work, func():
		var m: Dictionary = (city["work_moments"] as Array).pick_random()
		var eff := {}
		for key in ["career", "peace", "health", "network"]:
			if m.has(key):
				eff[key] = int(m[key])
		var parts := GameState.apply_effects(eff)
		context.add_child(_wrap(_lbl(String(m["text"]), 15, "c9d1d9"), 330))
		if not parts.is_empty():
			context.add_child(_lbl(", ".join(PackedStringArray(parts)), 13, "7ee0a1"))
		_refresh_hud()
		var tw := create_tween()
		tw.tween_interval(0.02 if auto else 1.6)
		tw.tween_callback(func():
			from_work = true
			_begin_slot()))


func _end_day() -> void:
	busy = true
	tint.color = SLOT_TINT["night"]
	var home := String(city.get("home_place", "home"))
	_move_to(home, func():
		var tw := create_tween()
		tw.tween_interval(0.02 if auto else 0.6)
		tw.tween_callback(func():
			day += 1
			slot = 0
			trail.clear_points()
			if day >= 7:
				_week_summary()
			else:
				_begin_slot()))


# ================================================================ people and work asking for your evening

func _pick_invite() -> Dictionary:
	var options: Array = []
	for inv in city["invites"]:
		if inv.get("weekend", false) and day < 5:
			continue
		if _allowed(String(inv["activity"])):
			options.append(inv)
	return options.pick_random() if not options.is_empty() else {}


func _invite(inv: Dictionary) -> void:
	_clear(context)
	play_sfx("coin")
	context.add_child(_lbl("%s · message" % inv["who"], 13, "79c0ff", "bold"))
	var bubble := _wrap(_lbl(String(inv["text"]), 16, "1b2233"), 300)
	var st := _box("fbf7ef", 14)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	bubble.add_theme_stylebox_override("normal", st)
	context.add_child(bubble)
	var yes := _button("Go: %s" % acts[inv["activity"]]["label"], "238636", "ffffff", "2ea043", 14, "bold")
	yes.pressed.connect(func():
		declines = 0
		_select(String(inv["place"]))
		_do(String(inv["activity"]), String(inv["place"])))
	context.add_child(yes)
	var no := _button("Not today", "151d30", "e8ecf4", "2b3653", 14)
	no.pressed.connect(func():
		declines += 1
		if declines >= 2:
			GameState.apply_effects({"network": -2, "peace": -1})
			_toast("Saying no again. Friends stop asking if you always say no.", "f2a65a", 3.0)
		_prompt())
	context.add_child(no)
	if autopilot or auto:
		_press.call_deferred(yes if randf() < 0.6 else no)


func _late_night() -> void:
	_clear(context)
	var ln: Dictionary = (city["late_nights"] as Array).pick_random()
	play_sfx("bad")
	context.add_child(_lbl("Work · 6:10 pm", 13, "f2a65a", "bold"))
	context.add_child(_wrap(_lbl(String(ln["text"]), 16, "e8ecf4"), 330))
	var stay := _button("Stay late and finish it", "151d30", "e8ecf4", "2b3653", 14)
	stay.pressed.connect(_do.bind("stay_late", current))
	context.add_child(stay)
	var hand := _button("life.push your code, hand over and go", "151d30", "c9a8ff", "2b3653", 14)
	hand.pressed.connect(func():
		GameState.apply_effects({"career": -1, "network": 1})
		_toast("Pushed your work and handed it to the onsite team. Career -1, but your evening is yours.", "c9a8ff", 3.0)
		from_work = false
		_prompt())
	context.add_child(hand)
	if autopilot or auto:
		_press.call_deferred(stay if randf() < 0.5 else hand)


# ================================================================ end of week

func _week_summary() -> void:
	busy = true
	Sfx.jingle("week_done")
	play_sfx("week")
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.1, 0.75)
	_place(dim, overlay, Vector2.ZERO, Vector2(1280, 800))
	var p := _panel(overlay, Vector2(170, 40), Vector2(940, 720), "0f1420", 16, "2b3653", 1)
	_place(_lbl("WEEK %d DONE" % week, 13, "7ee0a1", "bold"), p, Vector2(30, 22), Vector2(300, 18))
	_place(_lbl("Your week in %s" % city["name"], 28, "e8ecf4", "bold"), p, Vector2(30, 44), Vector2(800, 36))
	GameState.apply_effects({"money": 3})
	# meters before → after
	var x := 30
	for key in METERS:
		var card := _panel(p, Vector2(x, 96), Vector2(166, 70), "151d30", 10)
		var d := int(GameState.meters[key]) - int(week_start[key])
		_place(_lbl(METERS[key], 12, "aab3c5"), card, Vector2(12, 8), Vector2(140, 16))
		_place(_lbl(str(GameState.meters[key]), 24, METER_COLORS[key], "bold"), card, Vector2(12, 28), Vector2(60, 30))
		_place(_lbl("%+d" % d, 15, "7ee0a1" if d >= 0 else "ff7b72", "bold"), card, Vector2(80, 34), Vector2(70, 20))
		x += 176
	var weekly_pay := salary / 4.33
	var share := int(round(spent / weekly_pay * 100.0))
	var money_line := "Pay day: Money +3. You spent %s this week on going out, food and travel: about %d%% of a week's pay (%s)." % [_money(spent), share, _money(weekly_pay)]
	if share > 35:
		money_line += " That's a lot once rent and EMIs come out."
	_place(_wrap(_lbl(money_line, 15, "e3b341"), 880), p, Vector2(30, 182), Vector2(880, 40))
	# what you did
	_place(_lbl("What you did", 13, "aab3c5", "bold"), p, Vector2(30, 236), Vector2(400, 18))
	var counts := {}
	for e in week_log:
		counts[e[2]] = int(counts.get(e[2], 0)) + 1
	var y := 260
	var shown := 0
	for k in counts:
		if shown >= 10:
			break
		_place(_lbl("%d×  %s" % [counts[k], k], 14, "e8ecf4"), p, Vector2(30, y), Vector2(420, 20))
		y += 24
		shown += 1
	# habits: life.add and life.commit
	_place(_lbl("Habits", 13, "aab3c5", "bold"), p, Vector2(490, 236), Vector2(400, 18))
	var routine: Array = GameState.flags.get("routine", [])
	var hy := 260
	var checks := {}
	var any := false
	for h in habit_counts:
		var n := int(habit_counts[h])
		var cb := CheckBox.new()
		cb.text = "life.add %s   (%d× this week%s)" % [h, n, ", streak!" if routine.has(h) and n >= 3 else ""]
		cb.add_theme_font_override("font", mono_font)
		cb.add_theme_font_size_override("font_size", 13)
		cb.button_pressed = n >= 3
		cb.disabled = n < 3
		_place(cb, p, Vector2(490, hy), Vector2(420, 26))
		checks[h] = cb
		hy += 28
		any = any or n >= 3
		if routine.has(h) and n >= 3:
			GameState.apply_effects({"health": 1, "peace": 1})
	if habit_counts.is_empty():
		_place(_wrap(_lbl("No habits yet. Do something healthy 3 times in a week (yoga, a run, the gym, cooking, calling home, a course) and you can add it to your routine.", 13, "aab3c5"), 410), p, Vector2(490, hy), Vector2(410, 60))
		hy += 64
	else:
		_place(_wrap(_lbl("3 times or more in a week can be staged with life.add, then saved with life.commit. Keep it up next week for a streak bonus.", 12, "79c0ff"), 410), p, Vector2(490, hy + 4), Vector2(410, 40))
		hy += 50
	if any:
		var commit := _button("life.commit -m \"my routine\"", "238636", "ffffff", "2ea043", 14, "bold")
		commit.pressed.connect(func():
			var r: Array = []
			for h in checks:
				if (checks[h] as CheckBox).button_pressed:
					r.append(h)
			GameState.flags["routine"] = r
			commit.disabled = true
			commit.text = "Saved: %s" % ", ".join(PackedStringArray(r))
			play_sfx("good"))
		_place(commit, p, Vector2(490, hy), Vector2(300, 40))
	var nxt := _button("Play next week", "238636", "ffffff", "2ea043", 16, "bold")
	nxt.pressed.connect(func():
		_clear(overlay)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		week += 1
		autopilot = false
		_start_week())
	_place(nxt, p, Vector2(30, 650), Vector2(220, 46))
	var ap := _button("Autopilot next week (uses your routine)", "151d30", "e8ecf4", "2b3653", 14)
	ap.pressed.connect(func():
		_clear(overlay)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		week += 1
		autopilot = true
		_start_week())
	_place(ap, p, Vector2(262, 650), Vector2(330, 46))
	var out := _button("Exit to title", "151d30", "aab3c5", "2b3653", 14)
	out.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main.tscn"))
	_place(out, p, Vector2(760, 650), Vector2(150, 46))
	_refresh_hud()
	if auto:
		print("== WEEK %d == spent %s (%d%% of weekly pay) · meters %s · habits %s" % [week, _money(spent), share, GameState.meters, habit_counts])
	if shot == "summary":
		_take_shot.call_deferred()
		return
	if auto:
		if week >= 2:
			get_tree().quit()
		else:
			_press.call_deferred(nxt)


# ================================================================ autopilot and tests

func _auto_choose() -> void:
	if busy or overlay.get_child_count() > 0:
		return
	var routine: Array = GameState.flags.get("routine", [])
	var options: Array = []
	for pl in city["places"]:
		if pl.has("locked"):
			continue
		for a in pl["activities"]:
			if _allowed(String(a)):
				var w := 1
				if acts[a].has("habit") and routine.has(acts[a]["habit"]):
					w = 6
				for i in w:
					options.append([String(a), String(pl["id"])])
	if options.is_empty():
		_do("rest", current)
		return
	var pick: Array = options.pick_random()
	if shot == "map" and day == 1:
		_select(pick[1])
		_take_shot()
		return
	travel_mode = ["bike", "bus", "cab"].pick_random()
	_select(pick[1])
	_do(pick[0], pick[1])


func _press(b: Button) -> void:
	b.pressed.emit()


func _take_shot() -> void:
	for i in 14:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shot_path)
	get_tree().quit()
